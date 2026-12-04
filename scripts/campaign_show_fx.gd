extends Node3D
## Track-space choreography. No collision, trigger, or geometry writes.
const Score = preload("res://scripts/campaign_show_score.gd")
const MAX_PARTS := 64
const GAP := 76.0
const AHEAD := 8
var visual := MultiMeshInstance3D.new()
var batch: MultiMesh
var batches: Dictionary = {}
var mat := ShaderMaterial.new()
var parts := 0
var active_name := ""
var active_shape := ""
var active_positions := PackedVector3Array()

func _ready() -> void:
	top_level = true
	mat.shader = preload("res://shaders/campaign_show.gdshader")
	visual.material_override = mat
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.custom_aabb = AABB(Vector3(-14000,-14000,-14000),Vector3(28000,28000,28000))
	add_child(visual)
	hide()

func _mesh(kind: String) -> Mesh:
	match kind:
		"gate", "orbit", "disc":
			var ring := TorusMesh.new()
			ring.inner_radius = .455
			ring.outer_radius = .50
			ring.rings = 24
			ring.ring_segments = 7
			return ring
		"tower", "shard", "wave":
			var prism := CylinderMesh.new()
			prism.top_radius = .08 if kind=="shard" else .34
			prism.bottom_radius = .50
			prism.radial_segments = 5 if kind=="wave" else 4
			prism.rings = 1
			prism.height = 1.0
			return prism
		"fountain", "laser":
			var beam := CylinderMesh.new()
			beam.top_radius = .10
			beam.bottom_radius = .50
			beam.radial_segments = 5
			beam.rings = 1
			beam.height = 1.0
			return beam
		"comet", "cloud", "spark", "burst":
			var star := SphereMesh.new()
			star.radial_segments = 9
			star.rings = 5
			star.radius = .50
			star.height = 1.0
			return star
		_:
			var box := BoxMesh.new()
			box.size = Vector3.ONE
			return box

func _batch_for(kind: String) -> MultiMesh:
	if not batches.has(kind):
		var pool := MultiMesh.new()
		pool.transform_format = MultiMesh.TRANSFORM_3D
		pool.use_colors = true
		pool.mesh = _mesh(kind)
		pool.instance_count = MAX_PARTS
		batches[kind] = pool
	return batches[kind] as MultiMesh

func reset_view() -> void:
	if batch!=null:
		batch.visible_instance_count=0
	active_positions.clear()
	parts=0
	active_name=""
	active_shape=""
	hide()

func _put(at: Vector3, orient: Basis, dims: Vector3, shade: Color, alpha: float) -> void:
	if parts >= MAX_PARTS or alpha <= .002:
		return
	batch.set_instance_transform(parts,Transform3D(orient.scaled_local(dims),at))
	batch.set_instance_color(parts,Color(shade,clampf(alpha,0.0,1.0)))
	active_positions.append(at)
	parts += 1

func _road(course: Node3D, distance: float, side: float) -> Transform3D:
	var width: float = course.call("half_width_at", distance)
	return course.call("surface_frame",distance,side*width)

func update_scene(course: Node3D, score: Dictionary, distance: float, timeline: float) -> void:
	var cue := Score.active(score,timeline)
	if cue.is_empty():
		if visible:
			reset_view()
		return
	var t := timeline-float(score.get("pre",0.0))-float(cue["at"])
	var span := float(cue["span"])
	var fade := smoothstep(0.0,.46,t)*(1.0-smoothstep(span-.88,span,t))
	var tint := Color.html(str(cue["color"]))
	var factor := float(cue["scale"])
	var kind := str(cue["shape"])
	active_name = str(cue["label"])
	active_shape = kind
	batch = _batch_for(kind)
	if visual.multimesh != batch:
		visual.multimesh = batch
	parts = 0
	active_positions.clear()
	var sides: Array[float] = []
	var preferred := int(cue["side"])
	if preferred <= 0: sides.append(-1.0)
	if preferred >= 0: sides.append(1.0)
	var row := floori(distance/GAP)
	for i in range(AHEAD):
		var world_row := row+i
		var at := float(world_row)*GAP+43.0
		if kind in ["car","laser"]:
			at = distance+65.0+float(i)*62.0
		if at < distance-26.0 or not course.call("has_distance",at):
			continue
		var ahead := at-distance
		var edge_fade := fade*(1.0-smoothstep(425.0,645.0,ahead))
		if kind == "gate":
			var frame: Transform3D = course.call("surface_frame",at,0.0)
			var w: float = course.call("half_width_at",at)
			var gate_size := maxf(92.0,2.6*w)*factor
			var y := gate_size*.58
			_put(frame.origin+frame.basis.y*y,frame.basis*Basis(Vector3.RIGHT,PI*.5),Vector3(gate_size,gate_size,gate_size),tint,edge_fade*.57)
			continue
		for side: float in sides:
			var frame := _road(course,at,side)
			var outward := frame.basis.x*side
			var pat := float(posmod(world_row,11))*.613
			var step := sin(pat*3.1)*.5+.5
			var light := lerpf(.52,.84,step)*edge_fade
			var variation := tint.lerp(Color.WHITE,.14+.29*step)
			match kind:
				"tower":
					var height := (45.0+step*54.0)*factor
					_put(frame.origin+outward*(27.0+6.0*step)+frame.basis.y*(height*.48),frame.basis,Vector3(16.0,height,18.0),tint,light*.65)
					_put(frame.origin+outward*(27.0+6.0*step)+frame.basis.y*(height*.98),frame.basis,Vector3(24.0,6.0,23.0),variation,light)
				"shard":
					for j in range(2):
						var height := (17.0+step*32.0+10.0*j)*factor
						var slant := frame.basis*Basis(Vector3.BACK,side*(.23+.18*j))
						_put(frame.origin+outward*(29.0+13.0*j)+frame.basis.y*height*.52,slant,Vector3(13.0,height,12.0),variation,light)
				"fountain":
					var pulse := .55+.45*sin(t*4.6+pat)
					var height := (29.0+64.0*pulse)*factor
					for j in range(2):
						var lean := frame.basis*Basis(Vector3.BACK,side*(.16+.15*j))
						_put(frame.origin+outward*(8.0+8.0*j)+frame.basis.y*height*(.46-.09*j),lean,Vector3(5.0-1.7*j,height*(1.0-.17*j),4.0),variation,light*(1.0-.22*j))
				"comet":
					var p := fposmod(t*.75+pat,1.0)
					var lean := frame.basis*Basis(Vector3.RIGHT,.20)*Basis(Vector3.UP,side*.24)
					_put(frame.origin+outward*(49.0+77.0*p)+frame.basis.y*(57.0-28.0*p)-frame.basis.z*(52.0*p),lean,Vector3(3.4,2.7,49.0*factor),variation,light*sin(PI*p))
				"orbit","disc":
					var spin := t*.65+pat*2.0
					var orient := frame.basis*Basis(Vector3.FORWARD,side*(.38+.31*sin(spin)))
					var diameter := (26.0+step*23.0)*factor
					var lift := 34.0+12.0*sin(spin)
					_put(frame.origin+outward*(39.0+diameter*.56)+frame.basis.y*lift,orient,Vector3(diameter,diameter,diameter if kind=="orbit" else diameter*.54),variation,light)
				"laser":
					var lean := frame.basis*Basis(Vector3.RIGHT,PI*.5)
					_put(frame.origin+outward*(20.0+step*17.0)+frame.basis.y*(14.0+step*9.0),lean,Vector3(2.8,65.0*factor,2.8),variation,light)
				"cloud":
					_put(frame.origin+outward*(75.0+24.0*step)+frame.basis.y*(70.0+11.0*sin(t+pat)),frame.basis,Vector3(100.0,29.0,114.0)*factor,variation,light*.24)
				"wave":
					var height := (31.0+26.0*sin(t*2.9+pat))*factor
					_put(frame.origin+outward*(19.0+step*10.0)+frame.basis.y*height*.50,frame.basis*Basis(Vector3.BACK,side*.25),Vector3(9.0,height,31.0),variation,light)
				"road":
					_put(frame.origin+outward*9.0+frame.basis.y*.30,frame.basis,Vector3(13.0*factor,.45,34.0),variation,light*.48)
					_put(frame.origin+outward*20.0+frame.basis.y*3.0,frame.basis,Vector3(3.0,7.0,3.0),variation,light)
				"car":
					var lane := 16.0+step*24.0
					var origin := frame.origin+outward*lane+frame.basis.y*2.0
					_put(origin,frame.basis,Vector3(6.0,2.8,14.0)*factor,tint,light*.82)
					_put(origin+frame.basis.y*2.0,frame.basis,Vector3(4.0,1.5,7.0)*factor,variation,light*.72)
				"spark":
					for j in range(3):
						var p := fposmod(t*1.28+pat+float(j)*.29,1.0)
						_put(frame.origin+outward*(19.0+49.0*p)+frame.basis.y*(9.0+57.0*p),frame.basis,Vector3(2.7,9.2,2.7)*factor,variation,light*(1.0-p))
				"burst":
					var p := fposmod(t*.62+pat*.38,1.0)
					var center := frame.origin+outward*(75.0+18.0*step)+frame.basis.y*82.0
					for j in range(4):
						var a := float(j)*PI*.50+pat
						var radius := (6.0+62.0*p)*factor
						var pnt := center+(outward*cos(a)+frame.basis.y*sin(a))*radius
						_put(pnt,frame.basis,Vector3.ONE*(3.0+6.0*(1.0-p))*factor,variation,light*(1.0-p))
	batch.visible_instance_count = parts
	show()
