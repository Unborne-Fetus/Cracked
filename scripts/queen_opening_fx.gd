extends Node3D
const Opening = preload("res://scripts/queen_opening.gd")
var lighting_material: ShaderMaterial
var curtain: ColorRect
var projection: MeshInstance3D
var projection_material: ShaderMaterial
var atlases: Array[Texture2D] = []
const FRAME_RATE := 12.0
const FRAMES_PER_ATLAS := 16

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer=0
	add_child(layer)
	curtain=ColorRect.new()
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color=Color(0,0,0,0)
	layer.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# No lamp meshes, cones or visible light sources. The composited
	# illumination works with the game's unshaded neon materials.
	lighting_material=ShaderMaterial.new()
	lighting_material.shader=preload("res://shaders/queen_illumination.gdshader")
	curtain.material=lighting_material
	curtain.color=Color.WHITE
	projection=MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size=Vector2(116.0,65.25)
	projection.mesh=plane
	projection_material=ShaderMaterial.new()
	projection_material.shader=preload("res://shaders/queen_projection.gdshader")
	projection.material_override=projection_material
	projection.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(projection)
	# Optional licensed performance footage, converted to atlases so that
	# native and Web use the same frame-exact playback, without a second audio stream.
	for i in range(32):
		var path := "res://video/queen_opening/sheet_%03d.png" % i
		if not ResourceLoader.exists(path):
			break
		var tex := load(path) as Texture2D
		if tex==null:
			break
		atlases.append(tex)
	reset_view()

func reset_view() -> void:
	if is_instance_valid(curtain):
		curtain.hide()
	if is_instance_valid(projection):
		projection.hide()

func update_scene(course: Node3D, distance: float, timeline: float, duration: float, pre: float, active: bool) -> void:
	if not active or not is_instance_valid(curtain):
		reset_view()
		return
	var t := Opening.local_time(timeline,duration,pre)
	if t>=Opening.safe_end():
		reset_view()
		return
	var state := Opening.light_state(t)
	var exposure := Opening.exposure(t)
	# Four overlapping pools of illumination, individually faded by the
	# word cues. With every source off, the world is completely black.
	lighting_material.set_shader_parameter("light_levels",state)
	var ambient := Opening.ambient(t)
	lighting_material.set_shader_parameter("ambient_level",ambient)
	curtain.visible=exposure*ambient<0.999
	projection.hide()
	if atlases.is_empty() or t<Opening.reveal_start() or t>=float(Opening.off_times()[0]):
		return
	var index := clampi(floori((t-Opening.reveal_start())*FRAME_RATE),0,atlases.size()*FRAMES_PER_ATLAS-1)
	var sheet := int(index/FRAMES_PER_ATLAS)
	projection_material.set_shader_parameter("atlas",atlases[sheet])
	projection_material.set_shader_parameter("frame_index",float(index%FRAMES_PER_ATLAS))
	projection_material.set_shader_parameter("reveal",Opening.reveal(t))
	var view: Transform3D = course.call("sample",distance+170.0)
	projection.global_transform=Transform3D(Basis.looking_at(-view.basis.z,Vector3.UP).rotated(Vector3.UP,PI),view.origin+Vector3.UP*65.0)
	projection.show()
