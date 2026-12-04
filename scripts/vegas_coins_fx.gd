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
const NEAREST := 2.1
var draw := MultiMeshInstance3D.new()
var batch := MultiMesh.new()
var active_distances := PackedFloat32Array()
var active_heights := PackedFloat32Array()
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

func _place(course: Node3D, spawn_distance: float, tick: int, coin: int, age: float, fade: float) -> Transform3D:
	var across: float = (_seed(tick,coin,2)-.5)*1.80
	var width: float = course.call("half_width_at",spawn_distance)
	var lane := across * maxf(0.0,width-3.8)
	var frame: Transform3D = course.call("surface_frame",spawn_distance,lane)
	var fall_time := lerpf(.43,.89,_seed(tick,coin,3))
	var fall := clampf(age/fall_time,0.0,1.0)
	var start_height := lerpf(4.8,25.8,_seed(tick,coin,6))
	var bounce_time := age-fall_time
	var bounce := sin(clampf(bounce_time/.25,0.0,1.0)*PI)*.69
	var height := lerpf(start_height,.22,fall*fall)+bounce
	var size := lerpf(.72,1.55,_seed(tick,coin,5))
	var lean := lerpf(.18,2.9,_seed(tick,coin,8))
	var landed := smoothstep(fall_time,fall_time+.22,age)
	var spin := Basis(Vector3.BACK,lean+age*13.0*(1.0-landed))*Basis(Vector3.RIGHT,lerpf(age*10.0+lean,PI*.5,landed))
	var drift := (1.0-fall) * (_seed(tick,coin,1)-.5) * 3.4
	frame.origin += frame.basis.y*height+frame.basis.x*drift
	frame.basis = (frame.basis*spin).scaled_local(Vector3.ONE*size*fade)
	active_heights.append(height)
	return frame

func update_scene(course: Node3D, distance: float, t: float, active: bool) -> void:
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
		var born_distance: float = course.call("song_distance_at",birth+pre)
		for coin in range(PER_TICK):
			var jitter := _seed(tick,coin,4)*TICK*.78
			var age := t-birth-jitter
			if birth+jitter > SPAWN_END or age < 0.0 or age > MAX_AGE or count >= MAX_COINS:
				continue
			# Every wave is based on a past course location; no coin is ever
			# created ahead, even when a checkpoint or origin rebase occurs.
			var at := born_distance - NEAREST - 20.0 * pow(_seed(tick,coin,0),1.7)
			if at >= distance-NEAREST*.95 or not course.call("has_distance",at):
				continue
			var fade := (1.0-smoothstep(MAX_AGE-.25,MAX_AGE,age))*closing
			batch.set_instance_transform(count,_place(course,at,tick,coin,age,fade))
			var mint := _seed(tick,coin,7)
			batch.set_instance_color(count,Color(.84+.16*mint,.88+.12*mint,.88+.12*mint,1.0))
			active_distances.append(at)
			count += 1
	batch.visible_instance_count = count
