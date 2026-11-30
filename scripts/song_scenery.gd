extends RefCounted
## Original, procedural neon decorations, attached to streamed track chunks.
## Purely visual: no physics bodies and no objects within the riding corridor.

static func _stroke(tool: SurfaceTool, points: PackedVector2Array, width: float, color: Color, depth: float = 0.0) -> void:
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		if a.distance_squared_to(b) < 0.00001:
			continue
		var n := (b - a).orthogonal().normalized() * width * 0.5
		for p: Vector2 in [a-n, b-n, b+n, a-n, b+n, a+n]:
			tool.set_color(color)
			tool.add_vertex(Vector3(p.x, p.y, depth))

static func _ring(center: Vector2, radius: Vector2, tilt: float = 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(41):
		var t := TAU * float(i) / 40.0
		p.append(center + Vector2(cos(t)*radius.x, sin(t)*radius.y).rotated(tilt))
	return p

static func _star(center: Vector2, radius: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(11):
		var t := PI * 0.5 + TAU * float(i) / 10.0
		var rr := radius if i % 2 == 0 else radius * 0.40
		p.append(center + Vector2(cos(t), sin(t))*rr)
	return p

static func _dancer(mirror: float) -> Array[PackedVector2Array]:
	# Original stylized vintage dancer outline, inspired by neon signage.
	var p := PackedVector2Array([
		Vector2(-7, 79), Vector2(-10, 84), Vector2(-9, 91), Vector2(-4, 96), Vector2(5, 96), Vector2(11, 91), Vector2(11, 84), Vector2(14, 79),
		Vector2(11, 74), Vector2(12, 70), Vector2(30, 65), Vector2(43, 58), Vector2(45, 52), Vector2(36, 45), Vector2(25, 34), Vector2(19, 37), Vector2(29, 50), Vector2(33, 54), Vector2(18, 57),
		Vector2(14, 47), Vector2(16, 38), Vector2(23, 28), Vector2(32, 8), Vector2(34, 0), Vector2(29, -3), Vector2(25, 3), Vector2(22, -4), Vector2(17, 1),
		Vector2(13, -12), Vector2(12, -30), Vector2(17, -37), Vector2(14, -42), Vector2(8, -41), Vector2(4, -34), Vector2(4, -9), Vector2(-2, -9),
		Vector2(-3, -34), Vector2(-8, -42), Vector2(-14, -42), Vector2(-18, -37), Vector2(-12, -28), Vector2(-13, -12), Vector2(-17, 0), Vector2(-22, -4),
		Vector2(-25, 3), Vector2(-30, -1), Vector2(-33, 5), Vector2(-26, 26), Vector2(-18, 39), Vector2(-16, 48), Vector2(-20, 58),
		Vector2(-35, 54), Vector2(-53, 61), Vector2(-69, 66), Vector2(-81, 64), Vector2(-85, 68), Vector2(-78, 73), Vector2(-68, 74), Vector2(-50, 69), Vector2(-35, 66), Vector2(-22, 71), Vector2(-12, 75), Vector2(-7, 79)
	])
	for i in range(p.size()):
		p[i] = Vector2(p[i].x * mirror, p[i].y + 42.0)
	return [p]

static func _sign(parent: Node3D, frame: Transform3D, side: float, index: int, theme: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines: Array[PackedVector2Array] = []
	var ink := Color(1.0, 0.16, 0.67)
	if theme == 2:
		ink = Color(1.0, 0.70, 0.22) if index % 2 == 0 else Color(0.75, 0.32, 1.0)
		if index % 3 == 0:
			lines.append(_ring(Vector2(0, 90), Vector2(23, 28)))
			lines.append(PackedVector2Array([Vector2(-14, 69), Vector2(-14, 15), Vector2(14, 15), Vector2(14, 69)]))
			for y in [80.0, 90.0, 100.0]:
				lines.append(PackedVector2Array([Vector2(-18, y), Vector2(18, y)]))
		elif index % 3 == 1:
			lines.append(_star(Vector2(0, 78), 52))
			lines.append(_star(Vector2(51, 25), 15))
		else:
			lines.append(PackedVector2Array([Vector2(-26, 112), Vector2(26, 112), Vector2(18, 87), Vector2(-18, 87), Vector2(-26, 112)]))
			lines.append(PackedVector2Array([Vector2(-18, 87), Vector2(-55, 12), Vector2(55, 12), Vector2(18, 87)]))
	elif theme == 0:
		ink = Color(0.30, 0.82, 1.0) if index % 2 == 0 else Color(0.72, 0.40, 1.0)
		if index % 3 == 0:
			lines.append(_ring(Vector2(0, 58), Vector2(40,40)))
			lines.append(_ring(Vector2(0, 58), Vector2(67,16), -0.35))
		else:
			lines.append(_star(Vector2(0, 65), 44))
			lines.append(_star(Vector2(43, 113), 13))
			lines.append(_star(Vector2(-42, 22), 12))
	else:
		if index % 3 == 2:
			lines.append(_ring(Vector2(0, 60), Vector2(37,37)))
			lines.append(_ring(Vector2(0, 60), Vector2(23,37)))
			lines.append(_ring(Vector2(0, 60), Vector2(37,12)))
			lines.append(PackedVector2Array([Vector2(0,97),Vector2(0,124)]))
			ink = Color(1.0, 0.68, 0.24)
		else:
			lines = _dancer(side)
	for line in lines:
		_stroke(tool, line, 5.0, ink.darkened(0.78))
		_stroke(tool, line, 1.7, ink, 0.035)
		_stroke(tool, line, 1.7, ink, -0.035)
	var sign := MeshInstance3D.new()
	sign.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	sign.material_override = mat
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var forward := -frame.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	var pos := frame.origin + right * side * 165.0 + Vector3.UP * 7.0
	sign.transform = Transform3D(Basis(right, Vector3.UP, -forward), pos)
	parent.add_child(sign)

static func decorate(parent: Node3D, points: Array[Transform3D], index: int, theme: int) -> void:
	if points.size() < 2:
		return
	for side: float in [-1.0, 1.0]:
		var i := int(float(points.size()-1) * (0.37 if side < 0.0 else 0.73))
		_sign(parent, points[i], side, index + (1 if side > 0.0 else 0), theme)
