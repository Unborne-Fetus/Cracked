extends Node3D
const Opening = preload("res://scripts/queen_opening.gd")
var fixtures: Array[MeshInstance3D] = []
var lamps: Array[StandardMaterial3D] = []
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
	for i in range(4):
		var lamp := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size=Vector3(4.0,1.8,12.0)
		lamp.mesh=mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		lamp.material_override=mat
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
		fixtures.append(lamp)
		lamps.append(mat)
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
	for fixture: MeshInstance3D in fixtures:
		fixture.hide()
	if is_instance_valid(projection):
		projection.hide()

func update_scene(course: Node3D, distance: float, timeline: float, duration: float, pre: float, active: bool) -> void:
	if not active or not is_instance_valid(curtain):
		reset_view()
		return
	var t := Opening.local_time(timeline,duration,pre)
	if t>=Opening.SAFE_END:
		reset_view()
		return
	var state := Opening.light_state(t)
	var exposure := Opening.exposure(t)
	curtain.color=Color(0,0,0,1.0-exposure)
	curtain.visible=exposure<0.999
	# Keep fixtures above the road, two on either side of the centerline.
	# Individual luminance follows the four word cues, not a random pulse.
	var frame: Transform3D = course.call("sample",distance+105.0)
	for i in range(4):
		var across := (float(i)-1.5)*31.0
		fixtures[i].global_transform=Transform3D(frame.basis,frame.origin+frame.basis.x*across+Vector3.UP*40.0)
		lamps[i].albedo_color=Color(0.86,0.93,1.0)*float(state[i])
		fixtures[i].visible=t<Opening.SAFE_END-1.0 and state[i]>0.01
	projection.hide()
	if atlases.is_empty() or t<Opening.REVEAL_START or t>=float(Opening.OFF[0]):
		return
	var index := clampi(floori((t-Opening.REVEAL_START)*FRAME_RATE),0,atlases.size()*FRAMES_PER_ATLAS-1)
	var sheet := int(index/FRAMES_PER_ATLAS)
	projection_material.set_shader_parameter("atlas",atlases[sheet])
	projection_material.set_shader_parameter("frame_index",float(index%FRAMES_PER_ATLAS))
	projection_material.set_shader_parameter("reveal",Opening.reveal(t))
	var view: Transform3D = course.call("sample",distance+170.0)
	projection.global_transform=Transform3D(Basis.looking_at(-view.basis.z,Vector3.UP).rotated(Vector3.UP,PI),view.origin+Vector3.UP*65.0)
	projection.show()
