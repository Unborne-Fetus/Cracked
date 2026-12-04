extends SceneTree
const Dimes = preload("res://scripts/vegas_coins_fx.gd")

class Road extends Node3D:
	var origin_shift := Vector3.ZERO
	func has_distance(at: float) -> bool:
		return at > 0.0 and at < 41200.0

	func half_width_at(_at: float) -> float:
		return 47.0

	func surface_frame(at: float, lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY, Vector3(lane, 0.0, -at)-origin_shift)

	func song_time_at(at: float) -> float:
		return at/315.0

	func song_distance_at(at: float) -> float:
		return at*315.0

func _initialize() -> void:
	call_deferred("_audit")

func _audit() -> void:
	var track := Road.new()
	var fx := Dimes.new()
	root.add_child(track)
	root.add_child(fx)
	await process_frame
	var at := Dimes.BEGIN+.75
	var distance := track.song_distance_at(at+2.0)
	fx.update_scene(track,distance,at,true)
	if not _verify(fx.visible and fx.active_distances.size()>40 and fx.active_distances.size()<=Dimes.MAX_COINS and fx.active_distances.size()==fx.batch.visible_instance_count,"visible bounded fall batch"):
		return
	for landing: float in fx.active_distances:
		if not _verify(landing < distance-Dimes.NEAREST*.94,"every coin's track point is strictly behind the rider"):
			return
	var moving := 0
	var hit := 0
	for height: float in fx.active_heights:
		moving += int(height > 3.0)
		hit += int(height < 1.0)
	if not _verify(moving > 10 and hit > 0,"falling and landing overlap"):
		return
	var expected_distances := fx.active_distances.duplicate()
	var expected_heights := fx.active_heights.duplicate()
	var sample_a := fx._place(track,expected_distances[4],1,4,.6,1.0)
	fx.update_scene(track,track.song_distance_at(at+2.41),at+.41,true)
	track.origin_shift = Vector3(27.0,12.0,-29000.0)
	fx.update_scene(track,distance,at,true)
	var sample_b := fx._place(track,expected_distances[4],1,4,.6,1.0)
	if not _verify(fx.active_distances == expected_distances and fx.active_heights.slice(0, expected_heights.size()) == expected_heights,"rewind produces exact landing points and fall phase"):
		return
	if not _verify((sample_b.origin+track.origin_shift).is_equal_approx(sample_a.origin),"coins follow the physical track after rebasing"):
		return
	fx.update_scene(track,track.song_distance_at(Dimes.SPAWN_END+2.0),Dimes.SPAWN_END,true)
	var terminal := fx.active_distances[0]
	var tail := Dimes.SPAWN_END+.45
	fx.update_scene(track,track.song_distance_at(tail+2.0),tail,true)
	if not _verify(fx.visible and not fx.active_distances.is_empty() and fx.active_distances[0]<=terminal,"late tail lets old drops settle without emitting new coins"):
		return
	fx.update_scene(track,track.song_distance_at(Dimes.END+2.0),Dimes.END,true)
	if not _verify(not fx.visible and fx.batch.visible_instance_count==0 and fx.find_children("*","CollisionObject3D",true,false).is_empty(),"ending clears draw and no colliders were created"):
		return
	print("VEGAS COINS PASS: Vegas dimes: bounded fall/settle, every coin behind rider, deterministic seek/rebase, tail and cue gates passed")
	quit()

func _verify(ok: bool, label: String) -> bool:
	if not ok:
		push_error("Vegas dimes regression: "+label)
		quit(1)
	return ok
