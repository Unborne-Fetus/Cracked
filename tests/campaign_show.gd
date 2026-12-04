extends SceneTree
const Score = preload("res://scripts/campaign_show_score.gd")
const FX = preload("res://scripts/campaign_show_fx.gd")
const Props = preload("res://scripts/campaign_props.gd")
const Song = preload("res://scripts/song_level.gd")
const Game = preload("res://scripts/game.gd")

class RoadStub extends Node3D:
	var shift := Vector3.ZERO
	func has_distance(at: float) -> bool:
		return at >= 0.0 and at < 10000.0
	func half_width_at(_at: float) -> float:
		return 45.0
	func surface_frame(at: float, lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY,Vector3(lane,0.0,-at)-shift)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var song := Song.new()
	var fx := FX.new()
	var road := RoadStub.new()
	root.add_child(song)
	root.add_child(fx)
	root.add_child(road)
	var count := 0
	var unique_scores := {}
	for mode in range(6,28):
		song.prepare(mode-6)
		assert(song.master_matches,"source master missing for %s" % mode)
		var score := Score.load_for(mode,song.duration,2.0,true)
		assert(Score.load_for(mode,song.duration,2.0,false).is_empty(),"a replacement recording inherited exact timing")
		if mode == Score.QUEEN:
			assert(score.is_empty(),"Queen keeps its bespoke timeline untouched")
			continue
		assert(not score.is_empty(),"invalid or missing show for %s:%s" %[mode,Song.metadata_for(mode-6)["file"]])
		var route: Array[String] = []
		var variants := {}
		for cue: Dictionary in score["cues"]:
			var visual_type := str(cue["shape"])
			route.append(visual_type)
			variants[visual_type] = true
			var at := float(cue["at"])+2.0
			var duration := float(cue["span"])
			assert(Score.active(score,at+duration*.5) == cue)
			fx.update_scene(road,score,2800.0,at+duration*.5)
			if mode == Props.VEGAS:
				assert(not fx.visible and fx.parts == 0, "Vegas must not spawn copies from the generic cue pool")
				count += 1
				continue
			assert(fx.active_name == cue["label"] and fx.active_shape == visual_type and fx.parts > 0 and fx.parts <= FX.MAX_PARTS)
			assert(fx.find_children("*","CollisionObject3D",true,false).is_empty())
			var exact: Vector3 = fx.active_positions[0]
			road.shift = Vector3(45,27,15)
			fx.update_scene(road,score,2800.0,at+duration*.5)
			assert((fx.active_positions[0]+road.shift).is_equal_approx(exact),"effect must stay in track space after rebasing")
			road.shift = Vector3.ZERO
			count += 1
		assert(variants.size() >= 5)
		var signature := "-".join(route)
		assert(not unique_scores.has(signature),"duplicated authored sequence")
		unique_scores[signature] = true
		var edited := score.duplicate(true)
		edited["master_sha256"] = "other recording"
		assert(not Score.valid(edited,mode,song.duration))
	assert(unique_scores.size()==21 and count>=160)
	fx.update_scene(road,{},2800.0,30.0)
	assert(not fx.visible and fx.parts==0)
	song.free()
	road.free()
	fx.free()
	# Exercise the real level entry, not only the read/visual functions.
	var game := Game.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.mode = 11
	game._restart()
	game.set_process(false)
	game.set_physics_process(false)
	var burning: Dictionary = game.course.song_cues[0].get("campaign_show",{})
	assert(str(burning.get("master_label","")).contains("EPiC"))
	var fire: Dictionary = burning["cues"][2]
	game.run_time = float(burning["pre"])+float(fire["at"])+1.0
	game.runner.distance = game.course.song_distance_at(game.run_time)
	game.course.replay_stream(game.runner.distance,Vector3.ZERO)
	game.course.stream(game.runner.distance,game.course.song_velocity_at(game.run_time))
	game._update_campaign_show()
	assert(game.campaign_fx.visible and game.campaign_title.visible and game.campaign_title.text==fire["label"])
	assert(not game.queen_caption.visible,"do not display made-up or wrong-edition lyrics")
	game.free()
	print("CAMPAIGN SHOW PASS: %d distinct master-locked scores, %d tested cues; EPiC runtime dispatch" % [unique_scores.size(),count])
	quit()
