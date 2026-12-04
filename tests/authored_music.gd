extends SceneTree
const Score = preload("res://scripts/song_reactivity.gd")
const Chart = preload("res://scripts/song_cue_chart.gd")
const Level = preload("res://scripts/song_level.gd")
const Choreography = preload("res://scripts/song_choreography.gd")
const Course = preload("res://scripts/course.gd")
const SongWorld = preload("res://scripts/song_world.gd")
const SongStage = preload("res://scripts/song_stage.gd")
const RoadScore = preload("res://scripts/song_road_score.gd")
const Installations = preload("res://scripts/song_installations.gd")
const Director = preload("res://scripts/song_director.gd")
const Portals = preload("res://scripts/song_portals.gd")
const Queen = preload("res://scripts/queen_opening.gd")
const LevelLoop = preload("res://scripts/level_loop.gd")
const GamePreview = preload("res://scripts/game_preview.gd")
const Pace = preload("res://scripts/song_pace.gd")

func _initialize() -> void:
	for mode in range(6,28):
		var entry := Level.metadata_for(mode-6)
		var duration := float(entry["preview_seconds"])
		var cues := Chart.resolve(mode,str(entry["file"]),duration,0.0,true)
		if Score.ARRANGEMENTS[mode].size() != cues.size():
			push_error("AUTHORED MUSIC: cue count mismatch mode=%d" % mode)
			quit(1)
			return
		if RoadScore.SCORES[mode].size()!=cues.size():
			push_error("AUTHORED MUSIC: road score cue count mismatch mode=%d" % mode)
			quit(1)
			return
		for notes: String in RoadScore.SCORES[mode]:
			for i in range(notes.length()):
				if not RoadScore.SHAPES.has(notes.substr(i,1)):
					push_error("AUTHORED MUSIC: invalid road score note")
					quit(1)
					return
		if Director.SCORES[mode].size()!=cues.size():
			push_error("AUTHORED MUSIC: incomplete director score mode=%d" % mode)
			quit(1)
			return
		for cue_index in range(cues.size()):
			var notes: String = Director.SCORES[mode][cue_index]
			if notes.length()<4:
				push_error("AUTHORED MUSIC: underdeveloped director phrase")
				quit(1)
				return
			for j in range(notes.length()):
				if not Director.NOTES.has(notes.substr(j,1)):
					push_error("AUTHORED MUSIC: invalid director note")
					quit(1)
					return
			for j in range(21):
				var direction := Director.sample(mode,cue_index,float(j)/20.0)
				if not direction.is_finite() or absf(direction.x)>0.181 or absf(direction.y)>0.141 or direction.z<0.0 or direction.z>1.0:
					push_error("AUTHORED MUSIC: unsafe director score")
					quit(1)
					return
		var start_stage := SongStage.state(mode,cues,0.0,duration)
		var end_stage := SongStage.state(mode,cues,duration-0.01,duration)
		if start_stage["act"]!=0 or end_stage["act"]!=2 or start_stage["name"]==end_stage["name"] or end_stage["scale"]<=start_stage["scale"] or int(end_stage["effect"])!=mode-5:
			push_error("AUTHORED MUSIC: missing dramatic arc mode=%d" % mode)
			quit(1)
			return
		for name: String in Score.ARRANGEMENTS[mode]:
			if not Score.GESTURES.has(name):
				push_error("AUTHORED MUSIC: unknown gesture")
				quit(1)
				return
		for i in range(101):
			var t := duration*float(i)/100.0
			var grade := Score.grade(mode,cues,t,duration)
			var visual := Score.visual(mode,cues,t,duration)
			if not is_finite(grade) or absf(grade)>0.251 or not visual.is_finite():
				push_error("AUTHORED MUSIC: invalid sampled chart")
				quit(1)
				return
	# All worlds need distinct, real nonempty geometry, not just names.
	var motifs: Dictionary = {}
	var fixture: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D(Basis.IDENTITY,Vector3(0,0,-240))]
	for mode in range(6,28):
		var world := SongWorld.profile(mode)
		if world.size()!=7 or motifs.has(world[1]):
			push_error("AUTHORED MUSIC: duplicate or missing environment")
			quit(1)
			return
		motifs[world[1]]=true
		var node := Node3D.new()
		SongWorld.decorate(node,fixture,mode,{"start":10.0,"chorus":true},200.0)
		if node.get_child_count()!=1 or not node.get_child(0) is MeshInstance3D:
			node.free()
			push_error("AUTHORED MUSIC: missing world mesh")
			quit(1)
			return
		var instance := node.get_child(0) as MeshInstance3D
		if instance.mesh==null or instance.mesh.get_surface_count()!=1 or instance.mesh.surface_get_array_len(0)<16:
			node.free()
			push_error("AUTHORED MUSIC: empty world geometry")
			quit(1)
			return
		node.free()
		var installation := Node3D.new()
		Installations.decorate(installation,fixture,mode,{"stage_act":2,"chorus":true},"WIDE BASIN")
		var prop := installation.get_child(0) as MeshInstance3D if installation.get_child_count()==1 else null
		if prop==null or prop.mesh==null or prop.mesh.surface_get_array_len(0)<24:
			installation.free()
			push_error("AUTHORED MUSIC: missing solid installation mode=%d" % mode)
			quit(1)
			return
		var arrays: Array = prop.mesh.surface_get_arrays(0)
		for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			if not vertex.is_finite() or absf(vertex.x)<78.0:
				installation.free()
				push_error("AUTHORED MUSIC: solid scenery enters riding corridor mode=%d" % mode)
				quit(1)
				return
		installation.free()
		var portal := Node3D.new()
		Portals.decorate(portal,fixture,mode,{"sub":0,"hue":0.6},"WIDE BASIN")
		var arch := portal.get_child(0) as MeshInstance3D if portal.get_child_count()==1 else null
		if arch==null or arch.mesh==null or arch.mesh.surface_get_array_len(0)<24:
			portal.free()
			push_error("AUTHORED MUSIC: missing architectural portal mode=%d" % mode)
			quit(1)
			return
		for vertex: Vector3 in arch.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if not vertex.is_finite() or (absf(vertex.x)<79.0 and vertex.y<60.0):
				portal.free()
				push_error("AUTHORED MUSIC: portal enters riding clearance mode=%d" % mode)
				quit(1)
				return
		portal.free()
	# Benchmark opening: independent ordered lights, complete blackout,
	# smooth roof reveal, safe flat runway and one continuous launch hill.
	for i in range(4):
		var before := Queen.light_state(float(Queen.OFF[i])-0.01)
		var after := Queen.light_state(float(Queen.OFF[i])+Queen.LIGHT_TRANSITION+0.01)
		if before[i]<0.99 or after[i]>0.01:
			push_error("QUEEN OPENING: light did not switch off individually")
			quit(1)
			return
		var restored := Queen.light_state(float(Queen.ON[i])+Queen.LIGHT_TRANSITION+0.01)
		if restored[i]<0.99:
			push_error("QUEEN OPENING: light did not return individually")
			quit(1)
			return
	if Queen.exposure(27.5)>0.001 or Queen.exposure(float(Queen.ON[3])+Queen.LIGHT_TRANSITION+0.01)<0.999 or Queen.reveal(0.0)>0.0 or Queen.reveal(15.0)<0.99 or Queen.grade(10.0)!=0.0 or Queen.grade(33.0)>-0.35:
		push_error("QUEEN OPENING: reveal, blackout or launch regression")
		quit(1)
		return
	var hold := Queen.light_state(25.9)
	var return_hold := Queen.light_state((float(Queen.ON[1])+Queen.LIGHT_TRANSITION+float(Queen.ON[2]))*0.5)
	if return_hold.x<0.99 or return_hold.y<0.99 or return_hold.z>0.01 or return_hold.w>0.01:
		push_error("QUEEN OPENING: returning light pause regression")
		quit(1)
		return
	if hold.x>0.01 or hold.y>0.01 or hold.z<0.99 or hold.w<0.99 or not is_equal_approx(Queen.road_half_width(0.0),1.5) or Queen.road_half_width(15.0)<59.9 or Queen.ambient(0.0)>0.3:
		push_error("QUEEN OPENING: paired-light pause or narrow dim tunnel regression")
		quit(1)
		return
	var queen_entry := Level.metadata_for(9)
	var queen_duration := float(queen_entry["preview_seconds"])
	var queen_cues := Chart.resolve(15,str(queen_entry["file"]),queen_duration,0.0,true)
	var queen_sections := Choreography.build(15,queen_duration,0.0,queen_cues,queen_entry["route"])
	var queen_pace := Pace.build(15,queen_duration,360.0,queen_cues)
	if Pace.speed_at(queen_pace,0.0)>120.0 or Pace.speed_at(queen_pace,37.0)<Pace.speed_at(queen_pace,28.0)*3.0:
		push_error("QUEEN OPENING: slow start or acceleration regression")
		quit(1)
		return
	for section: Dictionary in queen_sections:
		if float(section["start"])<Queen.SAFE_END-0.0001 and (not bool(section.get("queen_opening",false)) or section["kind"]!="QUEEN OPENING" or section.has("set_piece") or not str(section["cue_accent"]).is_empty()):
			push_error("QUEEN OPENING: hazard-free section was not reserved")
			quit(1)
			return
	# Preview overrides are bounded data and do not change stable defaults.
	var preview_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://preview/queen-opening.json"))
	if not Queen.valid_preview(preview_data):
		push_error("QUEEN PREVIEW: bundled configuration invalid")
		quit(1)
		return
	var changed := preview_data.duplicate(true)
	changed["safe_end"] = 41.0
	changed["hill_pitch"] = 0.55
	if not Queen.configure_preview(changed) or not is_equal_approx(Queen.safe_end(),41.0) or not is_equal_approx(Queen.end_time(217.873,0.0),41.0):
		push_error("QUEEN PREVIEW: live config failed")
		quit(1)
		return
	changed["safe_end"] = 100.0
	if Queen.configure_preview(changed) or not is_equal_approx(Queen.safe_end(),41.0):
		push_error("QUEEN PREVIEW: invalid data accepted")
		quit(1)
		return
	Queen.reset_preview()
	if not is_equal_approx(Queen.safe_end(),Queen.SAFE_END):
		push_error("QUEEN PREVIEW: stable defaults not restored")
		quit(1)
		return
	var game_config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://preview/game.json"))
	if not GamePreview.configure(game_config):
		push_error("GAME PREVIEW: default data invalid")
		quit(1)
		return
	for mode in range(6,28):
		game_config["tracks"][str(mode)]={"speed":1.1,"road":RoadScore.SCORES[mode],"director":Director.SCORES[mode],"safe_windows":[[1.0,5.0]]}
	if not GamePreview.configure(game_config):
		push_error("GAME PREVIEW: 22-song override validation failed")
		quit(1)
		return
	for mode in range(6,28):
		if not is_equal_approx(GamePreview.factor(mode,"speed"),1.1) or not GamePreview.safe(mode,2.0,3.0,0.0) or RoadScore.phrase(mode,0)!=RoadScore.SCORES[mode][0]:
			push_error("GAME PREVIEW: song override failed")
			quit(1)
			return
	game_config["tracks"]["6"]["road"]=["bad"]
	if GamePreview.configure(game_config):
		push_error("GAME PREVIEW: invalid score accepted")
		quit(1)
		return
	GamePreview.reset()
	# Check actual authored set piece placement, not just configuration.
	var loops := 0
	for mode in range(6,28):
		var entry := Level.metadata_for(mode-6)
		var duration := float(entry["preview_seconds"])
		var cues := Chart.resolve(mode,str(entry["file"]),duration,0.0,true)
		var sections := Choreography.build(mode,duration,0.0,cues,entry.get("route",[]))
		var count := 0
		var required_count := 0
		for section: Dictionary in sections:
			if section["kind"] == "LOOP ROUTE":
				push_error("AUTHORED MUSIC: a Levels loop still permits the Endless bypass")
				quit(1)
				return
			if LevelLoop.is_required(str(section["kind"])):
				required_count += 1
			if not section.has("set_piece"):
				continue
			count += 1
			if LevelLoop.is_required(str(section["kind"])):
				loops += 1
			if section["kind"] in Choreography.COMPLEX_PIECES and mode in [6,21,22,25]:
				push_error("AUTHORED MUSIC: complex attraction conflicts with modifier")
				quit(1)
				return
			for checkpoint: float in Choreography.checkpoint_times(duration):
				if float(section["start"]) < checkpoint+1.5 and float(section["end"]) > checkpoint-1.5:
					push_error("AUTHORED MUSIC: attraction overlaps checkpoint")
					quit(1)
					return
		if required_count == 0:
			push_error("AUTHORED MUSIC: no required loop in mode %d" % mode)
			quit(1)
			return
		print("AUTHORED MUSIC: mode=%d placed %d attractions (%d required loops)" % [mode,count,required_count])
		if mode in [9,10,12,15,16,18] and count < 2:
			push_error("AUTHORED MUSIC: missing headline set pieces mode=%d" % mode)
			quit(1)
			return
	if loops < 10:
		push_error("AUTHORED MUSIC: insufficient rideable loop placements")
		quit(1)
		return
	# Physical loop must invert at its crown and leave a separate upright bypass.
	var course := Course.new()
	var loop_frame: Transform3D = course.call("_loop_frame",Transform3D.IDENTITY,96.0,-30.0,280.0)
	var bypass: Transform3D = course.call("_loop_frame",Transform3D.IDENTITY,96.0,30.0,280.0)
	course.free()
	if loop_frame.basis.y.y > -0.5 or bypass.basis.y.y < 0.8 or loop_frame.origin.y < 50.0:
		push_error("AUTHORED MUSIC: loop is not a physical inversion")
		quit(1)
		return
	print("AUTHORED MUSIC: %d physical loop placements" % loops)
	var rain := Chart.resolve(12,"its_raining_men",325.464,0.0,true)
	var alt := Chart.resolve(12,"its_raining_men",325.464,0.0,false)
	if Score.lightning(12,rain,97.30)<0.5 or Score.lightning(12,rain,98.50)!=0.0 or Score.lightning(12,alt,97.30)!=0.0:
		push_error("AUTHORED MUSIC: lightning timing regression")
		quit(1)
		return
	# Synthetic timestamps are not a transcription of the recording.
	# A verified event track overrides all legacy candidates, preserves
	# arrangement cue count and pre-roll, and never fires before onset.
	var cue_count := rain.size()
	var marked: Array = [{"time":1.234,"effect":"lightning","duration":0.85,"side":-1},{"time":12.345,"effect":"lightning","duration":0.6,"side":1}]
	if not Chart.attach_visual_events(rain,marked,325.464,2.0) or rain.size()!=cue_count or Score.lightning(12,rain,3.233)>0.0 or Score.lightning(12,rain,3.234)<0.99 or Score.lightning(12,rain,4.1)>0.0 or Score.lightning(12,rain,97.30)>0.0 or Score.lightning(12,rain,14.345)<0.99:
		push_error("AUTHORED MUSIC: separate exact lightning event track regression")
		quit(1)
		return
	if Chart.valid_visual_events([{"time":1.0,"effect":"lightning"},{"time":1.2,"effect":"lightning"}],20.0):
		push_error("AUTHORED MUSIC: lightning spacing validation failed")
		quit(1)
		return
	var custom := [{"time":0.0,"gesture":"vocal","grade_keys":[0.0,0.20,-0.20,0.0]}]
	if not Chart.valid_custom_chart(custom,10.0) or Score.grade(9,custom,10.0/3.0,10.0)<0.19:
		push_error("AUTHORED MUSIC: custom grade key regression")
		quit(1)
		return
	print("AUTHORED MUSIC PASS: 22 song scores and exact cue effects")
	quit()
