extends SceneTree

const Loop = preload("res://scripts/queen_loop.gd")
const Opening = preload("res://scripts/queen_opening.gd")

func _initialize() -> void:
	call_deferred("_audit")

func fail(message: String) -> void:
	printerr("QUEEN LOOP REGRESSION: " + message)
	quit(1)

func _audit() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.set("mode",Opening.MODE)
	game.call("_restart")
	var course: Node3D = game.get("course")
	var runner: Node3D = game.get("runner")
	var recording: Node = game.get("song_level")
	var sections: Array = course.get("song_sections")
	var pre: float = recording.get("pre_roll")
	var duration: float = course.get("song_duration")
	var scale := Opening.scale(duration,pre)
	var entry := pre + Loop.ENTRY * scale
	var exit := pre + Loop.EXIT * scale
	var count := 0
	for section: Dictionary in sections:
		if section["kind"] == Loop.KIND:
			count += 1
			if absf(float(section["start"])-entry) > 0.0001 or absf(float(section["end"])-exit) > 0.0001:
				fail("Set piece not at recording-local cue")
				return
	if count != 1:
		fail("Expected exactly one Queen vertical loop")
		return
	# Sample the actual rider, not just the generated spline: position,
	# grounded contact, and camera must all survive inversion and exit.
	const DT := 1.0 / 120.0
	var initial := entry - 0.25
	var start_s: float = course.call("song_distance_at",initial)
	course.call("stream",start_s,float(course.call("song_velocity_at",initial)))
	runner.call("reset_run",course,start_s)
	var reference: Transform3D = course.call("surface_frame",float(course.call("song_distance_at",entry)),0.0,1)
	var last_phase := 0.0
	var rotation := 0.0
	var last_pos := Vector3(runner.position) + Vector3(course.get("origin_shift"))
	var last_up := Vector3(runner.basis.y)
	var last_eye := Vector3.ZERO
	var inversion := false
	var mesh_verified := false
	for i in range(int((exit + 0.25 - initial) / DT) + 1):
		var time := initial + float(i) * DT
		var distance: float = course.call("song_distance_at",time)
		var velocity: float = course.call("song_velocity_at",time)
		runner.call("tick_song",DT,course,distance,velocity,{},time)
		var world: Vector3 = Vector3(runner.position) + Vector3(course.get("origin_shift"))
		var up: Vector3 = runner.basis.y
		if not runner.call("is_grounded") or int(runner.get("hits")) != 0 or absf(float(runner.distance)-distance) > 0.001:
			fail("Rider lost contact, hit an obstacle, or broke audio-clock progress")
			return
		if world.distance_to(last_pos) > velocity * DT * 1.12 or up.dot(last_up) < 0.975:
			fail("Discontinuous rider position or normal at %.3fs" % (time-pre))
			return
		last_pos = world
		last_up = up
		game.set("first_person",true)
		game.set("run_time",time)
		game.call("_update_camera",DT)
		var camera: Camera3D = game.get("view_camera")
		var eye := camera.basis.y
		if i > 0 and eye.dot(last_eye) < 0.975:
			fail("Cockpit flipped abruptly at %.3fs" % (time-pre))
			return
		last_eye = eye
		if time >= entry and time <= exit:
			var forward: Vector3 = -runner.basis.z
			var phase := atan2(forward.dot(reference.basis.y),forward.dot(-reference.basis.z))
			rotation += wrapf(phase - last_phase,-PI,PI)
			last_phase = phase
			if up.dot(Vector3.UP) < -0.985 and eye.dot(up) > 0.90:
				inversion = true
				if not mesh_verified:
					var frame: Transform3D = course.call("surface_frame",distance,0.0,1)
					var hit: Dictionary = course.call("loop_mesh_sweep",frame.origin+frame.basis.y,frame.origin-frame.basis.y,true)
					mesh_verified = not hit.is_empty() and absf(float(hit["s"])-distance) < 0.06
	if absf(rotation - TAU) > 0.01 or not inversion or not mesh_verified or last_up.dot(Vector3.UP) < 0.89:
		fail("Missing complete inversion or upright exit: %f %s %f" % [rotation,inversion,last_up.dot(Vector3.UP)])
		return
	print("QUEEN LOOP PASS: real rider traces a full 360°, stays on the rendered road and recording clock, and exits upright")
	quit(0)
