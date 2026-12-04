extends SceneTree
const Fire = preload("res://scripts/queen_track_fire.gd")

class FlatCourse extends Node3D:
	var origin_shift := Vector3.ZERO

	func has_distance(at: float) -> bool:
		return at >= 0.0 and at < 1500.0

	func half_width_at(at: float) -> float:
		return 50.0 + sin(at * 0.015) * 9.0

	func surface_frame(at: float, lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY, Vector3(lane, 0.0, -at) - origin_shift)

func _initialize() -> void:
	call_deferred("_audit")

func _audit() -> void:
	var course := FlatCourse.new()
	var fx := Fire.new()
	root.add_child(course)
	root.add_child(fx)
	await process_frame
	fx.update_scene(course, 510.0, Fire.BEGIN, true)
	if not _expect(fx.visible and is_zero_approx(fx.fire_material.get_shader_parameter("cue_fade")), "start boundary fade"):
		return
	fx.update_scene(course, 510.0, Fire.BEGIN + 0.5, true)
	if not _expect(fx.batch.visible_instance_count == Fire.ROW_COUNT * 2, "bounded rows cover both sides"):
		return
	if not _expect(fx.road_mesh.get_surface_count() == 1, "warm road lighting rendered separately"):
		return
	var initial: Transform3D = fx._jet_frame(fx.row_frames[fx.window_start][0], 0, fx.mapped_origin)
	var other: Transform3D = fx._jet_frame(fx.row_frames[fx.window_start][1], 1, fx.mapped_origin)
	var row := 510.0 - Fire.ROWS_BEHIND * Fire.ROW_GAP
	var left_cue := fx._jet_style(fx.window_start, 0)
	var right_cue := fx._jet_style(fx.window_start, 1)
	if not _expect(initial.origin.x < -course.half_width_at(row) and other.origin.x > course.half_width_at(row), "emitter cores are outside both road edges"):
		return
	if not _expect(is_equal_approx(left_cue.r, right_cue.r) and left_cue.g < right_cue.g, "each pair shares phase and has opposite outward fan direction"):
		return
	course.origin_shift = Vector3(16.0, 0.0, -410.0)
	fx.update_scene(course, 510.0, Fire.BEGIN + 0.5, true)
	if not _expect((fx.global_position + fx._jet_frame(fx.row_frames[fx.window_start][0], 0, fx.mapped_origin).origin + course.origin_shift).is_equal_approx(initial.origin), "same draw window follows world rebases"):
		return
	fx.update_scene(course, 527.0, Fire.BEGIN + 0.8, true)
	fx.update_scene(course, 510.0, Fire.BEGIN + 0.5, true)
	if not _expect((fx.global_position + fx._jet_frame(fx.row_frames[fx.window_start][0], 0, fx.mapped_origin).origin + course.origin_shift).is_equal_approx(initial.origin), "seek reconstructs the same absolute positions"):
		return
	if not _expect(is_equal_approx(fx.fire_material.get_shader_parameter("track_time"), 0.5), "seek reconstructs the same flame phase"):
		return
	fx.update_scene(course, 1497.0, Fire.END, true)
	if not _expect(fx.batch.visible_instance_count <= Fire.ROW_COUNT * 2 and is_zero_approx(fx.fire_material.get_shader_parameter("cue_fade")), "end boundary fade and partial stream"):
		return
	fx.update_scene(course, 1497.0, Fire.END, false)
	if not _expect(not fx.is_visible_in_tree() and fx.row_frames.is_empty() and fx.find_children("*", "CollisionObject3D", true, false).is_empty(), "no active geometry on reset and no collision objects"):
		return
	print("QUEEN TRACK FIRE PASS: paired edges, bounded batching, road glow, rebase, seeks, and gating")
	quit()

func _expect(condition: bool, case: String) -> bool:
	if not condition:
		printerr("QUEEN TRACK FIRE REGRESSION: ", case)
		quit(1)
	return condition
