extends Node3D
## Low, wide roadside bonfires, isolated to the Vegas lyric cue.
const BEGIN := 9.71
const END := 19.47
const GAP := 19.0
const BEHIND := 2
const AHEAD := 11
const ROWS := AHEAD + BEHIND + 1
const MOUNDS := ROWS * 2
const ROCK_COUNT := 5
const CLEARANCE := 13.4
const FIRE_WIDTH := 15.8
const FIRE_HEIGHT := 7.2
var fire_material := ShaderMaterial.new()
var fire := MultiMesh.new()
var beds := MultiMesh.new()
var coals := MultiMesh.new()
var row_cache: Dictionary = {}
var first_row := -1
var last_row := -1
var mapped_origin := Vector3.ZERO
var cue_fade := 0.0
var _ground_mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	top_level = true
	fire_material.shader = preload("res://shaders/vegas_mound_fire.gdshader")
	var plume := QuadMesh.new()
	plume.size = Vector2(FIRE_WIDTH, FIRE_HEIGHT)
	plume.material = fire_material
	_attach(fire, plume, MOUNDS * 2, true)
	_attach(beds, _ground_mesh(Color("#462012")), MOUNDS, false, true)
	_attach(coals, _ground_mesh(Color("#7d4b44")), MOUNDS * ROCK_COUNT, false, true)
	reset_view()

func _ground_mesh(base: Color) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 7
	mesh.rings = 3
	mesh.radius = .5
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = base
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	_ground_mats.append(mat)
	return mesh

func _attach(batch: MultiMesh, mesh: Mesh, count: int, custom: bool, colors: bool = false) -> MultiMeshInstance3D:
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = custom
	batch.use_colors = colors
	batch.mesh = mesh
	batch.instance_count = count
	batch.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.multimesh = batch
	add_child(node)
	return node

func reset_view() -> void:
	hide()
	row_cache.clear()
	first_row = -1
	last_row = -1
	cue_fade = 0.0

func update_scene(course: Node3D, distance: float, t: float, active: bool) -> void:
	if not active or not is_instance_valid(course) or t < BEGIN or t >= END:
		if visible:
			reset_view()
		return
	show()
	cue_fade = smoothstep(BEGIN, BEGIN + .23, t) * (1.0 - smoothstep(END - .29, END, t))
	fire_material.set_shader_parameter("music_time", t - BEGIN)
	fire_material.set_shader_parameter("cue_fade", cue_fade)
	for mat in _ground_mats:
		var color := mat.albedo_color
		color.a = cue_fade
		mat.albedo_color = color
	var origin: Vector3 = course.get("origin_shift")
	var around := floori(distance / GAP)
	var first := maxi(0, around - BEHIND)
	var last := around + AHEAD
	while last >= first and not course.call("has_distance", _at(last)):
		last -= 1
	while first <= last and not course.call("has_distance", _at(first)):
		first += 1
	if first == first_row and last == last_row:
		global_position = mapped_origin - origin
		return
	first_row = first
	last_row = last
	mapped_origin = origin
	global_position = Vector3.ZERO
	var next_cache: Dictionary = {}
	var count := 0
	for row in range(first, last + 1):
		var absolute: Array = row_cache.get(row, [])
		if absolute.is_empty():
			absolute = _sample(course, row, origin)
		next_cache[row] = absolute
		for side_index in range(2):
			var frame: Transform3D = absolute[side_index]
			frame.origin -= origin
			var seed := _seed(row, side_index)
			var dims := Vector3(lerpf(12.8, 16.4, seed), .90 + seed * .18, lerpf(8.4, 10.0, seed))
			beds.set_instance_transform(count, Transform3D(frame.basis.scaled_local(dims), frame.origin))
			beds.set_instance_color(count, Color(.79 + seed*.18,.40 + seed*.19,.24))
			for i in range(ROCK_COUNT):
				var angle := TAU * i / ROCK_COUNT + seed * 3.42
				var point := frame * Vector3(cos(angle)*dims.x*.34, .35, sin(angle)*dims.z*.34)
				var rock_scale := Vector3(2.2+seed*1.1, 1.3+seed*.8, 1.7+float(i%2)*.6)
				coals.set_instance_transform(count*ROCK_COUNT+i, Transform3D((frame.basis*Basis(Vector3.UP,angle)).scaled_local(rock_scale), point))
				coals.set_instance_color(count*ROCK_COUNT+i, Color(.53 + seed * .32 + float(i % 2) * .13,.28 + float(i % 3)*.16,.24))
			var rise := .80 + seed*.24
			for j in range(2):
				var card := frame.basis * Basis(Vector3.UP, (-.50 if j == 0 else .53) + (seed-.5)*.35)
				card = card.scaled_local(Vector3(.88+.13*seed,rise,1.0))
				fire.set_instance_transform(count*2+j, Transform3D(card, frame.origin+frame.basis.y*FIRE_HEIGHT*.49*rise))
				fire.set_instance_custom_data(count*2+j, Color(seed,float(side_index),0.0,1.0))
			count += 1
	beds.visible_instance_count = count
	coals.visible_instance_count = count * ROCK_COUNT
	fire.visible_instance_count = count * 2
	row_cache = next_cache

func _at(row: int) -> float:
	return float(row) * GAP + 7.0 + 2.0 * sin(float(row) * 2.399963)

func _seed(row: int, side: int) -> float:
	return fposmod(float(row) * .618034 + float(side) * .431, 1.0)

func _sample(course: Node3D, row: int, origin: Vector3) -> Array[Transform3D]:
	var at := _at(row)
	var width: float = course.call("half_width_at", at)
	var result: Array[Transform3D] = []
	for side_index in range(2):
		var sign_side := -1.0 if side_index == 0 else 1.0
		var frame: Transform3D = course.call("surface_frame", at, sign_side * width)
		frame.origin += origin + frame.basis.x * sign_side * (CLEARANCE + 3.2 * _seed(row, side_index))
		result.append(frame)
	return result
