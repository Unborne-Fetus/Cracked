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
		var at := -1.0
		for cue: Dictionary in course.get("song_cues"):
			if bool(cue.get("checkpoint",false)) and float(cue["time"])>float(course.get("song_intro_duration"))+1.0:
				at = float(cue["time"])
				break
		if at < 0.0:
			fail("mode %d: no usable checkpoint" % id)
			return
		var elapsed := 0.0
		while elapsed<at:
			elapsed=minf(at,elapsed+8.0)
			course.call("stream",float(course.call("song_distance_at",elapsed)),float(course.call("song_velocity_at",elapsed)))
			await process_frame
		var distance := float(course.call("song_distance_at",at))
		var frame: Transform3D = course.call("sample",distance+5.0)
		var absolute_position := frame.origin+Vector3(course.get("origin_shift"))
		var chunk: int = course.call("chunk_index_at",distance+5.0)
		var saved_layout: Array = course.get("chunks")[chunk]["layout"].duplicate(true)
		runner.set("distance",distance)
		runner.set("clean_gates",7)
		runner.call("sync_pose",course)
		game.set("run_time",at+0.01)
		game.call("_update_chorus_checkpoint")
		var later := minf(at+24.0,float(course.get("song_duration"))-0.01)
		var later_distance := float(course.call("song_distance_at",later))
		course.call("stream",later_distance,float(course.call("song_velocity_at",later)))
		await process_frame
		for attempt in range(2):
			game.set("run_finished",true)
			game.call("_retry_run")
			if bool(game.get("run_finished")) or absf(float(game.get("run_time"))-at)>0.01 or absf(float(soundtrack.call("timeline_elapsed"))-at)>0.01 or absf(float(runner.get("distance"))-distance)>0.01 or int(runner.get("clean_gates"))!=7:
				fail("mode %d: clocks or score differ after retry %d" % [id,attempt])
				return
			var restored: Transform3D = course.call("sample",distance+5.0)
			if (restored.origin+Vector3(course.get("origin_shift"))).distance_to(absolute_position)>0.05 or not restored.basis.is_equal_approx(frame.basis) or course.get("chunks")[chunk]["layout"]!=saved_layout:
				fail("mode %d: checkpoint restored different road or obstacle geometry" % id)
				return
			course.call("stream",later_distance,float(course.call("song_velocity_at",later)))
			await process_frame
		print("CHECKPOINT PASS mode=%d time=%.3f two retries, clocks, score, absolute geometry" % [id,at])
	game.queue_free()
	await process_frame
	print("CHECKPOINT PASS: all 19 campaign routes")
	quit(0)

