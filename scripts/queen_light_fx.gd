extends Node3D
## Cosmetic laser streaks stay the same distance from the rider at any speed.
const Show = preload("res://scripts/queen_show.gd")
const LEAD := 52.0
const LENGTH := 136.0
const OUTSIDE := 13.0
const HEIGHT := 13.0
const SEGMENTS := 8
var beams := MeshInstance3D.new()
var ribbon := ImmediateMesh.new()
var beam_material := StandardMaterial3D.new()
var glow_material := ShaderMaterial.new()
var prior_overlays: Dictionary = {}
var rider: Node3D
var beam_anchors := PackedVector3Array()

func _ready() -> void:
	top_level = true
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_material.vertex_color_use_as_albedo = true
	glow_material.shader = preload("res://shaders/queen_rider_glow.gdshader")
	beams.mesh = ribbon
	beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beams)
	reset_view()

func reset_view() -> void:
	for key: Variant in prior_overlays:
		if is_instance_valid(key):
			key.material_overlay = prior_overlays[key]
	prior_overlays.clear()
	rider = null
	beam_anchors.clear()
	hide()

func _attach_rider(target: Node3D) -> void:
	if rider == target:
		return
	reset_view()
	rider = target
	# Cover the body and limbs, not the bike or accessories. Keep each
	# original cosmetic material intact and restore any prior overlay.
	for node: Node in rider.get_children():
		if node is MeshInstance3D:
			var limb := node as MeshInstance3D
			prior_overlays[limb] = limb.material_overlay
			limb.material_overlay = glow_material

func _vertex(point: Vector3, width_axis: Vector3, offset: float, intensity: float) -> void:
	ribbon.surface_set_color(Color(0.85, 0.95, 1.0, intensity))
	ribbon.surface_add_vertex(point + width_axis * offset)

func _strip(points: Array[Transform3D], axis: int, width: float, opacity: float) -> void:
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, beam_material)
	for i in range(points.size()):
		var frame := points[i]
		var x_axis := frame.basis[axis]
		var phase := float(i)/float(points.size()-1)
		var energy := smoothstep(0.0,0.37,phase) * (1.0 - smoothstep(0.74,1.0,phase))
		_vertex(frame.origin, x_axis, -width, opacity*energy)
		_vertex(frame.origin, x_axis, width, opacity*energy)
	ribbon.surface_end()

func update_scene(course: Node3D, target: Node3D, distance: float, t: float, active: bool) -> void:
	if not active or not is_instance_valid(course) or not is_instance_valid(target):
		if visible:
			reset_view()
		return
	var amount := smoothstep(Show.THIRD_LIGHT,Show.THIRD_LIGHT+0.13,t) * (1.0 - smoothstep(Show.THIRD_LIGHT_END-0.24,Show.THIRD_LIGHT_END,t))
	_attach_rider(target)
	glow_material.set_shader_parameter("weight",amount)
	show()
	ribbon.clear_surfaces()
	beam_anchors.clear()
	for side: float in [-1.0, 1.0]:
		var points: Array[Transform3D] = []
		for j in range(SEGMENTS+1):
			var at := distance + LEAD + LENGTH*float(j)/SEGMENTS
			if not course.call("has_distance",at):
				break
			var half: float = course.call("half_width_at",at)
			var frame: Transform3D = course.call("surface_frame",at,side*half)
			frame.origin += frame.basis.x*side*OUTSIDE + frame.basis.y*HEIGHT
			points.append(frame)
		if points.size() < 2:
			continue
		beam_anchors.append(points[0].origin)
		for axis in [0,1]:
			_strip(points,axis,2.65,amount*0.12)
			_strip(points,axis,0.53,amount*0.88)
