extends SceneTree

const Choreography = preload("res://scripts/song_choreography.gd")
const SongLevel = preload("res://scripts/song_level.gd")
const SongChart = preload("res://scripts/song_cue_chart.gd")
const Course = preload("res://scripts/course.gd")
const SongScenery = preload("res://scripts/song_scenery.gd")
const SongEdgeArt = preload("res://scripts/song_edge_art.gd")
const AudioProfile = preload("res://scripts/song_audio_profile.gd")
const SongSky = preload("res://scripts/song_sky.gd")
const SkyShader = preload("res://shaders/neon_sky.gdshader")

func _initialize() -> void:
	_audit()

func fail(message: String) -> void:
	printerr("SONG IDENTITY REGRESSION: "+message)
	quit(1)

func _audit() -> void:
	var new_themes: Dictionary = {}
	for mode in range(25,28):
		var theme := int(SongLevel.metadata_for(mode-6)["theme"])
		if theme<19 or new_themes.has(theme) or not SongScenery.STAGES.has(theme) or not SongSky.HORIZONS.has(theme+1):
			fail("new track %d has a missing or duplicated theme" % mode)
			return
		new_themes[theme]=true
		var points: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D(Basis.IDENTITY,Vector3(0,0,-200))]
		var parent := Node3D.new()
		SongScenery.decorate(parent,points,1,theme)
		if parent.get_child_count()<2 or parent.get_child(0).mesh==null:
			fail("new track %d has missing scenery" % mode)
			parent.free()
			return
		parent.free()
	var horizon_signatures: Dictionary = {}
	var hero_material := ShaderMaterial.new()
	hero_material.shader = SkyShader
	var previous_hero := -1.0
	for variant in range(23):
		var profile := SongSky.horizon(variant)
		var signature := str(profile)
		if horizon_signatures.has(signature) or profile.size()!=6:
			fail("sky horizon %d duplicates another track" % variant)
			return
		horizon_signatures[signature]=true
		previous_hero=SongSky.apply(hero_material,float(variant),previous_hero,0.6,0.65)
		if float(hero_material.get_shader_parameter("hero_shape"))!=float(profile[0]) or not is_equal_approx(float(hero_material.get_shader_parameter("hero_radius")),float(profile[1])):
			fail("sky horizon %d failed material assignment" % variant)
			return
	# Road art must follow recording time, not changing travel speed.
	for mode in range(6,28):
		var style := SongEdgeArt.road_style(mode)
		var fallback := SongEdgeArt.road_band(mode,-1,30.0,1000.0)
		if fallback!=floori(1000.0/float(style[1])) or SongEdgeArt.road_band(mode,mode,-1.0,1000.0)!=fallback:
			fail("mode %d has broken silent or pre-roll road pattern" % mode)
			return
		if not AudioProfile.DATA.has(mode):
			continue
		var subdivisions := int(SongEdgeArt.ROAD_BANDS_PER_BEAT[mode])
		var beat_time := AudioProfile.nearest_beat(mode,30.0)
		var before := SongEdgeArt.road_band(mode,mode,beat_time-0.01,1000.0)
		var after := SongEdgeArt.road_band(mode,mode,beat_time+0.01,1000.0)
		if after!=before+1 or posmod(after,subdivisions)!=0 or after!=SongEdgeArt.road_band(mode,mode,beat_time+0.01,5000.0):
			fail("mode %d road surface missed the musical beat boundary" % mode)
			return
	# Same duration is not proof of the same recording. A different master
	# retains the authored geometry but loses recording-specific hook flags.
	for mode in [6,7,10,12,16,17,18,24]:
		var entry := SongLevel.metadata_for(mode-6)
		var duration := float(entry["preview_seconds"])
		var pre := float(entry.get("pre_roll",0.0))
		var exact := SongChart.resolve(mode,"__no_custom_provenance_test__",duration,pre,true)
		var alternate := SongChart.resolve(mode,"__no_custom_provenance_test__",duration,pre,false)
		if exact.size()!=alternate.size() or exact.is_empty():
			fail("alternate recording lost the route identity")
			return
		for i in range(exact.size()):
			if exact[i]["timing_source"]!="master" or alternate[i]["timing_source"]!="provisional" or bool(alternate[i]["checkpoint"]) or int(alternate[i]["hook_variant"])!=0 or not str(alternate[i]["accent"]).is_empty() or alternate[i]["geometry"]!=exact[i]["geometry"] or alternate[i]["time"]!=exact[i]["time"]:
				fail("mode %d alternate chart inherited master-specific cues" % mode)
				return
	var road_signatures: Dictionary = {}
	for mode in range(6,28):
		var style: Array = SongEdgeArt.road_style(mode)
		if style.size()!=5 or float(style[1])<=0.0 or int(style[3])<2 or int(style[3])>5:
			fail("mode %d lacks a valid road surface style" % mode)
			return
		var sampled: Array = [style[1],style[3]]
		for band in range(12):
			var weights := SongEdgeArt.road_weights(style,band,30)
			if weights.size()!=30:
				fail("road pattern has invalid tessellation size")
				return
			for weight: float in weights:
				if weight<0.0 or weight>0.72+0.00001:
					fail("road pattern exceeds decorative brightness")
					return
			sampled.append(str(weights))
		var signature := str(sampled)
		if road_signatures.has(signature):
			fail("mode %d duplicates another road surface pattern" % mode)
			return
		road_signatures[signature]=mode
	# Bound the measured recurrence windows; do not carry hooks over unrelated passages.
	var windows: Dictionary = {16:[[164,175,0],[224,236,0]],7:[[51.5,59.5,0],[105,113,0],[126,134,1],[142,150,1]],17:[[81.5,89.5,0],[106,114,0],[154.5,162.5,0]],18:[[64.5,76.5,0],[126,138,0]],24:[[60.5,68.5,0],[104.5,112.5,0]]}
	for mode: int in windows:
		var chart: Array = SongChart.CHARTS[mode]
		var count := 0
		for i in range(chart.size()):
			var cue: Dictionary = chart[i]
			if not bool(cue.get("checkpoint",false)):
				continue
			count += 1
			var matched := false
			for expected: Array in windows[mode]:
				if float(cue["time"])==float(expected[0]) and i+1<chart.size() and float(chart[i+1]["time"])==float(expected[1]) and int(cue.get("hook_variant",0))==int(expected[2]):
					matched = true
			if not matched:
				fail("mode %d has an unsupported recurrence window" % mode)
				return
		if count != windows[mode].size():
			fail("mode %d lost recurrence windows" % mode)
			return
	# Recurrence candidates from the supplied masters, not assumed choruses.
	if SongChart.CHORUS_CUES[6] != [2,4] or not SongChart.CHORUS_CUES[7].is_empty() or SongChart.CHORUS_CUES[9] != [4,5]:
		fail("unsupported recurring phrases returned to legacy cue charts")
		return
	var spell_chart: Array = SongChart.CHARTS[10]
	if int(spell_chart[4].get("hook_variant",0))!=1 or int(spell_chart[8].get("hook_variant",0))!=1 or Choreography.hook_for(10,0)==Choreography.hook_for(10,1):
		fail("More Spell on You has lost its two recurring motif families")
		return
	var spell_a := {"chorus":true,"hook_variant":0,"phase":2,"sub":0}
	var spell_b := {"chorus":true,"hook_variant":1,"phase":4,"sub":0}
	if is_equal_approx(Choreography.hook_lane(10,spell_a,0,30.0),Choreography.hook_lane(10,spell_b,0,30.0)) or Choreography.challenge(10,2,0,true,0)==Choreography.challenge(10,4,0,true,1):
		fail("alternate hook does not affect actual obstacle choreography")
		return

	var edge_signatures: Dictionary = {}
	for mode in range(6,28):
		var shape: Array = SongEdgeArt.shape_for(mode)
		var key := str(shape)
		if shape.size()<4 or edge_signatures.has(key):
			fail("mode %d has a duplicate or empty road-edge silhouette" % mode)
			return
		edge_signatures[key]=true
		for point: Vector2 in shape:
			if point.x<0.0 or point.y<0.0:
				fail("mode %d edge art intrudes into the driving corridor" % mode)
				return
		var section := {"start":5.0,"end":9.0,"profile_mode":mode,"pre_roll":0.0}
		var times := SongEdgeArt.marker_times(section,8)
		var prior := 5.0
		if times.is_empty() or times.size()>8:
			fail("mode %d has an invalid number of edge markers" % mode)
			return
		for at: float in times:
			if at<=prior or at>=9.0:
				fail("mode %d edge markers are outside their musical phrase" % mode)
				return
			prior=at
			if AudioProfile.DATA.has(mode):
				var beat := AudioProfile.beat_cycles(mode,at,1.0,1.0)
				if absf(beat-roundf(beat))>0.0001:
					fail("mode %d road-edge marker missed the measured beat grid" % mode)
					return

	var row_signatures: Dictionary = {}
	for id in range(6,28):
		if id in [21,22]:
			continue
		var previous := 0.0
		var pattern: Array[float] = []
		for row in range(3):
			var f := Choreography.row_fraction(id,row,3)
			if f<0.16 or f>0.84 or f-previous<0.16:
				fail("mode %d has invalid obstacle row timing" % id)
				return
			previous=f
			pattern.append(f)
		var key := JSON.stringify(pattern)
		if row_signatures.has(key):
			fail("mode %d duplicates another rhythmic obstacle phrase" % id)
			return
		row_signatures[key]=id

	# Measured recordings use a song-specific phrase cadence, with a safe
	# fallback for missing or alternate masters.
	var cadence_signatures: Dictionary = {}
	for id in range(6,28):
		var calm := Choreography.phrase_seconds(id,id,0.0)
		var peak := Choreography.phrase_seconds(id,id,1.0)
		if calm < 2.8 or calm > 4.5 or peak < 2.8 or peak > calm:
			fail("mode %d has an unsafe musical phrase cadence" % id)
			return
		if not is_equal_approx(Choreography.phrase_seconds(id,-1,0.5),3.65):
			fail("mode %d applied a measured cadence to an unknown recording" % id)
			return
		cadence_signatures["%.3f:%.3f" % [calm,peak]] = true
	if cadence_signatures.size() < 10:
		fail("song phrase cadences are excessively repetitive")
		return


	var unique: Dictionary = {}
	var unique_themes: Dictionary = {}
	var unique_catalog_routes: Dictionary = {}
	var unique_generated_routes: Dictionary = {}
	var unique_landmarks: Dictionary = {}
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SkyShader
	var applied_variant := SongSky.apply(sky_material,3.0,-1.0,0.17,0.65)
	var opening_tint: Color = sky_material.get_shader_parameter("song_tint")
	applied_variant = SongSky.apply(sky_material,3.0,applied_variant,0.82,0.65)
	var hook_tint: Color = sky_material.get_shader_parameter("song_tint")
	if opening_tint.is_equal_approx(hook_tint):
		fail("sky tint does not react to later cues when the song theme stays unchanged")
		return
	if not is_equal_approx(float(sky_material.get_shader_parameter("sky_variant")),3.0) or not is_equal_approx(float(sky_material.get_shader_parameter("song_mix")),0.65):
		fail("song sky identity or mix was not applied correctly")
		return
	applied_variant = SongSky.apply(sky_material,3.0,applied_variant,0.41,0.0)
	if not is_equal_approx(float(sky_material.get_shader_parameter("song_mix")),0.0):
		fail("song sky did not disable its tint mix outside an active song phase")
		return
	var valid_challenges := ["orbit","pillars","slalom","gate","weave","offset","spotlight","heat"]
	for mode in range(6,28):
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
		var stage: Array = SongScenery.STAGES.get(theme,[])
		if stage.size()!=9 or float(stage[1])<225.0 or float(stage[2])<float(stage[1]) or int(stage[7])<2:
			fail("mode %d lacks a safe scenery staging profile" % mode)
			return
		var stage_fingerprint := "stage:"+JSON.stringify(stage)
		if unique.has(stage_fingerprint):
			fail("mode %d duplicates another song's scenery arrangement" % mode)
			return
		unique[stage_fingerprint] = mode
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
		course.set("tutorial_layout",mode==25)
		course.set("song_sections",sections)
		var lane_offset := float(metadata.get("offset",22.0 if mode==25 else 30.0))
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
		var geometry_sequence: Array[String] = []
		for section: Dictionary in sections:
			geometry_sequence.append(str(section.get("kind","")))
		var generated_fingerprint: String = JSON.stringify(geometry_sequence)
		if unique_generated_routes.has(generated_fingerprint):
			fail("modes %d and %d generate the same complete road sequence" % [int(unique_generated_routes[generated_fingerprint]),mode])
			return
		unique_generated_routes[generated_fingerprint] = mode
		var scenery_points: Array[Transform3D] = []
		for point_index in range(12):
			var frame := Transform3D.IDENTITY
			frame.origin = Vector3(0.0,0.0,-float(point_index)*24.0)
			scenery_points.append(frame)
		var verse_node := Node3D.new()
		var chorus_node := Node3D.new()
		SongScenery.decorate(verse_node,scenery_points,mode-6,theme,{"energy":0.38,"chorus":false,"sub":0,"hue":0.17,"cue_accent":""})
		SongScenery.decorate(chorus_node,scenery_points,mode-6,theme,{"energy":0.92,"chorus":true,"sub":0,"hue":0.82,"cue_accent":"lightning"})
		if verse_node.get_child_count()<2 or chorus_node.get_child_count()<=verse_node.get_child_count():
			fail("mode %d does not add its own landmark at the musical hook" % mode)
			verse_node.free()
			chorus_node.free()
			return
		var verse_sign := verse_node.get_child(0) as MeshInstance3D
		var chorus_sign := chorus_node.get_child(0) as MeshInstance3D
		if verse_sign == null or chorus_sign == null or verse_sign.mesh == null or chorus_sign.mesh == null:
			fail("mode %d failed to build its song-specific roadside art" % mode)
			verse_node.free()
			chorus_node.free()
			return
		var verse_mesh := verse_sign.mesh as ArrayMesh
		var chorus_mesh := chorus_sign.mesh as ArrayMesh
		if verse_mesh == null or chorus_mesh == null:
			fail("mode %d did not create array-backed landmark geometry" % mode)
			verse_node.free()
			chorus_node.free()
			return
		var verse_arrays: Array = verse_mesh.surface_get_arrays(0)
		var chorus_arrays: Array = chorus_mesh.surface_get_arrays(0)
		var verse_vertices: PackedVector3Array = verse_arrays[Mesh.ARRAY_VERTEX]
		var chorus_vertices: PackedVector3Array = chorus_arrays[Mesh.ARRAY_VERTEX]
		var verse_colors: PackedColorArray = verse_arrays[Mesh.ARRAY_COLOR]
		var chorus_colors: PackedColorArray = chorus_arrays[Mesh.ARRAY_COLOR]
		var landmark_fingerprint := ""
		for vertex: Vector3 in verse_vertices:
			landmark_fingerprint += "%.3f,%.3f,%.3f;" % [vertex.x,vertex.y,vertex.z]
		if unique_landmarks.has(landmark_fingerprint):
			fail("modes %d and %d share the same primary roadside landmark geometry" % [int(unique_landmarks[landmark_fingerprint]),mode])
			verse_node.free()
			chorus_node.free()
			return
		unique_landmarks[landmark_fingerprint] = mode
		if chorus_vertices.size()<=verse_vertices.size() or verse_colors.is_empty() or chorus_colors.is_empty() or verse_colors[0].is_equal_approx(chorus_colors[0]):
			fail("mode %d scenery does not respond to its cue accent and section hue" % mode)
			verse_node.free()
			chorus_node.free()
			return
		verse_node.free()
		chorus_node.free()
		if sections.size() < 4:
			fail("mode %d generated too few musical road sections" % mode)
			return
		var geometries: Dictionary = {}
		for section: Dictionary in sections:
			geometries[str(section.get("kind",""))] = true
		if geometries.size() < 3:
			fail("mode %d generated a visually repetitive route" % mode)
			return
	if unique_themes.size()!=22 or unique_catalog_routes.size()!=19 or unique_generated_routes.size()!=22 or unique_landmarks.size()!=22:
		fail("expected 22 scenery themes and 19 distinct catalog routes")
		return
	print("SONG IDENTITY PASS: 22 unique authored track signatures")
	quit(0)
