extends Node3D
## Third Queen refrain. Frost-blue smoke and warm track lighting are visual only.
const BEGIN := 149.14
const END := 157.89
const ROW_GAP := 17.0
const ROWS_BEHIND := 3
const ROWS_AHEAD := 19
const ROW_COUNT := ROWS_BEHIND + ROWS_AHEAD + 1
const JET_HEIGHT := 43.0
const JET_WIDTH := 22.0
const EDGE_BUFFER := 1.8
const ROAD_HEIGHT := 0.26

var fire_material := ShaderMaterial.new()
var road_material := ShaderMaterial.new()
var sparks := MultiMeshInstance3D.new()
var road := MeshInstance3D.new()
var road_mesh := ImmediateMesh.new()
var batch := MultiMesh.new()
var window_start := -1
var window_end := -1
var mapped_origin := Vector3.ZERO
var row_frames: Dictionary = {}

func _ready() -> void:
	top_level = true
	fire_material.shader = preload("res://shaders/queen_track_fire.gdshader")
	road_material.shader = preload("res://shaders/queen_fire_road.gdshader")
	var card := QuadMesh.new()
	card.size = Vector2(JET_WIDTH, JET_HEIGHT)
	card.material = fire_material
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = card
	batch.instance_count = ROW_COUNT * 2
	batch.visible_instance_count = 0
	sparks.multimesh = batch
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	road.mesh = road_mesh
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road)
	reset_view()

func reset_view() -> void:
	hide()
	window_start = -1
	window_end = -1
	row_frames.clear()

func update_scene(course: Node3D, distance: float, recording_time: float, active: bool) -> void:
	if not active or not is_instance_valid(course):
		reset_view()
		return
	show()
	var fade := smoothstep(BEGIN, BEGIN + 0.35, recording_time) * (1.0 - smoothstep(END - 0.40, END, recording_time))
	fire_material.set_shader_parameter("track_time", recording_time - BEGIN)
	road_material.set_shader_parameter("track_time", recording_time - BEGIN)
	fire_material.set_shader_parameter("cue_fade", fade)
	road_material.set_shader_parameter("cue_fade", fade)
	var origin: Vector3 = course.get("origin_shift")
	var row := floori(distance / ROW_GAP)
	var first := maxi(0, row - ROWS_BEHIND)
	var last := row + ROWS_AHEAD
	while last >= first and not course.call("has_distance", last * ROW_GAP):
		last -= 1
	while first <= last and not course.call("has_distance", first * ROW_GAP):
		first += 1
	if window_start == first and window_end == last:
		global_position = mapped_origin - origin
		return
	# New rows use the current origin. Already sampled rows retain their
	# absolute positions so rebases and rewinds don't move the pattern.
	global_position = Vector3.ZERO
	mapped_origin = origin
	window_start = first
	window_end = last
	var kept: Dictionary = {}
	var instances := 0
	for key in range(first, last + 1):
		var sampled: Array = row_frames.get(key, [])
		if sampled.is_empty():
			sampled = _sample_row(course, key * ROW_GAP, origin)
		kept[key] = sampled
		for side in range(2):
			batch.set_instance_transform(instances, _jet_frame(sampled[side], side, origin))
			batch.set_instance_custom_data(instances, _jet_style(key, side))
			instances += 1
	row_frames = kept
	batch.visible_instance_count = instances
	_build_road(first, last, origin)

func _jet_frame(frame: Transform3D, side: int, origin: Vector3) -> Transform3D:
	var outward := frame.basis.x * (-1.0 if side == 0 else 1.0)
	frame.origin += frame.basis.y * JET_HEIGHT * 0.5 + outward * EDGE_BUFFER - origin
	return frame

func _jet_style(key: int, side: int) -> Color:
	return Color(fposmod(float(key) * 0.618, 1.0), float(side), 0.0, 1.0)

func _sample_row(course: Node3D, at: float, origin: Vector3) -> Array:
	var width: float = course.call("half_width_at", at)
	var row: Array = []
	# Road sample ring reads the actual bank and surface profile.
	for fraction: float in [-1.0, 1.0, -0.98, -0.91, -0.70, -0.35, 0.0, 0.35, 0.70, 0.91, 0.98]:
		var frame: Transform3D = course.call("surface_frame", at, fraction * width)
		frame.origin += origin
		row.append(frame)
	return row

func _road_vertex(frame: Transform3D, origin: Vector3, color: Color, v: float) -> void:
	road_mesh.surface_set_color(color)
	road_mesh.surface_set_uv(Vector2(0.0, v))
	road_mesh.surface_add_vertex(frame.origin + frame.basis.y * ROAD_HEIGHT - origin)

func _build_road(first: int, last: int, origin: Vector3) -> void:
	road_mesh.clear_surfaces()
	if first >= last:
		return
	var order: Array[int] = [0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 1]
	var tones: Array[Color] = [
		Color(1.0, 0.50, 0.13, 0.50), Color(1.0, 0.64, 0.20, 0.53),
		Color(0.93, 0.24, 0.032, 0.27), Color(0.60, 0.13, 0.02, 0.16),
		Color(0.54, 0.12, 0.025, 0.085), Color(0.46, 0.10, 0.025, 0.074),
		Color(0.54, 0.12, 0.025, 0.085), Color(0.60, 0.13, 0.02, 0.16),
		Color(0.93, 0.24, 0.032, 0.27), Color(1.0, 0.64, 0.20, 0.53),
		Color(1.0, 0.50, 0.13, 0.50),
	]
	road_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, road_material)
	for key in range(first, last):
		var a: Array = row_frames[key]
		var b: Array = row_frames[key + 1]
		for column in range(order.size() - 1):
			var lo := order[column]
			var hi := order[column + 1]
			var dim := 1.0 - 0.75 * smoothstep(float(ROWS_AHEAD - 4), float(ROWS_AHEAD), float(key - first - ROWS_BEHIND))
			var low := tones[column]
			var high := tones[column + 1]
			low.a *= dim
			high.a *= dim
			_road_vertex(a[lo], origin, low, float(key))
			_road_vertex(a[hi], origin, high, float(key))
			_road_vertex(b[lo], origin, low, float(key + 1))
			_road_vertex(a[hi], origin, high, float(key))
			_road_vertex(b[hi], origin, high, float(key + 1))
			_road_vertex(b[lo], origin, low, float(key + 1))
	road_mesh.surface_end()
