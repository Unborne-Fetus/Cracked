extends SceneTree

const Opening = preload("res://scripts/queen_opening.gd")
const Show = preload("res://scripts/queen_show.gd")
const Pace = preload("res://scripts/song_pace.gd")
const Game = preload("res://scripts/game.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var rows := Show.parse_lyrics("[ar:example]\n[01:00.10][00:35.25] First\n[00:36.00]\n[00:59.80] Second")
	assert(rows.size() == 4 and absf(float(rows[0][0])-35.25)<0.00001)
	assert(Show.caption(35.25, rows) == "First")
	assert(Show.caption(36.0, rows).is_empty() and Show.caption(60.1, rows) == "First")
	assert(Show.caption(70.0, rows).is_empty())
	var duration := Opening.REFERENCE_DURATION + 2.0
	var control := Pace.build(15, duration, 100.0, [], 2.0, true, false)
	var boosted := Pace.build(15, duration, 100.0, [], 2.0)
	assert(Pace.speed_at(boosted, Show.PEAK+2.0) > 1.15*Pace.speed_at(control, Show.PEAK+2.0))
	var repeat_peak := Show.SECOND_LIGHT + Show.PEAK - Show.LIGHT
	assert(is_equal_approx(Show.pace(repeat_peak), Show.pace(Show.PEAK)))
	assert(Pace.speed_at(boosted,repeat_peak+2.0)>1.15*Pace.speed_at(control,repeat_peak+2.0))
	assert(Show.rider_burning(Show.SECOND_LIGHT-0.001) and not Show.white_trail(Show.SECOND_LIGHT-0.001))
	assert(not Show.rider_burning(Show.SECOND_LIGHT) and Show.white_trail(Show.SECOND_LIGHT))
	assert(not Show.white_trail(Show.SECOND_LIGHT_END))
	assert(not Show.rider_burning(Show.TRACK_FIRE+1.0) and not Show.white_trail(Show.THIRD_LIGHT+0.4))
	assert(absf(Pace.distance_at(boosted, duration)-duration*100.0)<0.00001)
	for t: float in [0.0, 12.0, 39.22, 59.61, 60.0, 62.15, 90.43, duration]:
		assert(absf(Pace.time_at(boosted, Pace.distance_at(boosted,t))-t)<0.00001)
	var game := Game.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.choosing_initial_level = false
	game.mode = 15
	game._restart()
	game.set_process(false)
	game.set_physics_process(false)
	assert(game.song_level.master_matches, "Queen show uses the bundled master")
	var lyrics: Array = game.queen_lyrics
	assert(lyrics.size() == 74, "All 72 supplied lines plus two clear cues are present")
	assert(Show.caption(0.049, lyrics).is_empty())
	assert(Show.caption(0.06, lyrics).begins_with("Tonight"))
	assert(Show.caption(35.03, lyrics).contains("shooting star"))
	assert(Show.caption(38.75, lyrics).contains("laws of gravity"))
	var karaoke := Show.caption_window(35.1, lyrics)
	assert(Show.sung_characters(35.1, karaoke) < Show.sung_characters(37.75, karaoke))
	assert(Show.sung_characters(35.1, karaoke) > 5 and Show.sung_characters(35.1, karaoke) < 15)
	var intro := Show.caption_window(.9, lyrics)
	assert(Show.sung_characters(.32, intro) < Show.sung_characters(1.32, intro), "A held word fills over its actual duration")
	assert(Show.sung_characters(1.36, intro) == Show.sung_characters(1.52, intro), "The fill waits through the gap between words")
	assert(Show.sung_characters(1.62, intro) > Show.sung_characters(1.52, intro), "The next onset advances the fill")
	var synthetic := Show.apply_word_timing([[1.0,"Hold"],[2.0,"Next"]],{"1000":[[0,4,1000,1980]],"2000":[[0,4,2000,2500]]})
	assert(Show.caption(1.80,synthetic) == "Hold", "Preview does not cut off the previous sustained word")
	assert(Show.caption(1.95,synthetic) == "Next")
	assert(Show.caption(10.3, lyrics).contains("Ah-lih-lih-live"))
	var held := Show.caption_window(10.3, lyrics)
	assert(Show.sung_characters(8.45,held) < Show.sung_characters(10.8,held), "A sustained vocal extends the same word")
	var reveal := Show.caption_window(Show.EXPLODE, lyrics)
	var final_word := str(reveal[2]).find("explode")
	var yellow_word := 103.984-Show.KARAOKE_LEAD
	assert(Show.sung_characters(yellow_word-0.001, reveal) <= final_word)
	assert(Show.sung_characters(yellow_word+0.001, reveal) > final_word)
	assert(Show.blast_age(yellow_word) < 0.0, "Karaoke lead must not move stage cues")
	var word_count := 0
	for row: Array in lyrics:
		if not str(row[1]).is_empty():
			assert(not row[2].is_empty(), "Every sung line has word timing")
			word_count += row[2].size()
	assert(word_count == 391, "The entire submitted lyric is word-timed")
	assert(Show.caption(88.46, lyrics).contains("Mars"))
	assert(Show.caption(138.0, lyrics).is_empty(), "Hide lyrics during the guitar solo")
	assert(not Show.caption(150.0, lyrics).is_empty(), "Lyrics resume after the solo")
	assert(not Show.caption(204.0, lyrics).is_empty())
	assert(Show.caption(208.0, lyrics).is_empty(), "No stale text after the outro")
	for local: float in [35.6, 45.0, 52.0, 59.7, 89.0, 94.0]:
		game.run_time = game.song_level.pre_roll + local
		game.runner.distance = game.course.song_distance_at(game.run_time)
		game.course.stream(game.runner.distance, game.course.song_velocity_at(game.run_time))
		game._update_queen_opening()
		if local == 35.6:
			assert(game.queen_caption.visible and game.queen_caption.get_parsed_text().contains("shooting star"))
		var visual: bool = local in [35.6, 45.0, 52.0, 89.0]
		assert(game.queen_race_fx.visible == visual, "stage visibility at %s" % local)
		if local == 45.0:
			assert(game.queen_race_fx.road_mesh.get_surface_count() == 1, "the race shoulders were built")
		if local == 89.0:
			var rockets: int = 0
			for ship: Node3D in game.queen_race_fx.ships:
				rockets += int(ship.visible)
			assert(rockets >= 2, "ships are present on both sides")
	game.run_time = game.song_level.pre_roll + Show.EXPLODE - 0.04
	game._update_queen_opening()
	assert(game.queen_blast_age < 0.0, "The blast must wait for the final word")
	game.run_time = game.song_level.pre_roll + Show.EXPLODE + 0.12
	game.runner.distance = game.course.song_distance_at(game.run_time)
	game.course.stream(game.runner.distance)
	var distance_before: float = game.runner.distance
	game._update_queen_opening()
	assert(absf(game.queen_blast_age - 0.12) < 0.001, "The blast follows the recording")
	assert(absf(float(game.reactive_sky.get_shader_parameter("queen_blast_age")) - 0.12) < 0.001)
	assert(game.runner.distance == distance_before, "No gameplay side effects")
	game.run_time = game.song_level.pre_roll + Show.EXPLODE + Show.BLAST_DURATION + 0.01
	game._update_queen_opening()
	assert(game.queen_blast_age < 0.0, "The sky must return to normal")
	for stage: Array in [
		[Show.FIRE + 0.4, false],
		[Show.TRACK_FIRE - 0.02, false],
		[Show.TRACK_FIRE + 1.0, true],
		[Show.THIRD_LIGHT + 0.33, false],
		[Show.THIRD_LIGHT_END + 0.01, false],
		[106.0, false],
		[Show.SECOND_LIGHT + 0.01, false],
	]:
		game.run_time = game.song_level.pre_roll + float(stage[0])
		game.runner.distance = game.course.song_distance_at(game.run_time)
		game.course.stream(game.runner.distance, game.course.song_velocity_at(game.run_time))
		game._update_queen_opening()
		assert(game.queen_track_fire.visible == bool(stage[1]), "Track fire belongs only to the third refrain")
		if float(stage[0]) == 106.0:
			assert(game.queen_race_fx.flames[0].is_visible_in_tree(), "Second burn reuses the first rider fire")
		if float(stage[0]) == Show.SECOND_LIGHT+0.01:
			assert(not game.queen_race_fx.flames[0].is_visible_in_tree(), "Second light-speed cue extinguishes the fire")
			game._update_speed_trail(0.016)
			assert(bool(game.effects.trail_points[-1]["white"]), "Second light-speed cue uses the same bright white trail")
		assert(game.queen_light_fx.visible == (float(stage[0]) == Show.THIRD_LIGHT+0.33), "White rider and lasers belong only to third speed-of-light cue")
	assert(not game.queen_opening_fx.video_visible, "No media was supplied")
	game.free()
	print("PASS: Queen recording clock, actual stage dispatch, paced boost and caption timing")
	quit()
