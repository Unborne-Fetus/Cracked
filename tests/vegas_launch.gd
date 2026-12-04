extends SceneTree

const Vegas = preload("res://scripts/vegas_launch.gd")
const Loop = preload("res://scripts/level_loop.gd")

func _initialize() -> void:
	call_deferred("_audit")

func fail(message: String) -> void:
	printerr("VEGAS LAUNCH REGRESSION: " + message)
	quit(1)

func _audit() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.set("mode",Vegas.MODE)
	game.call("_restart")
	var course: Node3D = game.get("course")
	var runner: Node3D = game.get("runner")
	var song: Node = game.get("song_level")
	var pre: float = song.get("pre_roll")
	var duration: float = course.get("song_duration")
	var mean_speed: float = course.get("song_speed")
	var sections: Array = course.get("song_sections")
	if not song.get("master_matches") or sections[0]["kind"] != Vegas.KIND or not is_equal_approx(float(sections[0]["end"]), pre+Vegas.JOIN):
		fail("Opening drop missing on the real release recording")
		return
	var rides := 0
	var loops := 0
	var checkpoints: Array[float] = []
	for section: Dictionary in sections:
		if section.has("campaign_ride"):
			rides += 1
		if Loop.is_required(str(section["kind"])):
			loops += 1
		if bool(section.get("checkpoint",false)):
			checkpoints.append(float(section["start"]))
	if rides!=3 or loops==0 or checkpoints.size()!=3 or not course.get("song_modifier").is_empty():
		fail("Lost composed rides, mandatory loop/checkpoints, or reenabled a modifier")
		return
	for i in range(3):
		if not is_equal_approx(checkpoints[i],lerpf(pre,duration,0.25*float(i+1))):
			fail("Checkpoint moved")
			return
	if absf(float(course.call("song_distance_at",duration))-(8.0+mean_speed*duration))>0.01:
		fail("Song travel no longer fits the original recording duration")
		return
	var origin_shift: Vector3 = course.get("origin_shift")
	var spawn_pose: Transform3D = course.call("surface_frame",float(runner.distance),0.0,1)
	var start_height := runner.position.y+origin_shift.y
	if (-spawn_pose.basis.z).y > -0.30:
		fail("Rider spawns on a flat start instead of the downhill")
		return
	var sample_distance: float = course.call("song_distance_at",pre+1.5)
	var sample_pose: Transform3D = course.call("surface_frame",sample_distance,0.0,1)
	var physical := PhysicsRayQueryParameters3D.create(sample_pose.origin+sample_pose.basis.y*10.0,sample_pose.origin-sample_pose.basis.y*4.0)
	await physics_frame
	var hit := root.world_3d.direct_space_state.intersect_ray(physical)
	if hit.is_empty() or Vector3(hit["position"]).distance_to(sample_pose.origin)>0.50:
		fail("Native physics ray misses the downhill road")
		return
	const DT := 1.0 / 120.0
	var last_position := Vector3(runner.position)+origin_shift
	var last_forward: Vector3 = -runner.basis.z
	var max_slope := 0.0
	var start_speed: float = course.call("song_velocity_at",pre)
	var peak_speed := 0.0
	var peak_at := 0.0
	var join_tangent := Vector3.ZERO
	var join_height := 0.0
	for i in range(1,ceili((Vegas.JOIN+0.14)/DT)+1):
		var time := pre+float(i)*DT
		var speed: float = course.call("song_velocity_at",time)
		var target: float = course.call("song_distance_at",time)
		runner.call("tick_song",DT,course,target,speed,{},time)
		var world := Vector3(runner.position)+Vector3(course.get("origin_shift"))
		var forward: Vector3 = -runner.basis.z
		if not runner.call("is_grounded") or int(runner.get("hits"))>0 or absf(float(runner.distance)-target)>0.001:
			fail("Rider lost support or the recording sync")
			return
		if world.distance_to(last_position)>speed*DT*1.12+0.08 or forward.dot(last_forward)<0.995:
			fail("Road snapped the rider at %.3fs" % (time-pre))
			return
		if speed>peak_speed:
			peak_speed = speed
			peak_at = time-pre
		max_slope = maxf(max_slope,-forward.y)
		if absf(time-pre-Vegas.JOIN)<DT*0.6:
			join_tangent = forward
			join_height = world.y
		last_position = world
		last_forward = forward
	var vocal_speed: float = course.call("song_velocity_at",pre+6.50)
	if vocal_speed < 1.60*mean_speed:
		fail("Opening accelerates but doesn't carry its momentum to the first vocal: %.3fx" % (vocal_speed/mean_speed))
		return
	if absf(peak_at-Vegas.PEAK)>0.03 or max_slope < 0.84 or peak_speed < 3.25*start_speed or peak_speed < 1.5*mean_speed or absf(join_tangent.y)>0.015 or start_height-join_height<75.0:
		fail("Expected steep acceleration into a musical peak and lower, flat handoff: slope=%f start=%f peak=%f at=%f pitch=%f drop=%f" % [max_slope,start_speed,peak_speed,peak_at,join_tangent.y,start_height-join_height])
		return
	print("VEGAS LAUNCH PASS: %.1f° downhill, %.0fm drop, %.1f× acceleration by %.2fs, clean grounded handoff" % [rad_to_deg(asin(max_slope)),start_height-join_height,peak_speed/start_speed,peak_at])
	quit(0)
