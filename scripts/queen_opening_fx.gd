extends Node3D
const Opening = preload("res://scripts/queen_opening.gd")
const Outro = preload("res://scripts/queen_outro.gd")
const MEDIA := "res://video/queen_opening/"
const CELLS := 16
const FPS := 12.0
var lighting_material: ShaderMaterial
var curtain: ColorRect
var sky: ShaderMaterial
var recording_start := 0.0
var frames := 0
var bound_frame := -1
var bound_sheet := -1
var video_visible := false
var aligned := false

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	curtain = ColorRect.new()
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lighting_material = ShaderMaterial.new()
	lighting_material.shader = preload("res://shaders/queen_illumination.gdshader")
	curtain.material = lighting_material
	curtain.color = Color.WHITE
	reset_view()
	if not FileAccess.file_exists(MEDIA + "manifest.json"):
		return
	var src := FileAccess.open(MEDIA + "manifest.json", FileAccess.READ)
	if src == null or src.get_length() > 8192:
		return
	var manifest: Variant = JSON.parse_string(src.get_as_text())
	if not manifest is Dictionary or manifest.get("schema", 0) != 1 or manifest.get("fps", 0) != FPS:
		return
	var count := int(manifest.get("frame_count", 0))
	var start := float(manifest.get("recording_start", -1.0))
	if count <= 0 or count > 512 or not is_finite(start) or start < 0.0:
		return
	for i in range(ceili(float(count)/CELLS)):
		if not ResourceLoader.exists(MEDIA + "sheet_%03d.png" % i):
			return
	recording_start = start
	frames = count

func _set_video_visible(value: bool) -> void:
	if is_instance_valid(sky) and video_visible != value:
		sky.set_shader_parameter("queen_video_enabled", value)
	video_visible = value

func reset_view() -> void:
	if is_instance_valid(curtain):
		curtain.hide()
	_set_video_visible(false)
	if is_instance_valid(sky) and aligned:
		sky.set_shader_parameter("queen_heading", Vector3.ZERO)
	aligned = false

func update_scene(course: Node3D, timeline: float, duration: float, pre: float, active: bool, sky_material: ShaderMaterial) -> void:
	sky = sky_material
	var t := Opening.local_time(timeline, duration, pre)
	if not active or not is_instance_valid(curtain):
		reset_view()
		return
	if t >= Opening.safe_end():
		reset_view()
		if t >= Outro.TUNNEL_START and course.call("section_name",course.call("song_distance_at",timeline)) == Outro.TUNNEL:
			var ambient := Outro.ambient(t)
			lighting_material.set_shader_parameter("light_levels",Vector4.ONE)
			lighting_material.set_shader_parameter("ambient_level",ambient)
			curtain.visible = ambient < 0.999
		return
	var state := Opening.light_state(t)
	var exposure := Opening.exposure(t)
	var ambient := Opening.ambient(t)
	lighting_material.set_shader_parameter("light_levels", state)
	lighting_material.set_shader_parameter("ambient_level", ambient)
	curtain.visible = exposure*ambient < 0.999
	if not is_instance_valid(sky):
		return
	# Fix the planet and front-projected clip to the reveal heading, not to
	# the moving runner. Keep the normal sky for all non-Queen tracks.
	if not aligned:
		var reveal_distance: float = course.call("song_distance_at", pre + Opening.reveal_end()*Opening.scale(duration, pre))
		var forward: Vector3 = -(course.call("sample", reveal_distance) as Transform3D).basis.z
		forward.y = 0.0
		sky.set_shader_parameter("queen_heading", forward.normalized())
		aligned = true
	var index := floori((t - recording_start) * FPS)
	var in_blackout := t >= float(Opening.off_times()[0]) and t < float(Opening.on_times()[0])
	if t < Opening.reveal_start() or in_blackout or index < 0 or index >= frames:
		_set_video_visible(false)
		return
	var sheet := index >> 4
	if bound_sheet != sheet:
		var atlas := load(MEDIA + "sheet_%03d.png" % sheet) as Texture2D
		if atlas == null:
			_set_video_visible(false)
			return
		sky.set_shader_parameter("queen_atlas", atlas)
		bound_sheet = sheet
	if bound_frame != index:
		sky.set_shader_parameter("queen_cell", float(index % CELLS))
		bound_frame = index
	sky.set_shader_parameter("queen_reveal", Opening.reveal(t))
	_set_video_visible(true)
