extends SceneTree
const VegasFire = preload("res://scripts/vegas_fire_fx.gd")

class TestTrack extends Node3D:
	var origin_shift := Vector3.ZERO

	func has_distance(at: float) -> bool:
		return at >= 0.0 and at < 1490.0

	func half_width_at(at: float) -> float:
		return 51.0 + sin(at * .015) * 8.0

	func surface_frame(at: float, lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY, Vector3(lane, 0.0, -at) - origin_shift)

func _initialize() -> void:
	call_deferred("_audit")

func _audit() -> void:
	var course := TestTrack.new()
	var fx := VegasFire.new()
	root.add_child(course)
	root.add_child(fx)
	await process_frame
	var distance := 542.0
	fx.update_scene(course, distance, VegasFire.BEGIN - .05, true)
	if not _verify(not fx.is_visible_in_tree(), "no visible mound before the lyric"):
		return
	fx.update_scene(course, distance, VegasFire.BEGIN + .09, true)
	if not _verify(fx.cue_fade > 0.0 and fx.cue_fade < 1.0, "gentle onset"):
		return
	fx.update_scene(course, distance, VegasFire.BEGIN + .5, true)
	var row := fx.first_row
	var left: Vector3 = fx.row_cache[row][0].origin
	var right: Vector3 = fx.row_cache[row][1].origin
	var width := course.half_width_at(fx._at(row))
	if not _verify(absf(left.x)-fx.FIRE_WIDTH*.5 > width and right.x-fx.FIRE_WIDTH*.5 > width, "full mounds clear both shoulders"):
		return
	if not _verify(fx.beds.visible_instance_count == VegasFire.MOUNDS and fx.fire.visible_instance_count == VegasFire.MOUNDS * 2 and fx.coals.visible_instance_count == VegasFire.MOUNDS * VegasFire.ROCK_COUNT, "bounded double-side batch"):
		return
	if not _verify(fx.FIRE_HEIGHT * 1.04 < fx.FIRE_WIDTH * .56, "low wide field fire, not tall jets"):
		return
	course.origin_shift = Vector3(22.0, 3.0, -512.0)
	fx.update_scene(course, distance, VegasFire.BEGIN + .5, true)
	if not _verify((fx.global_position + course.origin_shift).is_zero_approx(), "same draw window follows a world rebasing"):
		return
	fx.update_scene(course, distance + fx.GAP * 3.0, VegasFire.BEGIN + .72, true)
	fx.update_scene(course, distance, VegasFire.BEGIN + .5, true)
	if not _verify(fx.row_cache[row][0].origin.is_equal_approx(left) and is_equal_approx(fx.fire_material.get_shader_parameter("music_time"), .5), "seek reconstructs identical scene and shader phase"):
		return
	fx.update_scene(course, distance, VegasFire.END - .10, true)
	if not _verify(fx.cue_fade < .65 and fx.cue_fade > 0.0, "fades before the next lyric"):
		return
	fx.update_scene(course, distance, VegasFire.END, true)
	if not _verify(not fx.is_visible_in_tree() and fx.row_cache.is_empty() and fx.find_children("*","CollisionObject3D",true,false).is_empty(), "complete cleanup and no collision nodes"):
		return
	print("VEGAS FIRE PASS: low shoulders, bounded scenes, rebase, seeks, clock and fade passed")
	quit()

func _verify(value: bool, detail: String) -> bool:
	if not value:
		push_error("Vegas mound fire regression: "+detail)
		quit(1)
	return value
