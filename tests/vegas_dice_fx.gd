extends SceneTree
const Dice = preload("res://scripts/vegas_dice_fx.gd")

class ReadableRoad extends Node3D:
	var origin_shift := Vector3.ZERO

	func has_distance(at: float) -> bool:
		return at >= 0.0 and at < 40000.0

	func half_width_at(s: float) -> float:
		return 57.0+7.0*sin(s*.02)

	func surface_frame(at: float, lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY,Vector3(lane,0.0,-at)-origin_shift)

	func song_time_at(at: float) -> float:
		return at/317.0

	func song_distance_at(t: float) -> float:
		return t*317.0

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var course := ReadableRoad.new()
	var fx := Dice.new()
	root.add_child(course)
	root.add_child(fx)
	await process_frame
	var pre := 2.0
	var seed := 7781813
	var show_time := Dice.BEGIN+1.3
	var at := course.song_distance_at(show_time+pre)
	fx.update_scene(course,at,Dice.BEGIN-.02,true,seed)
	if not _expect(not fx.visible,"before cue is quiet"):
		return
	fx.update_scene(course,at,show_time,true,seed)
	if not _expect(fx.visible and fx.active_dice.size()>38 and fx.active_dice.size()<=Dice.MAX_DICE,"enough dice both sides within bounded batch"):
		return
	var left := 0
	var right := 0
	var high := 0
	var low := 0
	for sample: Vector4 in fx.active_dice:
		left += int(sample.y < 0.0)
		right += int(sample.y > 0.0)
		high += int(sample.w > 31.0)
		low += int(sample.w < 6.5)
		if not _expect(sample.z>=Dice.SHOULDER_MIN and sample.z>3.07*sqrt(3.0),"entire die remains outside its shoulder"):
			return
	if not _expect(left>5 and right>5 and high>0 and low>0,"both sides show concurrent falling and rolling"):
		return
	var once := fx.active_dice.duplicate()
	fx.update_scene(course, at,show_time,true,seed+1)
	if not _expect(fx.active_dice != once,"a different run seed changes the layout"):
		return
	fx.update_scene(course,course.song_distance_at(show_time+.17+pre),show_time+.17,true,seed)
	fx.update_scene(course,at,show_time,true,seed)
	if not _expect(fx.active_dice == once,"same run and recording time reconstruct identical state"):
		return
	var birth := course.song_distance_at(Dice.BEGIN+pre)
	var before := fx._state(course,seed,0,3,birth,.99)
	var after := fx._state(course,seed,0,3,birth,1.09)
	var before_pose: Transform3D = before["pose"]
	var after_pose: Transform3D = after["pose"]
	if not _expect(not is_equal_approx(before["at"],after["at"]) and not before_pose.basis.is_equal_approx(after_pose.basis),"rolling offsets and rotation move together"):
		return
	course.origin_shift = Vector3(9.0,11.0,-31000.0)
	var rebased: Transform3D = fx._state(course,seed,0,3,birth,.99)["pose"]
	if not _expect((rebased.origin+course.origin_shift).is_equal_approx(before_pose.origin),"rebase preserves die against its shoulder"):
		return
	var tail := Dice.SPAWN_END+.47
	fx.update_scene(course,course.song_distance_at(tail+pre),tail,true,seed)
	if not _expect(fx.visible and fx.active_dice.size()>10,"existing dice continue during the settle tail"):
		return
	fx.update_scene(course,course.song_distance_at(Dice.END+pre),Dice.END,true,seed)
	if not _expect(not fx.visible and fx.batch.visible_instance_count==0 and fx.find_children("*","CollisionObject3D",true,false).is_empty(),"steps clear at end with no physical bodies"):
		return
	var arrays := fx.batch.mesh.surface_get_arrays(0)
	if not _expect(arrays[Mesh.ARRAY_VERTEX].size()>500,"mesh has separate pip geometry across visible faces"):
		return
	print("VEGAS DICE PASS: bounded bilateral rolls, geometric pips, seed variation, timing, seek, rebase and no collisions passed")
	quit()

func _expect(good: bool, reason: String) -> bool:
	if not good:
		push_error("Vegas dice regression: " + reason)
		quit(1)
	return good
