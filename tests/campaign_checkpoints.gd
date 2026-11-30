extends SceneTree

func _initialize() -> void:
	call_deferred("_audit")

func fail(message: String) -> void:
	printerr("CHECKPOINT REGRESSION: "+message)
	quit(1)

func _audit() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(game)
	await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	var course: Node3D = game.get("course")
	var runner: Node3D = game.get("runner")
	var soundtrack: Node = game.get("song_level")
	var minimap: Control = game.get("minimap")
	minimap.set_process(false)
	minimap.hide()
	course.set("showcase_layout",false)
	for id in range(6,25):
		game.set("mode",id)
		game.call("_restart")
		await process_frame
		var duration: float = soundtrack.get("duration")
		var pre_roll: float = soundtrack.get("pre_roll")
		var checkpoints: Array[float] = []
		for section: Dictionary in course.get("song_sections"):
			if bool(section.get("checkpoint",false)):
				checkpoints.append(float(section["start"]))
		if checkpoints.size()!=3:
			fail("mode %d: expected three checkpoint boundaries" % id)
			return
		var streamed_time := 0.0
		for quarter in range(3):
			var at := pre_roll+duration*float(quarter+1)*0.25
			if absf(checkpoints[quarter]-at)>0.000001:
				fail("mode %d: incorrect checkpoint boundary %d" % [id,quarter+1])
				return
			while streamed_time<at:
				streamed_time=minf(at,streamed_time+8.0)
				course.call("stream",float(course.call("song_distance_at",streamed_time)),float(course.call("song_velocity_at",streamed_time)))
				await process_frame
			var distance := float(course.call("song_distance_at",at))
			var frame: Transform3D = course.call("sample",distance+5.0)
			var absolute_position := frame.origin+Vector3(course.get("origin_shift"))
			var chunk: int = course.call("chunk_index_at",distance+5.0)
			var saved_layout: Array = course.get("chunks")[chunk]["layout"].duplicate(true)
			runner.set("distance",distance)
			runner.set("clean_gates",7+quarter)
			runner.call("sync_pose",course)
			game.set("run_time",at+0.01)
			game.call("_update_chorus_checkpoint")
			if absf(float(game.get("chorus_checkpoint"))-at)>0.000001:
				fail("mode %d: failed to save quarter %d" % [id,quarter+1])
				return
			var later := minf(at+12.0,pre_roll+duration*float(quarter+2)*0.25-0.01)
			var later_distance := float(course.call("song_distance_at",later))
			course.call("stream",later_distance,float(course.call("song_velocity_at",later)))
			await process_frame
			for attempt in range(2):
				game.set("run_finished",true)
				game.call("_retry_run")
				if bool(game.get("run_finished")) or absf(float(game.get("run_time"))-at)>0.01 or absf(float(soundtrack.call("timeline_elapsed"))-at)>0.01 or absf(float(runner.get("distance"))-distance)>0.01 or int(runner.get("clean_gates"))!=7+quarter or absf(float(soundtrack.call("progress"))-float(quarter+1)*0.25)>0.000001:
					fail("mode %d: quarter %d clocks or score differ after retry %d" % [id,quarter+1,attempt])
					return
				var restored: Transform3D = course.call("sample",distance+5.0)
				if (restored.origin+Vector3(course.get("origin_shift"))).distance_to(absolute_position)>0.05 or not restored.basis.is_equal_approx(frame.basis) or course.get("chunks")[chunk]["layout"]!=saved_layout:
					fail("mode %d: quarter %d restored different road or obstacle geometry" % [id,quarter+1])
					return
				course.call("stream",later_distance,float(course.call("song_velocity_at",later)))
				await process_frame
			streamed_time = later
		print("CHECKPOINT PASS mode=%d all three quarters, two retries each, clocks, score, absolute geometry" % id)
	game.queue_free()
	await process_frame
	print("CHECKPOINT PASS: all 19 campaign routes")
	quit(0)

