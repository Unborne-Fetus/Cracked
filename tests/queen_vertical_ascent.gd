extends SceneTree

const Ascent = preload("res://scripts/queen_ascent.gd")
const Opening = preload("res://scripts/queen_opening.gd")

func _initialize() -> void:
	call_deferred("_audit")

func fail(message: String) -> void:
	printerr("QUEEN ASCENT REGRESSION: " + message)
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
	var soundtrack: Node = game.get("song_level")
	var pre: float = soundtrack.get("pre_roll")
	var duration: float = course.get("song_duration")
	var window := Ascent.window(duration,pre)
	var climb := {}
	var drop := {}
	for section: Dictionary in course.get("song_sections"):
		if section["kind"] == Ascent.WALL:
			climb = section
		elif section["kind"] == Ascent.DROP:
			drop = section
	if climb.is_empty() or drop.is_empty() or not is_equal_approx(float(climb["start"]),window.x) or not is_equal_approx(float(climb["end"]),window.y) or not is_equal_approx(float(drop["start"]),window.y) or not is_equal_approx(float(drop["end"]),window.z):
		fail("No obstacle-free set piece at the 119.61/131.73/139.0 studio cues")
		return
	const DT := 1.0/120.0
	var from := float(window.x)-0.18
	var start_distance: float = course.call("song_distance_at",from)
	course.call("stream",start_distance,float(course.call("song_velocity_at",from)))
	var entry_s: float = course.call("song_distance_at",window.x)
	var entry: Transform3D = course.call("surface_frame",entry_s,0.0,1)
	var entry_world := entry.origin+Vector3(course.get("origin_shift"))
	runner.call("reset_run",course,start_distance)
	var last_world := Vector3(runner.position)+Vector3(course.get("origin_shift"))
	var last_forward: Vector3 = -runner.basis.z
	var crest_world := Vector3.ZERO
	var exit_world := Vector3.ZERO
	var vertical_begin := Vector3.ZERO
	var vertical_end := Vector3.ZERO
	var vertical_frames := 0
	var descending_frames := 0
	var peak_speed := 0.0
	var downhill_start := INF
	var last_eye := Vector3.ZERO
	var mesh_contacts := [false,false]
	game.set("first_person",not OS.get_cmdline_user_args().has("--chase"))
	game.set("run_time",from)
	game.call("_update_camera",1.0)
	for i in range(1,int((window.z+0.15-from)/DT)+1):
		var time := from+float(i)*DT
		var speed: float = course.call("song_velocity_at",time)
		var distance: float = course.call("song_distance_at",time)
		runner.call("tick_song",DT,course,distance,speed,{},time)
		var world := Vector3(runner.position)+Vector3(course.get("origin_shift"))
		var forward: Vector3 = -runner.basis.z
		var section: String = course.call("section_name",distance)
		if not runner.call("is_grounded") or int(runner.get("hits")) != 0 or absf(float(runner.distance)-distance)>0.001:
			fail("Rider left the road, collided, or drifted out of song sync")
			return
		if world.distance_to(last_world) > speed*DT*1.04+0.03 or last_forward.dot(forward)<0.97:
			fail("Rider teleported or snapped at %.3f" % (time-pre))
			return
		if section == Ascent.WALL and forward.y>0.99999:
			vertical_frames += 1
			if vertical_begin == Vector3.ZERO:
				vertical_begin = world
			vertical_end = world
		elif section == Ascent.DROP:
			if forward.y < -0.001:
				downhill_start = minf(downhill_start,time)
			if forward.y < -0.60:
				descending_frames += 1
				peak_speed = maxf(peak_speed,speed)
		if absf(time-window.y)<DT:
			crest_world = world
		if absf(time-window.z)<DT:
			exit_world = world
		game.set("run_time",time)
		game.call("_update_camera",DT)
		var camera: Camera3D = game.get("view_camera")
		var eye := -camera.basis.z
		if not eye.is_finite() or (i>1 and eye.dot(last_eye)<0.86):
			fail("Camera flipped abruptly at %.3f (%f, chase %s, eye %s -> %s)" % [time-pre,eye.dot(last_eye),game.get("loop_camera_ready"),last_eye,eye])
			return
		last_eye = eye
		last_world = world
		last_forward = forward
		if Ascent.is_section(section):
			var chunk: int = course.call("chunk_index_at",distance)
			var data: Dictionary = course.get("chunks")[chunk]
			if not data["layout"].is_empty() or not data["hazards"].is_empty() or not course.call("song_hazard_event",chunk).is_empty():
				fail("Obstacle or gameplay hazard spawned during the set piece")
				return
			var j := 0 if section == Ascent.WALL else 1
			if not mesh_contacts[j] and (forward.y>0.995 if j==0 else forward.y < -0.60):
				var frame: Transform3D = course.call("surface_frame",distance,0.0,1)
				var hit: Dictionary = course.call("loop_mesh_sweep",frame.origin+frame.basis.y,frame.origin-frame.basis.y,true)
				mesh_contacts[j] = not hit.is_empty() and absf(float(hit["s"])-distance)<0.08
	var horizontal_drift := Vector2(vertical_end.x-vertical_begin.x,vertical_end.z-vertical_begin.z).length()
	if vertical_frames<1080 or horizontal_drift>0.25:
		fail("Climb is not straight up for at least 9 seconds (%d frames, %.2f lateral drift)" % [vertical_frames,horizontal_drift])
		return
	if downhill_start-window.y > 0.55:
		fail("Downhill starts too late after the vocal crest: %.3fs" % (downhill_start-window.y))
		return
	if crest_world.y-entry_world.y < 100.0 or descending_frames<220 or peak_speed < float(course.get("song_speed"))*1.7 or absf(exit_world.y-entry_world.y)>4.0 or mesh_contacts.has(false):
		fail("Expected a tall mesh-backed rise, fast steep descent and level-height rejoin; rise=%.1f steep_frames=%d peak=%.2f exit_delta=%.1f contacts=%s" % [crest_world.y-entry_world.y,descending_frames,peak_speed,exit_world.y-entry_world.y,mesh_contacts])
		return
	print("QUEEN ASCENT PASS: %.2fs exactly vertical, %.1fm up, %.1fm/s downhill peak, %.2fm altitude difference on exit; downhill begins %.2fs after vocal cue" % [vertical_frames*DT,crest_world.y-entry_world.y,peak_speed,exit_world.y-entry_world.y,downhill_start-window.y])
	quit(0)
