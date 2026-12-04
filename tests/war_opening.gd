extends SceneTree
const Game = preload("res://scripts/game.gd")
const Lyrics = preload("res://scripts/queen_show.gd")
const Song = preload("res://scripts/song_level.gd")
const War = preload("res://scripts/war_opening.gd")

func _initialize() -> void:
	call_deferred("_audit")

func _audit() -> void:
	var game := Game.new()
	root.add_child(game)
	game.mode=War.MODE
	game._restart()
	game.set_process(false)
	game.set_physics_process(false)
	assert(game.song_level.master_matches and game.song_level.master_wall_clock)
	# Reproduce the captured 4.20 s interval with a stalled simulation:
	# the audible master is at 4.57, not the old physics reading of 3.47.
	assert(absf(Song.master_clock_position(3.47,.3706,4200000,1.0,201.064)-4.5706)<1e-4)
	assert(is_equal_approx(Song.master_clock_position(6.0,4.57,1600000,1.0,201.064),6.17))
	# Resumed epoch uses the held offset, not the pre-pause elapsed wall time.
	assert(is_equal_approx(Song.master_clock_position(6.17,6.17,100000,1.0,201.064),6.27))
	var score: Dictionary=game.course.song_cues[0]["campaign_show"]
	var pre := float(score["pre"])
	var captions := Lyrics.load_for_stem("war")
	assert(captions.size()==63 and captions[0][2].size()==3)
	assert(str(captions[0][1]).begins_with("War,"))
	assert(Lyrics.sung_characters(War.FIRST_HUH+.05,Lyrics.caption_window(War.FIRST_HUH+.05,captions))>=6)
	var runner: Node3D = game.runner
	var song: Node = game.song_level
	var lip: float = game.course.song_distance_at(pre+War.RELEASE)
	game.course.stream(lip,game.course.song_velocity_at(pre+War.RELEASE))
	var upper: Transform3D = game.course.surface_frame(lip-.05,0.0)
	var lower: Transform3D = game.course.surface_frame(lip+.05,0.0)
	assert(absf(upper.origin.y-lower.origin.y-War.DROP_HEIGHT)<.025)
	assert(game.course.has_distance(lip+.05))
	assert(game.course.find_children("WarVerticalLedge","MeshInstance3D",true,false).size()==1)
	var high: float = upper.origin.y+game.course.origin_shift.y
	for t: float in [0.8,2.0,4.35,War.RELEASE-.012,War.RELEASE+.008,War.FIRST_CALL+.10,War.SLAM_DIVE+.14,War.FIRST_HUH-.03,War.FIRST_HUH+.005,War.FIRST_HUH+.12]:
		var at: float = game.course.song_distance_at(pre+t)
		game.course.stream(at,game.course.song_velocity_at(pre+t))
		song.elapsed=t-.01
		game._physics_process(.01)
		var frame: Transform3D = game.course.surface_frame(runner.distance,runner.lane)
		var offset := (runner.position-frame.origin).dot(frame.basis.y)
		assert(War.is_flat(game.course.section_name(runner.distance)))
		var world_y: float = runner.position.y+game.course.origin_shift.y
		if t<War.SLAM_DIVE:
			assert(absf(world_y-high)<.1,"bike must not rise above the upper deck")
		if t>=War.FIRST_HUH:
			assert(absf(world_y-(high-War.DROP_HEIGHT))<.1)
		assert(absf(frame.basis.z.y)<.002 and absf(frame.basis.x.y)<.002)
		assert(runner.is_grounded()==(t<War.RELEASE or t>=War.FIRST_HUH))
		assert(absf(offset-maxf(War.suspension(t),0.0))<.15)
		assert(runner.hits==0)
		if is_equal_approx(t,War.FIRST_HUH+.005):
			assert(runner.landing_timer>0 and runner.rider_impact>.5)
	assert(game.course.find_children("*","CollisionObject3D",true,false).size()>0)
	var section: Dictionary={}
	for row: Dictionary in game.course.song_sections:
		if row.get("campaign_ride",{}).get("chart","")=="war_exchange":
			section=row
	assert(not section.is_empty())
	assert(is_equal_approx(float(section["start"]),pre+War.START) and is_equal_approx(float(section["end"]),pre+War.END))
	var entry: float=game.course.song_distance_at(pre+War.START+.01)
	game.course.stream(entry,game.course.song_velocity_at(pre+War.START))
	var baseline: Transform3D=game.course.surface_frame(entry,0.0)
	for cue: Vector2 in [Vector2(War.CALLS[0],1),Vector2(War.ANSWERS[0],-1),Vector2(War.CALLS[1],1),Vector2(War.ANSWERS[1],-1)]:
		var t := cue.x+.22
		game.run_time=pre+t
		var at: float=game.course.song_distance_at(pre+t)
		game.runner.distance=at
		game.course.stream(at,game.course.song_velocity_at(pre+t))
		await physics_frame
		await process_frame
		game._update_campaign_show()
		var center: Transform3D=game.course.surface_frame(at,0.0)
		assert(center.basis.x.y*cue.y>.20)
		assert(baseline.basis.z.angle_to(center.basis.z)>.33)
		var shoulder: Node3D=game.war_opening_fx
		assert(shoulder.visible and shoulder.active_positions.size()>=12 and shoulder.active_positions.size()<=24)
		assert((shoulder.accents.x-shoulder.accents.y)*cue.y>.9)
		for lane: float in [-32.0,0.0,32.0]:
			var road: Transform3D=game.course.surface_frame(at,lane)
			var q:=PhysicsRayQueryParameters3D.create(road.origin+road.basis.y*2.0,road.origin-road.basis.y*2.0,1)
			q.hit_back_faces=true
			assert(not game.get_world_3d().direct_space_state.intersect_ray(q).is_empty())
	assert(game.war_opening_fx.find_children("*","CollisionObject3D",true,false).is_empty())
	game.war_opening_fx.update_scene(game.course,score,game.runner.distance,pre+War.END+.01)
	assert(not game.war_opening_fx.visible)
	game.war_opening_fx.update_scene(game.course,{"mode":21},game.runner.distance,War.CALLS[0]+.20)
	assert(not game.war_opening_fx.visible)
	game.free()
	print("WAR OPENING PASS: flat upper deck, timed ledge and lower-deck slam, captions, alternating banks and physical support")
	quit()
