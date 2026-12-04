extends Node3D
## Recording-clock-driven decorations only. No CollisionObjects or course writes.
const STAR_COUNT := 10
const CAR_COUNT := 4
const FLAME_COUNT := 9
const ROCKET_COUNT := 4
const ROCKET_START := 88.45
const ROAD_STEP := 8.0
const ROAD_BEHIND := 3
const ROAD_AHEAD := 33
const ROAD_BLOCK := 4
const EDGE_CLEARANCE := 24.0
var stars: Array[MeshInstance3D] = []
var cars: Array[Node3D] = []
var flames: Array[MeshInstance3D] = []
var ships: Array[Node3D] = []
var ship_flares: Array[MeshInstance3D] = []
var ship_plumes: Array[MeshInstance3D] = []
var road: MeshInstance3D
var road_mesh := ImmediateMesh.new()
var road_material: StandardMaterial3D
var built_row := -1000
var built_extent := -1000
var built_origin := Vector3.ZERO

func _ready() -> void:
	top_level = true
	var star_mesh := _sphere()
	var pearl := _material(Color(0.65, 0.90, 1.0))
	var rose := _material(Color(1.0, 0.36, 0.65))
	for i in range(STAR_COUNT):
		stars.append(_part(self, star_mesh, pearl if i % 3 > 0 else rose, Vector3.ZERO))
	for i in range(CAR_COUNT):
		var color: Color = [Color("#d94544"), Color("#fdca62"), Color("#28bddd"), Color("#7958e5")][i]
		cars.append(_car(color))
	var orange := _material(Color("#f87825"))
	var gold := _material(Color("#ffbc3b"))
	var spark := _material(Color("#fff2ac"))
	for i in range(FLAME_COUNT):
		var flame := _part(self, star_mesh, [orange, gold, spark][i % 3], Vector3.ZERO)
		flame.extra_cull_margin = 1.5
		flames.append(flame)
	for i in range(ROCKET_COUNT):
		ships.append(_spaceship(star_mesh, i, orange, gold))
	road = _part(self, road_mesh, null, Vector3.ZERO)
	road.top_level = true
	road_material = _material(Color.WHITE)
	road_material.vertex_color_use_as_albedo = true
	road_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	reset_view()

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat

func _sphere() -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh

func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position = at
	return part

func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(parent, mesh, mat, at)

func _car(color: Color) -> Node3D:
	var car := Node3D.new()
	add_child(car)
	var paint := _material(color)
	var glass := _material(Color("#20344f"))
	var tire := _material(Color("#101121"))
	var headlamp := _material(Color("#e7f5ff"))
	var brake := _material(Color("#ff324a"))
	_box(car, Vector3(3.2, 0.55, 7.0), Vector3(0.0, 0.92, 0.0), paint)
	_box(car, Vector3(2.15, 0.48, 2.75), Vector3(0.0, 1.40, 0.48), glass)
	_box(car, Vector3(2.38, 0.15, 2.32), Vector3(0.0, 1.71, 0.60), paint)
	_box(car, Vector3(3.2, 0.16, 0.45), Vector3(0.0, 1.55, 2.76), paint)
	for side: float in [-1.0, 1.0]:
		_box(car, Vector3(0.85, 0.24, 0.13), Vector3(side * 1.02, 0.93, -3.53), headlamp)
		_box(car, Vector3(0.85, 0.24, 0.13), Vector3(side * 1.02, 0.93, 3.53), brake)
		for z: float in [-2.28, 2.21]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.65
			wheel.bottom_radius = 0.65
			wheel.height = 0.47
			wheel.radial_segments = 10
			var placed := _part(car, wheel, tire, Vector3(side * 1.55, 0.66, z))
			placed.rotation.z = PI * 0.5
	return car

func _spaceship(sphere: SphereMesh, i: int, hot: Material, bright: Material) -> Node3D:
	# Stylized red-and-cream space-age imagery; silhouette reads from the road.
	var ship := Node3D.new()
	add_child(ship)
	var ceramic := _material(Color("#fff1da"))
	var stripe := _material(Color("#eb4568") if i % 2 == 0 else Color("#715dff"))
	var window := _material(Color("#95efff"))
	var body := CylinderMesh.new()
	body.top_radius = 4.2
	body.bottom_radius = 5.0
	body.height = 20.0
	body.radial_segments = 12
	_part(ship, body, ceramic, Vector3(0.0, 13.0, 0.0))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.0
	nose.bottom_radius = 4.2
	nose.height = 10.0
	nose.radial_segments = 12
	_part(ship, nose, stripe, Vector3(0.0, 28.0, 0.0))
	for side: float in [-1.0, 1.0]:
		_box(ship, Vector3(1.6, 6.0, 6.0), Vector3(side * 4.8, 6.0, 0.0), stripe)
	var glass := _part(ship, sphere, window, Vector3(0.0, 16.5, 4.07))
	glass.scale = Vector3(3.1, 3.1, 1.9)
	ship_plumes.append(_part(ship, sphere, hot, Vector3.ZERO))
	ship_flares.append(_part(ship, sphere, bright, Vector3.ZERO))
	return ship

func reset_view() -> void:
	hide()
	built_row = -1000
	built_extent = -1000

func update_scene(course: Node3D, runner: Node3D, distance: float, recording_time: float, active: bool, shooting_stars: bool, racing: bool, burning: bool, rockets: bool = false) -> void:
	if not active or not (shooting_stars or racing or burning or rockets) or not is_instance_valid(course) or not is_instance_valid(runner):
		reset_view()
		return
	show()
	road.visible = racing
	for i in range(STAR_COUNT):
		var star := stars[i]
		star.hide()
		if not shooting_stars:
			continue
		var phase := fposmod(recording_time * (0.80 + float(i % 5) * 0.09) + float(i) * 0.147, 1.0)
		var ahead := 215.0 + float(i % 5) * 18.0 - phase * 161.0
		var at := distance + ahead
		if not course.call("has_distance", at):
			continue
		var edge := _edge(course, at, -1.0 if i % 2 == 0 else 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		# The full 3D streak stays beyond the track margin, not just its origin.
		var lateral := EDGE_CLEARANCE + 12.0 + phase * 32.0 + float(i % 5) * 8.0
		var point := edge.origin + edge.basis.x * side * lateral + edge.basis.y * (28.0 + float(i % 5) * 7.0 - phase * 14.0)
		var direction := (edge.basis.z * 1.4 + edge.basis.x * side * 0.4 - edge.basis.y * 0.18).normalized()
		var fade := smoothstep(0.0, 0.11, phase) * (1.0 - smoothstep(0.82, 1.0, phase))
		star.global_transform = Transform3D(Basis.looking_at(direction, edge.basis.y).scaled_local(Vector3(0.55, 0.55, 11.0) * maxf(0.01, fade)), point)
		star.show()
	for i in range(CAR_COUNT):
		var car := cars[i]
		car.hide()
		if not racing:
			continue
		var at := distance + 14.0 + float(i / 2) * 40.0 + 10.0 * sin(recording_time * 1.65 + float(i) * 2.4)
		if not course.call("has_distance", at):
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		var shoulder := _edge(course, at, side)
		shoulder.origin += shoulder.basis.x * side * 5.0
		car.global_transform = shoulder
		car.show()
	if racing:
		_update_road(course, distance)
	else:
		built_row = -1000
	for i in range(FLAME_COUNT):
		var flame := flames[i]
		flame.visible = burning
		if not burning:
			continue
		var phase := fposmod(recording_time * (2.3 + float(i % 3) * 0.2) + float(i) / float(FLAME_COUNT), 1.0)
		var spin := float(i) * 2.39996 + recording_time * 9.0
		var radius := 0.42 + phase * 0.78
		var anchor := Vector3(cos(spin) * radius, 0.50 + sin(spin) * radius * 0.42 + phase * 0.82, 0.37 + phase * 2.8)
		var stretch := (1.0 - phase * 0.80) * (1.0 + sin(recording_time * 43.0 + float(i)) * 0.12)
		var basis := runner.global_basis.orthonormalized()
		flame.global_transform = Transform3D((basis * Basis(Vector3.RIGHT, -0.22)).scaled_local(Vector3(0.98, 0.92, 2.85) * stretch), runner.global_position + basis * anchor)

	_update_spaceships(course, distance, recording_time, rockets)

func _update_spaceships(course: Node3D, distance: float, recording_time: float, enabled: bool) -> void:
	for i in range(ROCKET_COUNT):
		var ship := ships[i]
		ship.hide()
		if not enabled:
			continue
		var local := recording_time - ROCKET_START
		var delay: float = [0.05, 0.43, 1.56, 1.98][i]
		var flight := local - delay
		if flight < -0.8 or flight > 2.85:
			continue
		# Fixed launch points along the song route. A rewind or world rebase
		# reconstructs them from the same clock; no accumulating emitter state.
		var course_time: float = course.call("song_time_at", distance)
		var at: float = course.call("song_distance_at", maxf(0.0, course_time - flight))
		at += 284.0
		if not course.call("has_distance", at):
			continue
		var sign_side := -1.0 if i % 2 == 0 else 1.0
		var edge := _edge(course, at, sign_side)
		var outward := edge.basis.x * sign_side
		var lift := maxf(0.0, flight)
		var point := edge.origin + outward * (37.0 + lift * 16.0) + Vector3.UP * (8.0 + lift * 39.0 + lift * lift * 42.0)
		ship.global_transform = Transform3D(Basis.IDENTITY, point)
		ship.show()
		var fire := smoothstep(-0.21, 0.16, flight)
		var pulse := fire * (0.88 + 0.12 * sin(recording_time * 39.0 + float(i)))
		var plume := ship_plumes[i]
		var flare := ship_flares[i]
		plume.visible = fire > 0.001
		flare.visible = plume.visible
		if plume.visible:
			plume.position.y = -10.0 * pulse
			plume.scale = Vector3(3.7, 28.0, 3.7) * pulse
			flare.position.y = -4.0 * pulse
			flare.scale = Vector3(2.4, 14.0, 2.4) * pulse

func _edge(course: Node3D, at: float, side: float) -> Transform3D:
	var half: float = course.call("half_width_at", at)
	return course.call("surface_frame", at, half * side)

func _road_point(course: Node3D, at: float, side: float, across_edge: float) -> Vector3:
	var half: float = course.call("half_width_at", at)
	var lane := side * minf(half, half + across_edge)
	var frame: Transform3D = course.call("surface_frame", at, lane)
	return frame.origin + frame.basis.x * side * maxf(0.0, across_edge) + frame.basis.y * 0.19

func _ribbon(course: Node3D, a: float, b: float, side: float, lo: float, hi: float, color: Color) -> void:
	var p := _road_point(course, a, side, lo)
	var q := _road_point(course, a, side, hi)
	var r := _road_point(course, b, side, lo)
	var s := _road_point(course, b, side, hi)
	for vertex: Vector3 in [p, q, r, q, s, r]:
		road_mesh.surface_set_color(color)
		road_mesh.surface_add_vertex(vertex)

func _update_road(course: Node3D, distance: float) -> void:
	# Regenerate the bounded road ribbon in blocks, not every render frame.
	var row := floori(distance / (ROAD_STEP * ROAD_BLOCK)) * ROAD_BLOCK
	var origin: Vector3 = course.get("origin_shift")
	var extent := row + ROAD_AHEAD
	while extent > row and not course.call("has_distance", extent * ROAD_STEP):
		extent -= 1
	if row == built_row and extent == built_extent:
		road.global_position = built_origin - origin
		return
	built_row = row
	built_extent = extent
	built_origin = origin
	road.global_position = Vector3.ZERO
	road_mesh.clear_surfaces()
	var start := maxi(0, row - ROAD_BEHIND)
	if extent <= start:
		return
	var started := false
	for x in range(start, extent):
		var a := float(x) * ROAD_STEP
		var b := a + ROAD_STEP
		if not course.call("has_distance", a) or not course.call("has_distance", b):
			continue
		if not started:
			road_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, road_material)
			started = true
		for side: float in [-1.0, 1.0]:
			_ribbon(course, a, b, side, 0.0, 9.8, Color("#292e46"))
			_ribbon(course, a, b, side, -1.45, -0.90, Color("#f4f4ec"))
			var red := Color("#e95557")
			var white := Color("#f4f4ec")
			_ribbon(course, a, b, side, -0.86, -0.46, red if x % 2 == 0 else white)
			_ribbon(course, a, b, side, -0.46, -0.06, white if x % 2 == 0 else red)
			_ribbon(course, a, b, side, 9.1, 9.7, Color("#b6ccde"))
			if x % 2 == 0:
				_ribbon(course, a + 0.6, b - 0.6, side, 4.85, 5.15, Color("#e6b850"))
	if started:
		road_mesh.surface_end()
	else:
		built_row = -1000
