extends SceneTree
const Game = preload("res://scripts/game.gd")
const Show = preload("res://scripts/vegas_performance.gd")
const Loop = preload("res://scripts/level_loop.gd")
const Lyrics = preload("res://scripts/queen_show.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var lyrics := Lyrics.load_for_stem("viva_las_vegas")
	assert(lyrics.size()==32 and Lyrics.caption(7.0,lyrics).begins_with("Bright"))
	var words := 0
	for line: Array in lyrics:
		words += line[2].size()
	assert(words==237)
	var holds := Show.chorus_holds(lyrics)
	assert(holds.size()==9)
	assert(holds[0].z==0 and holds[1].z==0 and holds[2].z==1 and holds[3].z==1 and holds[4].z==0)
	var note := holds[2]
	var solo: Array[Vector3] = [note]
	assert(Show.stage_light(note.x+.01,solo).x < Show.stage_light(note.y-.01,solo).x)
	assert(Show.stage_light(note.y+.85,solo).y>0.40)
	assert(Show.stage_light(note.y+Show.AFTERGLOW+.01,solo)==Vector2.ZERO)
	assert(Show.day_night(Show.DUSK_START-.01)==Vector3.ZERO)
	assert(Show.day_night(Show.MIDNIGHT).y>.95)
	assert(Show.day_night(Show.DAWN_PEAK).y<.05)
	assert(Show.day_night(Show.MIDNIGHT+.25).z>Show.day_night(Show.MIDNIGHT).z)
	assert(Show.day_night(Show.PALETTE_END+.01)==Vector3.ZERO)
	var track_end := 141.864
	var last_sung_end := float(lyrics[-2][2][-1][3])/1000.0
	assert(is_equal_approx(last_sung_end,Show.VOCAL_END))
	var cutoff := last_sung_end+3.0
	var peak := cutoff-Show.BURNOUT_LENGTH
	assert(Show.finale(109.5,track_end)==Vector2.ZERO)
	assert(Show.finale(126.0,track_end).x>Show.finale(120.0,track_end).x)
	assert(Show.finale(peak,track_end).x>.99)
	assert(Show.finale(cutoff-.07,track_end).y<.99)
	assert(Show.finale(cutoff,track_end)==Vector2(0.0,1.0))
	assert(Show.finale(track_end,track_end)==Vector2(0.0,1.0))
	assert(Show.finale_bloom(peak-3.3,track_end)==0.0)
	assert(Show.finale_bloom(cutoff-1.24,track_end)<Show.finale_bloom(cutoff-1.45,track_end))
	assert(Show.finale_bloom(cutoff-.86,track_end)<Show.finale_bloom(cutoff-1.06,track_end))
	assert(is_equal_approx(Show.finale_bloom(peak,track_end),1.0))
	assert(Show.finale_bloom(cutoff,track_end)==0.0)
	var game := Game.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.mode=Show.MODE
	game._restart()
	game.set_process(false)
	game.set_physics_process(false)
	var score: Dictionary = game.course.song_cues[0]["campaign_show"]
	assert(score["vegas_show"] and score["vegas_left_wins"] is bool and score["vegas_dice_seed"] is int)
	assert(game.course.song_modifier.is_empty())
	var pre := float(score["pre"])
	var song: Node = game.song_level
	assert(is_equal_approx(song.prepared_clip.get_length()-song.playable_duration(),3.0))
	assert(absf(song.playable_duration()-track_end)<.06)
	assert(absf(float(game.course.song_sections[-1]["end"])-pre-track_end)<.06)
	var finish := float(song.playable_duration())
	song.resume_at(pre+finish-.20,true)
	assert(song._volume_db(true)<-10.0 and song._volume_db(false)==-80.0)
	song.tick(.10,true)
	assert(not song.complete)
	song.tick(.13,true)
	assert(song.complete and is_equal_approx(song.elapsed,finish))
	song.resume_at(pre,true)
	assert(song._volume_db(true)==-5.0)
	for stage: Array in [[Show.FIRE_START+.7,0],[Show.CROWD_START+1.1,1],[Show.ROULETTE_START+1.0,2],[Show.SLOT_START+.15,3],[Show.COIN_START+.8,4],[89.0,5],[Show.DICE_START+.8,6]]:
		var t := float(stage[0])
		game.run_time = pre+t
		game.runner.distance = game.course.song_distance_at(game.run_time)
		game.course.stream(game.runner.distance,game.course.song_velocity_at(game.run_time))
		game._update_campaign_show()
		assert(not game.campaign_fx.visible)
		assert(game.course.find_children("TracksideCharacter_*","MultiMeshInstance3D",true,false).is_empty())
		assert(game.vegas_fire_fx.visible==(stage[1]==0))
		assert(game.vegas_crowd_fx.visible==(stage[1]==1))
		assert(game.vegas_roulette_fx.visible==(t>=Show.ROULETTE_START and t<Show.ROULETTE_END))
		assert(game.vegas_slots_fx.visible==(stage[1]==3))
		assert(game.vegas_coins_fx.visible==(stage[1]==4))
		assert(game.vegas_dice_fx.visible==(stage[1]==6))
		assert(game.queen_caption.visible)
	# Seeking changes only the playhead; the run-specific slot assignment
	# comes from the same score dictionary archived with its replay.
	var first_side: bool = score["vegas_left_wins"]
	game._update_vegas_performance(score,56.0)
	game._update_vegas_performance(score,53.0)
	assert(score["vegas_left_wins"]==first_side)
	game._update_vegas_performance(score,holds[2].y)
	assert(game.vegas_stage_light.y>.95)
	game._update_vegas_performance(score,Show.MIDNIGHT)
	assert(game.vegas_palette.y>.95)
	game._update_vegas_performance(score,peak)
	assert(game.vegas_finale_bloom>.99 and game.course.line_mat.albedo_color.get_luminance()>1.9)
	assert(float(game.reactive_sky.get_shader_parameter("vegas_bloom"))>.99)
	game._update_vegas_performance(score,track_end)
	assert(game.vegas_finale.y>.99 and game.vegas_finale_bloom==0.0)
	game.song_level.complete = true
	game.run_finished = true
	game.run_time = pre+track_end
	game._update_campaign_show()
	assert(game.vegas_finale.y>.99 and game.course.line_mat.albedo_color.get_luminance()<.25)
	game._update_vegas_performance({},0.0)
	assert(game.course.line_mat.albedo_color==Color.WHITE)
	assert(game.vegas_stage_light==Vector2.ZERO and game.vegas_palette==Vector3.ZERO and game.vegas_finale==Vector2.ZERO and not game.vegas_slots_fx.visible)
	var clear_views := await _check_casino_sightlines(game,score,pre)
	assert(clear_views == 336)
	game.free()
	print("VEGAS PERFORMANCE PASS: word-timed captions, gold/rainbow holds, real phase dispatch, random run side, clean reset, and 336 cabinet sightlines")
	quit()


func _check_casino_sightlines(game: Node3D, score: Dictionary, pre: float) -> int:
	# Regression for the old loop at 54.93–57.85 s hiding the cabinets.
	var loops := 0
	for section: Dictionary in game.course.song_sections:
		if Loop.is_required(str(section["kind"])):
			loops += 1
			assert(float(section["start"])-pre >= 81.0)
			assert(float(section["end"])-pre <= Show.COIN_START)
	assert(loops == 1)
	var checked := 0
	game.song_level.complete = false
	game.run_finished = false
	for t: float in [52.90,53.50,54.15,54.95,55.40,56.35,57.10]:
		var at: float = game.course.song_distance_at(pre+t)
		game.course.stream(at,game.course.song_velocity_at(pre+t))
		await physics_frame
		await process_frame
		game.run_time = pre+t
		game.runner.reset_run(game.course,at)
		game.runner.speed = game.course.song_velocity_at(pre+t)
		game._update_vegas_performance(score,t)
		assert(game.vegas_slots_fx.visible)
		assert(game.course.section_name(at)==Show.SLOT_STRAIGHT)
		for fp: bool in [false,true]:
			for lane: float in [-18.0,0.0,18.0]:
				game.runner.lane = lane
				game.runner.position = game.course.surface_frame(at,lane).origin
				game.first_person = fp
				game.camera_rotation_ready = false
				game.camera_arm_ready = false
				game._update_camera(1.0/60.0)
				var camera: Camera3D = game.view_camera
				for cabinet: Node3D in game.vegas_slots_fx.machines:
					# Extremal reel positions and the header, not just the prop's origin.
					for sample: Vector3 in [Vector3(-19,48,13),Vector3(19,48,13),Vector3(0,76,14),Vector3(0,24,13)]:
						var point := cabinet.to_global(sample)
						var ray := PhysicsRayQueryParameters3D.create(camera.global_position,point,1)
						var hit := game.get_world_3d().direct_space_state.intersect_ray(ray)
						assert(hit.is_empty(),"cabinet covered at %s s in lane %s" % [t,lane])
						var local := camera.to_local(point)
						var limit := -local.z*tan(deg_to_rad(camera.fov*.5))
						assert(local.z<0.0 and absf(local.x)<limit*1.60 and absf(local.y)<limit,"cabinet framed outside camera at %s s" % t)
						checked += 1
	return checked
