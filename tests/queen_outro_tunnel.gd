extends SceneTree

const Outro = preload("res://scripts/queen_outro.gd")
const Opening = preload("res://scripts/queen_opening.gd")

func _initialize() -> void:
	call_deferred("_audit")

func fail(message: String) -> void:
	printerr("QUEEN OUTRO REGRESSION: "+message)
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
	var opener: Node = game.get("queen_opening_fx")
	var pre: float = soundtrack.get("pre_roll")
	var duration: float = course.get("song_duration")
	var scale := Opening.scale(duration,pre)
	var flat := pre+Outro.FLAT_START*scale
	var entry := pre+Outro.TUNNEL_START*scale
	var closed := pre+Outro.TUNNEL_CLOSED*scale
	var sections: Array = course.get("song_sections")
	if not is_equal_approx(float(sections[-1]["start"]),entry) or float(sections[-1]["end"]) != duration or sections[-1]["kind"] != Outro.TUNNEL or not is_equal_approx(float(sections[-2]["start"]),flat) or sections[-2]["kind"] != Outro.FLAT:
		fail("Outro runway and tunnel don't cover the correct music cues through finish")
		return
	var start: float = course.call("song_distance_at",flat+0.01)
	course.call("stream",start,float(course.call("song_velocity_at",flat)))
	runner.call("reset_run",course,start)
	runner.set("lane",40.0)
	runner.call("sync_pose",course)
	game.set("first_person",false)
	game.set("run_time",flat)
	game.call("_update_camera",1.0)
	var last_position := Vector3(runner.position)+Vector3(course.get("origin_shift"))
	var last_lane := float(runner.get("lane"))
	var last_forward: Vector3 = -runner.basis.z
	var wall_seen := false
	var dim_seen := false
	var narrow_seen := false
	var peak_lane_step := 0.0
	var previous_chunk := -1
	const DT := 1.0/60.0
	for i in range(1,ceili((duration-flat)/DT)+1):
		var time := minf(duration,flat+i*DT)
		var speed: float = course.call("song_velocity_at",time)
		var distance: float = course.call("song_distance_at",time)
		runner.call("tick_song",DT,course,distance,speed,{},time)
		var position := Vector3(runner.position)+Vector3(course.get("origin_shift"))
		var lane := float(runner.get("lane"))
		var width: float = course.call("half_width_at",distance)
		var forward: Vector3 = -runner.basis.z
		if not runner.call("is_grounded") or int(runner.get("hits"))!=0 or absf(float(runner.distance)-distance)>0.001:
			fail("Runner detached, hit something or broke song sync")
			return
		if absf(position.y-last_position.y)>0.005 or absf(forward.y)>0.0001 or last_forward.dot(forward)<0.9999:
			fail("Road not continuously flat through the ending")
			return
		var chunk: int = course.call("chunk_index_at",distance)
		if chunk != previous_chunk:
			var data: Dictionary = course.get("chunks")[chunk]
			if not data["hazards"].is_empty() or not data["layout"].is_empty() or not course.call("song_hazard_event",chunk).is_empty():
				fail("Unexpected ending hazard")
				return
			var shell: MeshInstance3D = data["node"].get_node_or_null("QueenOutroTunnel")
			wall_seen = wall_seen or (shell != null and shell.mesh.get_aabb().size.y>6.0)
		previous_chunk = chunk
		var local := Opening.local_time(time,duration,pre)
		if time >= closed:
			narrow_seen = true
			if absf(width-Opening.road_half_width(0.0))>0.01:
				fail("Tunnel never became as narrow as the opening")
				return
		if absf(lane)>width-0.98:
			fail("Rider slipped outside the narrowing road")
			return
		game.set("run_time",time)
		game.call("_update_camera",DT)
		game.call("_update_queen_opening")
		if local >= Outro.TUNNEL_CLOSED+0.1:
			var material: ShaderMaterial = opener.get("lighting_material")
			var ambient: float = material.get_shader_parameter("ambient_level")
			var camera: Camera3D = game.get("view_camera")
			var camera_s: float = game.get("camera_track_s")
			var camera_frame: Transform3D = course.call("sample",camera_s)
			var offset := camera_frame.basis.inverse()*(camera.position-camera_frame.origin)
			dim_seen = dim_seen or (opener.get("curtain").visible and ambient<0.5 and not opener.get("video_visible"))
			if absf(offset.x)>width or offset.y>Opening.roof_height(0.0):
				fail("Camera moved outside the enclosed tunnel")
				return
		peak_lane_step = maxf(peak_lane_step,absf(last_lane-lane))
		last_lane = lane
		last_position = position
		last_forward = forward
	var finish: float = course.call("song_distance_at",duration)
	if course.call("section_name",finish+3.0) != Outro.TUNNEL or not wall_seen or not narrow_seen or not dim_seen or peak_lane_step > 0.40:
		fail("Missing lit tunnel geometry, safe taper, or covered lookahead (lane step %.3f)" % peak_lane_step)
		return
	print("QUEEN OUTRO PASS: flat obstacle-free finish, gradual %.2fm-wide dim tunnel, safe edge and camera through completion" % (2.0*Opening.road_half_width(0.0)))
	quit(0)
