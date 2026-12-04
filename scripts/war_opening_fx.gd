extends Node3D
## Low shoulder beacons for the first exchange; no geometry over the road.
const Opening = preload("res://scripts/war_opening.gd")
const PAIRS := 4
const CLEARANCE := 15.0
var sides: Array[MultiMeshInstance3D] = []
var ink: Array[StandardMaterial3D] = []
var accents := Vector2.ZERO
var active_positions := PackedVector3Array()

func _ready() -> void:
	top_level = true
	var m := CylinderMesh.new()
	m.top_radius = .19
	m.bottom_radius = .77
	m.height = 3.15
	m.radial_segments = 6
	m.rings = 0
	for i in range(2):
		var inst := MultiMeshInstance3D.new()
		var pool := MultiMesh.new()
		pool.transform_format = MultiMesh.TRANSFORM_3D
		pool.mesh = m
		pool.instance_count = PAIRS*3
		inst.multimesh = pool
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		inst.material_override = mat
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ink.append(mat)
		sides.append(inst)
		add_child(inst)
	hide()

func update_scene(course: Node3D, score: Dictionary, distance: float, timeline: float) -> void:
	var t := timeline-float(score.get("pre",0.0))
	if int(score.get("mode",0))!=Opening.MODE or t<Opening.START or t>=Opening.END:
		accents=Vector2.ZERO
		active_positions.clear()
		hide()
		return
	accents=Opening.lights(t)
	active_positions.clear()
	for i in range(2):
		var side := -1.0 if i==0 else 1.0
		var pulse := accents[i]
		var tint := Color("#e99139") if i==0 else Color("#49bccc")
		ink[i].albedo_color = tint.darkened(.88-.75*pulse)
		var pool := sides[i].multimesh
		var count := 0
		var first := ceilf((distance+54.0)/150.0)*150.0
		for row in range(PAIRS):
			var at := first+float(row)*150.0
			if not bool(course.call("has_distance",at)):
				continue
			var width: float = course.call("half_width_at",at)
			var frame: Transform3D = course.call("surface_frame",at,side*width)
			for piece in range(3):
				var point := frame
				point.origin += point.basis.x*side*(CLEARANCE+float(piece)*5.0)+point.basis.y*(1.6+float(piece)*.6)-point.basis.z*float(piece)*3.8
				point.basis = point.basis.rotated(-point.basis.z,side*(.24+float(piece)*.08)).scaled_local(Vector3(2.25,1.5+float(piece)*.4,2.25))
				pool.set_instance_transform(count,point)
				active_positions.append(point.origin)
				count += 1
		pool.visible_instance_count = count
	show()
