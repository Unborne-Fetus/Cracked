extends SceneTree
const Game = preload("res://scripts/game.gd")
const Show = preload("res://scripts/vegas_performance.gd")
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
	var track_end := 144.864
	assert(Show.finale(109.5,track_end)==Vector2.ZERO)
	assert(Show.finale(130.0,track_end).x>Show.finale(120.0,track_end).x)
	assert(Show.finale(track_end-0.59,track_end).x>.99)
	assert(Show.finale(track_end,track_end).x<.01 and Show.finale(track_end,track_end).y>.99)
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
	game._update_vegas_performance(score,track_end)
	assert(game.vegas_finale.y>.99)
	game.song_level.complete = true
	game.run_finished = true
	game.run_time = pre+track_end
	game._update_campaign_show()
	assert(game.vegas_finale.y>.99 and game.course.line_mat.albedo_color.get_luminance()<.25)
	game._update_vegas_performance({},0.0)
	assert(game.course.line_mat.albedo_color==Color.WHITE)
	assert(game.vegas_stage_light==Vector2.ZERO and game.vegas_palette==Vector3.ZERO and game.vegas_finale==Vector2.ZERO and not game.vegas_slots_fx.visible)
	game.free()
	print("VEGAS PERFORMANCE PASS: word-timed captions, gold/rainbow holds, real phase dispatch, random run side and clean reset")
	quit()
