extends SceneTree
const FX = preload("res://scripts/vegas_slots_fx.gd")

class DemoCourse extends Node3D:
	var origin_shift := Vector3.ZERO
	var peak := 11000.0
	var pre := 1.57
	func song_time_at(at: float) -> float:
		return at/100.0+pre
	func song_distance_at(t: float) -> float:
		return (t-pre)*100.0
	func has_distance(d: float) -> bool:
		return d > 0.0 and d < peak
	func half_width_at(_d: float) -> float:
		return 61.0
	func surface_frame(d: float,lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY,Vector3(lane,7.0,-d)-origin_shift)

func _initialize() -> void:
	call_deferred("_run")

func _digits(fx: Node3D,side: int) -> String:
	var text := ""
	for j in range(3):
		text += fx.reels[side][j][1].text
	return text

func _run() -> void:
	var route := DemoCourse.new()
	root.add_child(route)
	var fx := FX.new()
	root.add_child(fx)
	fx.update_scene(route,5240.0,52.4,true,true)
	assert(not fx.visible)
	fx.update_scene(route,5310.0,53.1,true,true)
	assert(fx.visible and fx.results[0].text=="ROLLING" and fx.results[1].text=="ROLLING")
	var previous := fx.machines[0].global_position
	var first := [_digits(fx,0),_digits(fx,1)]
	fx.update_scene(route,5354.0,53.54,true,true)
	assert(first != [_digits(fx,0),_digits(fx,1)],"reel digits visibly change before landing")
	assert(fx.machines[0].global_position.is_equal_approx(previous),"slots remain fixed to track during approach")
	# Verify even the extremal corners of every 3D prop stay outside the
	# drivable width. Labels sit well within the frame's lateral span.
	for i in range(2):
		var side := -1.0 if i==0 else 1.0
		for node: Node in fx.machines[i].get_children():
			if not node is MeshInstance3D:
				continue
			var shape := node as MeshInstance3D
			var bounds := shape.get_aabb()
			for endpoint in range(8):
				var world := shape.global_transform*bounds.get_endpoint(endpoint)
				assert(world.x*side > route.half_width_at(0.0))
	fx.update_scene(route,5460.0,54.60,true,true)
	assert(FX._digit_pose(54.60,0,0,7).z>0.5 and FX._digit_pose(54.60,0,1,7).z<0.5,"stop the reels individually")
	fx.update_scene(route,5540.0,55.40,true,true)
	assert(_digits(fx,0)=="777" and _digits(fx,1)=="666")
	assert(fx.results[0].text=="JACKPOT" and fx.results[1].text=="BUST")
	route.origin_shift=Vector3(85.0,17.0,-251.0)
	fx.update_scene(route,5539.0,55.39,true,false)
	assert(_digits(fx,0)=="666" and _digits(fx,1)=="777","sides follow remembered run result")
	assert((fx.machines[0].global_position+route.origin_shift).is_equal_approx(previous))
	fx.update_scene(route,5310.0,53.1,true,true)
	assert(first == [_digits(fx,0),_digits(fx,1)],"seek reconstructs deterministic spin")
	fx.update_scene(route,5750.0,57.5,true,true)
	assert(not fx.visible and fx.find_children("*","CollisionObject3D",true,false).is_empty())
	print("VEGAS SLOTS PASS: giant off-road cabinet pair, animated reels, staggered 777 and 666, run side, rebase, and rewind")
	quit()
