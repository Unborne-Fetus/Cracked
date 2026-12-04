extends SceneTree

const Loop = preload("res://scripts/level_loop.gd")

func _initialize() -> void:
	call_deferred("_audit")

func fail(message: String) -> void:
	printerr("REQUIRED LOOP REGRESSION: " + message)
	quit(1)

func _audit() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	# The tutorial had no authored loop: check the fallback using its real
	# audio-distance curve and the actual rider on both sides of the ribbon.
	game.set("mode",25)
	game.call("_restart")
	var course: Node3D = game.get("course")
	var runner: Node3D = game.get("runner")
	var selected: Dictionary = {}
	for section: Dictionary in course.get("song_sections"):
		if section["kind"] == Loop.KIND:
			selected = section
			break
	if selected.is_empty():
		fail("Tutorial must include a loop")
		return
	var start := float(selected["start"])
	var finish := float(selected["end"])
	var start_s: float = course.call("song_distance_at",start)
	var finish_s: float = course.call("song_distance_at",finish)
	course.call("stream",start_s+0.01)
	var half_width: float = course.call("half_width_at",(start_s+finish_s)*0.5)
	await process_frame
	for lane: float in [-half_width + 2.0,0.0,half_width - 2.0]:
		runner.call("reset_run",course,start_s+0.01)
		runner.set("lane",lane)
		runner.call("sync_pose",course)
		var inverted := false
		for i in range(1,241):
			var t := lerpf(start,finish,float(i)/240.0)
			var at: float = course.call("song_distance_at",t)
			var velocity: float = course.call("song_velocity_at",t)
			runner.call("tick_song",(finish-start)/240.0,course,at,velocity,{},t)
			if not runner.call("is_grounded") or int(runner.get("hits")) != 0:
				fail("Lane %s lost contact or accrued damage" % lane)
				return
			if Vector3(runner.basis.y).dot(Vector3.UP) < -0.985:
				inverted = true
			if absf(float(runner.lane)-lane) > 0.01:
				fail("Lane %s was moved to a bypass or forced to one side" % lane)
				return
		if not inverted or Vector3(runner.basis.y).dot(Vector3.UP)<0.985:
			fail("Lane %s did not invert then rejoin the upright road" % lane)
			return
	var left: Transform3D = course.call("_loop_frame",Transform3D.IDENTITY,96.0,-30.0,280.0)
	var right: Transform3D = course.call("_loop_frame",Transform3D.IDENTITY,96.0,30.0,280.0)
	if left.basis.y.y > -0.5 or right.basis.y.y < 0.8:
		fail("Endless no longer has independent loop and bypass routes")
		return
	print("REQUIRED LOOP PASS: mandatory tutorial inversion in left, center, and right lanes; Endless bypass intact")
	quit(0)
