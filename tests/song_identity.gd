extends SceneTree

const Choreography = preload("res://scripts/song_choreography.gd")
const SongLevel = preload("res://scripts/song_level.gd")
const SongChart = preload("res://scripts/song_cue_chart.gd")
const Course = preload("res://scripts/course.gd")

func _initialize() -> void:
	_audit()

func fail(message: String) -> void:
	printerr("SONG IDENTITY REGRESSION: "+message)
	quit(1)

func _audit() -> void:
	var unique: Dictionary = {}
	var unique_themes: Dictionary = {}
	var unique_catalog_routes: Dictionary = {}
	var valid_challenges := ["orbit","pillars","slalom","gate","weave","offset","spotlight","heat"]
	for mode in range(6,25):
		var profile: Dictionary = Choreography.profile(mode)
		if profile.is_empty() or not Choreography.HOOKS.has(mode) or not Choreography.MOTIFS.has(mode):
			fail("mode %d is missing a complete song identity" % mode)
			return
		var hook_fingerprint: String = "hook:"+JSON.stringify(Choreography.HOOKS[mode])
		var motif_fingerprint: String = "motif:"+JSON.stringify(Choreography.MOTIFS[mode])
		if unique.has(hook_fingerprint) or unique.has(motif_fingerprint):
			fail("mode %d duplicates another song's hook or phrase motif" % mode)
			return
		unique[hook_fingerprint] = mode
		unique[motif_fingerprint] = mode
		for field in ["lanes","challenges","shapes","calm","surge"]:
			var values: Array = profile.get(field,[])
			if values.size() < 3:
				fail("mode %d has too few %s values" % [mode,field])
				return
			var fingerprint: String = str(field)+":"+JSON.stringify(values)
			if unique.has(fingerprint):
				fail("modes %d and %d share the same %s signature" % [int(unique[fingerprint]),mode,field])
				return
			unique[fingerprint] = mode
		var lanes: Array = profile["lanes"]
		var lowest := 1.0
		var highest := -1.0
		for value: Variant in lanes:
			var lane := float(value)
			if not is_finite(lane) or lane < -1.0 or lane > 1.0:
				fail("mode %d has an invalid normalized lane" % mode)
				return
			lowest = minf(lowest,lane)
			highest = maxf(highest,lane)
		if lowest > -0.35 or highest < 0.35:
			fail("mode %d does not use both sides of its road" % mode)
			return
		for challenge: Variant in profile["challenges"]:
			if not str(challenge) in valid_challenges:
				fail("mode %d has unsupported challenge %s" % [mode,str(challenge)])
				return
		for shape: Variant in profile["shapes"]:
			if int(shape) < 0 or int(shape) > 13:
				fail("mode %d has unsupported obstacle shape %s" % [mode,str(shape)])
				return
			if int(shape) == 5:
				fail("mode %d uses a jump-only hurdle in the ground-only campaign" % mode)
				return
		for phase in range(4):
			for sub in range(6):
				var lane := Choreography.lane_for(mode,phase,sub,phase*6+sub,30.0)
				if absf(lane) > 30.001:
					fail("mode %d produced an unreachable authored lane" % mode)
					return
				var challenge := Choreography.challenge(mode,phase,sub,false)
				if not profile["challenges"].has(challenge):
					fail("mode %d escaped its challenge vocabulary" % mode)
					return
				var shape := Choreography.obstacle_shape(mode,phase*6+sub)
				if not profile["shapes"].has(shape):
					fail("mode %d escaped its obstacle vocabulary" % mode)
					return
		var metadata: Dictionary = SongLevel.metadata_for(mode-6)
		var theme := int(metadata.get("theme",mode-6))
		if unique_themes.has(theme):
			fail("modes %d and %d share a scenery theme" % [int(unique_themes[theme]),mode])
			return
		unique_themes[theme] = mode
		var duration := float(metadata.get("preview_seconds",180.0))
		var stem := str(metadata.get("file",""))
		var cues := SongChart.resolve(mode,stem,duration,0.0)
		var route: Array = metadata.get("route",[])
		if not route.is_empty():
			var route_fingerprint: String = JSON.stringify(route)
			if unique_catalog_routes.has(route_fingerprint):
				fail("modes %d and %d share a catalog road route" % [int(unique_catalog_routes[route_fingerprint]),mode])
				return
			unique_catalog_routes[route_fingerprint] = mode
		var sections := Choreography.build(mode,duration,0.0,cues,route,0.0,true)
		var course: Node3D = Course.new()
		course.set("song_mode_id",mode)
		course.set("extra_song",metadata)
		course.set("tutorial_layout",mode==6)
		course.set("song_sections",sections)
		var lane_offset := float(metadata.get("offset",22.0 if mode==6 else 30.0))
		for section_index in range(sections.size()):
			var section: Dictionary = sections[section_index]
			for row in range(2):
				var expected_lane: float
				if bool(section.get("chorus",false)):
					expected_lane = Choreography.hook_lane(mode,section,row,lane_offset)
				else:
					expected_lane = Choreography.lane_for(mode,int(section.get("phase",0)),int(section.get("sub",0))+row,section_index+row,lane_offset)
				var actual_lane := float(course.call("_song_signature_lane",section_index,row))
				if absf(actual_lane-expected_lane)>0.001:
					fail("mode %d cue hazard lane diverges from its authored road signature" % mode)
					course.free()
					return
		course.free()
		if sections.size() < 4:
			fail("mode %d generated too few musical road sections" % mode)
			return
		var geometries: Dictionary = {}
		for section: Dictionary in sections:
			geometries[str(section.get("kind",""))] = true
		if geometries.size() < 3:
			fail("mode %d generated a visually repetitive route" % mode)
			return
	if unique_themes.size()!=19 or unique_catalog_routes.size()!=16:
		fail("expected 19 scenery themes and 16 distinct catalog routes")
		return
	print("SONG IDENTITY PASS: 19 unique authored track signatures")
	quit(0)
