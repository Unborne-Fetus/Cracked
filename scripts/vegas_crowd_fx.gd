extends Node3D
## The actual hand-drawn She's a Lady neon dancer, multiplied into paired
## Vegas sidewalks. A static rank attaches to the route, not to camera time.
const SongScenery = preload("res://scripts/song_scenery.gd")
const ROW_GAP := 14.0
const ROWS_BEHIND := 2
const ROWS_AHEAD := 16
const ROW_COUNT := ROWS_BEHIND + ROWS_AHEAD + 1
const SIDE_COUNT := 2
const RANKS := 2
const OUTSIDE := 14.0
const STAGGER := 6.0
const RANK_DEPTH := 11.0
const SHAPE_SCALE := 0.115
const PALETTE := [
	Color("#ffc9a2"), Color("#ffdcee"), Color("#ff89c1"), Color("#ffdd8a"), Color("#f8a4f7"),
]

var batches: Array[MultiMeshInstance3D] = []
var cached_rows: Array[Vector2i] = []
var cached_origin := Vector3.ZERO
var cached_course: Node3D
var paint := StandardMaterial3D.new()

func _ready() -> void:
	top_level = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side_index in range(SIDE_COUNT):
		var sign_side := -1.0 if side_index == 0 else 1.0
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_colors = true
		mesh.mesh = _performer_mesh(sign_side)
		mesh.instance_count = ROW_COUNT * RANKS
		mesh.visible_instance_count = 0
		var view := MultiMeshInstance3D.new()
		view.multimesh = mesh
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)
		batches.append(view)
	reset_view()

func _performer_mesh(side: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Same points and three-stroke treatment as the original Lady dancer.
	# A neutral stencil tint lets the MultiMesh use a warm show palette.
	for outline: PackedVector2Array in SongScenery._dancer(side):
		SongScenery._stroke(tool, outline, 5.0, Color(0.23, 0.19, 0.22))
		SongScenery._stroke(tool, outline, 1.7, Color.WHITE, 0.035)
		SongScenery._stroke(tool, outline, 1.7, Color.WHITE, -0.035)
	tool.set_material(paint)
	return tool.commit()

func reset_view() -> void:
	hide()
	cached_course = null
	cached_rows.clear()
	for view: MultiMeshInstance3D in batches:
		view.multimesh.visible_instance_count = 0

func update_scene(course: Node3D, distance: float, _t: float, active: bool) -> void:
	if not active or not is_instance_valid(course):
		if visible:
			reset_view()
		return
	var anchor := floori(distance / ROW_GAP)
	var rows: Array[Vector2i] = []
	for k in range(maxi(0,anchor - ROWS_BEHIND), anchor + ROWS_AHEAD + 1):
		for rank in range(RANKS):
			if course.call("has_distance", float(k) * ROW_GAP + rank * STAGGER):
				rows.append(Vector2i(k,rank))
	var origin: Vector3 = course.get("origin_shift")
	if course == cached_course and rows == cached_rows:
		# Existing geometry follows world rebases without overwriting the GPU
		# instance transforms or changing who stands in which row.
		global_position = cached_origin - origin
		visible = not rows.is_empty()
		return
	cached_course = course
	cached_rows = rows
	cached_origin = origin
	global_position = Vector3.ZERO
	for side_index in range(SIDE_COUNT):
		var inst := batches[side_index].multimesh
		for i in range(rows.size()):
			var row := rows[i]
			inst.set_instance_transform(i, _pose_at(course,row,side_index))
			inst.set_instance_color(i, PALETTE[posmod(row.x + 3 * row.y + 2 * side_index, PALETTE.size())])
		inst.visible_instance_count = rows.size()
	visible = not rows.is_empty()

func _pose_at(course: Node3D, row: Vector2i, side_index: int) -> Transform3D:
	var sign_side := -1.0 if side_index == 0 else 1.0
	var at := float(row.x) * ROW_GAP + row.y * STAGGER
	var half: float = course.call("half_width_at", at)
	var frame: Transform3D = course.call("surface_frame", at, sign_side * half)
	var sway := 0.14 * sin(float(row.x) * 1.38 + float(side_index))
	var scale := Vector3.ONE * SHAPE_SCALE * (0.92 + 0.15 * sin(float(row.x) * 1.53 + float(row.y + side_index)))
	var face := frame.basis.rotated(frame.basis.y, sign_side * 0.22 + sway)
	frame.origin += frame.basis.x * sign_side * (OUTSIDE + row.y * RANK_DEPTH) + frame.basis.y * (0.55 + row.y * 1.1)
	return Transform3D(face.scaled_local(scale), frame.origin)
