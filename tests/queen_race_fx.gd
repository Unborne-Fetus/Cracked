extends SceneTree
const QueenFX = preload("res://scripts/queen_race_fx.gd")

class FlatCourse extends Node3D:
	var origin_shift := Vector3.ZERO
	func has_distance(at: float) -> bool:
		return at >= 0.0 and at < 20000.0
	func half_width_at(_at: float) -> float:
		return 20.0
	func surface_frame(at: float, lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY, Vector3(lane, 0.0, -at) - origin_shift)
	func song_time_at(at: float) -> float:
		return at / 100.0
	func song_distance_at(at: float) -> float:
		return at * 100.0

func _initialize() -> void:
	call_deferred("_audit")

func fail(message: String) -> void:
	printerr("QUEEN RACE FX REGRESSION: ", message)
	quit(1)

func _audit() -> void:
	var course := FlatCourse.new()
	var rider := Node3D.new()
	var fx := QueenFX.new()
	root.add_child(course)
	root.add_child(rider)
	root.add_child(fx)
	await process_frame
	rider.position = Vector3(17.0, 22.0, -101.0)
	fx.update_scene(course, rider, 101.0, 41.0, true, true, true, true)
	if not fx.visible or not fx.road.visible or fx.road_mesh.get_surface_count() != 1:
		fail("active cues must draw the race road")
		return
	var star_left := 0
	var star_right := 0
	for star in fx.stars:
		if not star.visible or absf(star.global_position.x) < 20.0 + QueenFX.EDGE_CLEARANCE:
			fail("a shooting star was not safely beyond its edge")
			return
		if star.global_position.x < 0.0:
			star_left += 1
		else:
			star_right += 1
	if star_left != star_right or star_left == 0:
		fail("stars must be balanced on both sides")
		return
	var original: Vector3 = fx.stars[1].global_position
	fx.update_scene(course, rider, 101.0, 41.07, true, true, true, true)
	if fx.stars[1].global_position.is_equal_approx(original):
		fail("star must travel according to recording time")
		return
	for car in fx.cars:
		if not car.visible or absf(car.global_position.x) < 23.0 or car.global_position.z >= -101.0:
			fail("race cars must pace ahead on shoulders outside the playable road")
			return
	var first_flame: Vector3 = fx.flames[0].global_position
	rider.position += Vector3(8.0, 5.0, 1.0)
	fx.update_scene(course, rider, 101.0, 41.07, true, true, true, true)
	if not fx.flames[0].global_position.is_equal_approx(first_flame + Vector3(8.0, 5.0, 1.0)):
		fail("flame must be spatially attached to the rider")
		return
	course.origin_shift = Vector3(0.0, 0.0, -99.0)
	fx.update_scene(course, rider, 101.0, 41.07, true, false, true, false)
	if not fx.road.global_position.is_equal_approx(-course.origin_shift):
		fail("cached stripe visuals must follow course rebases")
		return
	if fx.stars[0].visible or fx.flames[0].visible:
		fail("inactive sub-cues must hide")
		return
	fx.update_scene(course, rider, 101.0, 41.08, false, true, true, true)
	if fx.visible or fx.road.is_visible_in_tree():
		fail("pause or other-track gate must hide all FX")
		return
	# Two pairs lift off from fixed points. Advance the player at 100 units
	# per second to verify the world launch point does not follow the rider.
	var launch := QueenFX.ROCKET_START
	fx.update_scene(course, rider, 1000.0, launch, true, false, false, false, true)
	var first_ship: Vector3 = fx.ships[0].global_position
	if not fx.ships[0].is_visible_in_tree() or not fx.ships[1].is_visible_in_tree() or fx.ships[2].is_visible_in_tree():
		fail("opening pair should stage before the later launch")
		return
	if first_ship.x >= -50.0 or fx.ships[1].global_position.x <= 50.0:
		fail("the staged spacecraft must be clearly outside both track edges")
		return
	fx.update_scene(course, rider, 1060.0, launch + 0.6, true, false, false, false, true)
	if fx.ships[0].global_position.y < first_ship.y + 20.0 or not is_equal_approx(fx.ships[0].global_position.z, first_ship.z):
		fail("spacecraft should rise from a fixed anchor on the recording clock")
		return
	if not fx.ship_plumes[0].is_visible_in_tree() or not fx.ship_flares[1].is_visible_in_tree():
		fail("takeoff should light both exhaust colors")
		return
	fx.update_scene(course, rider, 1220.0, launch + 2.2, true, false, false, false, true)
	if not fx.ships[2].is_visible_in_tree() or not fx.ships[3].is_visible_in_tree():
		fail("both later launches must be visible")
		return
	fx.reset_view()
	if fx.ships[2].is_visible_in_tree() or fx.ship_plumes[1].is_visible_in_tree():
		fail("reset should hide rockets and exhaust")
		return
	fx.update_scene(course, rider, 1000.0, launch, true, false, false, false, true)
	if not fx.ships[0].global_position.is_equal_approx(first_ship):
		fail("rewind must reconstruct the same launch stage")
		return
	for node in fx.find_children("*", "CollisionObject3D", true, false):
		fail("effect spawned a collider: " + node.name)
		return
	print("QUEEN RACE FX PASS: star clearance, shoulders, rider fire, rebasing, gating and spaceship takeoffs")
	quit()
