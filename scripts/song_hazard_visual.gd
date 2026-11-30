extends Node3D
## Lightweight mesh-based hazard effects; no reliance on bloom or particles
## unavailable to the compatibility renderer.
const Bounds = preload("res://scripts/song_hazard_bounds.gd")
var footprint: MeshInstance3D
var body: Node3D
var impact: MeshInstance3D
var fill_mat: StandardMaterial3D
var edge_mat: StandardMaterial3D
var impact_mat: StandardMaterial3D
var last_key := ""
var last_kind := ""
var ink := Color.WHITE

static func material(color: Color, transparent: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

static func segment(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material, tip: float = -1.0) -> void:
	var delta := b-a
	if delta.length_squared()<0.00001:
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if tip < 0.0 else tip
	mesh.bottom_radius = radius
	mesh.height = delta.length()
	mesh.radial_segments = 6
	mesh.rings = 1
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	var up := delta.normalized()
	var right := up.cross(Vector3.FORWARD).normalized()
	if right.length_squared()<0.01:
		right = up.cross(Vector3.RIGHT).normalized()
	part.transform = Transform3D(Basis(right,up,right.cross(up).normalized()),(a+b)*0.5)

static func make_bolt(parent: Node3D, seed_value: int, height: float, color: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var core := material(Color(0.92,0.98,1.0))
	var corona := material(Color(color.r,color.g,color.b,0.24),true)
	var branch := material(Color(color.r,color.g,color.b,0.85),true)
	var points: Array[Vector3] = [Vector3.ZERO]
	for i in range(1,12):
		var y := height*float(i)/12.0
		points.append(Vector3(rng.randf_range(-8.0,8.0),y,rng.randf_range(-5.0,5.0)))
	points.append(Vector3(0,height,0))
	for i in range(points.size()-1):
		segment(parent,points[i],points[i+1],0.95,corona,0.65)
		segment(parent,points[i],points[i+1],0.24,core,0.18)
		if i in [3,6,8,10]:
			var start := points[i]
			var sign := -1.0 if i%2==0 else 1.0
			var mid := start+Vector3(sign*rng.randf_range(9.0,17.0),height*0.10,4.0)
			var finish := mid+Vector3(sign*rng.randf_range(5.0,11.0),height*0.12,-4.0)
			segment(parent,start,mid,0.18,branch,0.11)
			segment(parent,mid,finish,0.11,branch,0.025)

func _ready() -> void:
	footprint = MeshInstance3D.new()
	footprint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(footprint)
	body = Node3D.new()
	add_child(body)
	fill_mat = material(Color(1,0.3,0.1,0.26),true)
	edge_mat = material(Color(1,0.6,0.2,0.95),true)
	impact_mat = material(Color(1,0.6,0.2,0.38),true)
	impact = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.87
	ring.outer_radius = 1.0
	ring.rings = 32
	ring.ring_segments = 6
	impact.mesh = ring
	impact.material_override = impact_mat
	impact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(impact)
	hide()

func clear() -> void:
	last_key = ""
	hide()

func _color(kind: String) -> Color:
	match kind:
		"lightning": return Color(0.42,0.74,1.0)
		"comet": return Color(0.35,0.95,1.0)
		"meteor": return Color(1.0,0.35,0.09)
		"wave": return Color(0.95,0.34,1.0)
		"heat": return Color(1.0,0.47,0.09)
		"spotlight": return Color(0.30,1.0,0.54)
	return Color(1.0,0.45,0.10)

func _orb(parent: Node3D, radius: float, color: Color, translucent: bool = false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius*2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color,translucent)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _rebuild_body(kind: String) -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	body.rotation = Vector3.ZERO
	body.scale = Vector3.ONE
	if kind in ["meteor","comet"]:
		_orb(body,2.6,Color(1.0,0.97,0.81) if kind=="meteor" else Color(0.87,1.0,1.0))
		_orb(body,3.6,Color(ink.r,ink.g,ink.b,0.52),true)
		_orb(body,5.0,Color(ink.r,ink.g,ink.b,0.19),true)
		var tail_dir := Vector3(0.35,0.82,0.45).normalized()
		if kind=="comet":
			tail_dir = Vector3(0.92,0.25,0.35).normalized()
		for i in range(3):
			var size := 3.2-float(i)*0.75
			var length := 33.0+float(i)*11.0
			var tail_mat := material(Color(ink.r,ink.g,ink.b,0.24+float(i)*0.12),true)
			segment(body,Vector3.ZERO,tail_dir*length,size,tail_mat,0.01)
		for i in range(7):
			var spark := _orb(body,0.30+float(i%3)*0.20,Color(ink.r,ink.g,ink.b,0.75),true)
			spark.position = tail_dir*(7.0+float(i)*5.0)+Vector3(sin(float(i)*2.1)*2.0,cos(float(i)*1.9)*2.0,0)
	elif kind=="lightning":
		make_bolt(body,7919,105.0,ink)
	elif kind=="wave":
		# Two batched surfaces instead of dozens of individual mesh instances.
		var mesh := ImmediateMesh.new()
		for layer in range(2):
			var wave_mat := material(Color(ink.r,ink.g,ink.b,0.24),true) if layer==0 else material(Color(0.96,0.79,1.0))
			var thickness := 0.10 if layer==0 else 0.025
			mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,wave_mat)
			for row in range(3):
				var z := float(row-1)*0.34
				for i in range(24):
					var x0 := -1.0+2.0*float(i)/24.0
					var x1 := -1.0+2.0*float(i+1)/24.0
					var p0 := Vector3(x0,1.0+sin(x0*TAU+float(row))*0.7,z)
					var p1 := Vector3(x1,1.0+sin(x1*TAU+float(row))*0.7,z)
					var w := Vector3.UP*thickness
					for vertex: Vector3 in [p0-w,p1-w,p1+w,p0-w,p1+w,p0+w]:
						mesh.surface_add_vertex(vertex)
			mesh.surface_end()
		var ribbons := MeshInstance3D.new()
		ribbons.mesh = mesh
		ribbons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(ribbons)
	elif kind=="heat":
		for i in range(7):
			var flame := _orb(body,0.75,Color(1.0,0.48,0.08,0.62),true)
			flame.position = Vector3(sin(float(i)*2.4)*8.0,1.0+float(i%3),cos(float(i)*2.4)*14.0)
			flame.scale = Vector3(1.0,2.8,1.0)
	elif kind=="spotlight":
		var beam := CylinderMesh.new()
		beam.bottom_radius = 1.0
		beam.top_radius = 0.26
		beam.height = 45.0
		beam.radial_segments = 24
		var light := MeshInstance3D.new()
		light.mesh = beam
		light.material_override = material(Color(ink.r,ink.g,ink.b,0.12),true)
		body.add_child(light)
		light.position.y = 22.5

func _boundary(kind: String) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if Bounds.rectangular(kind):
		# Subdivide the exact rectangle so it conforms to the curved road.
		var corners: Array[Vector2] = [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
		for side in range(4):
			for i in range(8):
				result.append(corners[side].lerp(corners[(side+1)%4],float(i)/8.0))
	else:
		for i in range(48):
			var angle := TAU*float(i)/48.0
			result.append(Vector2(cos(angle),sin(angle)))
	return result

func _road_point(course: Node3D, frame: Transform3D, at: float, lane: float, p: Vector2) -> Vector3:
	var s := at+p.y
	if not bool(course.call("has_distance",s)):
		return Vector3(p.x,0.20,-p.y)
	var surface: Transform3D = course.call("surface_frame",s,lane+p.x,1)
	return frame.affine_inverse()*(surface.origin+surface.basis.y*0.22)

func _rebuild_footprint(course: Node3D, event: Dictionary, frame: Transform3D) -> void:
	var kind := str(event["kind"])
	var radius := float(event["radius"])
	var depth := Bounds.half_length(kind)
	var at := float(event["s"])
	var lane := float(event["lane"])
	var boundary := _boundary(kind)
	var mesh := ImmediateMesh.new()
	# Subdivided radial fan follows slopes, banks and track curvature.
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,fill_mat)
	for i in range(boundary.size()):
		var a := boundary[i]*Vector2(radius,depth)
		var b := boundary[(i+1)%boundary.size()]*Vector2(radius,depth)
		for j in range(3):
			var inner := float(j)/3.0
			var outer := float(j+1)/3.0
			var p0 := _road_point(course,frame,at,lane,a*inner)
			var p1 := _road_point(course,frame,at,lane,a*outer)
			var p2 := _road_point(course,frame,at,lane,b*outer)
			var p3 := _road_point(course,frame,at,lane,b*inner)
			for point: Vector3 in [p0,p1,p2,p0,p2,p3]:
				mesh.surface_add_vertex(point)
	mesh.surface_end()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,edge_mat)
	for i in range(boundary.size()):
		var a := boundary[i]*Vector2(radius,depth)
		var b := boundary[(i+1)%boundary.size()]*Vector2(radius,depth)
		var p0 := _road_point(course,frame,at,lane,a)
		var p1 := _road_point(course,frame,at,lane,b)
		var p2 := _road_point(course,frame,at,lane,b*0.93)
		var p3 := _road_point(course,frame,at,lane,a*0.93)
		for point: Vector3 in [p0,p1,p2,p0,p2,p3]:
			mesh.surface_add_vertex(point+Vector3.UP*0.08)
	if kind == "spotlight":
		# The central crossing line is the actual safe-zone scoring plane.
		for i in range(16):
			var x0 := lerpf(-radius,radius,float(i)/16.0)
			var x1 := lerpf(-radius,radius,float(i+1)/16.0)
			var p0 := _road_point(course,frame,at,lane,Vector2(x0,-0.8))
			var p1 := _road_point(course,frame,at,lane,Vector2(x1,-0.8))
			var p2 := _road_point(course,frame,at,lane,Vector2(x1,0.8))
			var p3 := _road_point(course,frame,at,lane,Vector2(x0,0.8))
			for vertex: Vector3 in [p0,p1,p2,p0,p2,p3]:
				mesh.surface_add_vertex(vertex+Vector3.UP*0.1)
	mesh.surface_end()
	if bool(event.get("lifeline",false)):
		# Red crossing bands mark the forbidden part of the exact scoring
		# plane. They stop at the same safe-zone edges used by collision.
		var red := material(Color(1.0,0.10,0.16,0.86),true)
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,red)
		var half_width: float = course.call("half_width_at",at)
		for span: Vector2 in [Vector2(-half_width-lane,-radius),Vector2(radius,half_width-lane)]:
			for j in range(16):
				var x0 := lerpf(span.x,span.y,float(j)/16.0)
				var x1 := lerpf(span.x,span.y,float(j+1)/16.0)
				var p0 := _road_point(course,frame,at,lane,Vector2(x0,-2.0))
				var p1 := _road_point(course,frame,at,lane,Vector2(x1,-2.0))
				var p2 := _road_point(course,frame,at,lane,Vector2(x1,2.0))
				var p3 := _road_point(course,frame,at,lane,Vector2(x0,2.0))
				for point: Vector3 in [p0,p1,p2,p0,p2,p3]:
					mesh.surface_add_vertex(point+Vector3.UP*0.13)
		mesh.surface_end()
	footprint.mesh = mesh

func draw_event(course: Node3D, event: Dictionary, seconds_left: float, time: float) -> void:
	var at := float(event["s"])
	var kind := str(event["kind"])
	var radius := float(event["radius"])
	var depth := Bounds.half_length(kind)
	var frame: Transform3D = course.call("surface_frame",at,float(event["lane"]),1)
	global_transform = frame
	var key := "%s:%0.3f:%0.3f:%0.3f:%s" % [kind,at,float(event["lane"]),radius,event.get("lifeline",false)]
	if key != last_key:
		last_key = key
		ink = _color(kind)
		_rebuild_footprint(course,event,frame)
	if kind != last_kind:
		last_kind = kind
		_rebuild_body(kind)
	var near := 1.0-smoothstep(0.0,2.3,maxf(0.0,seconds_left))
	var pulse := 0.5+0.5*sin(time*TAU*1.4)
	fill_mat.albedo_color = Color(ink.r,ink.g,ink.b,0.20+near*0.18+pulse*0.04)
	edge_mat.albedo_color = Color(lerpf(ink.r,1.0,0.24),lerpf(ink.g,1.0,0.24),lerpf(ink.b,1.0,0.24),0.96)
	body.visible = true
	body.position = Vector3.ZERO
	body.scale = Vector3.ONE
	var left := maxf(0.0,seconds_left)
	match kind:
		"meteor":
			body.position = Vector3(left*6.0,4.0+left*left*7.0,left*10.0)
		"comet":
			body.position = Vector3(left*34.0,4.0+left*11.0,left*8.0)
		"lightning":
			body.visible = left<=0.60
		"wave":
			body.scale = Vector3(radius,2.0,depth)
		"heat":
			body.scale = Vector3(radius/15.0,1.0,depth/28.0)
		"spotlight":
			body.scale = Vector3(radius,1.0,depth)
	impact.visible = kind!="spotlight" and left<0.65
	var expand := lerpf(0.45,0.93,1.0-smoothstep(0.0,0.65,left))
	impact.position = Vector3(0,0.55,0)
	impact.scale = Vector3(radius*expand,0.32,depth*expand)
	impact_mat.albedo_color = Color(ink.r,ink.g,ink.b,0.27+near*0.18)
	show()
