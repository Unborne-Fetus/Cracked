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
	if theme >= 3:
		ink = _extra_sign(lines, theme, index)
	elif theme == 2:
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

static func _extra_sign(lines: Array[PackedVector2Array], theme: int, index: int) -> Color:
	var color := Color(1.0, 0.7, 0.2)
	match theme:
		3: # Magic Party: cards and a wand
			color = Color(0.85, 0.35, 1.0)
			lines.append(PackedVector2Array([Vector2(-35,15),Vector2(35,15),Vector2(35,115),Vector2(-35,115),Vector2(-35,15)]))
			lines.append(_star(Vector2(0,65),25))
			lines.append(PackedVector2Array([Vector2(48,20),Vector2(85,105)]))
			lines.append(_star(Vector2(85,105),16))
		4: # More Spell on You: eye and spiral
			color = Color(0.35, 1.0, 0.75)
			lines.append(PackedVector2Array([Vector2(-55,65),Vector2(-25,92),Vector2(0,101),Vector2(25,92),Vector2(55,65),Vector2(25,38),Vector2(0,29),Vector2(-25,38),Vector2(-55,65)]))
			var spiral := PackedVector2Array()
			for i in range(81):
				var t := float(i)/80.0
				spiral.append(Vector2(0,65)+Vector2(cos(t*TAU*3),sin(t*TAU*3))*t*30.0)
			lines.append(spiral)
		5: # Burning Love: heart with flame tips
			color = Color(1.0,0.24,0.12)
			var heart := PackedVector2Array()
			for i in range(65):
				var t := TAU*float(i)/64.0
				heart.append(Vector2(16*pow(sin(t),3),13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))*2.8+Vector2(0,65))
			lines.append(heart)
			lines.append(PackedVector2Array([Vector2(-22,104),Vector2(-30,126),Vector2(-9,118),Vector2(0,145),Vector2(15,119),Vector2(31,130),Vector2(25,105)]))
		6: # It's Raining Men: umbrella and rain streaks
			color = Color(0.38,0.72,1.0)
			var canopy := PackedVector2Array()
			for i in range(33):
				var t := PI*float(i)/32.0
				canopy.append(Vector2(cos(t)*55, sin(t)*35+76))
			canopy.append(Vector2(55,76))
			lines.append(canopy)
			lines.append(PackedVector2Array([Vector2(0,76),Vector2(0,22),Vector2(9,13),Vector2(20,20)]))
			for j in range(5):
				var x := float(j-2)*26.0
				lines.append(PackedVector2Array([Vector2(x,140),Vector2(x-9,120)]))
		7: # Move On Up: sunrise and upward arrows
			color = Color(1.0,0.78,0.25)
			lines.append(_ring(Vector2(0,66),Vector2(35,35)))
			for j in range(8):
				var t := TAU*float(j)/8.0
				var dir := Vector2(cos(t),sin(t))
				lines.append(PackedVector2Array([Vector2(0,66)+dir*43,Vector2(0,66)+dir*58]))
			lines.append(PackedVector2Array([Vector2(-24,7),Vector2(0,31),Vector2(24,7)]))
		8: # Rock and Roll All Nite: electric guitar
			color = Color(1.0,0.22,0.35)
			lines.append(PackedVector2Array([Vector2(-8,67),Vector2(-35,79),Vector2(-50,53),Vector2(-38,22),Vector2(-8,14),Vector2(20,27),Vector2(35,53),Vector2(17,75),Vector2(8,67),Vector2(8,133),Vector2(-8,133),Vector2(-8,67)]))
			lines.append(PackedVector2Array([Vector2(0,30),Vector2(0,133)]))
			lines.append(_star(Vector2(48,105),17))
		9: # Don't Stop Me Now: rocket and comet
			color = Color(0.5,0.78,1.0)
			lines.append(PackedVector2Array([Vector2(0,143),Vector2(-24,101),Vector2(-24,52),Vector2(-41,30),Vector2(-10,40),Vector2(10,40),Vector2(41,30),Vector2(24,52),Vector2(24,101),Vector2(0,143)]))
			lines.append(_ring(Vector2(0,90),Vector2(11,11)))
			lines.append(PackedVector2Array([Vector2(-10,32),Vector2(0,3),Vector2(10,32)]))
			lines.append(_star(Vector2(58,111),15))
		10: # Thunderstruck: lightning and pylon
			color = Color(0.82,0.88,1.0)
			lines.append(PackedVector2Array([Vector2(9,140),Vector2(-42,74),Vector2(-6,74),Vector2(-24,12),Vector2(43,92),Vector2(10,92),Vector2(9,140)]))
			lines.append(PackedVector2Array([Vector2(-62,8),Vector2(-48,49),Vector2(-34,8),Vector2(-62,8)]))
		11: # King of Rock and Roll: crown and piano keys
			color = Color(1.0,0.76,0.22)
			lines.append(PackedVector2Array([Vector2(-53,59),Vector2(-60,119),Vector2(-29,87),Vector2(0,133),Vector2(29,87),Vector2(60,119),Vector2(53,59),Vector2(-53,59)]))
			lines.append(PackedVector2Array([Vector2(-56,20),Vector2(56,20),Vector2(56,49),Vector2(-56,49),Vector2(-56,20)]))
			for j in range(1,8):
				var x := -56.0+float(j)*14.0
				lines.append(PackedVector2Array([Vector2(x,20),Vector2(x,49)]))
		12: # Kickstart My Heart: tachometer, chevrons, and electric pulse
			color = Color(1.0,0.28,0.16) if index % 2 == 0 else Color(0.25,0.85,1.0)
			var dial := PackedVector2Array()
			for j in range(49):
				var t := PI*float(j)/48.0
				dial.append(Vector2(cos(t)*58.0, sin(t)*58.0+57.0))
			lines.append(dial)
			for j in range(7):
				var t := PI*float(j)/6.0
				var dir := Vector2(cos(t),sin(t))
				lines.append(PackedVector2Array([Vector2(0,57)+dir*45,Vector2(0,57)+dir*56]))
			lines.append(PackedVector2Array([Vector2(0,57),Vector2(39,94)]))
			lines.append(PackedVector2Array([Vector2(-63,28),Vector2(-38,28),Vector2(-23,44),Vector2(-10,10),Vector2(5,36),Vector2(19,28),Vector2(63,28)]))
			lines.append(PackedVector2Array([Vector2(-34,139),Vector2(0,158),Vector2(34,139)]))
		13: # Great Balls of Fire: flaming piano and falling meteor
			color = Color(1.0,0.33,0.06)
			lines.append(_ring(Vector2(0,66),Vector2(26,26)))
			lines.append(PackedVector2Array([Vector2(-25,85),Vector2(-48,132),Vector2(-9,113),Vector2(0,152),Vector2(22,110),Vector2(49,132),Vector2(25,85)]))
			lines.append(PackedVector2Array([Vector2(-55,12),Vector2(55,12),Vector2(55,38),Vector2(-55,38),Vector2(-55,12)]))
			for j in range(1,8):
				var x := -55.0+float(j)*13.75
				lines.append(PackedVector2Array([Vector2(x,12),Vector2(x,38)]))
		14: # Disco records and equalizer bars
			color = Color(0.94,0.36,1.0)
			for radius in [55.0,42.0,29.0,8.0]:
				lines.append(_ring(Vector2(0,75),Vector2(radius,radius)))
			for j in range(5):
				var x := float(j-2)*19.0
				lines.append(PackedVector2Array([Vector2(x,5),Vector2(x,10.0+float(posmod(j+index,4))*5.0)]))
		15: # Vegas marquee and starbursts
			color = Color(1.0,0.76,0.22)
			lines.append(PackedVector2Array([Vector2(-64,65),Vector2(-28,103),Vector2(28,103),Vector2(64,65),Vector2(28,27),Vector2(-28,27),Vector2(-64,65)]))
			lines.append(_star(Vector2(0,65),26))
			lines.append(_star(Vector2(39,130),17))
		16: # Lifeline and recovery rings
			color = Color(0.22,1.0,0.58)
			lines.append(_ring(Vector2(0,73),Vector2(55,55)))
			lines.append(_ring(Vector2(0,73),Vector2(42,42)))
			lines.append(PackedVector2Array([Vector2(-37,73),Vector2(-19,73),Vector2(-7,99),Vector2(9,48),Vector2(22,73),Vector2(37,73)]))
		17: # Speaker stacks and equalizer
			color = Color(0.76,0.32,1.0)
			lines.append(PackedVector2Array([Vector2(-40,12),Vector2(40,12),Vector2(40,130),Vector2(-40,130),Vector2(-40,12)]))
			lines.append(_ring(Vector2(0,47),Vector2(26,26)))
			lines.append(_ring(Vector2(0,101),Vector2(18,18)))
			for j in range(3):
				var y := 32.0+float(j)*25.0
				lines.append(PackedVector2Array([Vector2(48,y),Vector2(73,y+8),Vector2(48,y+16)]))
		18: # Abstract warning signals and opposing chevrons
			color = Color(1.0,0.35,0.15) if index%2==0 else Color(1.0,0.72,0.22)
			lines.append(PackedVector2Array([Vector2(-56,25),Vector2(0,130),Vector2(56,25),Vector2(-56,25)]))
			lines.append(PackedVector2Array([Vector2(0,95),Vector2(0,57)]))
			lines.append(_ring(Vector2(0,42),Vector2(3,3)))
			lines.append(PackedVector2Array([Vector2(-72,110),Vector2(-91,92),Vector2(-72,74)]))
			lines.append(PackedVector2Array([Vector2(72,110),Vector2(91,92),Vector2(72,74)]))
	return color
