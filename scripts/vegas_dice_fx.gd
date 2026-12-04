extends Node3D
## Seeded Vegas side-show. The cubes are non-physical and never touch the lane.
const BEGIN := 103.43
const SPAWN_END := 106.47
const END := 108.50
const WAVE := .133
const PER_SIDE := 3
const MAX_AGE := 2.03
const MAX_WAVES := ceili(MAX_AGE / WAVE) + 1
const MAX_DICE := MAX_WAVES * PER_SIDE * 2
const SHOULDER_MIN := 8.8
const LEAD := 209.0
const FRONT := [
	Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD,
]
const FACES := [1,6,2,5,3,4]
const PIPS := {
	1: [Vector2.ZERO],
	2: [Vector2(-.49,-.49), Vector2(.49,.49)],
	3: [Vector2(-.49,-.49), Vector2.ZERO, Vector2(.49,.49)],
	4: [Vector2(-.49,-.49), Vector2(.49,.49), Vector2(-.49,.49), Vector2(.49,-.49)],
	5: [Vector2(-.49,-.49), Vector2(.49,.49), Vector2(-.49,.49), Vector2(.49,-.49), Vector2.ZERO],
	6: [Vector2(-.49,-.52), Vector2(.49,.52), Vector2(-.49,.52), Vector2(.49,-.52), Vector2(-.49,0),Vector2(.49,0)],
}

var batch := MultiMesh.new()
var draw := MultiMeshInstance3D.new()
var active_dice: Array[Vector4] = []
var last_seed := 0

func _ready() -> void:
	top_level = true
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = _model()
	batch.instance_count = MAX_DICE
	draw.multimesh = batch
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(draw)
	reset_view()

func reset_view() -> void:
	hide()
	batch.visible_instance_count = 0
	active_dice.clear()

func _emit(s: SurfaceTool, points: Array, color: Color) -> void:
	for p: Vector3 in points:
		s.set_color(color)
		s.add_vertex(p)

func _model() -> Mesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(FACES.size()):
		var out: Vector3 = FRONT[i]
		var up := Vector3.UP if absf(out.y) < .9 else Vector3.FORWARD
		var right := up.cross(out)
		var tint := Color("#fff1d4").darkened(.035 + i * .043)
		var a := out - right - up
		var b := out + right - up
		var c := out - right + up
		var d := out + right + up
		_emit(s,[a,b,c,b,d,c],tint)
		for p: Vector2 in PIPS[FACES[i]]:
			var center := out * 1.013 + right * p.x + up * p.y
			var radius := .208 if FACES[i] == 1 else .154
			for n in range(8):
				var turn := TAU * n / 8.0
				var next := TAU * (n+1) / 8.0
				var edge := center + (right*cos(turn)+up*sin(turn))*radius
				var end := center + (right*cos(next)+up*sin(next))*radius
				_emit(s,[center,edge,end],Color("#af252f") if FACES[i] == 1 else Color("#241523"))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.set_material(material)
	return s.commit()

func _random(seed_value: int, row: int, die: int, group: int) -> float:
	# Integer mixing rather than the global random stream: seeking cannot
	# consume or reorder emissions, and another run can still look different.
	var h := posmod(seed_value, 2147483647)
	h = (h*1103515245 + 82717*row + 2843*die + 67*group + 12345) & 0x7fffffff
	h = ((h ^ (h >> 14))*2246822519) & 0x7fffffff
	h = (h ^ (h >> 13)) & 0x7fffffff
	return float(h) / 2147483647.0

func _state(course: Node3D, seed_value: int, wave: int, die: int, born: float, age: float) -> Dictionary:
	var side := -1.0 if die < PER_SIDE else 1.0
	var fall_time := lerpf(.63,.92,_random(seed_value,wave,die,4))
	var fall := clampf(age / fall_time,0.0,1.0)
	var roll_t := smoothstep(fall_time,fall_time+.87,age)
	var roll_motion := 1.0 - pow(1.0-roll_t,1.32)
	var starting_point := born + LEAD + lerpf(-42.0,42.0,_random(seed_value,wave,die,5))
	var direction := lerpf(-1.0,1.0,_random(seed_value,wave,die,6))
	var run := lerpf(24.0,47.0,_random(seed_value,wave,die,7))
	var distance := starting_point + run*direction*roll_motion
	if not course.call("has_distance", distance):
		return {}
	var road_width: float = course.call("half_width_at",distance)
	var edge: Transform3D = course.call("surface_frame",distance,road_width*side)
	var lateral := lerpf(9.2,19.3,_random(seed_value,wave,die,8))
	var sideways := lerpf(-8.0,10.0,_random(seed_value,wave,die,9))
	var clearance := maxf(SHOULDER_MIN,lateral+sideways*roll_motion)
	var size := lerpf(1.56,3.07,_random(seed_value,wave,die,10))
	var drop := lerpf(30.0,55.0,_random(seed_value,wave,die,11))*(1.0-fall*fall)
	var bounce_time := clampf((age-fall_time)/.42,0.0,1.0)
	var hops := absf(sin(bounce_time*TAU))*pow(1.0-bounce_time,1.8)*2.7
	var start_euler := Vector3(
		_random(seed_value,wave,die,12)*TAU,
		_random(seed_value,wave,die,13)*TAU,
		_random(seed_value,wave,die,14)*TAU,
	)
	var roll_axis := Vector3(-direction,0,side*sideways/8.5)
	if roll_axis.length_squared() < .01:
		roll_axis = Vector3.RIGHT
	roll_axis = roll_axis.normalized()
	var rate := lerpf(5.4,10.9,_random(seed_value,wave,die,15))
	var rotation := Basis(roll_axis,rate*minf(age,fall_time)+roll_motion*lerpf(3.0,11.0,_random(seed_value,wave,die,16)))*Basis.from_euler(start_euler)
	var finish_face := floori(_random(seed_value,wave,die,17)*6.0) % 6
	var yaw := _random(seed_value,wave,die,18)*TAU
	var face: Vector3 = FRONT[finish_face]
	var upright := Basis(Vector3.UP,yaw)*Basis(Quaternion(face,Vector3.UP))
	rotation = rotation.slerp(upright,smoothstep(fall_time+.68,fall_time+1.04,age)).orthonormalized()
	var support := (absf(rotation.x.y)+absf(rotation.y.y)+absf(rotation.z.y))*size
	var height := support+drop+hops
	edge.origin += edge.basis.x*side*clearance+edge.basis.y*height
	edge.basis *= rotation
	return {"pose":edge, "at":distance, "side":side, "clearance":clearance, "height":height, "size":size}

func update_scene(course: Node3D, distance: float, t: float, active: bool, seed_value: int) -> void:
	if not active or not is_instance_valid(course) or t < BEGIN or t >= END:
		if visible:
			reset_view()
		return
	show()
	last_seed = seed_value
	active_dice.clear()
	var pre: float = course.call("song_time_at",distance) - t
	var newest := floori((minf(t,SPAWN_END)-BEGIN)/WAVE)
	var oldest := maxi(0,floori((t-BEGIN-MAX_AGE)/WAVE))
	var count := 0
	var closing := 1.0-smoothstep(END-.16,END,t)
	for wave in range(newest,oldest-1,-1):
		for die in range(PER_SIDE*2):
			var birth := BEGIN+wave*WAVE+_random(seed_value,wave,die,0)*WAVE*.82
			var age := t-birth
			if age < 0.0 or age >= MAX_AGE or birth > SPAWN_END or count >= MAX_DICE:
				continue
			var born: float = course.call("song_distance_at",birth+pre)
			var state := _state(course,seed_value,wave,die,born,age)
			if state.is_empty():
				continue
			var pose: Transform3D = state["pose"]
			var scale := float(state["size"])*closing*(1.0-smoothstep(MAX_AGE-.24,MAX_AGE,age))
			pose.basis = pose.basis.scaled_local(Vector3.ONE*maxf(.01,scale))
			batch.set_instance_transform(count,pose)
			var tint := _random(seed_value,wave,die,19)
			batch.set_instance_color(count,Color(.87+.13*tint,.88+.12*tint,.84+.16*tint))
			active_dice.append(Vector4(state["at"],state["side"],state["clearance"],state["height"]))
			count += 1
	batch.visible_instance_count = count
