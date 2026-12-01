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

static func _sign(parent: Node3D, frame: Transform3D, side: float, index: int, theme: int, variant: int, size: float, offset: float, elevation: float, mat: StandardMaterial3D, cue_hue: float = -1.0, cue_accent: String = "") -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines: Array[PackedVector2Array] = []
	var ink := Color(1.0, 0.16, 0.67)
	if variant != 0:
		ink = _alternate_sign(lines,theme,variant,index)
	elif theme >= 3:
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
	match cue_accent:
		"lightning":
			lines.append(PackedVector2Array([Vector2(-18,128),Vector2(8,87),Vector2(-5,87),Vector2(20,30)]))
		"meteor":
			lines.append(PackedVector2Array([Vector2(-65,124),Vector2(-26,93),Vector2(11,61)]))
			lines.append(_star(Vector2(15,58),12.0))
		"comet":
			lines.append(_ring(Vector2(28,105),Vector2(12,12)))
			lines.append(PackedVector2Array([Vector2(16,96),Vector2(-43,47),Vector2(-70,24)]))
		"wave":
			lines.append(_wave(Vector2(0,42),116.0,15.0,2.0))
	if cue_hue >= 0.0:
		ink = ink.lerp(Color.from_hsv(fposmod(cue_hue,1.0),0.90,1.0),0.24)
	for line in lines:
		_stroke(tool, line, 5.0, ink.darkened(0.78))
		_stroke(tool, line, 1.7, ink, 0.035)
		_stroke(tool, line, 1.7, ink, -0.035)
	var sign := MeshInstance3D.new()
	sign.mesh = tool.commit()
	sign.material_override = mat
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var forward := -frame.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	if right.length_squared() < 0.01:
		right = Vector3.RIGHT
		forward = Vector3.FORWARD
	var pos := frame.origin + right * side * offset + Vector3.UP * elevation
	var orientation := Basis(right,Vector3.UP,-forward).rotated(Vector3.UP,deg_to_rad(float(posmod(index*19+theme*7,35)-17)))
	sign.transform = Transform3D(orientation.scaled(Vector3.ONE*size),pos)
	parent.add_child(sign)

# Per-song staging: scale, distance range, elevation range, placement rhythm,
# extra landmark cadence and arrangement (alternating / paired / staggered).
const STAGES := {
	0: [1.28,390,560,95,220,0.24,0.76,5,0],
	1: [1.12,225,285,5,42,0.3,0.7,3,1],
	2: [1.48,275,375,15,100,0.2,0.8,3,1],
	3: [1.2,250,420,35,145,0.16,0.68,3,2],
	4: [1.3,295,440,80,160,0.34,0.85,4,2],
	5: [1.32,235,325,0,75,0.23,0.58,3,0],
	6: [0.95,270,365,100,205,0.15,0.75,3,2],
	7: [1.35,315,450,20,170,0.25,0.82,4,0],
	8: [1.55,255,345,0,50,0.22,0.65,3,1],
	9: [1.3,355,530,90,245,0.13,0.78,4,2],
	10: [1.45,285,425,50,185,0.33,0.72,3,0],
	11: [1.65,300,415,35,135,0.18,0.82,2,1],
	12: [1.15,225,300,0,45,0.12,0.6,3,0],
	13: [1.3,305,455,75,200,0.36,0.88,4,2],
	14: [1.1,230,330,20,85,0.26,0.68,2,1],
	15: [1.55,230,345,15,115,0.15,0.72,2,1],
	16: [1.05,245,325,0,65,0.2,0.55,5,0],
	17: [1.48,250,390,0,95,0.29,0.79,3,1],
	18: [1.2,275,400,0,35,0.18,0.67,5,0],
	19: [1.22,280,355,8,45,0.22,0.73,4,1],
	20: [1.38,290,420,30,120,0.19,0.81,3,2],
	21: [1.42,300,445,50,160,0.32,0.70,2,0]
}

static func decorate(parent: Node3D, points: Array[Transform3D], index: int, theme: int, section: Dictionary = {}) -> void:
	if points.size() < 2:
		return
	# Use a separate deterministic RNG so visual variety never changes the track.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919*(index+1)+104729*(theme+1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	var flip := -1.0 if rng.randf() < 0.5 else 1.0
	var stage: Array = STAGES.get(theme,STAGES[0])
	var arrangement := int(stage[8])
	if arrangement == 0:
		flip = -1.0 if index%2 == 0 else 1.0
	var energy: float = clampf(float(section.get("energy",0.58)),0.0,1.0)
	var chorus := bool(section.get("chorus",false))
	var cue_hue := float(section.get("hue",-1.0))
	var cue_accent := str(section.get("cue_accent",""))
	var size_scale := lerpf(0.82,1.18,energy)*(1.12 if chorus else 1.0)
	for slot in range(2):
		var side: float = flip if slot == 0 else -flip
		var nominal := float(stage[5+slot])
		var fraction := clampf(nominal+rng.randf_range(-0.08,0.08),0.08,0.94)
		if arrangement == 1:
			fraction = nominal
		elif arrangement == 2 and index%2 == 0:
			side = flip
		var i := int(float(points.size()-1)*fraction)
		# Every chunk shows its own song's signature icon, not just a shared genre sign.
		var variant := 0 if slot == 0 else 1+posmod(index+theme,2)
		var size := rng.randf_range(0.88,1.12)*size_scale*float(stage[0])
		var offset := rng.randf_range(float(stage[1]),float(stage[2]))
		var elevation := rng.randf_range(float(stage[3]),float(stage[4]))
		if arrangement == 1:
			offset = (float(stage[1])+float(stage[2]))*0.5
		# Even large silhouettes stay well beyond the maximum track width.
		_sign(parent,points[i],side,index*3+slot,theme,variant,size,offset,elevation,mat,cue_hue,cue_accent if slot == 0 else "")
	if posmod(index+theme,int(stage[7])) == 1:
		var i := int(float(points.size()-1)*rng.randf_range(0.28,0.72))
		_sign(parent,points[i],flip,index*3+2,theme,1+posmod(index,2),rng.randf_range(1.25,1.65)*size_scale,rng.randf_range(470.0,660.0),rng.randf_range(90.0,180.0),mat,cue_hue)
	# The first section of every recurring hook gets a larger, song-specific landmark.
	if chorus and int(section.get("sub",0)) == 0:
		var landmark_at := int(round(float(points.size()-1)*0.52))
		_sign(parent,points[landmark_at],-flip,index*3+3,theme,0,1.50+energy*0.20,420.0,110.0+energy*30.0,mat,cue_hue,cue_accent)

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
		19: # Classic rock jukebox
			color = Color(1.0,0.56,0.18)
			lines.append(PackedVector2Array([Vector2(-48,0),Vector2(-48,80),Vector2(-30,110),Vector2(30,110),Vector2(48,80),Vector2(48,0),Vector2(-48,0)]))
			lines.append(_ring(Vector2(0,68),Vector2(27,27)))
			lines.append(_ring(Vector2(0,68),Vector2(9,9)))
		20: # Funk stage: microphone and rhythm arcs
			color = Color(1.0,0.25,0.62)
			lines.append(_ring(Vector2(0,95),Vector2(24,34)))
			lines.append(PackedVector2Array([Vector2(-12,62),Vector2(-8,12),Vector2(8,12),Vector2(12,62)]))
			lines.append(_wave(Vector2(0,48),140.0,12.0,2.0))
		21: # Disco prism and four directional shapes
			color = Color(0.3,0.95,1.0)
			lines.append(_polygon(Vector2(0,72),Vector2(54,54),4,PI*0.5))
			for x: float in [-45.0,-15.0,15.0,45.0]:
				lines.append(PackedVector2Array([Vector2(x-10,10),Vector2(x,30),Vector2(x+10,10)]))
	return color

static func _polygon(center: Vector2, radius: Vector2, sides: int, phase: float = 0.0) -> PackedVector2Array:
	var result := PackedVector2Array()
	for j in range(sides+1):
		var t := TAU*float(j)/float(sides)+phase
		result.append(center+Vector2(cos(t)*radius.x,sin(t)*radius.y))
	return result

static func _wave(center: Vector2, width: float, height: float, cycles: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for j in range(41):
		var t := float(j)/40.0
		result.append(center+Vector2((t-0.5)*width,sin(t*TAU*cycles)*height))
	return result

static func _note(lines: Array[PackedVector2Array], center: Vector2, size: float) -> void:
	lines.append(_ring(center,Vector2(12,8)*size,-0.35))
	lines.append(PackedVector2Array([center+Vector2(11,1)*size,center+Vector2(11,53)*size,center+Vector2(32,42)*size,center+Vector2(30,28)*size]))

# Two new distinct silhouettes for every soundtrack theme. Original icons
# remain in the rotation rather than being replaced by generic decoration.
static func _alternate_sign(lines: Array[PackedVector2Array], theme: int, variant: int, index: int) -> Color:
	var colors: Array[Color] = [Color(0.34,0.77,1.0),Color(1.0,0.28,0.72),Color(1.0,0.74,0.32),Color(0.84,0.36,1.0),Color(0.28,1.0,0.73),Color(1.0,0.32,0.18),Color(0.40,0.75,1.0),Color(1.0,0.79,0.27),Color(1.0,0.22,0.4),Color(0.42,0.76,1.0),Color(0.68,0.83,1.0),Color(1.0,0.76,0.25),Color(1.0,0.30,0.24),Color(1.0,0.48,0.13),Color(0.88,0.42,1.0),Color(1.0,0.76,0.25),Color(0.25,1.0,0.59),Color(0.68,0.35,1.0),Color(1.0,0.44,0.24)]
	var ink := colors[posmod(theme,colors.size())]
	if posmod(index,3) == 1:
		ink = ink.lerp(Color(0.66,0.84,1.0),0.22)
	match theme:
		0: # Starman: satellite or constellation/comet
			if variant == 1:
				lines.append(_polygon(Vector2(0,70),Vector2(23,23),6))
				lines.append(_polygon(Vector2(-47,70),Vector2(24,14),4,PI*0.25))
				lines.append(_polygon(Vector2(47,70),Vector2(24,14),4,PI*0.25))
				lines.append(PackedVector2Array([Vector2(-29,70),Vector2(-23,70),Vector2(23,70),Vector2(29,70)]))
				lines.append(PackedVector2Array([Vector2(0,93),Vector2(0,118),Vector2(19,127)]))
				lines.append(_ring(Vector2(0,70),Vector2(72,27),0.65))
			else:
				var stars := PackedVector2Array([Vector2(-63,35),Vector2(-34,80),Vector2(0,52),Vector2(31,114),Vector2(65,92)])
				lines.append(stars)
				for point: Vector2 in stars:
					lines.append(_star(point,7.0))
				lines.append(_star(Vector2(-35,124),16.0))
				lines.append(PackedVector2Array([Vector2(-50,113),Vector2(-88,87)]))
		1, 14: # Dance floor: vinyl, turntable, or equalizer/notes
			if variant == 1:
				for radius: float in [49.0,36.0,23.0,7.0]:
					lines.append(_ring(Vector2(0,72),Vector2(radius,radius)))
				lines.append(PackedVector2Array([Vector2(64,111),Vector2(64,68),Vector2(25,50)]))
				lines.append(_polygon(Vector2(64,111),Vector2(7,7),4))
			else:
				for j in range(7):
					var x := float(j-3)*18.0
					var height := 22.0+float(posmod(index+j*3,6))*13.0
					lines.append(_polygon(Vector2(x,19+height*0.5),Vector2(6,height*0.5),4,PI*0.25))
				_note(lines,Vector2(-29,104),0.7)
				_note(lines,Vector2(29,123),0.7)
		2, 8, 11, 17: # Stage and rock: microphone or stacked amplifier
			if variant == 1:
				lines.append(_ring(Vector2(0,108),Vector2(17,25),-0.25))
				lines.append(PackedVector2Array([Vector2(-12,91),Vector2(-12,42),Vector2(12,42),Vector2(12,91)]))
				lines.append(PackedVector2Array([Vector2(0,42),Vector2(0,12),Vector2(-36,12),Vector2(36,12)]))
				_note(lines,Vector2(47,83),0.8)
			else:
				lines.append(PackedVector2Array([Vector2(-55,15),Vector2(55,15),Vector2(55,120),Vector2(-55,120),Vector2(-55,15)]))
				lines.append(_ring(Vector2(0,48),Vector2(27,27)))
				lines.append(_ring(Vector2(0,96),Vector2(14,14)))
				lines.append(_wave(Vector2(0,137),110.0,9.0,3.0))
		3: # Magic Party: top hat with stars or floating dice/cards
			if variant == 1:
				lines.append(PackedVector2Array([Vector2(-59,35),Vector2(59,35),Vector2(59,46),Vector2(-59,46),Vector2(-59,35),Vector2(-34,46),Vector2(-46,105),Vector2(46,105),Vector2(34,46)]))
				for j in range(3):
					lines.append(_star(Vector2(float(j-1)*39,121+float(j%2)*18),12.0))
			else:
				for j in range(2):
					var center := Vector2(float(j*2-1)*33,63+float(j)*32)
					lines.append(_polygon(center,Vector2(32,32),4,PI*0.25))
					lines.append(_polygon(center,Vector2(14,22),4,0.0))
				lines.append(_star(Vector2(0,137),16.0))
		4: # More Spell on You: hourglass or spell circles
			if variant == 1:
				lines.append(PackedVector2Array([Vector2(-45,120),Vector2(45,120),Vector2(30,97),Vector2(0,67),Vector2(30,37),Vector2(45,14),Vector2(-45,14),Vector2(-30,37),Vector2(0,67),Vector2(-30,97),Vector2(-45,120)]))
				lines.append(PackedVector2Array([Vector2(-29,31),Vector2(29,31),Vector2(0,53),Vector2(-29,31)]))
			else:
				for j in range(3):
					lines.append(_ring(Vector2(0,74),Vector2(28+float(j)*13,28+float(j)*13),0.0))
				lines.append(_polygon(Vector2(0,74),Vector2(45,45),6,PI*0.5))
				for j in range(6):
					var t := TAU*float(j)/6.0
					lines.append(_star(Vector2(0,74)+Vector2(cos(t),sin(t))*48.0,7.0))
		5, 13: # Fire: solar flare or meteor trail
			if variant == 1:
				lines.append(_ring(Vector2(0,66),Vector2(36,36)))
				for j in range(9):
					var t := TAU*float(j)/9.0
					var dir := Vector2(cos(t),sin(t))
					lines.append(PackedVector2Array([Vector2(0,66)+dir*42,Vector2(0,66)+dir.rotated(0.15)*65,Vector2(0,66)+dir.rotated(0.30)*44]))
			else:
				lines.append(_ring(Vector2(30,40),Vector2(24,24)))
				for j in range(3):
					var start := Vector2(12+float(j)*14,50+float(j)*5)
					lines.append(PackedVector2Array([start,start+Vector2(-50,64),start+Vector2(-71,90)]))
		6, 10: # Weather: storm cloud, raindrops or transmission tower
			if variant == 1:
				lines.append(PackedVector2Array([Vector2(-61,82),Vector2(-50,106),Vector2(-25,106),Vector2(-12,126),Vector2(21,126),Vector2(39,104),Vector2(62,101),Vector2(67,82),Vector2(-61,82)]))
				for j in range(5):
					var x := float(j-2)*23
					lines.append(PackedVector2Array([Vector2(x,69),Vector2(x-12,42),Vector2(x+1,35),Vector2(x+10,48),Vector2(x,69)]))
			else:
				lines.append(PackedVector2Array([Vector2(-39,12),Vector2(0,135),Vector2(39,12),Vector2(-39,12),Vector2(24,55),Vector2(-24,55),Vector2(13,94),Vector2(-13,94),Vector2(39,12)]))
				lines.append(PackedVector2Array([Vector2(-53,93),Vector2(53,93)]))
				lines.append(PackedVector2Array([Vector2(-40,65),Vector2(40,65)]))
		7, 12, 16, 18: # Motion: layered directional arrows or pulse/radar
			if variant == 1:
				for j in range(3):
					var y := 30.0+float(j)*40.0
					lines.append(PackedVector2Array([Vector2(-53,y),Vector2(0,y+28),Vector2(53,y),Vector2(30,y),Vector2(0,y+15),Vector2(-30,y),Vector2(-53,y)]))
			else:
				lines.append(_ring(Vector2(0,74),Vector2(53,53)))
				lines.append(_ring(Vector2(0,74),Vector2(38,38)))
				lines.append(_wave(Vector2(0,74),100.0,16.0,2.0))
				lines.append(PackedVector2Array([Vector2(0,74),Vector2(35,106)]))
		9: # Rocket trail: satellite dish or orbital rings
			if variant == 1:
				lines.append(_ring(Vector2(0,74),Vector2(52,52)))
				lines.append(_ring(Vector2(0,74),Vector2(78,17),0.45))
				lines.append(_star(Vector2(49,127),16.0))
			else:
				lines.append(PackedVector2Array([Vector2(-45,105),Vector2(-30,68),Vector2(0,52),Vector2(30,68),Vector2(45,105),Vector2(0,72),Vector2(-45,105)]))
				lines.append(PackedVector2Array([Vector2(0,52),Vector2(0,15),Vector2(-30,15),Vector2(30,15)]))
				lines.append(_ring(Vector2(0,106),Vector2(8,8)))
		15: # Vegas: dice or neon skyline
			if variant == 1:
				lines.append(_polygon(Vector2(-31,58),Vector2(41,41),4,PI*0.25))
				lines.append(_polygon(Vector2(32,94),Vector2(41,41),4,PI*0.25))
				for point: Vector2 in [Vector2(-43,46),Vector2(-20,70),Vector2(32,94),Vector2(18,80),Vector2(46,108)]:
					lines.append(_ring(point,Vector2(4,4)))
			else:
				lines.append(PackedVector2Array([Vector2(-70,15),Vector2(-70,63),Vector2(-46,63),Vector2(-46,99),Vector2(-16,99),Vector2(-16,42),Vector2(10,42),Vector2(10,124),Vector2(35,124),Vector2(35,77),Vector2(64,77),Vector2(64,15),Vector2(-70,15)]))
				lines.append(_star(Vector2(10,143),12.0))
		19, 20, 21:
			ink = _extra_sign(lines,theme,index)
			lines.append(_ring(Vector2(0,70),Vector2(64,64)))
		_:
			lines.append(_polygon(Vector2(0,70),Vector2(55,55),6))
			lines.append(_star(Vector2(0,70),30.0))
	return ink
