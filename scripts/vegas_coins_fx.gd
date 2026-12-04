extends Node3D
## Dime rain lands on the path already traversed by the rider. Visual only.
const BEGIN := 89.55
const SPAWN_END := 92.68
const END := 94.0
const TICK := .084
const PER_TICK := 8
const MAX_AGE := 1.32
const MAX_WAVES := ceili(MAX_AGE/TICK)+1
const MAX_COINS := MAX_WAVES * PER_TICK
const SIDES := 12
const TAIL_GAP := 0.0254 # One inch between the tire plane and the lead coin.
const REAR_DIMS := 1.60
const RIM_HALF_THICKNESS := .123
var draw := MultiMeshInstance3D.new()
var batch := MultiMesh.new()
var active_distances := PackedFloat32Array()
var active_heights := PackedFloat32Array()
var lead_transform := Transform3D.IDENTITY
var _last_t := -1.0

func _ready() -> void:
	top_level = true
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = _coin_mesh()
	batch.instance_count = MAX_COINS
	batch.visible_instance_count = 0
	draw.multimesh = batch
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(draw)
	reset_view()

func reset_view() -> void:
	if not visible and _last_t < 0.0:
		return
	batch.visible_instance_count = 0
	active_distances.clear()
	active_heights.clear()
	_last_t = -1.0
	hide()

func _coin_mesh() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := Color("#bfccd6")
	var face := Color("#869aac")
	for i in range(SIDES):
		var a := TAU * float(i) / SIDES
		var b := TAU * float(i + 1) / SIDES
		var p := Vector3(cos(a),sin(a),0)
		var q := Vector3(cos(b),sin(b),0)
		var front := Vector3.BACK * .119
		var back := -front
		_emit(surface,[p+front,q+front,p+back,q+front,q+back,p+back],rim if i%2 == 0 else Color("#536575"))
		for z: float in [-.114,.114]:
			var offset := Vector3.BACK * z
			_emit(surface,[p+offset,p*.79+offset,q+offset,q+offset,p*.79+offset,q*.79+offset],Color("#f4f0d2") if i%3 == 0 else rim)
			_emit(surface,[offset,p*.79+offset,q*.79+offset],face)
	# Short engraved denominations rendered with geometry so the silhouette
	# reads as a bright metal coin even without texture downloads.
	for side: float in [-1.0,1.0]:
		var z := side * .123
		var engraved := Color("#e5ece6")
		for line: Vector4 in [
			Vector4(-.35,-.43,.12,.85),Vector4(-.43,-.45,.27,.085),Vector4(-.42,.32,.19,.078),
			Vector4(-.02,-.42,.105,.83),Vector4(.40,-.42,.105,.83),Vector4(-.02,-.43,.49,.10),Vector4(-.02,.32,.49,.10),
		]:
			var v := Vector3(line.x,line.y,z)
			var w := Vector3.RIGHT * line.z
			var h := Vector3.UP * line.w
			_emit(surface,[v,v+w,v+h,v+w,v+w+h,v+h],engraved)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	surface.set_material(material)
	return surface.commit()

func _emit(surface: SurfaceTool, vertices: Array, color: Color) -> void:
	for v: Vector3 in vertices:
		surface.set_color(color)
		surface.add_vertex(v)

func _seed(tick: int, coin: int, property: int) -> float:
	return float((tick*6271+coin*811+property*283+coin*coin*53+tick*coin*17)%1009)/1008.0

func _place(road: Transform3D, tail: Transform3D, tick: int, coin: int, age: float, fall_time: float, fade: float, lead: bool) -> Transform3D:
	var fall := clampf(age/fall_time,0.0,1.0)
	var start_height := lerpf(2.3,13.2,_seed(tick,coin,6))
	var bounce := sin(clampf((age-fall_time)/.25,0.0,1.0)*PI)*.39
	var height := lerpf(start_height,.16,fall*fall)+bounce
	var size := lerpf(.27,.64,_seed(tick,coin,5))*fade
	var lean := lerpf(.18,2.9,_seed(tick,coin,8))
	var landed := smoothstep(fall_time,fall_time+.15,age)
	var spin := Basis(Vector3.BACK,lean+age*13.0*(1.0-landed))*Basis(Vector3.RIGHT,lerpf(age*10.0+lean,PI*.5,landed))
	active_heights.append(height)
	if age >= fall_time:
		road.origin += road.basis.y*height
		road.basis = (road.basis*spin).scaled_local(Vector3.ONE*size)
		return road
	# The airborne curtain keeps pace with the rider, then leaves the
	# coins on the road on contact. Account for the tilted coin's rim,
	# so even a disc edge cannot cross the one-inch clearance plane.
	var rim := size*(Vector2(spin.x.z,spin.y.z).length()+absf(spin.z.z)*RIM_HALF_THICKNESS)
	var spread := 0.0 if lead else .15+3.4*_seed(tick,coin,0)
	var strafe := 0.0 if lead else (_seed(tick,coin,2)-.5)*2.8
	var ground_gap := (tail.origin-road.origin).dot(tail.basis.y)
	tail.origin += tail.basis.z*(TAIL_GAP+rim+spread)+tail.basis.x*strafe+tail.basis.y*(height-ground_gap)
	tail.basis = (tail.basis*spin).scaled_local(Vector3.ONE*size)
	return tail

func update_scene(course: Node3D, distance: float, t: float, active: bool, rider_lane: float, tail: Transform3D) -> void:
	if not active or not is_instance_valid(course) or t < BEGIN or t >= END:
		reset_view()
		return
	_last_t = t
	show()
	active_distances.clear()
	active_heights.clear()
	var pre: float = course.call("song_time_at",distance) - t
	var recent := floori((minf(t, SPAWN_END)-BEGIN)/TICK)
	var earliest := maxi(0,floori((t-BEGIN-MAX_AGE)/TICK))
	var count := 0
	var closing := 1.0-smoothstep(END-.18,END,t)
	for tick in range(recent,earliest-1,-1):
		var birth := BEGIN+tick*TICK
		for coin in range(PER_TICK):
			var jitter := _seed(tick,coin,4)*TICK*.78
			var age := t-birth-jitter
			if birth+jitter > SPAWN_END or age < 0.0 or age > MAX_AGE or count >= MAX_COINS:
				continue
			var fall_time := lerpf(.36,.68,_seed(tick,coin,3))
			var dropped := maxf(0.0,age-fall_time)
			var settled_at: float = course.call("song_distance_at",t-dropped+pre)
			var at := minf(distance,settled_at)-REAR_DIMS-TAIL_GAP-0.8
			if not course.call("has_distance",at):
				continue
			var width: float = course.call("half_width_at",at)
			var lane := clampf(rider_lane+(_seed(tick,coin,2)-.5)*2.8,-width+1.0,width-1.0)
			var road: Transform3D = course.call("surface_frame",at,lane)
			var fade := (1.0-smoothstep(MAX_AGE-.25,MAX_AGE,age))*closing
			var placed := _place(road,tail,tick,coin,age,fall_time,fade,count==0)
			if count == 0:
				lead_transform = placed
			batch.set_instance_transform(count,placed)
			var mint := _seed(tick,coin,7)
			batch.set_instance_color(count,Color(.84+.16*mint,.88+.12*mint,.88+.12*mint,1.0))
			active_distances.append(at)
			count += 1
	batch.visible_instance_count = count
