extends Node3D
## One giant upright roulette sign, with a repeatable, scripted red landing.
const BEGIN := 43.15
const DROP := 51.20
const LANDED := 52.22
const END := 54.0
const REVEAL_ANCHOR := 53.6
const NEAR_LEAD := 272.0
const WHEEL_RADIUS := 58.0
const POCKETS := 38
const RED_WIN := 13
const STEP := TAU / POCKETS
const BALL_FACE := 4.34
const WIN_ANGLE := PI * .50
const SHOULDER_CLEARANCE := 18.0

var wheel := Node3D.new()
var rotor := Node3D.new()
var ball := MeshInstance3D.new()
var win_glow := MeshInstance3D.new()
var winner_rim := MeshInstance3D.new()
var gold := Color("#e89437")
var red := Color("#ee222d")
var runner_side := 1.0
var anchor_distance := 0.0

func _ready() -> void:
	top_level = true
	add_child(wheel)
	wheel.add_child(rotor)
	# Mount remains fixed while the pockets and colored separators rotate.
	_ring(wheel, WHEEL_RADIUS + 4.4, WHEEL_RADIUS - 4.7, 1.4, Color("#8e4c29"), 64)
	_ring(wheel, WHEEL_RADIUS + 3.2, WHEEL_RADIUS + .5, 2.9, gold, 64)
	_ring(wheel, WHEEL_RADIUS - 1.0, WHEEL_RADIUS - 2.3, 3.15, Color("#ffdd88"), 64)
	_ring(wheel, WHEEL_RADIUS - 3.1, 0.0, -.15, Color("#370d29"), 64)
	_ring(rotor, WHEEL_RADIUS - 17.2, 0.0, .48, Color("#932d32"), 48)
	_ring(rotor, WHEEL_RADIUS - 24.5, 0.0, .72, Color("#59233d"), 42)
	_ring(rotor, WHEEL_RADIUS - 21.0, WHEEL_RADIUS - 24.1, .86, gold, 48)
	_make_pockets()
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var basis := Basis(Vector3.BACK, a)
		_box(rotor, Vector3(14.0, 1.30, 2.08), basis * Vector3(16.5, 0.0, 1.8), gold, basis)
	var cap := SphereMesh.new()
	cap.radial_segments = 16
	cap.rings = 6
	cap.radius = 8.3
	cap.height = 16.6
	var center := MeshInstance3D.new()
	center.mesh = cap
	center.scale = Vector3(1.0, 1.0, .33)
	_mount(wheel, center, Vector3(0.0, 0.0, 1.1), Color("#eeb34d"))
	var bead := SphereMesh.new()
	bead.radial_segments = 14
	bead.rings = 6
	bead.radius = 3.08
	bead.height = 6.16
	ball.mesh = bead
	_mount(wheel, ball, Vector3.ZERO, Color("#fff9de"))
	var glimmer := SphereMesh.new()
	glimmer.radial_segments = 10
	glimmer.rings = 4
	glimmer.radius = 1.04
	glimmer.height = 2.08
	var glint := MeshInstance3D.new()
	glint.mesh = glimmer
	_mount(ball, glint, Vector3(.91, 1.20, 2.45), Color.WHITE)
	for side: float in [-1.0, 1.0]:
		_box(wheel, Vector3(10.0, 54.0, 10.0), Vector3(side * 26.0, -59.0, -5.0), Color("#621d36"), Basis(Vector3.BACK, side * .22))
		_box(wheel, Vector3(7.0, 49.0, 7.0), Vector3(side * 20.0, -54.0, .5), gold, Basis(Vector3.BACK, side * .19))
	_box(wheel, Vector3(76.0, 6.4, 29.0), Vector3(0, -87.0, -2.0), Color("#2e1831"))
	_box(wheel, Vector3(75.0, 1.6, 28.0), Vector3(0, -83.0, -2.0), gold)
	reset_view()

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mat.vertex_color_use_as_albedo = true
	return mat

func _mount(parent: Node3D, piece: MeshInstance3D, position_from_parent: Vector3, color: Color) -> void:
	piece.material_override = _material(color)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	piece.position = position_from_parent

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color, orient: Basis = Basis.IDENTITY) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	_mount(parent, part, at, color)
	part.basis = orient

func _polar(r: float, angle: float, depth: float) -> Vector3:
	return Vector3(r * cos(angle), r * sin(angle), depth)

func _wedge(surface: SurfaceTool, lo: float, hi: float, a: float, b: float, depth: float, color: Color) -> void:
	surface.set_color(color)
	var p := _polar(lo, a, depth)
	var q := _polar(hi, a, depth)
	var r := _polar(lo, b, depth)
	var s := _polar(hi, b, depth)
	for point: Vector3 in [p, r, q, q, r, s]:
		surface.add_vertex(point)

func _ring(parent: Node3D, outer: float, inner: float, depth: float, color: Color, edges: int) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(edges):
		_wedge(surface,inner,outer,TAU*i/edges,TAU*(i+1)/edges,depth,Color.WHITE)
	var piece := MeshInstance3D.new()
	piece.mesh = surface.commit()
	_mount(parent, piece, Vector3.ZERO, color)

func _pocket_color(i: int) -> Color:
	if i == 0 or i == POCKETS - 1:
		return Color("#186c51")
	return red if i % 2 == 1 else Color("#171321")

func _make_pockets() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(POCKETS):
		var a := STEP * i
		_wedge(surface,WHEEL_RADIUS-16.8,WHEEL_RADIUS-3.3,a+.019,a+STEP-.019,1.13,_pocket_color(i))
		_wedge(surface,WHEEL_RADIUS-17.7,WHEEL_RADIUS-14.9,a+.020,a+STEP-.020,1.22,gold)
		_wedge(surface,WHEEL_RADIUS-16.8,WHEEL_RADIUS-3.3,a-.012,a+.012,1.39,Color("#c29051"))
	var strip := MeshInstance3D.new()
	strip.mesh = surface.commit()
	_mount(rotor, strip, Vector3.ZERO, Color.WHITE)
	var a := STEP * RED_WIN
	var center := _polar(WHEEL_RADIUS-10.1,a+STEP*.5,2.1)
	for piece in [win_glow, winner_rim]:
		var hit := SurfaceTool.new()
		hit.begin(Mesh.PRIMITIVE_TRIANGLES)
		if piece == win_glow:
			_wedge(hit,WHEEL_RADIUS-15.0,WHEEL_RADIUS-4.25,a+.030,a+STEP-.030,2.0,Color.WHITE)
		else:
			for depth_range: Vector2 in [Vector2(WHEEL_RADIUS-16.3,WHEEL_RADIUS-15.0),Vector2(WHEEL_RADIUS-4.4,WHEEL_RADIUS-3.45)]:
				_wedge(hit,depth_range.x,depth_range.y,a+.017,a+STEP-.017,2.22,Color.WHITE)
			_wedge(hit,WHEEL_RADIUS-15.6,WHEEL_RADIUS-4.2,a+.010,a+.027,2.29,Color.WHITE)
			_wedge(hit,WHEEL_RADIUS-15.6,WHEEL_RADIUS-4.2,a+STEP-.027,a+STEP-.010,2.29,Color.WHITE)
		piece.mesh = hit.commit()
		_mount(rotor, piece, Vector3.ZERO, Color("#ff5438") if piece == win_glow else Color("#ffec9a"))
	var jewel := QuadMesh.new()
	jewel.size = Vector2(2.2, 2.2)
	var inset := MeshInstance3D.new()
	inset.mesh = jewel
	_mount(winner_rim,inset,center + Vector3.BACK * .14,Color("#ffd98c"))

func reset_view() -> void:
	hide()
	win_glow.hide()
	winner_rim.hide()

func _anchor(course: Node3D, distance: float, t: float) -> float:
	var lead := distance + NEAR_LEAD
	var timeline: float = course.call("song_time_at", distance)
	var fixed: float = course.call("song_distance_at", timeline - t + REVEAL_ANCHOR)
	fixed += 110.0
	return lerpf(lead, maxf(fixed,distance + 126.0), smoothstep(50.2, LANDED, t))

func _stage(course: Node3D, at: float, side: float) -> Transform3D:
	var width: float = course.call("half_width_at", at)
	var shoulder: Transform3D = course.call("surface_frame", at, side * width)
	var center: Transform3D = course.call("surface_frame", at, 0.0)
	var previous: Transform3D = course.call("surface_frame", at - 150.0, 0.0) if course.call("has_distance", at - 150.0) else center
	var cross := center.basis.x * side
	cross.y = 0.0
	if cross.length_squared() < .1:
		cross = Vector3.RIGHT * side
	cross = cross.normalized()
	var point := shoulder.origin + cross * (WHEEL_RADIUS + SHOULDER_CLEARANCE) + Vector3.UP * 89.0
	var facing := previous.origin - point
	facing.y = 0.0
	var back := facing.normalized() if facing.length_squared() > .1 else Vector3.BACK
	return Transform3D(Basis(Vector3.UP.cross(back), Vector3.UP, back), point)

func _wheel_angle(t: float) -> float:
	var progress := clampf((t - BEGIN) / (LANDED - BEGIN),0.0,1.0)
	var final := TAU * 7.0 + fposmod(WIN_ANGLE - STEP * (RED_WIN + .5),TAU)
	return final * (1.0 - pow(1.0 - progress, 1.56))

func _ball_position(t: float) -> Vector3:
	var fall := smoothstep(DROP, LANDED, t)
	var roll_progress := clampf((t - BEGIN) / (LANDED - BEGIN),0.0,1.0)
	var angle := WIN_ANGLE + TAU * 7.0 * pow(1.0 - roll_progress, 1.21)
	var radius := lerpf(WHEEL_RADIUS - 1.9, WHEEL_RADIUS - 9.8, fall)
	var bounce := sin((clampf(t, DROP, LANDED) - DROP) * 31.0) * (1.0 - fall) * fall * 5.0
	return _polar(radius + bounce, angle, BALL_FACE)

func update_scene(course: Node3D, distance: float, t: float, active: bool) -> void:
	if not active or not is_instance_valid(course) or t < BEGIN or t >= END:
		reset_view()
		return
	var at := _anchor(course,distance,t)
	if not course.call("has_distance",at):
		at = distance + NEAR_LEAD * .6
	if not course.call("has_distance",at):
		reset_view()
		return
	anchor_distance = at
	wheel.global_transform = _stage(course, at, runner_side)
	rotor.rotation.z = _wheel_angle(t)
	ball.position = _ball_position(t)
	var landed := t >= LANDED
	win_glow.visible = landed
	winner_rim.visible = landed
	show()
