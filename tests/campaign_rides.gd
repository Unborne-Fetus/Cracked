extends SceneTree
const Song = preload("res://scripts/song_level.gd")
const Score = preload("res://scripts/campaign_show_score.gd")
const Choreo = preload("res://scripts/song_choreography.gd")
const Chart = preload("res://scripts/song_cue_chart.gd")
const Pace = preload("res://scripts/song_pace.gd")
const Ride = preload("res://scripts/campaign_ride.gd")
const Loop = preload("res://scripts/level_loop.gd")
const CourseScript = preload("res://scripts/course.gd")
const RunnerScript = preload("res://scripts/runner.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var song := Song.new()
	var course := CourseScript.new()
	var runner := RunnerScript.new()
	root.add_child(song)
	root.add_child(course)
	root.add_child(runner)
	var total := 0
	for mode: int in range(6,28):
		if mode == 15:
			continue
		song.prepare(mode-6)
		var meta: Dictionary = Song.metadata_for(mode-6)
		var score := Score.load_for(mode,song.duration,song.pre_roll,song.master_matches)
		assert(not score.is_empty(),"bad ride chart: %s" % mode)
		var cues := Chart.resolve(mode,str(meta["file"]),song.duration,song.pre_roll,song.master_matches)
		var charting := cues.duplicate(true)
		cues[0]["campaign_show"]=score
		course.song_layout=true
		course.tutorial_layout = mode==25
		course.fame_layout = mode==8
		course.extra_song = meta if mode>8 else {}
		course.song_duration = song.timeline_duration()
		course.song_speed = Song.speed_for(mode-6)*4.0
		course.song_intro_duration=song.pre_roll+song.intro_seconds
		course.song_cues=cues
		course.song_pace=Pace.build(mode,course.song_duration,course.song_speed,cues,song.pre_roll,song.master_matches)
		course.configure_song_sections(mode,song.pre_roll,true)
		var baseline := Choreo.build(mode,course.song_duration,course.song_intro_duration,charting,meta.get("route",[]),song.pre_roll,true)
		var old_checkpoints: Array[float]=[]
		var new_checkpoints: Array[float]=[]
		for segment: Dictionary in baseline:
			if bool(segment.get("checkpoint",false)):
				old_checkpoints.append(float(segment["start"]))
		var found: Array[Dictionary]=[]
		var loop_exists := false
		for segment: Dictionary in course.song_sections:
			if bool(segment.get("checkpoint",false)):
				new_checkpoints.append(float(segment["start"]))
			if segment.has("campaign_ride"):
				found.append(segment)
			loop_exists = loop_exists or Loop.is_required(str(segment["kind"]))
		assert(new_checkpoints == old_checkpoints and loop_exists, "lost checkpoint or loop in mode %s" % mode)
		assert(found.size()==3,"not all authored routes loaded for mode %s: intro %.2f, start %.2f" % [mode,song.intro_seconds,float(score["rides"][0]["start"])])
		for section: Dictionary in found:
			var a := float(section["start"])
			var b := float(section["end"])
			var entry: float = course.song_distance_at(a+.025)
			var midpoint: float = course.song_distance_at((a+b)*.5)
			var tail: float = course.song_distance_at(b-.025)
			# Build the exact planned chunk with the real production mesh and
			# rider; don't stream hundreds of unrelated road sections per test.
			for data: Dictionary in course.chunks.values():
				var node: Node3D = data["node"]
				course.remove_child(node)
				node.queue_free()
			course.chunks.clear()
			course.replay_recipes.clear()
			course.song_sections.assign([section])
			course.chunk_starts.assign([course.song_distance_at(a)])
			course.tail = Vector3.ZERO
			course.origin_shift = Vector3.ZERO
			course.yaw = 0.0
			course._build_chunk(0,course.song_velocity_at(a))
			course.next_index = 1
			course.replay_layout = true
			await physics_frame
			var driving: Transform3D = course.surface_frame(midpoint,0.0)
			var ray := PhysicsRayQueryParameters3D.create(driving.origin+driving.basis.y*7.0,driving.origin-driving.basis.y*4.0)
			ray.hit_back_faces = true
			var contact := root.world_3d.direct_space_state.intersect_ray(ray)
			assert(not contact.is_empty() and (contact["position"] as Vector3).distance_to(driving.origin)<.80,"physical mesh is missing: %d %s" % [mode,section["kind"]])
			runner.reset_run(course,entry)
			runner.lane = 35.0
			runner.sync_pose(course)
			var kind := str(section["kind"])
			var reach := 0.0
			var slope := 0.0
			var bank := 0.0
			var angle := 0.0
			var narrow := 60.0
			var entry_forward: Vector3 = -course.sample(entry).basis.z
			var highest := -INF
			var lowest := INF
			for step in range(1,61):
				var now := lerpf(a+.025,b-.025,float(step)/60.0)
				var wanted: float = course.song_distance_at(now)
				runner.tick_song((b-a)/60.0,course,wanted,course.song_velocity_at(now),{},now)
				var pose: Transform3D = course.sample(wanted)
				var width: float = course.half_width_at(wanted)
				assert(runner.grounded and runner.hits==0 and absf(runner.distance-wanted)<.01 and absf(runner.lane)<=width-.94 and course.support_at(wanted,runner.lane), "runner lost support: %s %s" % [mode,kind])
				assert(course.section_name(wanted)==kind)
				var y: float = runner.position.y + course.origin_shift.y
				highest=maxf(highest,y)
				lowest=minf(lowest,y)
				narrow=minf(narrow,width)
				slope=maxf(slope,absf(pose.basis.z.y))
				bank=maxf(bank,absf(pose.basis.x.y))
				angle=maxf(angle,entry_forward.angle_to(-pose.basis.z))
				reach=maxf(reach,absf(runner.distance-entry))
			assert(reach>tail-entry-10.0 and course.section_name(midpoint)==kind)
			if kind in [Ride.TUNNEL,"COMPOSED CHUTE"]:
				assert(narrow < 30.0,"narrow form did not affect physical edges")
			else:
				assert(slope>.2 or bank>.23 or angle>.45,"geometry was not materially changed")
			if kind==Ride.TUNNEL:
				var idx: int = course.chunk_index_at(midpoint)
				assert(course.chunks[idx]["node"].get_node_or_null("ComposedTunnel")!=null)
			total+=1
		print("Mode %d passed 3 new physical routes" % mode)
	assert(total==63)
	print("CAMPAIGN RIDES PASS: 63 recording-timed track shapes, player support, preserved checkpoints and mandatory loops")
	quit()
