extends Node3D
const Preview = preload("res://scripts/game_preview.gd")
## Endless ribbon generator. Progress is arc length, not world X.
## Each chunk owns its mesh, collision surface and obstacles.

const CHUNK_LENGTH := 192.0
const STEP := 1.0
const STEPS := 192
const HALF_WIDTH := 60.0
const CROSS_STEPS := 30
const THICKNESS := 0.45
const COLOR_CYCLE := 12000.0
const AHEAD := 5
const BEHIND := 2
const REBASE_DISTANCE := 2048.0
const RECOVERY_ACCEL := 18.0
const RECOVERY_HALF_WIDTH := 6.0
const SPECIAL_TRACKS: Array[String] = ["SPLIT ROUTE", "GAP CROSSING", "CORKSCREW TUNNEL", "HALFPIPE", "STACKED ROUTES", "SLIPSTREAM", "LOOP ROUTE"]
const RunnerRules = preload("res://scripts/runner.gd")
const SongHazardBounds = preload("res://scripts/song_hazard_bounds.gd")
const ObstacleGrid = preload("res://shaders/obstacle_grid.gdshader")
const StormRules = preload("res://scripts/storm.gd")

var chunks: Dictionary = {}
var next_index := 0
var chunk_starts: Array[float] = [0.0]
var tail := Vector3.ZERO
var yaw := 0.0
var rng := RandomNumberGenerator.new()
var surface_mat: StandardMaterial3D
var line_mat: StandardMaterial3D
var origin_shift := Vector3.ZERO
var terrain_bag: Array[String] = []
var last_kind := ""
var sustained_roll_queue: Array[String] = []
var sustained_roll_sign := 1.0
var route_forecast: Dictionary = {}
var pursuit_context: Dictionary = {}
var demanding_sections := 0
var recovery_sections := 0
var rejected_layouts := 0
var fixed_daily_layout := false
var song_layout := false
var tutorial_layout := false
var fame_layout := false
var dark_stage := false
var stage_materials: Dictionary = {}
const StageShader = preload("res://shaders/fame_stage.gdshader")
var extra_song: Dictionary = {}
var song_modifier: Dictionary = {}
var song_cues: Array = []
var endless_style: Dictionary = {}
var endless_song_events: Array[Dictionary] = []
var mesh_endless_style: Dictionary = {}
const SongChart = preload("res://scripts/song_cue_chart.gd")
const SongPace = preload("res://scripts/song_pace.gd")
const SongChoreography = preload("res://scripts/song_choreography.gd")
const SongAudioProfile = preload("res://scripts/song_audio_profile.gd")
const SongReactivity = preload("res://scripts/song_reactivity.gd")
var song_sections: Array[Dictionary] = []
var song_mode_id := -1
var song_pace: Dictionary = {}

func _song_section_count() -> int:
	if not song_sections.is_empty():
		return song_sections.size()
	if not extra_song.is_empty():
		return extra_song["route"].size()
	return TUTORIAL_COURSE.size() if tutorial_layout else (FAME_COURSE.size() if fame_layout else SONG_COURSE.size())
const FAME_COURSE: Array[String] = ["WIDE BASIN", "BANKED TURN", "DOUBLE BEND", "WIDE SLALOM", "BANKED DESCENT", "GRAND TURN", "CHICANE", "WAVE RUN", "DESCENDING SWEEP", "WIDE BASIN", "BANKED BOWL", "DOUBLE BEND", "HILLS", "S CURVE", "GRAND TURN", "WIDE SLALOM", "BANKED DESCENT", "CHICANE", "WAVE RUN", "WIDE BASIN", "DESCENDING SWEEP", "BANKED BOWL", "DOUBLE BEND", "CREST RUN", "S CURVE", "GRAND TURN", "WIDE SLALOM", "CHICANE", "BANKED DESCENT", "WAVE RUN", "DESCENDING SWEEP", "DOUBLE BEND", "BANKED BOWL", "GRAND TURN", "WIDE BASIN", "LONG DESCENT"]
var song_speed := 0.0
var song_duration := 0.0
var song_intro_duration := 0.0
const SongScenery = preload("res://scripts/song_scenery.gd")
const SongWorld = preload("res://scripts/song_world.gd")
const SongStage = preload("res://scripts/song_stage.gd")
const SongInstallations = preload("res://scripts/song_installations.gd")
const SongDirector = preload("res://scripts/song_director.gd")
const SongPortals = preload("res://scripts/song_portals.gd")
const QueenOpening = preload("res://scripts/queen_opening.gd")
const QueenTunnel = preload("res://scripts/queen_tunnel.gd")
const LevelLoop = preload("res://scripts/level_loop.gd")
const QueenAscent = preload("res://scripts/queen_ascent.gd")
const QueenOutro = preload("res://scripts/queen_outro.gd")
const WarWheel = preload("res://scripts/war_wheel.gd")
const WarOpening = preload("res://scripts/war_opening.gd")
const CampaignRide = preload("res://scripts/campaign_ride.gd")
const VegasPerformance = preload("res://scripts/vegas_performance.gd")
const VegasLaunch = preload("res://scripts/vegas_launch.gd")
const CampaignProps = preload("res://scripts/campaign_props.gd")
const SongEdgeArt = preload("res://scripts/song_edge_art.gd")
const TUTORIAL_COURSE: Array[String] = ["WIDE BASIN", "LONG DESCENT", "TURN", "WIDE BASIN", "HILLS", "TURN", "BANKED TURN", "LONG DESCENT", "WIDE BASIN", "S CURVE", "SLIPSTREAM", "BANKED DESCENT", "WIDE BASIN", "HILLS", "TURN", "SLIPSTREAM", "LONG DESCENT", "BANKED TURN", "WIDE BASIN", "S CURVE", "SLIPSTREAM", "LONG DESCENT", "WIDE BASIN", "LONG DESCENT"]
# Authored sequence; deterministic regardless of the rider’s speed or lane.
const SONG_COURSE: Array[String] = ["LONG DESCENT", "BANKED TURN", "WIDE SLALOM", "SLIPSTREAM", "DOUBLE BEND", "BANKED DESCENT", "GRAND TURN", "WAVE RUN", "RECOVERY RUN", "S CURVE", "DESCENDING SWEEP", "SLIPSTREAM", "BANKED BOWL", "CHICANE", "LONG DESCENT", "WIDE SLALOM", "DOUBLE BEND", "GRAND TURN", "SLIPSTREAM", "BANKED DESCENT", "WAVE RUN", "CREST RUN", "DESCENDING SWEEP", "WIDE BASIN", "LONG DESCENT"]
# Fixed sequence is a test fixture only, never the default live course.
var showcase_layout := false
var recent_kinds: Array[String] = []
var sections_since_split := 0
var sections_since_roll := 0
var sections_since_loop := 0
var sections_since_sweep := 0
const SWEEP_TRACKS: Array[String]=["GRAND TURN","DESCENDING SWEEP","DOUBLE BEND","WAVE RUN","CREST RUN","WIDE SLALOM","BANKED BOWL"]
const LOOP_MIN_SPACING := 2
const LOOP_TARGET_SPACING := 3
const LOOP_MAX_SPACING := 5
# Archive the exact generated geometry, not merely the seed: endless
# generation is adaptive to the player's speed and storm gap.
const REPLAY_CHUNK_LIMIT := 768
var replay_recipes: Array[Dictionary] = []
var replay_layout := false

func _ready() -> void:
	surface_mat = _material(Color.WHITE)
	surface_mat.vertex_color_use_as_albedo = true
	line_mat = _material(Color.WHITE)
	line_mat.vertex_color_use_as_albedo = true
	reset_course(4731)

# The Vegas score tints the existing track lights without adding light nodes.
func set_vegas_track_lights(warm: float, rainbow: float, finale: Vector2, t: float, bloom: float) -> void:
	if line_mat == null:
		return
	var hue := Color.from_hsv(fposmod(t*.7,.999),.72,1.0)
	var palette := Color(1.0,.79,.42).lerp(hue,rainbow)
	var pulse := maxf(warm,finale.x)
	var lit := Color.WHITE.lerp(palette*1.7,pulse*.80)
	line_mat.albedo_color = lit.lerp(Color(2.20,2.04,1.82),bloom).lerp(Color(.17,.12,.19),finale.y*.97)

func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func reset_course(seed_value: int) -> void:
	for data in chunks.values():
		var node: Node3D = data["node"]
		remove_child(node)
		node.queue_free()
	chunks.clear()
	replay_recipes.clear()
	replay_layout = false
	next_index = 0
	chunk_starts.assign([0.0])
	tail = Vector3.ZERO
	yaw = 0.0
	origin_shift = Vector3.ZERO
	rng.seed = seed_value
	terrain_bag.clear()
	recent_kinds.clear()
	sections_since_split = 0
	sections_since_roll = 0
	sections_since_loop = 0
	sections_since_sweep = 0
	last_kind = ""
	sustained_roll_queue.clear()
	sustained_roll_sign = 1.0
	route_forecast = {"speed": 22.0, "lane": 0.0, "gap": 92.0, "storm_speed": StormRules.INITIAL_SPEED, "time": 0.0, "min_gap": 92.0, "valid": true}
	pursuit_context.clear()
	demanding_sections = 0
	recovery_sections = 0
	rejected_layouts = 0
	stream(0.0)

func _showcase_kind(index: int) -> String:
	# Deterministic geometry fixture for headless regression tests only.
	if index == 0:
		return "HILLS"
	if index == 1:
		return "BANKED TURN"
	if index == 2:
		return "HILLS"
	if index == 3:
		return "TURN"
	if index == 4:
		return "180 BANK"
	if index == 5:
		return "360 BANK"
	# Seeded shuffle bag avoids repeated runs of the same terrain. The
	# two extreme banks occur much less often than the everyday profiles.
	if index == 6:
		return "LONG DESCENT"
	if index == 7:
		return "S CURVE"
	if index == 8:
		return "NARROW BRIDGE"
	if index == 9:
		return "ROLLING RIDGES"
	if index == 10:
		return "CAMBER WAVE"
	if index == 11:
		return "STEEP CLIMB"
	if index == 12:
		return "DROP AND RECOVERY"
	if index == 13:
		return "BANKED DESCENT"
	if index == 14:
		return "WIDE BASIN"
	if index == 15:
		return "CHICANE"
	# Long wall/ceiling sections have their own connected entrance,
	# sustained straight, and exit. The orientation stays constant across
	# the middle chunk instead of constantly twisting.
	if not sustained_roll_queue.is_empty():
		return sustained_roll_queue.pop_front()
	if index == 16:
		sustained_roll_queue.assign(["WALL RUN", "WALL EXIT"])
		return "WALL ENTRY"
	if index == 19:
		sustained_roll_queue.assign(["CEILING RUN", "CEILING EXIT"])
		return "CEILING ENTRY"
	# Showcase new route mechanics after the original introductory sequence.
	if index >= 23 and index <= 28:
		return SPECIAL_TRACKS[index - 23]
	return ""

func _kind(index: int) -> String:
	if song_layout:
		if not song_sections.is_empty():
			if index < song_sections.size():
				return str(song_sections[index]["kind"])
			return QueenOutro.TUNNEL if str(song_sections[-1]["kind"]) == QueenOutro.TUNNEL else "LONG DESCENT"
		var centerpiece := _song_centerpiece(index)
		if not centerpiece.is_empty():
			return centerpiece
		if not extra_song.is_empty():
			var intro_route: Array = extra_song.get("intro_route", [])
			if not intro_route.is_empty() and chunk_starts[index] < song_distance_at(song_intro_duration):
				return str(intro_route[mini(index, intro_route.size() - 1)])
			return str(extra_song["route"][index]) if index < _song_section_count() else "WIDE BASIN"
		if tutorial_layout:
			return TUTORIAL_COURSE[index] if index < TUTORIAL_COURSE.size() else "WIDE BASIN"
		if fame_layout:
			return FAME_COURSE[index] if index < FAME_COURSE.size() else "WIDE BASIN"
		# Safe runout after the authored sequence for very fast players.
		return SONG_COURSE[index] if index < SONG_COURSE.size() else "RECOVERY RUN"
	if not sustained_roll_queue.is_empty():
		return sustained_roll_queue.pop_front()
	if showcase_layout:
		var fixture := _showcase_kind(index)
		if not fixture.is_empty():
			return fixture
	if index == 0:
		# Start with a forgiving accelerating section, but not the same
		# section or longitudinal profile every run.
		var opening: Array[String] = ["HILLS", "LONG DESCENT", "WIDE BASIN", "SLIPSTREAM", "BANKED DESCENT"]
		return opening[rng.randi_range(0, opening.size() - 1)]
	# Never interrupt a committed wall/ceiling sequence. Insert a full
	# recovery section after repeated demanding terrain or a poor forecast.
	if demanding_sections >= 2 or (last_kind != "RECOVERY RUN" and float(route_forecast.get("gap", 92.0)) < 38.0 and float(route_forecast.get("speed", 22.0)) < float(route_forecast.get("storm_speed", 14.0)) + 12.0):
		if showcase_layout:
			return "RECOVERY RUN"
		var recovery: Array[String] = ["RECOVERY RUN", "LONG DESCENT", "SLIPSTREAM", "BANKED DESCENT"]
		recovery.erase(last_kind)
		return recovery[rng.randi_range(0, recovery.size() - 1)]
	# Loops get an independent cadence instead of a rare branch lottery.
	# Never interrupt a wall/ceiling sequence or override recovery above.
	if not showcase_layout and index >= 3 and sections_since_loop >= LOOP_MIN_SPACING and last_kind != "LOOP ROUTE":
		if sections_since_loop >= LOOP_MAX_SPACING or (sections_since_loop >= LOOP_TARGET_SPACING and rng.randf() < 0.80):
			return "LOOP ROUTE"
	# Long flowing bends have a dedicated cadence, without interrupting loops
	# or the already committed wall/ceiling sequences.
	if not showcase_layout and index>=2 and sections_since_sweep>=3:
		var sweep_choices: Array[String]=[]
		for profile in SWEEP_TRACKS:
			if not recent_kinds.has(profile):
				sweep_choices.append(profile)
		if not sweep_choices.is_empty():
			return sweep_choices[rng.randi_range(0,sweep_choices.size()-1)]
	# Wall and ceiling sequences recur much more often than the random bag.
	if not showcase_layout and index>=2 and (sections_since_roll>=4 or (sections_since_roll>=2 and rng.randf()<0.42)):
		if rng.randf()<0.52:
			sustained_roll_queue.assign(["WALL RUN","WALL EXIT"])
			return "WALL ENTRY"
		sustained_roll_queue.assign(["CEILING RUN","CEILING EXIT"])
		return "CEILING ENTRY"
	# A branching stretch roughly every 3–5 ordinary sections, rather
	# than one appearance per 23-profile bag. Stacked decks count too.
	if not showcase_layout and index >= 2 and (sections_since_split >= 4 or (sections_since_split >= 2 and rng.randf() < 0.40)):
		if index >= 3 and sections_since_loop >= LOOP_MIN_SPACING and last_kind != "LOOP ROUTE" and rng.randf() < 0.65:
			return "LOOP ROUTE"
		return "STACKED ROUTES" if rng.randf()<0.18 else "SPLIT ROUTE"
	# Bias ordinary stretches toward the current song without interrupting
	# recovery, loops, or committed multi-chunk wall/ceiling sequences.
	if not endless_style.is_empty() and not showcase_layout and rng.randf() < 0.72:
		var choices: Array[String] = []
		for route_kind: String in endless_style.get("route",[]):
			if route_kind != last_kind and not recent_kinds.has(route_kind) and not is_extreme_bank(route_kind) and not route_kind in SPECIAL_TRACKS:
				choices.append(route_kind)
		if not choices.is_empty():
			return choices[rng.randi_range(0,choices.size()-1)]
	if terrain_bag.is_empty():
		terrain_bag.assign(["HILLS", "TURN", "BANKED TURN", "LONG DESCENT", "S CURVE", "NARROW BRIDGE", "ROLLING RIDGES", "CAMBER WAVE", "STEEP CLIMB", "DROP AND RECOVERY", "BANKED DESCENT", "WIDE BASIN", "CHICANE", "180 BANK", "360 BANK", "WALL ENTRY", "CEILING ENTRY", "SPLIT ROUTE", "CORKSCREW TUNNEL", "HALFPIPE", "STACKED ROUTES", "SLIPSTREAM"])
		terrain_bag.append_array(SWEEP_TRACKS)
	var candidates: Array[int] = []
	for i in range(terrain_bag.size()):
		var candidate := terrain_bag[i]
		if candidate == last_kind or recent_kinds.has(candidate):
			continue
		# Give the player an acceleration runway before difficult geometry.
		if index < 2 and (is_extreme_bank(candidate) or candidate in ["SPLIT ROUTE", "STACKED ROUTES", "STEEP CLIMB", "NARROW BRIDGE"]):
			continue
		candidates.append(i)
	if candidates.is_empty():
		for i in range(terrain_bag.size()):
			if terrain_bag[i] != last_kind and (index >= 2 or not is_extreme_bank(terrain_bag[i])):
				candidates.append(i)
	var choice := rng.randi_range(0, terrain_bag.size() - 1) if candidates.is_empty() else candidates[rng.randi_range(0, candidates.size() - 1)]
	var result: String = terrain_bag[choice]
	terrain_bag.remove_at(choice)
	if result == "WALL ENTRY":
		sustained_roll_queue.assign(["WALL RUN", "WALL EXIT"])
	elif result == "CEILING ENTRY":
		sustained_roll_queue.assign(["CEILING RUN", "CEILING EXIT"])
	return result

func is_sustained_roll(kind: String) -> bool:
	return kind.begins_with("WALL ") or kind.begins_with("CEILING ")

func is_extreme_bank(kind: String) -> bool:
	return kind == "180 BANK" or kind == "360 BANK" or is_sustained_roll(kind) or kind in ["CORKSCREW TUNNEL", "HALFPIPE"]

func width_for_kind(kind: String, u: float) -> float:
	if CampaignRide.is_kind(kind):
		return CampaignRide.width(kind,u)
	var envelope := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.75, 1.0, u))
	if kind == "NARROW BRIDGE":
		return lerpf(HALF_WIDTH, 30.0, envelope)
	if kind == "WIDE BASIN":
		return lerpf(HALF_WIDTH, 78.0, envelope)
	return HALF_WIDTH

# The opening widens continuously in song time. Use exactly the same
# width for the mesh, collision lane mapping and runner constraints.
func _width_at_distance(kind: String, u: float, distance: float) -> float:
	if song_layout and kind in ["QUEEN OPENING",QueenOutro.TUNNEL]:
		var pre := float(song_sections[0].get("pre_roll",0.0)) if not song_sections.is_empty() else 0.0
		var at := QueenOpening.local_time(song_time_at(distance),song_duration,pre)
		return QueenOutro.road_half_width(at) if kind == QueenOutro.TUNNEL else QueenOpening.road_half_width(at)
	return width_for_kind(kind,u)

func chunk_index_at(distance: float) -> int:
	var index := clampi(chunk_starts.bsearch(maxf(0.0, distance), false) - 1, 0, maxi(0, next_index - 1))
	# At the exact lip, a rider on the audio cue already uses the lower deck.
	if song_layout and song_mode_id==WarOpening.MODE and index+1<next_index and index+1<song_sections.size():
		if distance>=chunk_starts[index+1] and str(song_sections[index+1]["kind"])==WarOpening.LEDGE_LANDING:
			return index+1
	return index

func bank_length(kind: String, planned_speed: float) -> float:
	if kind in SWEEP_TRACKS:
		return maxf(640.0,planned_speed*5.5)
	if is_extreme_bank(kind) or kind in ["BANKED TURN", "TURN", "BANKED DESCENT", "S CURVE", "CHICANE", "CAMBER WAVE", "STACKED ROUTES", "SPLIT ROUTE", "SLIPSTREAM"]:
		# Scale length, not roll angle; no change to already generated road.
		return CHUNK_LENGTH * clampf(planned_speed / 65.0, 1.0, 8.0)
	return CHUNK_LENGTH

func half_width_at(distance: float) -> float:
	var index := chunk_index_at(distance)
	var kind := section_name(distance)
	var length := chunk_starts[index + 1] - chunk_starts[index]
	var u := clampf((distance - chunk_starts[index]) / length, 0.0, 1.0)
	return _width_at_distance(kind,u,distance)

func _roll_ease(u: float) -> float:
	# Integrate a softly eased angular velocity with a long constant-rate
	# middle. Unlike cubic smoothstep, this avoids a sharp peak roll rate.
	var t := clampf(u, 0.0, 1.0)
	var ramp := 0.18
	var scale := 1.0 - ramp
	if t < ramp:
		var x := t / ramp
		return 0.5 * ramp * (x - sin(PI * x) / PI) / scale
	if t > 1.0 - ramp:
		var x := (1.0 - t) / ramp
		return 1.0 - 0.5 * ramp * (x - sin(PI * x) / PI) / scale
	return (t - ramp * 0.5) / scale

func _orientation(kind: String, u: float, start_yaw: float, target_yaw: float, bank_sign: float = 1.0, strength: float = 1.0) -> Basis:
	var angle := lerpf(start_yaw, target_yaw, smoothstep(0.0, 1.0, u))
	var pitch := 0.0
	var roll := 0.0
	if kind == "HILLS":
		pitch = -0.32 * sin(TAU * u) - 0.15 * sin(PI * u)
	elif kind == "BANKED TURN":
		roll = signf(target_yaw - start_yaw) * 0.64 * sin(PI * u) * sin(PI * u)
	elif kind == "TURN":
		roll = signf(target_yaw - start_yaw) * 0.18 * sin(PI * u) * sin(PI * u)
	elif kind == "LONG DESCENT":
		pitch = -0.44 * sin(PI * u) * strength
	elif kind == "RECOVERY RUN":
		pitch = -0.32 * sin(PI * u)
	elif kind == "SLIPSTREAM":
		pitch = -0.18 * sin(PI * u)
	elif kind == "CORKSCREW TUNNEL":
		roll = bank_sign * TAU * _roll_ease(u)
	elif kind == "STEEP CLIMB":
		# Shorter, gentler sustained climb with shallow downhill approaches.
		pitch = (0.28 * pow(sin(PI * u), 4.0) - 0.10 * pow(sin(TAU * u), 2.0)) * strength
	elif kind == "ROLLING RIDGES":
		pitch = 0.23 * sin(TAU * 2.0 * u) * strength
	elif kind == "DROP AND RECOVERY":
		pitch = (-0.62 * exp(-pow((u - 0.28) / 0.15, 2.0)) + 0.30 * exp(-pow((u - 0.68) / 0.17, 2.0))) * sin(PI * u) * strength
	elif kind == "S CURVE":
		angle = clampf(start_yaw + bank_sign * 0.33 * sin(TAU * u) * sin(PI * u) * strength, -1.25, 1.25)
		roll = bank_sign * 0.32 * sin(TAU * u) * sin(PI * u)
	elif kind == "CHICANE":
		angle = clampf(start_yaw + bank_sign * 0.18 * sin(TAU * 2.0 * u) * sin(PI * u) * strength, -1.25, 1.25)
		roll = bank_sign * 0.23 * sin(TAU * 2.0 * u) * sin(PI * u)
	elif kind == "CAMBER WAVE":
		roll = bank_sign * 0.46 * sin(TAU * u) * sin(PI * u) * strength
		pitch = -0.10 * sin(TAU * u)
	elif kind == "BANKED DESCENT":
		pitch = -0.34 * sin(PI * u) * strength
		roll = signf(target_yaw - start_yaw) * 0.52 * sin(PI * u) * sin(PI * u)
	elif kind == "WIDE BASIN":
		pitch = -0.20 * sin(TAU * u) * strength
	elif kind=="GRAND TURN":
		roll=signf(target_yaw-start_yaw)*0.48*pow(sin(PI*u),2.0)
		pitch=-0.08*sin(PI*u)
	elif kind=="DESCENDING SWEEP":
		roll=signf(target_yaw-start_yaw)*0.58*pow(sin(PI*u),2.0)
		pitch=-0.36*sin(PI*u)*strength
	elif kind=="DOUBLE BEND":
		angle=clampf(start_yaw+bank_sign*0.95*sin(TAU*u)*pow(sin(PI*u),1.3),-1.25,1.25)
		roll=bank_sign*0.45*sin(TAU*u)*sin(PI*u)
		pitch=-0.11*sin(PI*u)
	elif kind=="WAVE RUN":
		pitch=(-0.18*sin(TAU*3.0*u)-0.13*sin(PI*u))*strength
		roll=bank_sign*0.22*sin(TAU*2.0*u)*sin(PI*u)
	elif kind=="CREST RUN":
		pitch=(0.24*sin(TAU*u)-0.16*sin(PI*u))*strength
	elif kind=="WIDE SLALOM":
		angle=clampf(start_yaw+bank_sign*0.72*sin(TAU*2.0*u)*pow(sin(PI*u),2.0),-1.25,1.25)
		roll=bank_sign*0.37*sin(TAU*2.0*u)*sin(PI*u)
		pitch=-0.10*sin(PI*u)
	elif kind=="BANKED BOWL":
		pitch=-0.33*sin(TAU*u)*strength
		roll=bank_sign*0.44*sin(PI*u)*sin(PI*u)
	elif is_sustained_roll(kind):
		var target_roll := PI * 0.5 if kind.begins_with("WALL ") else PI
		var progress := 1.0
		if kind.ends_with("ENTRY"):
			progress = _roll_ease(u)
		elif kind.ends_with("EXIT"):
			progress = 1.0 - _roll_ease(u)
		roll = bank_sign * target_roll * progress
	elif kind == "180 BANK":
		# A smooth half-roll to an inverted stretch, then unwind.
		# Entry and exit are both upright so neighboring chunks join cleanly.
		roll = bank_sign * PI * _roll_ease(u / 0.44) * (1.0 - _roll_ease((u - 0.56) / 0.44))
	elif kind == "360 BANK":
		# Continuous barrel roll with zero roll rate at both seams.
		roll = bank_sign * TAU * _roll_ease(u)
	var heading := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-sin(angle), 0, cos(angle))
	var forward := heading * cos(pitch) + Vector3.UP * sin(pitch)
	forward = forward.normalized()
	var right := (side - forward * side.dot(forward)).normalized().rotated(forward, roll)
	var up := right.cross(forward).normalized()
	return Basis(right, up, -forward).orthonormalized()

func _build_chunk(index: int, planned_speed: float = 22.0) -> void:
	if song_layout:
		planned_speed = song_speed
	elif fixed_daily_layout:
		planned_speed = 65.0 + minf(float(index) * 2.0, 130.0)
	var kind := _kind(index)
	var start_s := chunk_starts[index]
	var length := bank_length(kind, planned_speed)
	if song_layout:
		# Divide the actual recording into the authored sections. Each chunk occupies a fixed time window.
		var count := _song_section_count()
		length = song_distance_at(_song_section_end(index)) - start_s
		if index >= count:
			length = maxf(CHUNK_LENGTH, song_speed * 6.0)
	elif not showcase_layout:
		# Independent, seeded longitudinal variation. Stretch technical
		# sections, rather than squeezing banks below the safe base length.
		length *= rng.randf_range(1.0,1.45)
		# Avoid rebuilding short chunks several times per second at extreme
		# speed. Keep normalized samples and exact mesh/collision agreement.
		length=maxf(length,clampf(planned_speed*1.65,CHUNK_LENGTH,2400.0))
		if kind in ["SPLIT ROUTE", "STACKED ROUTES", "LOOP ROUTE"]:
			length = maxf(length,maxf(560.0,planned_speed*6.0))
	var step_length := length / float(STEPS)
	# The authored showcase is a deterministic regression fixture. Its
	# climb bypass is calibrated to unit strength; random scaling is live-only.
	var strength := 1.0 if showcase_layout else rng.randf_range(0.72, 1.22)
	if song_layout and tutorial_layout:
		strength *= 0.7
	var start_yaw := yaw
	var target_yaw := yaw
	var bank_sign := -1.0 if rng.randf() < 0.5 else 1.0
	if is_sustained_roll(kind):
		if kind.ends_with("ENTRY"):
			sustained_roll_sign = bank_sign
		bank_sign = sustained_roll_sign
	if kind in ["GRAND TURN","DESCENDING SWEEP"]:
		# Deliberately sweep between opposite heading limits for 90–125
		# degree corners, while retaining forward world progress.
		var direction:= -1.0 if yaw>0.0 else 1.0
		target_yaw=clampf(yaw+direction*rng.randf_range(1.6,2.2),-1.25,1.25)
	elif kind == "TURN" or kind == "BANKED TURN" or kind == "BANKED DESCENT":
		var direction := -1.0 if yaw > 0.35 else (1.0 if yaw < -0.35 else (-1.0 if rng.randf() < 0.5 else 1.0))
		target_yaw = clampf(yaw + direction * rng.randf_range(0.75, 0.98), -1.25, 1.25)
	# Plan terrain and obstacle groups before instantiating the mesh. The
	# preview uses the same grades, slide acceleration and storm equations
	# as gameplay, with conservative lateral reach and obstacle bounds.
	var points := _make_points(kind, start_yaw, target_yaw, bank_sign, strength, step_length, index, start_s)
	var layout := _plan_obstacles(index, kind, points, step_length, planned_speed)
	var forecast := _validate_routes(index, kind, points, step_length, layout, route_forecast)
	if not song_layout and (not showcase_layout or index >= 29) and not is_extreme_bank(kind) and kind != "RECOVERY RUN" and (not bool(forecast["valid"]) or float(forecast["min_gap"]) < 14.0):
		rejected_layouts += 1
		# First remove optional obstacles; if terrain itself remains risky,
		# replace it with a clear downhill recovery stretch.
		if not showcase_layout and layout.size() > 3:
			var reduced: Array[Dictionary] = []
			for obstacle_index in range(0, layout.size(), 2):
				reduced.append(layout[obstacle_index])
			layout = reduced
			forecast = _validate_routes(index, kind, points, step_length, layout, route_forecast)
		if not bool(forecast["valid"]) or float(forecast["min_gap"]) < 14.0:
			layout.clear()
			forecast = _validate_routes(index, kind, points, step_length, layout, route_forecast)
		if not bool(forecast["valid"]) or float(forecast["min_gap"]) < 14.0:
			# Try different obstacle-free downhill profiles before falling
			# back to a recovery run; avoid making every rejected section identical.
			var alternatives: Array[String] = []
			if not showcase_layout:
				alternatives.assign(["LONG DESCENT", "SLIPSTREAM", "BANKED DESCENT"])
			while not alternatives.is_empty():
				var pick := rng.randi_range(0, alternatives.size() - 1)
				var alternate := alternatives[pick]
				alternatives.remove_at(pick)
				if alternate == last_kind:
					continue
				var alternative_length := maxf(length, bank_length(alternate, planned_speed))
				var alternative_step := alternative_length / float(STEPS)
				var alternative_points := _make_points(alternate, start_yaw, start_yaw, bank_sign, strength, alternative_step)
				var alternative_forecast := _validate_routes(index, alternate, alternative_points, alternative_step, layout, route_forecast)
				if bool(alternative_forecast["valid"]) and float(alternative_forecast["min_gap"]) >= 14.0:
					kind = alternate
					length = alternative_length
					step_length = alternative_step
					points = alternative_points
					forecast = alternative_forecast
					target_yaw = start_yaw
					break
			if not bool(forecast["valid"]) or float(forecast["min_gap"]) < 14.0:
				kind = "RECOVERY RUN"
				target_yaw = start_yaw
				length = bank_length(kind, planned_speed)
				step_length = length / float(STEPS)
				points = _make_points(kind, start_yaw, target_yaw, bank_sign, 1.0, step_length)
				forecast = _validate_routes(index, kind, points, step_length, layout, route_forecast)
	last_kind = kind
	sections_since_loop = 0 if kind == "LOOP ROUTE" else sections_since_loop + 1
	sections_since_sweep=0 if kind in SWEEP_TRACKS else sections_since_sweep+1
	if is_sustained_roll(kind) or kind in ["180 BANK","360 BANK","CORKSCREW TUNNEL","HALFPIPE"]:
		sections_since_roll=0
	else:
		sections_since_roll+=1
	if kind in ["SPLIT ROUTE", "STACKED ROUTES", "LOOP ROUTE"]:
		sections_since_split = 0
	else:
		sections_since_split += 1
	recent_kinds.append(kind)
	if recent_kinds.size() > 4:
		recent_kinds.pop_front()
	route_forecast = forecast
	chunk_starts.append(start_s + length)
	if kind in ["RECOVERY RUN", "LONG DESCENT", "BANKED DESCENT", "SLIPSTREAM"]:
		demanding_sections = 0
		recovery_sections += 1
	elif kind in ["HILLS", "STEEP CLIMB", "ROLLING RIDGES", "DROP AND RECOVERY", "NARROW BRIDGE"] or is_extreme_bank(kind):
		demanding_sections += 1
	else:
		demanding_sections = maxi(0, demanding_sections - 1)
	if kind == WarOpening.LEDGE_LANDING:
		tail -= Vector3.UP*WarOpening.DROP_HEIGHT
	var absolute_origin := tail + origin_shift
	if replay_recipes.size() < REPLAY_CHUNK_LIMIT:
		replay_recipes.append({"index": index, "start": start_s, "length": length, "kind": kind, "origin": absolute_origin, "points": points, "layout": layout.duplicate(true), "endless_style": endless_style.duplicate(true)})
	_instantiate_chunk(index, kind, points, start_s, step_length, tail, layout, forecast, endless_style)
	tail += points[-1].origin
	yaw = target_yaw

func _instantiate_chunk(index: int, kind: String, points: Array[Transform3D], start_s: float, step_length: float, local_origin: Vector3, layout: Array[Dictionary], forecast: Dictionary = {}, style: Dictionary = {}) -> void:
	var node := Node3D.new()
	node.name = "Track_%d" % index
	node.position = local_origin
	add_child(node)
	var hazards: Array[Dictionary] = []
	mesh_endless_style = style
	_build_mesh(node, points, start_s, kind, index, step_length)
	mesh_endless_style = {}
	if kind==WarWheel.KIND:
		var wheel := MeshInstance3D.new()
		wheel.name="WarSpokedWheel"
		wheel.mesh=WarWheel.make_frame(points,width_for_kind(kind,0.0))
		wheel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(wheel)
	elif kind==WarOpening.LEDGE_LANDING:
		var edge := MeshInstance3D.new()
		edge.name="WarVerticalLedge"
		edge.mesh=WarOpening.ledge_face(points[0],width_for_kind(kind,0.0))
		edge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(edge)
	elif not style.is_empty():
		SongScenery.decorate(node,points,index,int(style.get("theme",0)))
	elif song_layout and index<song_sections.size() and bool(song_sections[index].get("queen_opening",false)):
		QueenTunnel.decorate(node,points,start_s,step_length,self,float(song_sections[index].get("pre_roll",0.0)))
	elif song_layout and kind == QueenOutro.TUNNEL:
		var pre := float(song_sections[0].get("pre_roll",0.0)) if not song_sections.is_empty() else 0.0
		QueenTunnel.decorate(node,points,start_s,step_length,self,pre,true)
	elif song_layout and kind == CampaignRide.TUNNEL:
		var shell := MeshInstance3D.new()
		shell.name = "ComposedTunnel"
		var ink: Array = CampaignProps.PALETTES.get(song_mode_id,["#6582b7","#7a94cd"])
		shell.mesh = CampaignRide.tunnel_shell(points,Color.html(str(ink[1])))
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(shell)
	elif song_layout and song_mode_id >= 6 and song_mode_id <= 27 and song_mode_id != QueenOpening.MODE:
		# Campaign landmarks are original to the song. Procedural campaign
		# stand-ins remain only in Endless and the bespoke Queen timeline.
		CampaignProps.decorate(node,points,song_mode_id,index)
	elif song_layout and not LevelLoop.is_required(kind) and not QueenAscent.is_section(kind) and not QueenOutro.is_section(kind):
		var phrase: Dictionary = song_sections[index] if index < song_sections.size() else {}
		SongScenery.decorate(node,points,index,int(extra_song.get("theme",0 if song_mode_id == 6 else (2 if fame_layout else 1))),phrase)
		if not phrase.is_empty():
			var stage := SongStage.state(song_mode_id,song_cues,float(phrase["start"]),song_duration)
			var staged := phrase.duplicate()
			staged["stage_scale"] = stage["scale"]
			staged["stage_act"] = stage["act"]
			staged["stage_peak"] = stage["peak"]
			var cue_state := SongReactivity.phase(song_mode_id,song_cues,(float(phrase["start"])+float(phrase["end"]))*0.5,song_duration)
			var direction := SongDirector.from_phase(song_mode_id,cue_state)
			staged["director_spread"] = direction.w
			staged["director_light"] = direction.z
			SongPortals.decorate(node,points,song_mode_id,staged,kind)
			SongWorld.decorate(node,points,song_mode_id,staged,song_duration)
			SongInstallations.decorate(node,points,song_mode_id,staged,kind)
			_decorate_song_phrase(node,points,phrase,kind,start_s)
			if not str(phrase.get("set_piece","")).is_empty():
				_decorate_set_piece(node,points,kind,str(phrase["set_piece"]))
	for item in layout:
		var at: float = item["at"]
		var i := mini(int(floor(at)), STEPS - 1)
		var frame := points[i].interpolate_with(points[i + 1], at - float(i))
		if bool(item.get("gate", false)):
			# Gate remains at the base road; the opening follows the marked shortcut.
			if bool(item.get("vegas",false)):
				_spawn_vegas_row(node,hazards,frame,start_s+at*step_length,item)
			else:
				_spawn_route_gate(node, hazards, frame, start_s + at * step_length, float(item["lane"]), float(item["gap"]))
		else:
			var lane: float = item["lane"]
			frame.origin += frame.basis.y * _terrain_lift(index, kind, at, lane)
			_spawn_obstacle(node, hazards, frame, start_s + at * step_length, lane, int(item["shape"]))
	if dark_stage:
		_stage_materials(node,true)
	chunks[index] = {"node": node, "points": points, "kind": kind, "hazards": hazards, "layout": layout, "forecast": forecast, "endless_style": style.duplicate(true)}

func _make_points(kind: String, start_yaw: float, target_yaw: float, bank_sign: float, strength: float, step_length: float, index: int = -1, start_s: float = 0.0) -> Array[Transform3D]:
	if QueenOutro.is_section(kind):
		return QueenOutro.points(_orientation(kind,0.0,start_yaw,start_yaw),step_length,STEPS)
	if LevelLoop.is_required(kind):
		return LevelLoop.points(_orientation(kind,0.0,start_yaw,start_yaw),step_length,STEPS)
	var section: Dictionary = song_sections[index] if song_layout and index >= 0 and index < song_sections.size() else {}
	if kind == VegasLaunch.KIND:
		return VegasLaunch.points(_orientation(kind,0.0,start_yaw,start_yaw),start_s,step_length,STEPS,song_time_at,float(section.get("pre_roll",0.0)))
	if kind==VegasPerformance.SLOT_STRAIGHT or WarOpening.is_flat(kind):
		var frame := _orientation(kind,0.0,start_yaw,start_yaw)
		var straight: Array[Transform3D] = []
		for i in range(STEPS+1):
			straight.append(Transform3D(frame,-frame.z*float(i)*step_length))
		return straight
	if CampaignRide.is_kind(kind) and str(section.get("campaign_ride",{}).get("chart",""))=="war_exchange":
		return WarOpening.points(_orientation(kind,0.0,start_yaw,start_yaw),start_s,step_length,STEPS,song_time_at,float(section.get("pre_roll",0.0)))
	if CampaignRide.is_kind(kind):
		return CampaignRide.points(kind,_orientation(kind,0.0,start_yaw,start_yaw),step_length,STEPS,section.get("campaign_ride",{}))
	var queen := bool(section.get("queen_opening",false))
	var pre := float(section.get("pre_roll",0.0))
	if QueenAscent.is_section(kind):
		var window := QueenAscent.window(song_duration,pre)
		var climb_length := song_distance_at(window.y)-song_distance_at(window.x)
		return QueenAscent.points(kind,_orientation(kind,0.0,start_yaw,start_yaw),step_length,STEPS,climb_length)
	var authored := not section.is_empty() and not song_cues.is_empty()
	# Keep unusual banks, checkpoint approaches and opening practice intact.
	if bool(section.get("checkpoint",false)) or float(section.get("start",0.0)) < song_intro_duration or is_extreme_bank(kind) or kind in SPECIAL_TRACKS or is_sustained_roll(kind):
		authored = false
	var points: Array[Transform3D] = []
	var p := Vector3.ZERO
	for i in range(STEPS + 1):
		var u := float(i) / float(STEPS)
		var basis := _orientation(kind, u, start_yaw, target_yaw, bank_sign, strength)
		if queen:
			basis = _queen_opening_basis(basis,start_s+float(i)*step_length,pre)
		else:
			basis = _music_basis(basis,authored,u,start_s+float(i)*step_length)
		points.append(Transform3D(basis, p))
		if i < STEPS:
			var mid := _orientation(kind, (float(i) + 0.5) / float(STEPS), start_yaw, target_yaw, bank_sign, strength)
			if queen:
				mid = _queen_opening_basis(mid,start_s+(float(i)+0.5)*step_length,pre)
			else:
				mid = _music_basis(mid,authored,(float(i)+0.5)/float(STEPS),start_s+(float(i)+0.5)*step_length)
			p += -mid.z * step_length
	return points

func _queen_opening_basis(basis: Basis, distance: float, pre: float) -> Basis:
	var at := QueenOpening.local_time(song_time_at(distance),song_duration,pre)
	return basis.rotated(basis.x,QueenOpening.grade(at)).orthonormalized()

func _music_basis(basis: Basis, authored: bool, u: float, distance: float) -> Basis:
	if not authored:
		return basis
	var t := song_time_at(distance)
	if t < float(song_cues[0]["time"]):
		return basis
	# Smooth seam envelope preserves adjacent road tangents and collision.
	var envelope := smoothstep(0.0,0.12,u)*(1.0-smoothstep(0.88,1.0,u))
	var existing := asin(clampf(-basis.z.y,-1.0,1.0))
	var change := SongReactivity.grade(song_mode_id,song_cues,t,song_duration)
	var stage := SongStage.state(song_mode_id,song_cues,t,song_duration)
	# Broad authored act contour: e.g. climbing brass skyline, descending
	# rocket launch, and fast motorway. Keep tutorial and special rules tame.
	change = clampf(change+float(stage["bias"])*float(stage["peak"]),-0.28,0.28)
	if song_mode_id==25:
		change = clampf(change,-0.045,0.045)
	if song_mode_id in [9,10]:
		# Voice-led songs favor the explicitly arranged rise/fall over
		# stock rollercoaster profiles, while keeping original banking.
		change -= existing*0.66
	var result := basis.rotated(basis.x,change*envelope)
	# Music-directed lateral motion, only on ordinary safe geometry.
	# Do not perturb orbital jumps, Vegas gates, lifelines or tutorial.
	if not song_mode_id in [6,21,22,25,27]:
		var director := SongDirector.from_phase(song_mode_id,SongReactivity.phase(song_mode_id,song_cues,t,song_duration))
		result = result.rotated(-result.z,clampf(director.y,-0.10,0.10)*envelope)
	return result.orthonormalized()

func _plan_live_obstacles(index: int, kind: String, points: Array[Transform3D], step_length: float, planned_speed: float) -> Array[Dictionary]:
	var layout: Array[Dictionary] = []
	if kind in ["SPLIT ROUTE", "STACKED ROUTES", "LOOP ROUTE", "CORKSCREW TUNNEL", "HALFPIPE", "GAP CROSSING"] or is_extreme_bank(kind):
		return layout
	# Multiple staggered objects per visible obstacle row. Reserve a
	# broad reachable corridor, but no longer keep the centre empty.
	var initial_lane := float(route_forecast.get("lane", 0.0))
	var safe_lane := clampf(initial_lane, -24.0, 24.0)
	if _has_recovery(kind):
		safe_lane = recovery_center(index)
	elif has_shortcut(kind):
		safe_lane = shortcut_center(index)
	var density := float(Preview.endless("obstacle_density",1.0))
	if density<=0.0:
		return layout
	var spacing := clampf(maxf(22.0, planned_speed * 0.68) / step_length / density, 14.0, 110.0 if Preview.active() else 54.0)
	var at := 35.0 if index == 0 else rng.randf_range(18.0, 28.0)
	while at < 180.0:
		var bound := width_for_kind(kind, at / CHUNK_LENGTH) - 9.0
		var before := maxi(0, int(at) - 12)
		var after := mini(STEPS, int(at) + 8)
		var grade := -points[before].basis.z.y
		var crest := grade - (-points[after].basis.z.y)
		if grade < 0.24 and crest < 0.16:
			var lanes: Array[float] = []
			for column in range(-4, 5):
				var candidate := float(column) * bound / 4.0
				if absf(candidate - safe_lane) >= 15.0 and absf(_terrain_lift(index, kind, at, candidate)) < 0.05:
					lanes.append(candidate)
			var count := mini(lanes.size(), rng.randi_range(2, 4) if index > 0 else 2)
			var placed: Array[float] = []
			for item in range(count):
				if lanes.is_empty():
					break
				var pick := rng.randi_range(0, lanes.size() - 1)
				var lane := lanes[pick]
				lanes.remove_at(pick)
				var clear := true
				for prior in placed:
					if absf(prior - lane) < 13.0:
						clear = false
				if not clear:
					continue
				placed.append(lane)
				layout.append({"at": at, "lane": lane, "shape": rng.randi_range(0, 9)})
		at += spacing * rng.randf_range(0.82, 1.18)
	return layout

func _plan_obstacles(index: int, kind: String, points: Array[Transform3D], step_length: float, planned_speed: float) -> Array[Dictionary]:
	if song_layout:
		var authored: Array[Dictionary] = []
		var count := _song_section_count()
		if index >= count-1 or index < 1 or WarOpening.is_flat(kind):
			return authored
		if index<song_sections.size():
			var reserved: Dictionary = song_sections[index]
			if bool(reserved.get("queen_opening",false)) or LevelLoop.is_required(str(reserved["kind"])) or QueenAscent.is_section(str(reserved["kind"])) or QueenOutro.is_section(str(reserved["kind"])) or CampaignRide.is_kind(str(reserved["kind"])) or Preview.safe(song_mode_id,float(reserved["start"]),float(reserved["end"]),float(reserved.get("pre_roll",0.0))):
				return authored
		if not song_hazard_event(index, step_length * float(STEPS)).is_empty():
			return authored
		# Lifeline is a continuous navigation challenge. No competing
		# randomly placed obstacles in the short approach/recovery gaps.
		if song_mode_id == 22 and str(song_modifier.get("hazard","")) == "spotlight":
			return authored
		if song_mode_id == 21 and str(song_modifier.get("steering","")) == "marquee" and index < song_sections.size():
			return _plan_vegas_rows(index,kind,step_length)
		if is_extreme_bank(kind) or kind in ["SPLIT ROUTE","STACKED ROUTES","LOOP ROUTE"]:
			return authored
		if not song_sections.is_empty():
			var section: Dictionary = song_sections[index]
			var begin := float(section["start"])
			var end := float(section["end"])
			var span := end-begin
			# Late-campaign Starman: readable but mandatory orbital lane changes.
			# Reserve the entire phrase for one gate, not competing obstacles.
			if song_mode_id == 6 and index%4 == 2 and kind != "WIDE BASIN" and span>=2.4:
				var gate_time := SongChoreography.rhythmic_time(song_mode_id,section,lerpf(begin,end,0.52),0.35,0.65)
				if gate_time>=maxf(song_intro_duration,8.0) and not SongChoreography.checkpoint_clearance(gate_time,song_duration,float(section.get("pre_roll",0.0))):
					var gate_at := (song_distance_at(gate_time)-chunk_starts[index])/step_length
					if gate_at>=10.0 and gate_at<=float(STEPS)-10.0 and width_for_kind(kind,gate_at/float(STEPS))>=43.0:
						var gate_lane := -26.0 if posmod(index/4,2)==0 else 26.0
						authored.append({"at":gate_at,"lane":gate_lane,"gap":32.0,"gate":true,"orbital":true})
						return authored
			# Four-position formations have their own visible navigation phrase.
			# Until a recording is supplied, the chart is explicitly provisional.
			if song_mode_id == 27 and index%3 == 1 and kind != "WIDE BASIN" and span>=2.4:
				var formation_time := SongChoreography.rhythmic_time(song_mode_id,section,lerpf(begin,end,0.55),0.38,0.70)
				if formation_time>=maxf(song_intro_duration,8.0) and not SongChoreography.checkpoint_clearance(formation_time,song_duration,float(section.get("pre_roll",0.0))):
					var formation_at := (song_distance_at(formation_time)-chunk_starts[index])/step_length
					if formation_at>=10.0 and formation_at<=float(STEPS)-10.0 and width_for_kind(kind,formation_at/float(STEPS))>=43.0:
						var formation_lane := float([-25.0,0.0,25.0,0.0][posmod(index/3,4)])
						authored.append({"at":formation_at,"lane":formation_lane,"gap":36.0,"gate":true,"formation":true})
						return authored
			var chorus := bool(section.get("chorus",false))
			var pattern := SongChoreography.challenge(song_mode_id,int(section["phase"]),int(section["sub"]),chorus,int(section.get("hook_variant",0)))
			var lane_offset := float(extra_song.get("offset",22.0 if tutorial_layout else 30.0))
			var gap := Preview.factor(song_mode_id,"gap",maxf(38.0,float(extra_song.get("gap",44.0 if tutorial_layout else 38.0))))
			var energy := float(section.get("energy",0.58))
			var rows := 1 if tutorial_layout or energy < 0.25 else (3 if (chorus or energy > 0.76) and span >= 2.8 and not tutorial_layout else (2 if span >= 2.4 else 1))
			rows = clampi(roundi(float(rows)*Preview.factor(song_mode_id,"obstacle_density")),0,4)
			var previous_time := -100.0
			for row in range(rows):
				var fraction := SongChoreography.row_fraction(song_mode_id,row,rows)
				var at_time := lerpf(begin,end,fraction)
				at_time = SongChoreography.rhythmic_time(song_mode_id,section,at_time,maxf(0.16,fraction-0.09),minf(0.84,fraction+0.09))
				if at_time < maxf(song_intro_duration,10.0 if tutorial_layout else 2.5) or end-at_time < 0.30 or at_time-previous_time < 0.62:
					continue
				if SongChoreography.checkpoint_clearance(at_time,song_duration,float(section.get("pre_roll",0.0))):
					continue
				previous_time = at_time
				var at := (song_distance_at(at_time)-chunk_starts[index])/step_length
				if at < 10.0 or at > float(STEPS)-10.0:
					continue
				var phrase_center := SongChoreography.row_lane(song_mode_id,section,index,row,rows,lane_offset)
				var opening := clampf(phrase_center+float(row-int(rows/2))*5.0,-27.0,27.0)
				var gate_row := kind != "WIDE BASIN" and ((pattern in ["gate","spotlight"] and row == int(rows/2)) or (chorus and pattern == "offset" and row == rows-1))
				if gate_row:
					authored.append({"at":at,"lane":opening,"gap":maxf(gap,44.0),"gate":true})
					continue
				var bound := width_for_kind(kind,at/float(STEPS))-8.0
				var candidates: Array[float] = [-48.0,-32.0,-16.0,0.0,16.0,32.0,48.0]
				var placed := 0
				for lane: float in candidates:
					if absf(lane)>bound or absf(lane-opening)<gap*0.5+8.0:
						continue
					if pattern == "slalom" and signf(lane-opening) != (-1.0 if (row+index)%2==0 else 1.0):
						continue
					if pattern == "weave" and posmod(int(lane/16.0)+row+index,2)==0:
						continue
					if pattern in ["orbit","spotlight"] and absf(lane)<24.0:
						continue
					authored.append({"at":at,"lane":lane,"shape":SongChoreography.obstacle_shape(song_mode_id,index+row*3+placed)})
					placed += 1
					if placed >= (4 if chorus else 3):
						break
		else:
			authored.append({"at":96.0,"lane":0.0,"gap":42.0,"gate":true})
		return authored
	if not showcase_layout:
		if not endless_style.is_empty() and index >= 2 and not is_extreme_bank(kind) and not kind in SPECIAL_TRACKS and kind != "WIDE BASIN":
			var pattern := str(endless_style.get("steering",""))
			if pattern in ["magic","disco","marquee","call_response"] and index%2 == 0 and planned_speed < 120.0:
				var offsets: Array[float] = [-24.0,0.0,24.0]
				if pattern == "magic":
					offsets.assign([0.0,-24.0,24.0,0.0])
				var gates: Array[Dictionary] = [{"at":96.0,"lane":offsets[posmod(index/2,offsets.size())],"gap":44.0,"gate":true}]
				return gates
			if not str(endless_style.get("hazard","")).is_empty() and index%3 == 1:
				return []
		return _plan_live_obstacles(index, kind, points, step_length, planned_speed)
	var layout: Array[Dictionary] = []
	if kind in SPECIAL_TRACKS or kind in ["RECOVERY RUN", "STEEP CLIMB", "LONG DESCENT", "NARROW BRIDGE", "ROLLING RIDGES", "DROP AND RECOVERY", "CHICANE"] or is_sustained_roll(kind):
		return layout
	var positions: Array[float] = []
	if not showcase_layout:
		if index == 0:
			positions.assign([rng.randf_range(100.0, 150.0)])
		else:
			var at := rng.randf_range(24.0, 54.0)
			while at < 170.0:
				positions.append(at)
				at += rng.randf_range(38.0, 76.0)
	elif index == 0:
		positions.assign([82.0, 137.0])
	elif index == 1:
		positions.assign([35.0, 72.0, 108.0, 144.0, 174.0])
	elif kind == "180 BANK" or kind == "360 BANK":
		positions.assign([30.0, 160.0])
	elif index < 6:
		positions.assign([18.0, 40.0, 140.0, 161.0, 180.0])
	else:
		positions.assign([32.0, 100.0, 156.0])
	var previous := -100000.0
	var reaction_spacing := maxf(28.0, planned_speed * 1.15)
	var gate := (index >= 2 and index < 6 if showcase_layout else index >= 2 and rng.randf() < 0.17 and planned_speed < 100.0 and kind in ["TURN", "BANKED TURN", "WIDE BASIN"]) and not is_extreme_bank(kind)
	var gate_lane := shortcut_center(index) if has_shortcut(kind) else (-14.0 if index % 2 == 0 else 14.0)
	for i in range(positions.size()):
		var at: float = positions[i]
		var shape_id := (index * 5 + i) % 10 if showcase_layout and index < 6 else rng.randi_range(0, 9)
		# Intro retains its shape showcase. Later layouts enforce a full
		# reaction interval, and exclude blind crests, hard slopes and edges.
		if not showcase_layout or index >= 6:
			if gate and absf(at - 94.0) * step_length < reaction_spacing:
				continue
			if (at - previous) * step_length < reaction_spacing:
				continue
			var before_i := maxi(0, int(at) - 14)
			var after_i := mini(STEPS, int(at) + 12)
			var before_grade := -points[before_i].basis.z.y
			var after_grade := -points[after_i].basis.z.y
			if before_grade > 0.075 or before_grade - after_grade > 0.10:
				continue
		var safe_lane := recovery_center(index) if _has_recovery(kind) else 0.0
		# Keep the recovery/bypass and a broad centre corridor obstacle-free.
		# Gate approach and exit stay clear around the opening.
		var bound := width_for_kind(kind, at / CHUNK_LENGTH) - 7.0
		var lane := float(rng.randi_range(-8, 8)) * 4.8
		lane = clampf(lane, -bound, bound)
		if absf(lane) < 15.0 or absf(lane - safe_lane) < 14.0 or absf(_terrain_lift(index, kind, at, lane)) > 0.02 or (gate and absf(lane - gate_lane) < 16.0):
			lane = -42.0 if safe_lane >= 0.0 else 42.0
			if gate:
				lane = -42.0 if gate_lane >= 0.0 else 42.0
			lane = clampf(lane, -bound, bound)
		if (not showcase_layout or index >= 6) and (absf(lane - safe_lane) < 14.0 or absf(lane) < 15.0):
			continue
		if has_shortcut(kind) and absf(lane - shortcut_center(index)) < 15.0:
			lane = clampf(-shortcut_center(index), -bound, bound)
		layout.append({"at": at, "lane": lane, "shape": shape_id})
		previous = at
	if gate:
		layout.append({"at": 94.0, "lane": gate_lane, "gap": 24.0, "gate": true})
	return layout

func _forecast_grade(index: int, kind: String, points: Array[Transform3D], at: float, lane: float, step_length: float) -> float:
	var i := clampi(int(round(at)), 1, STEPS - 1)
	var frame := points[i]
	var slope := (_terrain_lift(index, kind, float(i + 1), lane) - _terrain_lift(index, kind, float(i - 1), lane)) / (2.0 * step_length)
	if kind=="LOOP ROUTE":
		return (-_loop_frame(frame,float(i),lane,step_length*float(STEPS)).basis.z).y
	if kind in ["STACKED ROUTES", "SPLIT ROUTE"]:
		var change := (_cross_xy(kind, float(i + 1), lane) - _cross_xy(kind, float(i - 1), lane)) / (2.0 * step_length)
		return (-frame.basis.z + frame.basis.x * change.x + frame.basis.y * (slope + change.y)).normalized().y
	return (-frame.basis.z + frame.basis.y * slope).normalized().y

func _validate_routes(index: int, kind: String, points: Array[Transform3D], step_length: float, layout: Array[Dictionary], initial: Dictionary, begin_at: float = 0.0) -> Dictionary:
	# Evaluate distinct reachable lane choices, not merely a centreline.
	# A conservative steering rate and padded obstacle envelope account for
	# player reaction time. Predict pursuit without slowing the live storm.
	var best: Dictionary = {}
	var best_score := -INF
	for target: float in [-44.0, -28.0, -14.0, 0.0, 14.0, 28.0, 44.0]:
		if kind=="LOOP ROUTE" and target<14.0:
			continue
		var v := maxf(7.0, float(initial.get("speed", 22.0)))
		var lane := float(initial.get("lane", 0.0))
		var gap := float(initial.get("gap", 92.0))
		var storm_v := float(initial.get("storm_speed", StormRules.INITIAL_SPEED))
		var elapsed := float(initial.get("time", 0.0))
		var min_gap := gap
		var clear := true
		var at := clampf(begin_at, 0.0, float(STEPS))
		while at < float(STEPS):
			var next_at := minf(float(STEPS), at + 4.0)
			var ds := (next_at - at) * step_length
			var dt := ds / maxf(7.0, v)
			var old_lane := lane
			var bound := width_for_kind(kind, next_at / CHUNK_LENGTH) - 2.0
			var desired := clampf(target, -bound, bound)
			# Steer toward the known gate opening before entering its zone.
			for item in layout:
				if bool(item.get("gate", false)) and at < float(item["at"]) + 3.0:
					desired = float(item["lane"])
					break
			lane = move_toward(lane, desired, 12.0 * dt)
			if absf(lane) > bound or not _cell_supported(kind, next_at, lane):
				clear = false
			for item in layout:
				var obstacle_at: float = item["at"]
				if obstacle_at + 4.0 / step_length < at or obstacle_at - 4.0 / step_length > next_at:
					continue
				var cross_lane := lerpf(old_lane, lane, clampf((obstacle_at - at) / maxf(0.01, next_at - at), 0.0, 1.0))
				if bool(item.get("gate", false)):
					if absf(cross_lane - float(item["lane"])) > float(item["gap"]) * 0.5 - 1.5:
						clear = false
				elif absf(cross_lane - float(item["lane"])) < (6.0 if showcase_layout else 7.5):
					clear = false
			var grade := _forecast_grade(index, kind, points, (at + next_at) * 0.5, lane, step_length)
			v = RunnerRules.slide_speed_step(v, grade, dt)
			v += _recovery_strength(index, kind, (at + next_at) * 0.5, lane) * RECOVERY_ACCEL * dt
			if kind == "SLIPSTREAM":
				v += 14.0 * _profile_envelope(next_at) * (1.0 - smoothstep(7.0, 12.0, absf(lane - slipstream_center(index, next_at)))) * dt
			var acceleration := StormRules.ACCELERATION + StormRules.ACCELERATION_GROWTH * elapsed
			gap += ds - storm_v * dt - 0.5 * acceleration * dt * dt - StormRules.ACCELERATION_GROWTH * dt * dt * dt / 6.0
			storm_v += acceleration * dt + 0.5 * StormRules.ACCELERATION_GROWTH * dt * dt
			elapsed += dt
			min_gap = minf(min_gap, gap)
			at = next_at
		var valid := clear and min_gap > 1.0
		var score := min_gap + gap * 0.15 + v * 0.6 + (100000.0 if valid else (10000.0 if clear else 0.0))
		if score > best_score:
			best_score = score
			best = {"speed": v, "lane": lane, "gap": gap, "storm_speed": storm_v, "time": elapsed, "min_gap": min_gap, "valid": valid, "clear": clear, "target_lane": target}
	return best

func set_pursuit_context(at: float, across: float, speed: float, gap: float, storm_speed: float, elapsed: float) -> void:
	pursuit_context = {"at": at, "lane": across, "speed": speed, "gap": gap, "storm_speed": storm_speed, "time": elapsed, "min_gap": gap, "valid": true}

func _refresh_forecast() -> void:
	if song_layout or fixed_daily_layout or pursuit_context.is_empty() or next_index == 0:
		return
	var at: float = pursuit_context["at"]
	var index := chunk_index_at(at)
	if not chunks.has(index):
		return
	var prediction := pursuit_context.duplicate()
	# Reforecast the committed lookahead from the actual runner and storm.
	# Existing road stays fixed; only not-yet-generated chunks can change.
	for i in range(index, next_index):
		if not chunks.has(i):
			continue
		var data: Dictionary = chunks[i]
		var step_length := (chunk_starts[i + 1] - chunk_starts[i]) / float(STEPS)
		var begin_at := maxf(0.0, (at - chunk_starts[i]) / step_length)
		prediction = _validate_routes(i, str(data["kind"]), data["points"], step_length, data["layout"], prediction, begin_at)
	route_forecast = prediction



func biome_name(distance: float) -> String:
	var names: Array[String] = ["NEON LOWLANDS", "AMBER CANYONS", "GLACIAL RIBBONS", "VIOLET ABYSS", "EMERALD CURRENTS"]
	return names[posmod(int(floor(maxf(0.0, distance) / 2400.0)), names.size())]

func track_color(distance: float, accent: float = 0.0, saturation: float = 0.84, value: float = 0.95) -> Color:
	if not mesh_endless_style.is_empty():
		var hues: Array = mesh_endless_style.get("hues",[0.60])
		var hue := float(hues[posmod(int(distance/1600.0),hues.size())])
		return Color.from_hsv(fposmod(hue+accent,1.0),saturation,value)
	if song_layout:
		# Warm gold, deep magenta and teal inspired by a vintage stage.
		var stage_hues: Array[float] = [0.09, 0.94, 0.48, 0.79]
		if tutorial_layout:
			stage_hues.assign([0.58, 0.69, 0.79, 0.50])
		elif fame_layout:
			stage_hues.assign([0.11, 0.98, 0.78, 0.15])
		elif not extra_song.is_empty():
			stage_hues.assign(extra_song["hues"])
		var stage := int(floor(maxf(0.0, distance) / 1600.0))
		var hue := stage_hues[posmod(stage, stage_hues.size())]
		if not song_cues.is_empty():
			hue = SongChart.hue_at(song_cues,song_time_at(distance),float(song_cues[0]["hue"]))
		return Color.from_hsv(fposmod(hue + accent, 1.0), saturation, value)
	# Continuous transition between terrain palettes, with no seam flashes.
	var hues: Array[float] = [0.54, 0.09, 0.53, 0.78, 0.36]
	var zone := maxf(0.0, distance) / 2400.0
	var index := int(floor(zone))
	var blend := smoothstep(0.72, 1.0, zone - floor(zone))
	var hue := lerpf(hues[posmod(index, hues.size())], hues[posmod(index + 1, hues.size())], blend)
	return Color.from_hsv(fposmod(hue + distance / COLOR_CYCLE * 0.12 + accent, 1.0), saturation, value)

func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

func _round_mesh(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh

func _part(parent: Node3D, frame: Transform3D, lane: float, bottom: float, width: float, height: float, depth: float, mesh: Mesh, mat: Material, hazards: Array[Dictionary], at: float, group: Dictionary, profile: String = "BOX", tilt: float = 0.0) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	var grid_material := ShaderMaterial.new()
	grid_material.shader = ObstacleGrid
	var solid_material := mat as StandardMaterial3D
	grid_material.set_shader_parameter("grid_color", solid_material.albedo_color if solid_material != null else Color.WHITE)
	visual.material_override = grid_material
	var basis := frame.basis.rotated(-frame.basis.z, tilt)
	visual.transform = Transform3D(basis, frame.origin + frame.basis.x * lane + frame.basis.y * (bottom + height * 0.5))
	parent.add_child(visual)
	hazards.append({"s": at, "lane": lane, "width": width, "height": height, "bottom": bottom, "depth": depth, "profile": profile, "group": group})

func _spawn_obstacle(node: Node3D, hazards: Array[Dictionary], frame: Transform3D, at: float, lane: float, shape_id: int) -> void:
	var mat := _material(track_color(at, 0.50, 0.93, 1.0))
	var accent := _material(track_color(at, 0.50, 0.52, 1.0))
	var group := {"used": false, "shape": shape_id}
	match shape_id:
		0: # Tall rectangular block
			_part(node, frame, lane, 0.0, 3.5, 5.0, 3.0, _box_mesh(Vector3(3.5, 5.0, 3.0)), mat, hazards, at, group)
		1: # Round column
			_part(node, frame, lane, 0.0, 4.0, 5.5, 4.0, _round_mesh(2.0, 2.0, 5.5, 12), mat, hazards, at, group, "ROUND")
		2: # Cone
			_part(node, frame, lane, 0.0, 5.0, 5.5, 5.0, _round_mesh(0.0, 2.5, 5.5, 12), mat, hazards, at, group, "CONE")
		3: # Octahedral-style crystal, two tapered halves
			_part(node, frame, lane, 0.0, 4.8, 2.4, 4.8, _round_mesh(2.4, 0.0, 2.4, 4), mat, hazards, at, group, "INVERSE_CONE")
			_part(node, frame, lane, 2.4, 4.8, 3.0, 4.8, _round_mesh(0.0, 2.4, 3.0, 4), accent, hazards, at, group, "CONE")
		4: # Sphere
			var sphere := SphereMesh.new()
			sphere.radius = 2.1
			sphere.height = 4.2
			sphere.radial_segments = 16
			sphere.rings = 8
			_part(node, frame, lane, 0.0, 4.2, 4.2, 4.2, sphere, mat, hazards, at, group, "SPHERE")
		5: # Jumpable low hurdle
			_part(node, frame, lane, 0.0, 9.0, 1.35, 2.0, _box_mesh(Vector3(9.0, 1.35, 2.0)), mat, hazards, at, group)
		6: # Arch with a real opening
			_part(node, frame, lane - 3.4, 0.0, 1.5, 5.0, 2.2, _box_mesh(Vector3(1.5, 5.0, 2.2)), mat, hazards, at, group)
			_part(node, frame, lane + 3.4, 0.0, 1.5, 5.0, 2.2, _box_mesh(Vector3(1.5, 5.0, 2.2)), mat, hazards, at, group)
			_part(node, frame, lane, 3.4, 8.3, 1.6, 2.2, _box_mesh(Vector3(8.3, 1.6, 2.2)), accent, hazards, at, group)
		7: # Stair-step barrier
			_part(node, frame, lane - 2.8, 0.0, 2.8, 1.1, 2.8, _box_mesh(Vector3(2.8, 1.1, 2.8)), mat, hazards, at, group)
			_part(node, frame, lane, 0.0, 2.8, 2.4, 2.8, _box_mesh(Vector3(2.8, 2.4, 2.8)), accent, hazards, at, group)
			_part(node, frame, lane + 2.8, 0.0, 2.8, 3.8, 2.8, _box_mesh(Vector3(2.8, 3.8, 2.8)), mat, hazards, at, group)
		8: # Hexagonal prism
			_part(node, frame, lane, 0.0, 5.0, 3.6, 5.0, _round_mesh(2.5, 2.5, 3.6, 6), mat, hazards, at, group, "ROUND")
		9: # Paired spires with a central path
			_part(node, frame, lane - 3.6, 0.0, 3.0, 6.0, 3.0, _round_mesh(0.0, 1.5, 6.0, 5), mat, hazards, at, group, "CONE")
			_part(node, frame, lane + 3.6, 0.0, 3.0, 6.0, 3.0, _round_mesh(0.0, 1.5, 6.0, 5), accent, hazards, at, group, "CONE")

		10: # Tall neon spire
			_part(node,frame,lane,0.0,10.0,24.0,10.0,_round_mesh(0.0,5.0,24.0,6),mat,hazards,at,group,"CONE")
		11: # Large upright slab
			_part(node,frame,lane,0.0,12.0,20.0,7.0,_box_mesh(Vector3(12,20,7)),mat,hazards,at,group)
		12: # Crystal obelisk
			_part(node,frame,lane,0.0,10.0,13.0,10.0,_round_mesh(5.0,5.0,13.0,4),mat,hazards,at,group,"ROUND")
			_part(node,frame,lane,13.0,10.0,10.0,10.0,_round_mesh(0.0,5.0,10.0,4),accent,hazards,at,group,"CONE")
		13: # Tall paired neon pillars
			for offset: float in [-3.0,3.0]:
				_part(node,frame,lane+offset,0.0,4.5,18.0,5.0,_round_mesh(2.25,2.25,18.0,6),mat,hazards,at,group,"ROUND")

func _spawn_route_gate(node: Node3D, hazards: Array[Dictionary], frame: Transform3D, at: float, opening: float, gap_width: float) -> void:
	var mat := _material(track_color(at, 0.50, 0.92, 1.0))
	var group := {"used": false, "rewarded": false, "shape": 10, "gate": true, "opening": opening, "gap_width": gap_width}
	var left_edge := opening - gap_width * 0.5
	var right_edge := opening + gap_width * 0.5
	var left_width := left_edge + HALF_WIDTH
	var right_width := HALF_WIDTH - right_edge
	var wall_height := 42.0
	_part(node, frame, (-HALF_WIDTH + left_edge) * 0.5, 0.0, left_width, wall_height, 2.0, _box_mesh(Vector3(left_width, wall_height, 2.0)), mat, hazards, at, group)
	_part(node, frame, (right_edge + HALF_WIDTH) * 0.5, 0.0, right_width, wall_height, 2.0, _box_mesh(Vector3(right_width, wall_height, 2.0)), mat, hazards, at, group)
	# Contrasting edges visually identify the opening before the player reaches it.
	var edge_mat := _material(track_color(at, 0.20, 0.52, 1.0))
	for edge: float in [left_edge, right_edge]:
		var edge_mesh := MeshInstance3D.new()
		edge_mesh.mesh = _box_mesh(Vector3(0.18, wall_height, 2.15))
		edge_mesh.material_override = edge_mat
		edge_mesh.transform = Transform3D(frame.basis, frame.origin + frame.basis.x * edge + frame.basis.y * wall_height * 0.5)
		node.add_child(edge_mesh)

func recovery_center(index: int) -> float:
	return -28.0 if index % 2 == 0 else 28.0

func bypass_center(index: int) -> float:
	return recovery_center(index)

func _has_recovery(kind: String) -> bool:
	return kind in ["RECOVERY RUN", "LONG DESCENT", "STEEP CLIMB"]

func _recovery_strength(index: int, kind: String, local_s: float, across: float) -> float:
	if not _has_recovery(kind):
		return 0.0
	var envelope := smoothstep(12.0, 32.0, local_s) * (1.0 - smoothstep(160.0, 180.0, local_s))
	return envelope * (1.0 - smoothstep(RECOVERY_HALF_WIDTH - 2.0, RECOVERY_HALF_WIDTH, absf(across - recovery_center(index))))

func recovery_accel(distance: float, across: float, side: int = 1) -> float:
	if side < 0 or not has_distance(distance):
		return 0.0
	var index := chunk_index_at(distance)
	var local_s := (distance - chunk_starts[index]) * CHUNK_LENGTH / (chunk_starts[index + 1] - chunk_starts[index])
	return RECOVERY_ACCEL * _recovery_strength(index, section_name(distance), local_s, across)

func has_shortcut(kind: String) -> bool:
	return kind in ["HILLS", "STEEP CLIMB", "ROLLING RIDGES"]

func shortcut_center(index: int) -> float:
	return 44.0 if index % 2 == 0 else -44.0

func _shortcut_weight(index: int, kind: String, local_s: float, across: float) -> float:
	if not has_shortcut(kind):
		return 0.0
	var envelope := smoothstep(0.0, 18.0, local_s) * (1.0 - smoothstep(174.0, 192.0, local_s))
	return envelope * (1.0 - smoothstep(5.0, 13.0, absf(across - shortcut_center(index))))

func shortcut_at(distance: float, across: float) -> bool:
	if not has_distance(distance):
		return false
	var index := chunk_index_at(distance)
	var local_s := (distance - chunk_starts[index]) * CHUNK_LENGTH / (chunk_starts[index + 1] - chunk_starts[index])
	return _shortcut_weight(index, section_name(distance), local_s, across) > 0.5

func _shortcut_lift(index: int, kind: String, local_s: float, across: float) -> float:
	var u := clampf(local_s / CHUNK_LENGTH, 0.0, 1.0)
	var weight := _shortcut_weight(index, kind, local_s, across)
	if kind == "HILLS":
		# Smooth, lower-grade chord around the central valley and climb.
		var estimated_y := CHUNK_LENGTH * (0.32 / TAU * (cos(TAU * u) - 1.0) + 0.15 / PI * (cos(PI * u) - 1.0))
		var chord_y := -CHUNK_LENGTH * 0.30 / PI * smoothstep(0.0, 1.0, u)
		return (chord_y - estimated_y) * weight
	if kind == "STEEP CLIMB":
		return 10.0 * sin(TAU * u) * pow(sin(PI * u), 2.0) * weight
	if kind == "ROLLING RIDGES":
		return -3.5 * (1.0 - cos(TAU * 2.0 * u)) * weight
	return 0.0

func _terrain_lift(index: int, kind: String, local_s: float, across: float) -> float:
	if kind in SPECIAL_TRACKS or kind==VegasPerformance.SLOT_STRAIGHT or WarOpening.is_flat(kind):
		return 0.0
	var shortcut := _shortcut_lift(index, kind, local_s, across)
	# Alternate grade on major climbs: distribute the elevation change
	# over the approaches, while flattening the sharp central ascent.
	if kind == "STEEP CLIMB":
		var u := clampf(local_s / CHUNK_LENGTH, 0.0, 1.0)
		var weight := 1.0 - smoothstep(7.0, 19.0, absf(across - bypass_center(index)))
		return 10.0 * sin(TAU * u) * pow(sin(PI * u), 2.0) * weight + shortcut
	# Terrain and authored set pieces define elevations; no recurring side-lane humps.
	return shortcut

func surface_lift(distance: float, across: float) -> float:
	var index := chunk_index_at(distance)
	if not chunks.has(index):
		return 0.0
	var local_s := (distance - chunk_starts[index]) * CHUNK_LENGTH / (chunk_starts[index + 1] - chunk_starts[index])
	return _terrain_lift(index, section_name(distance), local_s, across)

func surface_position(distance: float, across: float) -> Vector3:
	# Map only needs a point, not a full tangent/normal reconstruction.
	var index := chunk_index_at(distance)
	var kind := section_name(distance)
	var local_s := _local_s(distance)
	if kind=="LOOP ROUTE":
		return surface_frame(distance,across,1).origin
	return _profile_vertex(sample(distance), kind, local_s, across, _terrain_lift(index, kind, local_s, across))

func surface_frame(distance: float, across: float, side: int = 1) -> Transform3D:
	var frame := sample(distance)
	var kind := section_name(distance)
	if kind=="LOOP ROUTE":
		var index := chunk_index_at(distance)
		var loop_frame := _loop_frame(frame,_local_s(distance),across,chunk_starts[index+1]-chunk_starts[index],side)
		if chunks.has(index):
			var loop_node: Node3D=chunks[index]["node"]
			if loop_node.has_meta("loop_top"):
				loop_frame.origin=loop_mesh_point(loop_node,_local_s(distance),across,side)
		return loop_frame
	if _special_profile(kind):
		var local_s := _local_s(distance)
		var normal := _cross_normal(kind, local_s, across)
		var up := (frame.basis.x * normal.x + frame.basis.y * normal.y).normalized()
		var before := _profile_vertex(sample(distance - 0.25), section_name(distance - 0.25), _local_s(distance - 0.25), across)
		var after := _profile_vertex(sample(distance + 0.25), section_name(distance + 0.25), _local_s(distance + 0.25), across)
		var forward := (after - before).normalized()
		if forward.length_squared() < 0.5:
			forward = -frame.basis.z
		var right := forward.cross(up).normalized()
		up = right.cross(forward).normalized()
		var point := _profile_vertex(frame, kind, local_s, across, 0.0 if side > 0 else -THICKNESS)
		return Transform3D(Basis(right * float(side), up * float(side), -forward).orthonormalized(), point)
	var lift := surface_lift(distance, across)
	var slope := (surface_lift(distance + 0.5, across) - surface_lift(distance - 0.5, across))
	var cross_slope := surface_lift(distance, across + 0.5) - surface_lift(distance, across - 0.5)
	var forward := (-frame.basis.z + frame.basis.y * slope).normalized()
	var right := (frame.basis.x + frame.basis.y * cross_slope).normalized()
	var up := right.cross(forward).normalized()
	right = forward.cross(up).normalized()
	var point := frame.origin + frame.basis.x * across + frame.basis.y * (lift if side > 0 else lift - THICKNESS)
	return Transform3D(Basis(right * float(side), up * float(side), -forward).orthonormalized(), point)

func surface_clearance(distance: float, across: float, raw_height: float, side: int) -> float:
	var lift := 0.0 if _special_profile(section_name(distance)) else surface_lift(distance, across)
	return raw_height - lift if side > 0 else lift - THICKNESS - raw_height

func lane_limit(distance: float = -1.0) -> float:
	return (HALF_WIDTH if distance < 0.0 else half_width_at(distance)) - 0.75

func _special_profile(kind: String) -> bool:
	return kind in ["CORKSCREW TUNNEL", "HALFPIPE", "STACKED ROUTES", "SPLIT ROUTE", "LOOP ROUTE"]

func _profile_envelope(local_s: float) -> float:
	return smoothstep(0.0, 45.0, local_s) * (1.0 - smoothstep(147.0, 192.0, local_s))

func _branch_envelope(local_s: float) -> float:
	# Smooth rise and fall across the entire fork. Zero slope at seams
	# and midpoint; no sharp change into a level overpass.
	var u := clampf(local_s / CHUNK_LENGTH, 0.0, 1.0)
	return pow(sin(PI * u), 2.0)

func _cross_xy(kind: String, local_s: float, across: float) -> Vector2:
	var envelope := _profile_envelope(local_s)
	if kind == "SPLIT ROUTE":
		var u := clampf(local_s / CHUNK_LENGTH, 0.0, 1.0)
		var e := _branch_envelope(local_s)
		var weight := smoothstep(0.0, 12.0, absf(across))
		if across < 0.0:
			# Narrow high ridge: two distinct crests and alternating camber.
			var center := 34.0 + 12.0 * sin(TAU * 2.0 * u)
			var bank := 0.42 * sin(TAU * 1.5 * u)
			return Vector2(across * (1.0 - 0.32 * e) - 64.0 * e * weight, e * weight * (center + bank * (across + 34.0)))
		# Wider, deeply sunken sweeping channel: a curved cross section
		# and gradual descent, followed by an uphill merge.
		var bowl := pow((across - 34.0) / 26.0, 2.0) * 9.0
		var channel := -28.0 + 10.0 * sin(TAU * u) + bowl + 0.18 * (across - 34.0) * cos(TAU * u)
		return Vector2(across * (1.0 + 0.10 * e) + 48.0 * e * weight, e * weight * channel)
	if kind in ["CORKSCREW TUNNEL", "HALFPIPE"]:
		var angle := (PI if kind == "CORKSCREW TUNNEL" else PI * 0.48) * envelope
		if angle > 0.0001:
			var radius := HALF_WIDTH / angle
			var theta := across / radius
			return Vector2(radius * sin(theta), radius * (1.0 - cos(theta)))
	if kind == "STACKED ROUTES":
		var u := clampf(local_s / CHUNK_LENGTH, 0.0, 1.0)
		var e := _branch_envelope(local_s)
		if across < 0.0:
			# Elevated flyover rises through two rolling crests.
			var weight := smoothstep(0.0, 4.0, -across) * e
			return Vector2(across + 60.0 * weight, (28.0 + 10.0*sin(TAU*2.0*u) + 0.23*(across+30.0)*sin(TAU*u))*weight)
		# Lower deck stays in a sweeping half-bowl, not a flat duplicate.
		var weight := smoothstep(0.0, 4.0, across) * e
		return Vector2(across, weight * (-8.0 + 7.0*pow((across-30.0)/30.0,2.0) + 5.0*sin(TAU*u)))
	return Vector2(across, 0.0)

func _cross_normal(kind: String, local_s: float, across: float) -> Vector2:
	if kind in ["SPLIT ROUTE", "STACKED ROUTES", "LOOP ROUTE"]:
		# Derive actual bank from each branch's geometry, not the spine.
		# Avoid differentiating across the disconnected center.
		var lo := across - 0.08
		var hi := across + 0.08
		if across < 0.0:
			hi = minf(hi, -0.0001)
		else:
			lo = maxf(lo, 0.0)
		var tangent := _cross_xy(kind, local_s, hi) - _cross_xy(kind, local_s, lo)
		if tangent.length_squared() > 0.000001:
			return Vector2(-tangent.y, tangent.x).normalized()
	if kind in ["CORKSCREW TUNNEL", "HALFPIPE"]:
		var angle := (PI if kind == "CORKSCREW TUNNEL" else PI * 0.48) * _profile_envelope(local_s)
		var theta := across / HALF_WIDTH * angle
		return Vector2(-sin(theta), cos(theta))
	return Vector2.UP * -1.0

func _cell_supported(kind: String, local_s: float, across: float) -> bool:
	if kind in ["SPLIT ROUTE","LOOP ROUTE"]:
		var opening := 12.0 * _branch_envelope(local_s)
		return absf(across) >= opening
	if kind == "GAP CROSSING":
		return true # Former jump gap is now continuous rideable geometry.
	if kind == "STACKED ROUTES":
		# A centre opening keeps the upper and lower deck physically separate.
		return absf(across) >= 4.0 * _branch_envelope(local_s)
	return true

func _local_s(distance: float) -> float:
	var index := chunk_index_at(distance)
	return (distance - chunk_starts[index]) * CHUNK_LENGTH / (chunk_starts[index + 1] - chunk_starts[index])

func fork_inner_lane(distance: float, side: float) -> float:
	if not has_distance(distance):
		return 0.0
	var kind := section_name(distance)
	if kind not in ["SPLIT ROUTE", "STACKED ROUTES", "LOOP ROUTE"]:
		return 0.0
	var local_s := floorf(_local_s(distance)) + 0.5
	if _cell_supported(kind,local_s,2.0):
		return 0.0
	# Match the actual inner boundary of the emitted 4m mesh cells.
	for inner: float in [4.0,8.0,12.0,16.0]:
		if _cell_supported(kind,local_s,inner+2.0):
			return signf(side)*(inner+0.75)
	return signf(side)*16.75

func guided_fork_lane(distance: float, current_lane: float, proposed: float, steer: float) -> float:
	var side := signf(current_lane)
	if absf(current_lane) < 0.5:
		side = -1.0 if steer < -0.05 else 1.0
	var inner := fork_inner_lane(distance,side)
	if inner == 0.0:
		return proposed
	# Inner edge is an assisted rail, NOT a surface across the gap.
	# Stay on the selected branch; only outer edges remain unassisted.
	return maxf(proposed,inner) if side > 0.0 else minf(proposed,inner)

func fork_gap_recoverable(world_pos: Vector3, projected: Vector3) -> bool:
	var at := projected.x
	var inner := absf(fork_inner_lane(at,1.0))
	if inner <= 0.0 or absf(projected.y) > inner+3.0:
		return false
	var left := surface_frame(at,-inner,1)
	var right := surface_frame(at,inner,1)
	# The lower deck remains a possible landing until the rider has
	# genuinely fallen well beneath it. Do not kill due to lateral gap.
	return world_pos.y >= minf(left.origin.y,right.origin.y)-30.0

func is_closed_pipe(distance: float) -> bool:
	return has_distance(distance) and section_name(distance)=="CORKSCREW TUNNEL" and _profile_envelope(_local_s(distance))>=0.999999

func wrap_pipe_lane(distance: float, across: float) -> float:
	if is_closed_pipe(distance):
		return wrapf(across,-HALF_WIDTH,HALF_WIDTH)
	return across

func support_at(distance: float, across: float) -> bool:
	across=wrap_pipe_lane(distance,across)
	if not has_distance(distance) or absf(across) > half_width_at(distance):
		return false
	var kind := section_name(distance)
	if kind not in ["SPLIT ROUTE", "STACKED ROUTES", "LOOP ROUTE"]:
		return true
	var local_s := floorf(_local_s(distance)) + 0.5
	# Match the emitted mesh cells (4 m across, 1 normalized metre long).
	var cell := clampf(floorf((across + HALF_WIDTH) / 4.0), 0.0, 29.0) * 4.0 - HALF_WIDTH + 2.0
	return _cell_supported(kind, local_s, cell)

func _loop_offset(local_s: float, across: float, length: float) -> Vector3:
	var u := clampf(local_s/CHUNK_LENGTH,0.0,1.0)
	var e := smoothstep(0.0,0.22,u)*(1.0-smoothstep(0.78,1.0,u))
	var t := clampf((u-0.22)/0.56,0.0,1.0)
	var w := smoothstep(0.0,12.0,absf(across))
	if across>=0.0:
		return Vector3(across+26.0*e*w,-6.0*e*w,0.0)
	# A real vertical loop with longitudinal reversal at its crown.
	# Gradual lateral progression separates its ascending/descending arms.
	var radius := length*0.145
	var spread := 48.0+84.0*smoothstep(0.0,1.0,t)
	return Vector3(across*(1.0-0.55*e)-spread*e*w,radius*(1.0-cos(TAU*t))*w,-radius*sin(TAU*t)*w)

func _loop_frame(frame: Transform3D, local_s: float, across: float, length: float, side: int = 1) -> Transform3D:
	var offset := _loop_offset(local_s,across,length)
	var derivative := (_loop_offset(local_s+0.05,across,length)-_loop_offset(local_s-0.05,across,length))/(0.10*length/CHUNK_LENGTH)
	var forward := (-frame.basis.z+frame.basis*derivative).normalized()
	var right := (frame.basis.x-forward*frame.basis.x.dot(forward)).normalized()
	var up := right.cross(forward).normalized()
	var point := frame*offset
	if side<0:
		point -= up*THICKNESS
	return Transform3D(Basis(right*float(side),up*float(side),-forward).orthonormalized(),point)

func loop_progress(distance: float) -> float:
	return _local_s(distance)/CHUNK_LENGTH

func loop_metric(distance: float, across: float) -> float:
	var index := chunk_index_at(distance)
	var lo:=maxf(chunk_starts[index]+0.001,distance-0.25)
	var hi:=minf(chunk_starts[index+1]-0.001,distance+0.25)
	return maxf(0.35,surface_position(hi,across).distance_to(surface_position(lo,across))/maxf(0.001,hi-lo))

func loop_required_speed(distance: float) -> float:
	var index := chunk_index_at(distance)
	return sqrt(24.0*(chunk_starts[index+1]-chunk_starts[index])*0.145)*1.05

func _loop_projection(world_pos: Vector3, guess_s: float) -> Vector3:
	var index := chunk_index_at(guess_s)
	var start := chunk_starts[index]
	var length := chunk_starts[index+1]-start
	var best_s := guess_s
	var best_lane := 0.0
	var best_height := 0.0
	var best_cost := INF
	# Search locally around the previous progress, never jump to the
	# other arm of the loop just because it crosses nearby in space.
	var guess_frame := sample(guess_s)
	var branch_sign := -1 if (world_pos-guess_frame.origin).dot(guess_frame.basis.x)<0.0 else 1
	# The right bypass has no longitudinal reversal; solve its progress
	# directly. Only the risky loop needs the local nearest-point search.
	if branch_sign>0:
		best_s=clampf(guess_s+(world_pos-guess_frame.origin).dot(-guess_frame.basis.z),start+0.001,start+length-0.001)
	var search_steps: Array[float] = [0.75]
	if branch_sign<0:
		search_steps.assign([12.0,3.0,0.75])
	for step: float in search_steps:
		var center := best_s
		for j in range(-3,4):
			var at := clampf(center+float(j)*step,start+0.001,start+length-0.001)
			var frame := sample(at)
			var s := _local_s(at)
			var u := s/CHUNK_LENGTH
			var e := smoothstep(0.0,0.22,u)*(1.0-smoothstep(0.78,1.0,u))
			var t := clampf((u-0.22)/0.56,0.0,1.0)
			var x := (world_pos-frame.origin).dot(frame.basis.x)
			for branch: int in [branch_sign]:
				var scale_value := 1.0-0.55*e if branch<0 else 1.0
				var spread := (48.0+84.0*smoothstep(0.0,1.0,t))*e if branch<0 else 26.0*e
				var magnitude := x*float(branch)
				var lane_value := (magnitude-spread)/scale_value
				if lane_value<12.0:
					var low := 0.0
					var high := 12.0
					for k in range(9):
						var mid := (low+high)*0.5
						if mid*scale_value+spread*smoothstep(0.0,12.0,mid)<magnitude:
							low = mid
						else:
							high = mid
					lane_value = (low+high)*0.5
				lane_value *= float(branch)
				var surface := _loop_frame(frame,s,clampf(lane_value,-HALF_WIDTH,HALF_WIDTH),length)
				var cost := world_pos.distance_squared_to(surface.origin)+pow(at-guess_s,2.0)*0.001
				if cost<best_cost:
					best_cost=cost
					best_s=at
					best_lane=lane_value
					best_height=(world_pos-surface.origin).dot(surface.basis.y)
	# The lateral inverse above is only a starting guess: a camera/feet
	# offset along the inclined loop normal also changes world X/Z.
	# Refine progress and lane together on the actual mesh.
	for iteration in range(5):
		var at_frame:=surface_frame(best_s,best_lane,1)
		var lo:=maxf(start+0.001,best_s-0.25)
		var hi:=minf(start+length-0.001,best_s+0.25)
		var ds: Vector3=(surface_frame(hi,best_lane,1).origin-surface_frame(lo,best_lane,1).origin)/maxf(0.001,hi-lo)
		var dl: Vector3=(surface_frame(best_s,best_lane+0.10,1).origin-surface_frame(best_s,best_lane-0.10,1).origin)/0.20
		var offset:=world_pos-at_frame.origin
		var aa:=ds.dot(ds)
		var ab:=ds.dot(dl)
		var bb:=dl.dot(dl)
		var det:=aa*bb-ab*ab
		if det<0.00001:
			break
		var step_s:=clampf((bb*offset.dot(ds)-ab*offset.dot(dl))/det,-6.0,6.0)
		var step_lane:=clampf((aa*offset.dot(dl)-ab*offset.dot(ds))/det,-6.0,6.0)
		best_s=clampf(best_s+step_s,maxf(start+0.001,guess_s-50.0),minf(start+length-0.001,guess_s+50.0))
		best_lane=clampf(best_lane+step_lane,-HALF_WIDTH-6.0,HALF_WIDTH+6.0)
		if absf(step_s)+absf(step_lane)<0.005:
			break
	var final_face:=surface_frame(best_s,best_lane,1)
	best_height=(world_pos-final_face.origin).dot(final_face.basis.y)
	return Vector3(best_s,best_lane,best_height)

func _profile_vertex(frame: Transform3D, kind: String, local_s: float, lateral: float, lift: float = 0.0) -> Vector3:
	var xy := _cross_xy(kind, local_s, lateral)
	var normal := _cross_normal(kind, local_s, lateral)
	return frame.origin + frame.basis.x * (xy.x + normal.x * lift) + frame.basis.y * (xy.y + normal.y * lift)

func slipstream_center(index: int, local_s: float) -> float:
	return (1.0 if index % 2 == 0 else -1.0) * (24.0 + 12.0 * sin(TAU * local_s / CHUNK_LENGTH))

func slipstream_accel(distance: float, across: float, altitude: float = 0.0, side: int = 1) -> float:
	if side < 0 or section_name(distance) != "SLIPSTREAM" or absf(altitude) > 8.0:
		return 0.0
	var index := chunk_index_at(distance)
	var local_s := _local_s(distance)
	return 14.0 * _profile_envelope(local_s) * (1.0 - smoothstep(7.0, 12.0, absf(across - slipstream_center(index, local_s))))

func _vertex(frame: Transform3D, lateral: float, lift: float = 0.0) -> Vector3:
	return frame.origin + frame.basis.x * lateral + frame.basis.y * lift

func _line(tool: SurfaceTool, a: Vector3, b: Vector3, ca: Color, cb: Color) -> void:
	tool.set_color(ca)
	tool.add_vertex(a)
	tool.set_color(cb)
	tool.add_vertex(b)

func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	tool.set_color(ca)
	tool.add_vertex(a)
	tool.set_color(cb)
	tool.add_vertex(b)
	tool.set_color(cc)
	tool.add_vertex(c)

func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color) -> void:
	# a,b share the first cross-section; c,d share the next.
	_tri(tool, a, c, b, ca, cb, ca)
	_tri(tool, b, c, d, ca, cb, cb)

func _build_mesh(node: Node3D, points: Array[Transform3D], start_s: float, kind: String, index: int, step_length: float) -> void:
	var fill := SurfaceTool.new()
	fill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var grid := SurfaceTool.new()
	grid.begin(Mesh.PRIMITIVE_LINES)
	# Shared corners appear in up to four cells and both grid axes.
	# Cache each row once, retaining the exact previous tessellation.
	var top := PackedVector3Array()
	var bottom := PackedVector3Array()
	var grid_top := PackedVector3Array()
	var grid_bottom := PackedVector3Array()
	var stride := CROSS_STEPS + 1
	var vertex_count := (STEPS + 1) * stride
	top.resize(vertex_count)
	bottom.resize(vertex_count)
	grid_top.resize(vertex_count)
	grid_bottom.resize(vertex_count)
	for row in range(STEPS + 1):
		var local_s := float(row)
		var width := _width_at_distance(kind,local_s/float(STEPS),start_s+local_s*step_length)
		var frame := points[row]
		for column in range(stride):
			var across := lerpf(-width, width, float(column) / float(CROSS_STEPS))
			var lift := _terrain_lift(index, kind, local_s, across)
			var xy := _cross_xy(kind, local_s, across)
			var normal := _cross_normal(kind, local_s, across)
			var normal3 := frame.basis.x * normal.x + frame.basis.y * normal.y
			var point := frame.origin + frame.basis.x * xy.x + frame.basis.y * xy.y + normal3 * lift
			if kind=="LOOP ROUTE":
				var loop_frame := _loop_frame(frame,local_s,across,step_length*float(STEPS))
				point = loop_frame.origin
				normal3 = loop_frame.basis.y
			var vertex := row * stride + column
			top[vertex] = point
			bottom[vertex] = point - normal3 * THICKNESS
			grid_top[vertex] = point + normal3 * 0.075
			grid_bottom[vertex] = point - normal3 * (THICKNESS + 0.075)
	# Retain the same vertices for exact near-loop flight collision on
	# both the loop and the adjoining ordinary road.
	var row_bounds: Array[AABB] = []
	for row in range(STEPS):
		var bounds := AABB(top[row*stride],Vector3.ZERO)
		for column in range(stride):
			for vertex_index in [row*stride+column,(row+1)*stride+column]:
				bounds=bounds.expand(top[vertex_index]).expand(bottom[vertex_index])
		row_bounds.append(bounds.grow(0.05))
	node.set_meta("loop_top",top)
	node.set_meta("loop_bottom",bottom)
	node.set_meta("loop_bounds",row_bounds)
	var road_style: Array = SongEdgeArt.road_style(song_mode_id) if song_layout else []
	var road_profile := -1
	var road_pre_roll := 0.0
	if not road_style.is_empty() and index>=0 and index<song_sections.size():
		road_profile = int(song_sections[index].get("profile_mode",-1))
		road_pre_roll = float(song_sections[index].get("pre_roll",0.0))
	var road_weights0 := PackedFloat32Array()
	var road_weights1 := PackedFloat32Array()
	var prior_band := -2147483647
	var next_band := -2147483647
	var cross_stride := int(road_style[3]) if not road_style.is_empty() else (2 if song_layout else 4)
	for i in range(STEPS):
		var s0 := start_s + float(i) * step_length
		var s1 := s0 + step_length
		var width0 := _width_at_distance(kind,float(i)/float(STEPS),s0)
		var width1 := _width_at_distance(kind,float(i+1)/float(STEPS),s1)
		var dark0 := track_color(s0, 0.0, 0.72, 0.105)
		var dark1 := track_color(s1, 0.0, 0.72, 0.105)
		var art0 := dark0
		var art1 := dark1
		if not road_style.is_empty():
			var band0 := SongEdgeArt.road_band(song_mode_id,road_profile,song_time_at(s0)-road_pre_roll,s0)
			var band1 := SongEdgeArt.road_band(song_mode_id,road_profile,song_time_at(s1)-road_pre_roll,s1)
			if band0 != prior_band:
				road_weights0 = SongEdgeArt.road_weights(road_style,band0,CROSS_STEPS)
				prior_band = band0
			if band1 != next_band:
				road_weights1 = road_weights0 if band0 == band1 else SongEdgeArt.road_weights(road_style,band1,CROSS_STEPS)
				next_band = band1
			art0 = track_color(s0,float(road_style[4]),0.65,0.25)
			art1 = track_color(s1,float(road_style[4]),0.65,0.25)
		var underside0 := track_color(s0, 0.02, 0.65, 0.065)
		var underside1 := track_color(s1, 0.02, 0.65, 0.065)
		var line0 := track_color(s0)
		var line1 := track_color(s1)
		var under_line0 := track_color(s0, 0.07)
		var under_line1 := track_color(s1, 0.07)
		var edge_line0 := track_color(s0, 0.19)
		var edge_line1 := track_color(s1, 0.19)
		var cross_line := track_color(s0, 0.0, 0.8, 0.7)
		var under_cross_line := track_color(s0, 0.07, 0.8, 0.7)
		for j in range(CROSS_STEPS):
			var z0 := lerpf(-width0, width0, float(j) / float(CROSS_STEPS))
			var z1 := lerpf(-width0, width0, float(j + 1) / float(CROSS_STEPS))
			var next_z0 := lerpf(-width1, width1, float(j) / float(CROSS_STEPS))
			var next_z1 := lerpf(-width1, width1, float(j + 1) / float(CROSS_STEPS))
			if not _cell_supported(kind, float(i) + 0.5, (z0 + z1) * 0.5):
				continue
			var vertex := i * stride + j
			var next_vertex := vertex + stride
			var a := top[vertex]
			var b := top[vertex + 1]
			var c := top[next_vertex]
			var d := top[next_vertex + 1]
			var recovery0 := _recovery_strength(index, kind, float(i), (z0 + z1) * 0.5)
			var recovery1 := _recovery_strength(index, kind, float(i + 1), (next_z0 + next_z1) * 0.5)
			var shortcut0 := _shortcut_weight(index, kind, float(i), (z0 + z1) * 0.5)
			var shortcut1 := _shortcut_weight(index, kind, float(i + 1), (next_z0 + next_z1) * 0.5)
			var stream0 := 0.0
			var stream1 := 0.0
			if kind == "SLIPSTREAM":
				stream0 = _profile_envelope(float(i)) * (1.0 - smoothstep(7.0, 12.0, absf((z0 + z1) * 0.5 - slipstream_center(index, float(i)))))
				stream1 = _profile_envelope(float(i + 1)) * (1.0 - smoothstep(7.0, 12.0, absf((next_z0 + next_z1) * 0.5 - slipstream_center(index, float(i + 1)))))
			var base0 := dark0.lerp(art0,road_weights0[j]) if not road_style.is_empty() else dark0
			var base1 := dark1.lerp(art1,road_weights1[j]) if not road_style.is_empty() else dark1
			var color0 := base0.lerp(Color(0.11, 0.36, 0.65), shortcut0 * 0.85).lerp(Color(0.03, 0.58, 0.26), recovery0)
			var color1 := base1.lerp(Color(0.11, 0.36, 0.65), shortcut1 * 0.85).lerp(Color(0.03, 0.58, 0.26), recovery1)
			if kind in ["SPLIT ROUTE", "STACKED ROUTES", "LOOP ROUTE"]:
				var branch_color := Color(0.25, 0.10, 0.035) if z0+z1 < 0.0 else Color(0.025, 0.20, 0.27)
				color0 = color0.lerp(branch_color, _branch_envelope(float(i))*0.72)
				color1 = color1.lerp(branch_color, _branch_envelope(float(i+1))*0.72)
			_quad(fill, a, b, c, d, color0.lerp(Color(0.65, 0.24, 1.0), stream0), color1.lerp(Color(0.65, 0.24, 1.0), stream1))
			for v: Vector3 in [a, c, b, b, c, d]:
				faces.append(v)
			var ba := bottom[vertex]
			var bb := bottom[vertex + 1]
			var bc := bottom[next_vertex]
			var bd := bottom[next_vertex + 1]
			_quad(fill, bb, ba, bd, bc, underside0, underside1)
			for v: Vector3 in [bb, bd, ba, ba, bd, bc]:
				faces.append(v)
			# Both running-surface grid and collider use the same tessellation.
			if i % cross_stride == 0:
				_line(grid, grid_top[vertex], grid_top[vertex + 1], cross_line, cross_line)
				_line(grid, grid_bottom[vertex], grid_bottom[vertex + 1], under_cross_line, under_cross_line)
		for j in range(CROSS_STEPS + 1):
			var z := lerpf(-width0, width0, float(j) / float(CROSS_STEPS))
			if not _cell_supported(kind, float(i) + 0.5, z - 2.0) and not _cell_supported(kind, float(i) + 0.5, z + 2.0):
				continue
			var edge := j == 0 or j == CROSS_STEPS
			var inner_edge := kind in ["SPLIT ROUTE","STACKED ROUTES","LOOP ROUTE"] and j > 0 and j < CROSS_STEPS and _cell_supported(kind,float(i)+0.5,z-2.0) != _cell_supported(kind,float(i)+0.5,z+2.0)
			var vertex := i * stride + j
			_line(grid, grid_top[vertex], grid_top[vertex + stride], Color(1.0,0.68,0.15) if inner_edge else edge_line0 if edge else line0, Color(1.0,0.68,0.15) if inner_edge else edge_line1 if edge else line1)
			_line(grid, grid_bottom[vertex], grid_bottom[vertex + stride], under_line0, under_line1)
		for side: float in [-1.0, 1.0]:
			if kind=="LOOP ROUTE":
				var edge_vertex := i*stride+(0 if side<0.0 else CROSS_STEPS)
				_quad(fill,top[edge_vertex],bottom[edge_vertex],top[edge_vertex+stride],bottom[edge_vertex+stride],edge_line0,edge_line1)
				continue
			_quad(fill, _profile_vertex(points[i], kind, float(i), side * width0), _profile_vertex(points[i], kind, float(i), side * width0, -THICKNESS), _profile_vertex(points[i+1], kind, float(i + 1), side * width1), _profile_vertex(points[i+1], kind, float(i + 1), side * width1, -THICKNESS), track_color(s0, 0.19, 0.8, 0.55), track_color(s1, 0.19, 0.8, 0.55))
	var solid := MeshInstance3D.new()
	solid.mesh = fill.commit()
	solid.material_override = surface_mat
	node.add_child(solid)
	var wire := MeshInstance3D.new()
	wire.mesh = grid.commit()
	wire.material_override = line_mat
	node.add_child(wire)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	collider.shape = shape
	body.add_child(collider)
	node.add_child(body)

func stream(distance: float, planned_speed: float = 22.0) -> void:
	if replay_layout:
		return
	if next_index > 0 and (distance >= chunk_starts[-1] or next_index <= chunk_index_at(distance) + AHEAD):
		_refresh_forecast()
	while next_index == 0 or distance >= chunk_starts[-1]:
		if not _append_stream_chunk(planned_speed):
			return
	var current := chunk_index_at(distance)
	while next_index <= current + AHEAD:
		if not _append_stream_chunk(planned_speed):
			return
	# A checkpoint may rewind past already-generated chunks. Restore their
	# saved recipes as they come back into view, rather than regenerate them.
	if song_layout:
		for index in range(maxi(0,current-BEHIND),mini(next_index,current+AHEAD+1)):
			if not chunks.has(index) and index < replay_recipes.size():
				_restore_song_recipe(index)
	for key in chunks.keys():
		if int(key) < current - BEHIND:
			var node: Node3D = chunks[key]["node"]
			remove_child(node)
			node.queue_free()
			chunks.erase(key)
	# Keep floating-point coordinates small even during very long runs.
	var frame := sample(distance)
	if frame.origin.length() > REBASE_DISTANCE:
		var shift := frame.origin
		for data in chunks.values():
			var node: Node3D = data["node"]
			node.position -= shift
		tail -= shift
		origin_shift += shift

func _append_stream_chunk(planned_speed: float) -> bool:
	# If generation aborts on a runtime error, don't advance the index
	# or spin forever trying to stream a nonexistent section.
	var previous_end := chunk_starts[-1]
	_build_chunk(next_index, planned_speed)
	if chunk_starts.size() != next_index + 2 or chunk_starts[-1] <= previous_end or not chunks.has(next_index):
		push_error("Track generation failed at chunk %d" % next_index)
		return false
	next_index += 1
	return true

func has_distance(distance: float) -> bool:
	return distance < chunk_starts[-1] and chunks.has(chunk_index_at(distance))

func sample(distance: float) -> Transform3D:
	var index := chunk_index_at(distance)
	if not chunks.has(index):
		return Transform3D.IDENTITY
	var data: Dictionary = chunks[index]
	var points: Array[Transform3D] = data["points"]
	var node: Node3D = data["node"]
	var local_distance := distance - chunk_starts[index]
	if local_distance < 0.0:
		var first := points[0]
		first.origin += node.position - first.basis.z * local_distance
		return first
	var unit := clampf(local_distance * float(STEPS) / (chunk_starts[index + 1] - chunk_starts[index]), 0.0, float(STEPS))
	var i := mini(int(floor(unit)), STEPS - 1)
	var frame := points[i].interpolate_with(points[i+1], unit - float(i))
	frame.origin += node.position
	return frame

func project_position(world_pos: Vector3, guess_s: float, deck: int = 0) -> Vector3:
	if has_distance(guess_s) and section_name(guess_s)=="LOOP ROUTE":
		return _loop_projection(world_pos,guess_s)
	# Project onto the nearest cross-section locally. Bounded Newton-like
	# steps avoid snapping to a different branch of a twisted track.
	var s := maxf(0.0, guess_s)
	var min_s := maxf(0.0, guess_s - 64.0)
	var max_s := guess_s + 64.0
	for i in range(6):
		if not has_distance(s):
			break
		var frame := sample(s)
		var along := (world_pos - frame.origin).dot(-frame.basis.z)
		if absf(along) < 0.005:
			break
		s = clampf(s + clampf(along, -18.0, 18.0), min_s, max_s)
	if not has_distance(s):
		s = guess_s
	var local_frame := sample(s)
	var offset := world_pos - local_frame.origin
	var across := offset.dot(local_frame.basis.x)
	var raw_y := offset.dot(local_frame.basis.y)
	var kind := section_name(s)
	if kind=="LOOP ROUTE":
		return _loop_projection(world_pos,s)
	if _special_profile(kind):
		var local_s := _local_s(s)
		if kind in ["CORKSCREW TUNNEL", "HALFPIPE"]:
			var angle := (PI if kind == "CORKSCREW TUNNEL" else PI * 0.48) * _profile_envelope(local_s)
			if angle > 0.0001:
				var radius := HALF_WIDTH / angle
				across = atan2(across, radius - raw_y) * radius
		elif kind == "SPLIT ROUTE":
			# The fork mapping is monotone; invert it without guessing
			# which branch is nearest. Keep off-road coordinates outside.
			var sign_value := signf(across)
			var magnitude := absf(across)
			var e := _branch_envelope(local_s)
			var spread := (64.0 if sign_value < 0.0 else 48.0) * e
			var scale_value := 1.0 - 0.32*e if sign_value < 0.0 else 1.0 + 0.10*e
			if magnitude >= 12.0 * scale_value + spread:
				across = sign_value * (magnitude - spread) / scale_value
			else:
				var low := 0.0
				var high := 12.0
				for iteration in range(12):
					var mid := (low + high) * 0.5
					if mid * scale_value + spread * smoothstep(0.0, 12.0, mid) < magnitude:
						low = mid
					else:
						high = mid
				across = sign_value * (low + high) * 0.5
		elif kind == "STACKED ROUTES":
			var envelope := _branch_envelope(local_s)
			var upper := across-60.0*envelope
			var lower := across
			var upper_xy := _cross_xy(kind,local_s,clampf(upper,-HALF_WIDTH,-4.0))
			var lower_xy := _cross_xy(kind,local_s,clampf(lower,4.0,HALF_WIDTH))
			var query := Vector2(across,raw_y)
			if deck<0 or (deck==0 and query.distance_squared_to(upper_xy)<query.distance_squared_to(lower_xy)):
				across=upper
			else:
				across=lower
			# Forced branches intentionally retain out-of-bounds lanes;
			# a sweep must prove that it crossed a real supported cell.
		var xy := _cross_xy(kind, local_s, across)
		var n := _cross_normal(kind, local_s, across)
		raw_y = (Vector2(offset.dot(local_frame.basis.x), raw_y) - xy).dot(n)
	return Vector3(s, across, raw_y)

func rider_section_name(distance: float, across: float) -> String:
	var kind := section_name(distance)
	if _branch_envelope(_local_s(distance)) > 0.12:
		if kind == "SPLIT ROUTE":
			return "HIGH RIDGE" if across < 0.0 else "LOW CHANNEL"
		if kind == "STACKED ROUTES":
			return "ROLLING FLYOVER" if across < 0.0 else "LOW BOWL"
		if kind == "LOOP ROUTE":
			return "RISK LOOP // +24 M/S" if across<0.0 else "SAFE BYPASS"
	return kind

func section_name(distance: float) -> String:
	var index := chunk_index_at(distance)
	if not chunks.has(index):
		return "TRACK"
	return str(chunks[index]["kind"])

func first_obstacle_contact(from_s: float, to_s: float, from_lane: float, to_lane: float, from_height: float, to_height: float, player_height: float = 1.7) -> Dictionary:
	var start := Vector3(from_s, from_lane, from_height)
	var motion := Vector3(to_s, to_lane, to_height) - start
	var best: Dictionary = {}
	var earliest := 2.0
	for index in range(chunk_index_at(minf(from_s,to_s)-5.0), chunk_index_at(maxf(from_s,to_s)+5.0)+1):
		if not chunks.has(index):
			continue
		for hazard: Dictionary in chunks[index]["hazards"]:
			var at: float = hazard["s"]
			var lane: float = hazard["lane"]
			var bottom: float = hazard["bottom"]
			var h: float = hazard["height"]
			var depth: float = hazard["depth"]
			var radius: float = float(hazard["width"])*0.5
			# Conservative swept footprint, including the board nose.
			var lo := Vector3(at-depth*0.5-1.20, lane-radius-0.65, bottom-player_height)
			var hi := Vector3(at+depth*0.5+1.10, lane+radius+0.65, bottom+h+0.12)
			var enter := 0.0
			var exit_time := 1.0
			var axis := -1
			var normal_sign := 0.0
			var valid := true
			for component in range(3):
				if absf(motion[component]) < 0.00001:
					if start[component] < lo[component] or start[component] > hi[component]:
						valid = false
						break
				else:
					var a := (lo[component]-start[component])/motion[component]
					var b := (hi[component]-start[component])/motion[component]
					var near := minf(a,b)
					if near > enter:
						enter = near
						axis = component
						normal_sign = -signf(motion[component])
					exit_time = minf(exit_time,maxf(a,b))
					if enter > exit_time:
						valid = false
						break
			if not valid or enter > 1.0 or exit_time < 0.0 or enter >= earliest:
				continue
			# Already overlapping: allow exit instead of trapping the player.
			if axis < 0:
				continue
			var at_contact := start + motion * enter
			var contact_radius := radius
			var profile: String = hazard["profile"]
			if profile == "CONE":
				contact_radius *= 1.0-clampf((at_contact.z-bottom)/h,0.0,1.0)
			elif profile == "INVERSE_CONE":
				contact_radius *= clampf((at_contact.z+player_height-bottom)/h,0.0,1.0)
			elif profile == "SPHERE":
				var center_y := bottom+h*0.5
				var closest_y := clampf(center_y,at_contact.z,at_contact.z+player_height)
				contact_radius *= sqrt(maxf(0.0,1.0-pow((closest_y-center_y)/(h*0.5),2.0)))
			if absf(at_contact.y-lane) > contact_radius+0.65:
				continue
			earliest = enter
			best = {"fraction": enter, "axis": axis, "sign": normal_sign, "hazard": hazard}
	return best

func swept_obstacles(from_s: float, to_s: float, from_lane: float, to_lane: float, from_height: float, to_height: float, player_height: float = 1.7) -> int:
	var count := 0
	if to_s <= from_s:
		return count
	for index in range(chunk_index_at(from_s - 4.0), chunk_index_at(to_s + 4.0) + 1):
		if not chunks.has(index):
			continue
		var hazards: Array[Dictionary] = chunks[index]["hazards"]
		for hazard in hazards:
			var group: Dictionary = hazard["group"]
			if bool(group["used"]):
				continue
			var hs: float = hazard["s"]
			var depth: float = hazard["depth"]
			if to_s < hs - depth * 0.5 - 0.5 or from_s > hs + depth * 0.5 + 0.5:
				continue
			var t := clampf((hs - from_s) / (to_s - from_s), 0.0, 1.0)
			var lane := lerpf(from_lane, to_lane, t)
			var feet := lerpf(from_height, to_height, t)
			var bottom: float = hazard["bottom"]
			var h: float = hazard["height"]
			if feet >= bottom + h or feet + player_height <= bottom:
				continue
			var radius: float = float(hazard["width"]) * 0.5
			var profile: String = hazard["profile"]
			if profile == "CONE":
				radius *= 1.0 - clampf((feet - bottom) / h, 0.0, 1.0)
			elif profile == "INVERSE_CONE":
				radius *= clampf((feet + player_height - bottom) / h, 0.0, 1.0)
			elif profile == "SPHERE":
				var center_y := bottom + h * 0.5
				var closest_y := clampf(center_y, feet, feet + player_height)
				radius *= sqrt(maxf(0.0, 1.0 - pow((closest_y - center_y) / (h * 0.5), 2.0)))
			if absf(lane - float(hazard["lane"])) <= radius + 0.55:
				group["used"] = true
				count += 1
	return count

func collect_clean_gates(from_s: float, to_s: float, from_lane: float, to_lane: float, from_height: float, to_height: float) -> int:
	var count := 0
	if to_s <= from_s:
		return 0
	for index in range(chunk_index_at(from_s), chunk_index_at(to_s) + 1):
		if not chunks.has(index):
			continue
		for hazard in chunks[index]["hazards"]:
			var group: Dictionary = hazard["group"]
			var at: float = hazard["s"]
			if not bool(group.get("gate", false)) or bool(group.get("rewarded", false)) or at <= from_s or at > to_s:
				continue
			group["rewarded"] = true
			var fraction := (at - from_s) / (to_s - from_s)
			var across := lerpf(from_lane, to_lane, fraction)
			var feet := lerpf(from_height, to_height, fraction)
			if not bool(group["used"]) and feet >= -0.1 and feet < 40.0 and absf(across - float(group["opening"])) < float(group["gap_width"]) * 0.5 - 0.8:
				count += 1
	return count

func begin_replay_layout(recipes: Array) -> void:
	for data in chunks.values():
		var node: Node3D = data["node"]
		remove_child(node)
		node.queue_free()
	chunks.clear()
	replay_layout = true
	replay_recipes.assign(recipes)
	chunk_starts.assign([0.0])
	for recipe in replay_recipes:
		chunk_starts.append(float(recipe["start"]) + float(recipe["length"]))
	next_index = replay_recipes.size()
	origin_shift = Vector3.ZERO

func replay_stream(distance: float, shift: Vector3) -> void:
	if not replay_layout or replay_recipes.is_empty():
		return
	var current := chunk_index_at(distance)
	var first := maxi(0, current - BEHIND)
	var last := mini(next_index - 1, current + AHEAD)
	var adjustment := shift - origin_shift
	for key in chunks.keys():
		var node: Node3D = chunks[key]["node"]
		if int(key) < first or int(key) > last:
			remove_child(node)
			node.queue_free()
			chunks.erase(key)
		else:
			node.position -= adjustment
	origin_shift = shift
	for index in range(first, last + 1):
		if chunks.has(index):
			continue
		var recipe: Dictionary = replay_recipes[index]
		var points: Array[Transform3D] = []
		points.assign(recipe["points"])
		var layout: Array[Dictionary] = []
		layout.assign(recipe["layout"])
		var absolute_origin: Vector3 = recipe["origin"]
		_instantiate_chunk(index, str(recipe["kind"]), points, float(recipe["start"]), float(recipe["length"]) / float(STEPS), absolute_origin - origin_shift, layout, {}, recipe.get("endless_style",{}))

func distance_to_rideable_surface(world_pos: Vector3, projected: Vector3) -> float:
	# For curled cross-sections the centerline is not the road. Measure to
	# both actual faces, including the nearest edge at the tunnel's slit.
	var at := projected.x
	var edge := half_width_at(at)
	var across := clampf(projected.y, -edge, edge)
	var nearest := INF
	for test_lane: float in [across, -edge, edge]:
		if not support_at(at, test_lane):
			continue
		for side: int in [1, -1]:
			var face := surface_frame(at, test_lane, side)
			nearest = minf(nearest, world_pos.distance_to(face.origin))
	return nearest

func nearby_contact(world_pos: Vector3, guess_s: float, preferred_side: int) -> Dictionary:
	var best: Dictionary={}
	var best_distance:=INF
	for offset: float in [0.0,-2.0,2.0,-6.0,6.0]:
		var at:=maxf(0.0,guess_s+offset)
		if not has_distance(at):
			continue
		var projected:=project_position(world_pos,at)
		var edge:=half_width_at(projected.x)
		# Never invent a contact on the far side of an open edge.
		if absf(projected.y)>edge+0.75:
			continue
		var lane_value:=clampf(projected.y,-edge+0.01,edge-0.01)
		for lane_test: float in [lane_value,clampf(lane_value-0.35,-edge+0.01,edge-0.01),clampf(lane_value+0.35,-edge+0.01,edge-0.01)]:
			if not support_at(projected.x,lane_test):
				continue
			for face_side: int in [preferred_side,-preferred_side]:
				var face:=surface_frame(projected.x,lane_test,face_side)
				var diff:=world_pos-face.origin
				var distance_value:=diff.length()
				if distance_value<best_distance:
					best_distance=distance_value
					best={"s":projected.x,"lane":lane_test,"side":face_side,"frame":face,"gap":diff.dot(face.basis.y),"distance":distance_value}
	return best

func nearest_road_point(world_pos: Vector3, projected: Vector3) -> Dictionary:
	var floor_y := INF
	var nearest := INF
	var point := Vector3.ZERO
	for offset: float in [0.0, -8.0, 8.0, -24.0, 24.0, -48.0, 48.0]:
		var at := maxf(0.0, projected.x + offset)
		if not has_distance(at):
			continue
		var edge := half_width_at(at)
		var p := project_position(world_pos, at) if offset == 0.0 else projected
		var across := clampf(p.y, -edge, edge)
		for test_lane: float in [across, clampf(across-4.0,-edge,edge), clampf(across+4.0,-edge,edge), -edge, edge, -16.0, 16.0, -4.0, 4.0]:
			if not support_at(at, test_lane):
				continue
			for side: int in [1, -1]:
				var face := surface_frame(at, test_lane, side)
				floor_y = minf(floor_y,face.origin.y)
				var separation := world_pos.distance_squared_to(face.origin)
				if separation < nearest:
					nearest = separation
					point = face.origin
	return {"distance": sqrt(nearest), "point": point, "floor_y":floor_y}

func is_curved_enclosure(distance: float) -> bool:
	var kind := section_name(distance)
	return kind in ["CORKSCREW TUNNEL","HALFPIPE","STACKED ROUTES","LOOP ROUTE"]

# Interpolate the same diagonal (a,c,b / b,c,d) used by the emitted mesh.
func loop_mesh_point(node: Node3D, local_s: float, across: float, side: int) -> Vector3:
	var vertices: PackedVector3Array=node.get_meta("loop_top" if side>0 else "loop_bottom")
	var row:=clampi(int(floor(local_s)),0,STEPS-1)
	var column_value:=clampf((across+HALF_WIDTH)/4.0,0.0,float(CROSS_STEPS))
	var column:=clampi(int(floor(column_value)),0,CROSS_STEPS-1)
	var u:=clampf(local_s-float(row),0.0,1.0)
	var v:=clampf(column_value-float(column),0.0,1.0)
	var stride:=CROSS_STEPS+1
	var at:=row*stride+column
	var a:=vertices[at]
	var b:=vertices[at+1]
	var c:=vertices[at+stride]
	var d:=vertices[at+stride+1]
	var point:=a+(c-a)*u+(b-a)*v if u+v<=1.0 else d+(b-d)*(1.0-u)+(c-d)*(1.0-v)
	# Extrapolate only for projection; support_at still rejects outer lanes.
	var excess:=across-clampf(across,-HALF_WIDTH,HALF_WIDTH)
	var lateral: Vector3=(b-a).lerp(d-c,u)/4.0
	return node.position+point+lateral*excess

# Sweep both faces of all locally relevant loop chunks. Exact triangle
# intersection cannot confuse the ascending and descending arms, and works
# on newly streamed/rebased geometry before the physics server catches up.
func loop_mesh_sweep(from_pos: Vector3,to_pos: Vector3,all_roads: bool=false) -> Dictionary:
	var delta:=to_pos-from_pos
	if delta.length_squared()<0.00000001:
		return {}
	var best: Dictionary={}
	var earliest:=1.00001
	var stride:=CROSS_STEPS+1
	for key in chunks:
		var data: Dictionary=chunks[key]
		var kind: String=data["kind"]
		if not all_roads and kind!="LOOP ROUTE":
			continue
		var node: Node3D=data["node"]
		if not node.has_meta("loop_bounds"):
			continue
		var a:=from_pos-node.position
		var b:=to_pos-node.position
		var query:=AABB(a,Vector3.ZERO).expand(b).grow(0.002)
		var bounds: Array=node.get_meta("loop_bounds")
		var top: PackedVector3Array=node.get_meta("loop_top")
		var bottom: PackedVector3Array=node.get_meta("loop_bottom")
		for row in range(STEPS):
			if not query.intersects(bounds[row]):
				continue
			for column in range(CROSS_STEPS):
				var width:=_width_at_distance(kind,float(row)/float(STEPS),lerpf(chunk_starts[int(key)],chunk_starts[int(key)+1],float(row)/float(STEPS)))
				var cell_width:=2.0*width/float(CROSS_STEPS)
				var lane0: float=-width+float(column)*cell_width
				if not _cell_supported(kind,float(row)+0.5,lane0+cell_width*0.5):
					continue
				var at:=row*stride+column
				for side: int in [1,-1]:
					var verts:=top if side>0 else bottom
					var p0:=verts[at]
					var p1:=verts[at+1]
					var p2:=verts[at+stride]
					var p3:=verts[at+stride+1]
					if not query.intersects(AABB(p0,Vector3.ZERO).expand(p1).expand(p2).expand(p3).grow(0.002)):
						continue
					for triangle in range(2):
						var ta:=p0 if triangle==0 else p3
						var tb:=p1 if triangle==0 else p2
						var tc:=p2 if triangle==0 else p1
						var hit: Variant=Geometry3D.segment_intersects_triangle(a,b,ta,tb,tc)
						if hit==null:
							continue
						var hit_point: Vector3=hit
						var fraction:=clampf((hit_point-a).dot(delta)/delta.length_squared(),0.0,1.0)
						if fraction>=earliest:
							continue
						var edge0:=tb-ta
						var edge1:=tc-ta
						var q:=hit_point-ta
						var aa:=edge0.dot(edge0)
						var ab:=edge0.dot(edge1)
						var bb:=edge1.dot(edge1)
						var denom:=aa*bb-ab*ab
						if absf(denom)<0.00000001:
							continue
						var w0: float=(bb*q.dot(edge0)-ab*q.dot(edge1))/denom
						var w1: float=(aa*q.dot(edge1)-ab*q.dot(edge0))/denom
						var u:=clampf(w1 if triangle==0 else 1.0-w1,0.0,1.0)
						var v:=clampf(w0 if triangle==0 else 1.0-w0,0.0,1.0)
						var s:=chunk_starts[int(key)]+(float(row)+u)*(chunk_starts[int(key)+1]-chunk_starts[int(key)])/float(STEPS)
						var hit_width:=_width_at_distance(kind,(float(row)+u)/float(STEPS),s)
						var across:=lerpf(-hit_width,hit_width,(float(column)+v)/float(CROSS_STEPS))
						var face:=surface_frame(s,across,side)
						var geometric_normal:=edge0.cross(edge1).normalized()
						if geometric_normal.dot(face.basis.y)<0.0:
							geometric_normal=-geometric_normal
						if geometric_normal.length_squared()>0.5:
							var forward:=(-face.basis.z).slide(geometric_normal).normalized()
							if forward.length_squared()>0.5:
								face.basis=Basis(forward.cross(geometric_normal).normalized(),geometric_normal,-forward)
						face.origin=node.position+hit_point
						# Only an entering hit. Ignore a foot starting on the
						# surface and moving outwards after a jump.
						if delta.dot(face.basis.y)>=-0.00001:
							continue
						earliest=fraction
						best={"fraction":fraction,"s":s,"lane":across,"side":side,"frame":face,"point":node.position+hit_point}
	return best

func near_loop(distance: float, reach: float = 24.0) -> bool:
	for at in [maxf(0.0,distance-reach),distance,distance+reach]:
		if has_distance(at) and (section_name(at) == "LOOP ROUTE" or LevelLoop.is_required(section_name(at)) or QueenAscent.is_section(section_name(at))):
			return true
	return false

# Query physical loop geometry without trusting a potentially incorrect
# route progress value. Return the nearest supported face within radius.
func nearest_loop_surface(world_pos: Vector3, radius: float, all_roads: bool=false) -> Dictionary:
	var best: Dictionary={}
	var best_sq:=radius*radius
	var stride:=CROSS_STEPS+1
	for key in chunks:
		var data: Dictionary=chunks[key]
		var kind: String=data["kind"]
		if not all_roads and kind!="LOOP ROUTE":
			continue
		var node: Node3D=data["node"]
		if not node.has_meta("loop_bounds"):
			continue
		var p:=world_pos-node.position
		var bounds: Array=node.get_meta("loop_bounds")
		var top: PackedVector3Array=node.get_meta("loop_top")
		for row in range(STEPS):
			var box: AABB=bounds[row]
			if not box.grow(sqrt(best_sq)).has_point(p):
				continue
			for column in range(CROSS_STEPS):
				var width:=_width_at_distance(kind,float(row)/float(STEPS),lerpf(chunk_starts[int(key)],chunk_starts[int(key)+1],float(row)/float(STEPS)))
				var cell_width:=2.0*width/float(CROSS_STEPS)
				var lane0: float=-width+float(column)*cell_width
				if not _cell_supported(kind,float(row)+0.5,lane0+cell_width*0.5):
					continue
				var vertex:=row*stride+column
				var a:=top[vertex]
				var b:=top[vertex+1]
				var c:=top[vertex+stride]
				var d:=top[vertex+stride+1]
				if not AABB(a,Vector3.ZERO).expand(b).expand(c).expand(d).grow(sqrt(best_sq)).has_point(p):
					continue
				for tri in range(2):
					var ta:=a if tri==0 else d
					var tb:=b if tri==0 else c
					var tc:=c if tri==0 else b
					var closest:=_nearest_triangle(p,ta,tb,tc)
					var dist_sq:=p.distance_squared_to(closest)
					if dist_sq>=best_sq:
						continue
					var ab:=tb-ta
					var ac:=tc-ta
					var q:=closest-ta
					var aa:=ab.dot(ab)
					var bb:=ac.dot(ac)
					var cross_value:=ab.dot(ac)
					var det:=aa*bb-cross_value*cross_value
					if det<=0.00000001:
						continue
					var w0: float=(bb*q.dot(ab)-cross_value*q.dot(ac))/det
					var w1: float=(aa*q.dot(ac)-cross_value*q.dot(ab))/det
					var u:=clampf(w1 if tri==0 else 1.0-w1,0.0,1.0)
					var v:=clampf(w0 if tri==0 else 1.0-w0,0.0,1.0)
					var s:=chunk_starts[int(key)]+(float(row)+u)*(chunk_starts[int(key)+1]-chunk_starts[int(key)])/float(STEPS)
					best_sq=dist_sq
					var hit_width:=_width_at_distance(kind,(float(row)+u)/float(STEPS),s)
					best={"s":s,"lane":lerpf(-hit_width,hit_width,(float(column)+v)/float(CROSS_STEPS)),"distance":sqrt(dist_sq),"point":closest+node.position}
	return best

func _nearest_triangle(p: Vector3,a: Vector3,b: Vector3,c: Vector3) -> Vector3:
	var ab:=b-a
	var ac:=c-a
	var normal:=ab.cross(ac)
	if normal.length_squared()>0.00000001:
		var plane:=p-normal*(p-a).dot(normal)/normal.length_squared()
		var q:=plane-a
		var aa:=ab.dot(ab)
		var bb:=ac.dot(ac)
		var cross_value:=ab.dot(ac)
		var det:=aa*bb-cross_value*cross_value
		if det>0.00000001:
			var u: float=(bb*q.dot(ab)-cross_value*q.dot(ac))/det
			var v: float=(aa*q.dot(ac)-cross_value*q.dot(ab))/det
			if u>=0.0 and v>=0.0 and u+v<=1.0:
				return plane
	var best:=Geometry3D.get_closest_point_to_segment(p,a,b)
	for candidate: Vector3 in [Geometry3D.get_closest_point_to_segment(p,b,c),Geometry3D.get_closest_point_to_segment(p,c,a)]:
		if p.distance_squared_to(candidate)<p.distance_squared_to(best):
			best=candidate
	return best

func loop_world_near(a: Vector3,b: Vector3,radius: float) -> bool:
	for data in chunks.values():
		if data["kind"]!="LOOP ROUTE":
			continue
		var node: Node3D=data["node"]
		if not node.has_meta("loop_bounds"):
			continue
		var query:=AABB(a-node.position,Vector3.ZERO).expand(b-node.position).grow(radius)
		var bounds: Array=node.get_meta("loop_bounds")
		for box: AABB in bounds:
			if query.intersects(box):
				return true
	return false

# Dynamic hazards replace all scored gates in selected chunks, leaving a
# clear escape lane. Used both during generation and during replay.
func song_hazard_event(index: int, known_length: float = 0.0) -> Dictionary:
	if not song_layout and not endless_style.is_empty():
		if not chunks.has(index) or index+1 >= chunk_starts.size() or index < 2 or index%3 != 1:
			return {}
		var data: Dictionary = chunks[index]
		var style: Dictionary = data.get("endless_style",{})
		if int(style.get("mode",-1)) != int(endless_style.get("mode",-2)) or not data["layout"].is_empty() or is_extreme_bank(str(data["kind"])) or str(data["kind"]) in SPECIAL_TRACKS or str(data["kind"]) == "WIDE BASIN":
			return {}
		var hazard := str(style.get("hazard",""))
		if hazard.is_empty():
			return {}
		if hazard == "medley":
			hazard = str(["meteor","wave","lightning","spotlight","heat","comet"][posmod(index,6)])
		return {"s":lerpf(chunk_starts[index],chunk_starts[index+1],0.58),"lane":float([-24.0,0.0,24.0][posmod(index,3)]),"radius":17.0 if hazard == "spotlight" else 13.0,"kind":hazard}
	if not song_layout or index < 1 or index >= _song_section_count()-1 or index >= chunk_starts.size():
		return {}
	if index<song_sections.size():
		var reserved: Dictionary = song_sections[index]
		if bool(reserved.get("queen_opening",false)) or LevelLoop.is_required(str(reserved["kind"])) or QueenAscent.is_section(str(reserved["kind"])) or QueenOutro.is_section(str(reserved["kind"])) or CampaignRide.is_kind(str(reserved["kind"])) or Preview.safe(song_mode_id,float(reserved["start"]),float(reserved["end"]),float(reserved.get("pre_roll",0.0))):
			return {}
	var kind := str(song_modifier.get("hazard",""))
	var length := known_length
	if length <= 0.0:
		if index+1 >= chunk_starts.size():
			return {}
		length = chunk_starts[index+1]-chunk_starts[index]
	var at := chunk_starts[index]+length*0.58
	if song_mode_id == 22 and kind == "spotlight":
		if index >= song_sections.size():
			return {}
		var lifeline: Dictionary = song_sections[index].get("lifeline",{})
		if lifeline.is_empty():
			return {}
		var event := _song_timed_hazard(index,length,song_distance_at(float(lifeline["time"])),float(lifeline["lane"]),float(lifeline["radius"]),"spotlight")
		if not event.is_empty():
			event["lifeline"] = true
		return event
	if index < song_sections.size():
		var section: Dictionary = song_sections[index]
		if bool(section.get("checkpoint",false)) or str(section.get("kind","")) in SongChoreography.COMPLEX_PIECES:
			return {}
		var begin := float(section["start"])
		var end := float(section["end"])
		if SongChoreography.checkpoint_clearance(begin,song_duration,float(section.get("pre_roll",0.0))):
			return {}
		# Regular hazards follow the same estimated musical grid as gates.
		# Explicit cue events below retain their exact authored time.
		var hazard_time := SongChoreography.rhythmic_time(song_mode_id,section,lerpf(begin,end,0.58),0.42,0.74)
		at = song_distance_at(hazard_time)
	# Music-chart hazards take priority over the generic modifier pattern.
	for cue: Dictionary in song_cues:
		var cue_s := song_distance_at(float(cue["time"]))
		var accent := str(cue.get("accent",""))
		# Weather Girls' thunderclaps are scenic effects, not surprise
		# collision hazards. Thunderstruck retains its marked modifier.
		if (song_mode_id==12 and accent=="lightning") or (song_mode_id==15 and accent=="comet"):
			continue
		if not accent.is_empty() and cue_s >= chunk_starts[index]-0.0001 and cue_s < chunk_starts[index]+length-0.0001 and cue_s >= song_distance_at(song_intro_duration):
			# A roll is itself the challenge; the cue still has a visual accent.
			if _song_centerpiece(index) == "360 BANK":
				return {}
			return _song_timed_hazard(index,length,cue_s,_song_signature_lane(index,0),13.0,accent)
	if kind.is_empty() or _song_centerpiece(index) == "360 BANK":
		return {}
	var period := 2 if kind == "meteor" or kind == "medley" else 3
	if index % period != 1 or at < song_distance_at(song_intro_duration):
		return {}
	if kind == "medley":
		kind = ["meteor","wave","lightning","spotlight","heat","comet"][posmod(int(index/2.0),6)]
	var center := _song_signature_lane(index,1)
	var radius := 17.0 if kind == "spotlight" else (13.0 if kind == "meteor" else 15.0)
	return _song_timed_hazard(index,length,at,center,radius,kind)

# Accent and modifier hazards use this song's authored lane cadence.
# Chorus hazards use the recurring hook lane; verses use the song's own weave.
func _song_signature_lane(index: int, row: int = 0) -> float:
	var offset := float(extra_song.get("offset",22.0 if tutorial_layout else 30.0))
	if index >= 0 and index < song_sections.size():
		var section: Dictionary = song_sections[index]
		if bool(section.get("chorus",false)):
			return SongChoreography.hook_lane(song_mode_id,section,row,offset)
		return SongChoreography.lane_for(song_mode_id,int(section.get("phase",0)),int(section.get("sub",0))+row,index+row,offset)
	return float([-27.0,0.0,27.0][posmod(index+row,3)])

# Align the first possible collision, not the middle of a large footprint,
# to the musical event. Keep the footprint inside its reserved road chunk.
func _song_timed_hazard(index: int, length: float, entry: float, lane: float, radius: float, kind: String) -> Dictionary:
	var extent := SongHazardBounds.half_length(kind)+SongHazardBounds.RIDER_RADIUS
	var center := entry if kind == "spotlight" else entry+extent
	var start := chunk_starts[index]
	if entry < song_distance_at(song_intro_duration)-0.001 or center+extent > start+length+0.001:
		return {}
	if center-extent < start-0.001:
		return {}
	return {"s":center,"lane":lane,"radius":radius,"kind":kind,"cue_s":entry}

# Select a bespoke course shape for the section containing a musical cue.
# The cue's exact clock position also drives color and accents independently.
func _song_centerpiece(index: int) -> String:
	if not song_sections.is_empty() and index >= 0 and index < song_sections.size():
		return str(song_sections[index]["kind"])
	if index < 0 or index >= _song_section_count() or index >= chunk_starts.size() or song_cues.is_empty():
		return ""
	var start_s := chunk_starts[index]
	var length := song_distance_at(_song_section_end(index))-start_s
	if index+1 < chunk_starts.size():
		length = chunk_starts[index+1]-start_s
	for cue: Dictionary in song_cues:
		var geometry := str(cue.get("geometry",""))
		var cue_s := song_distance_at(float(cue["time"]))
		if not geometry.is_empty() and cue_s >= start_s and cue_s < start_s+length and cue_s >= song_distance_at(song_intro_duration):
			return geometry
	return ""

func set_endless_style(song_mode: int, entry: Dictionary, profile: Dictionary, cues: Array) -> void:
	var route: Array = Preview.endless("route",entry.get("route",[]))
	if route.is_empty():
		route = TUTORIAL_COURSE if song_mode == 25 else (FAME_COURSE if song_mode == 8 else SONG_COURSE)
	var hues: Array = entry.get("hues",[])
	if hues.is_empty():
		for cue: Dictionary in cues:
			hues.append(float(cue.get("hue",0.60)))
	if hues.is_empty():
		hues = [0.60]
	endless_style = {"mode":song_mode,"route":route.duplicate(),"hues":hues.duplicate(),"theme":int(entry.get("theme",song_mode-6)),"steering":str(profile.get("steering","")),"hazard":str(profile.get("hazard",""))}

# World progress uses the same analytic integral as the audio-clock runner.
func song_distance_at(t: float) -> float:
	return 8.0+SongPace.distance_at(song_pace,t) if not song_pace.is_empty() else 8.0+song_speed*t

func song_velocity_at(t: float) -> float:
	return SongPace.speed_at(song_pace,t) if not song_pace.is_empty() else song_speed

func song_time_at(distance: float) -> float:
	return SongPace.time_at(song_pace,maxf(0.0,distance-8.0)) if not song_pace.is_empty() else maxf(0.0,(distance-8.0)/maxf(song_speed,1.0))

func configure_song_sections(mode_id: int, pre_roll: float = 0.0, master_matches: bool = true) -> void:
	song_mode_id = mode_id
	song_sections.clear()
	if not song_layout:
		return
	var route: Array = extra_song.get("route",[])
	if route.is_empty():
		route = TUTORIAL_COURSE if tutorial_layout else (FAME_COURSE if fame_layout else SONG_COURSE)
	song_sections = SongChoreography.build(mode_id,song_duration,song_intro_duration,song_cues,route,pre_roll,master_matches)

# Keep the source clock, cue positions and checkpoint anchors intact;
# shorten only the playable outro and leave the normal visual runout.
func trim_song_finish(at: float) -> void:
	if at >= song_duration or song_sections.is_empty():
		return
	while song_sections.size()>1 and float(song_sections[-1]["start"])>=at:
		song_sections.pop_back()
	song_sections[-1]["end"] = at

func _song_section_end(index: int) -> float:
	if not song_sections.is_empty() and index >= 0 and index < song_sections.size():
		return float(song_sections[index]["end"])
	return song_duration*float(index+1)/float(maxi(1,_song_section_count()))

# Rebuild the retained checkpoint window from the exact live recipes.
func restore_song_window(distance: float) -> bool:
	var current := chunk_index_at(distance)
	if current >= replay_recipes.size():
		return false
	for data in chunks.values():
		var node: Node3D = data["node"]
		remove_child(node)
		node.queue_free()
	chunks.clear()
	for index in range(maxi(0,current-BEHIND),mini(mini(next_index,replay_recipes.size()),current+AHEAD+1)):
		_restore_song_recipe(index)
	return chunks.has(current)

func _restore_song_recipe(index: int) -> void:
	var recipe: Dictionary = replay_recipes[index]
	var points: Array[Transform3D] = []
	points.assign(recipe["points"])
	var layout: Array[Dictionary] = []
	layout.assign(recipe["layout"])
	var absolute_origin: Vector3 = recipe["origin"]
	_instantiate_chunk(index,str(recipe["kind"]),points,float(recipe["start"]),float(recipe["length"])/float(STEPS),absolute_origin-origin_shift,layout,{},recipe.get("endless_style",{}))

func _decorate_set_piece(node: Node3D, points: Array[Transform3D], kind: String, title: String) -> void:
	# Diegetic signs announce attractions before the fork/roll. They are
	# mounted outside the riding surface and have no collision.
	var frame := points[mini(7,points.size()-1)]
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 80
	sign.pixel_size = 0.14
	sign.outline_size = 12
	sign.modulate = Color(0.85,0.95,1.0)
	sign.outline_modulate = Color(0.04,0.05,0.12)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = frame.origin+frame.basis.y*33.0
	node.add_child(sign)
	if kind in ["LOOP ROUTE","SPLIT ROUTE","STACKED ROUTES"]:
		for side: float in [-1.0,1.0]:
			var marker := Label3D.new()
			marker.text = ("LOOP" if side < 0.0 else "BYPASS") if kind == "LOOP ROUTE" else ("LEFT ROUTE" if side < 0.0 else "RIGHT ROUTE")
			marker.font_size = 64
			marker.pixel_size = 0.12
			marker.outline_size = 10
			marker.modulate = Color(1.0,0.67,0.22) if side < 0.0 else Color(0.35,0.92,1.0)
			marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			marker.position = frame.origin+frame.basis.x*side*35.0+frame.basis.y*17.0
			node.add_child(marker)

func _decorate_song_phrase(node: Node3D, points: Array[Transform3D], section: Dictionary, kind: String, start_s: float) -> void:
	var mesh := ImmediateMesh.new()
	var mat := _material(track_color(start_s,0.07,0.55,1.0))
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	var chorus := bool(section.get("chorus",false))
	var energy := float(section.get("energy",0.58))
	var count := (9 if chorus else 5)+int(energy*3.0)
	var silhouette: Array = SongEdgeArt.shape_for(song_mode_id)
	var marker_times := SongEdgeArt.marker_times(section,count)
	var length := maxf(0.001,song_distance_at(float(section["end"]))-start_s)
	for j in range(marker_times.size()):
		var ratio := clampf((song_distance_at(marker_times[j])-start_s)/length,0.0,1.0)
		var at := clampi(roundi(ratio*float(STEPS)),0,STEPS)
		var frame := points[at]
		var edge := width_for_kind(kind,float(at)/float(STEPS))+4.0
		var scale := (1.25 if chorus else 0.85)*lerpf(0.85,1.15,energy)
		for side: float in [-1.0,1.0]:
			var base := frame.origin+frame.basis.x*side*edge
			for k in range(silhouette.size()-1):
				var a: Vector2 = silhouette[k]
				var b: Vector2 = silhouette[k+1]
				mesh.surface_add_vertex(base+(frame.basis.x*side*a.x+frame.basis.y*a.y)*scale)
				mesh.surface_add_vertex(base+(frame.basis.x*side*b.x+frame.basis.y*b.y)*scale)
	if bool(section.get("checkpoint",false)):
		var frame := points[0]
		for side: float in [-1.0,1.0]:
			var base := frame.origin+frame.basis.x*side*66.0
			mesh.surface_add_vertex(base)
			mesh.surface_add_vertex(base+frame.basis.y*54.0)
		mesh.surface_add_vertex(frame.origin-frame.basis.x*66.0+frame.basis.y*54.0)
		mesh.surface_add_vertex(frame.origin+frame.basis.x*66.0+frame.basis.y*54.0)
	mesh.surface_end()
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(visual)

func set_dark_stage(enabled: bool) -> void:
	if enabled == dark_stage:
		return
	dark_stage = enabled
	for data: Dictionary in chunks.values():
		_stage_materials(data["node"],enabled)
	if not enabled:
		stage_materials.clear()

func _stage_materials(node: Node, enabled: bool) -> void:
	if node is MeshInstance3D:
		var visual := node as MeshInstance3D
		if enabled and not visual.has_meta("stage_original"):
			var original: Material = visual.material_override
			var source: Material = original
			if source == null and visual.mesh != null and visual.mesh.get_surface_count()>0:
				source = visual.mesh.surface_get_material(0)
			var tint := Color.WHITE
			var vertex_tint := false
			var grid := false
			if source is StandardMaterial3D:
				tint = source.albedo_color
				vertex_tint = source.vertex_color_use_as_albedo
			elif source is ShaderMaterial and source.shader == ObstacleGrid:
				grid = true
				tint = source.get_shader_parameter("grid_color")
			var key := "%s:%s:%s" % [tint.to_html(),vertex_tint,grid]
			if not stage_materials.has(key):
				var mat := ShaderMaterial.new()
				mat.shader = StageShader
				mat.set_shader_parameter("base_color",tint)
				mat.set_shader_parameter("vertex_tint",vertex_tint)
				mat.set_shader_parameter("obstacle_grid",grid)
				stage_materials[key] = mat
			visual.set_meta("stage_original", {"material":original})
			visual.material_override = stage_materials[key]
		elif not enabled and visual.has_meta("stage_original"):
			var stored: Dictionary = visual.get_meta("stage_original")
			visual.material_override = stored["material"]
			visual.remove_meta("stage_original")
	for child in node.get_children():
		_stage_materials(child,enabled)

# A global cadence keeps adjacent chunks on the same narrow serpentine path.
# Blocks fill both sides of each opening, including wide basin shoulders.
func _plan_vegas_rows(index: int, kind: String, step_length: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var section: Dictionary = song_sections[index]
	var begin := float(section["start"])
	var finish := float(section["end"])
	var pre := float(section.get("pre_roll",0.0))
	var lanes: Array[float] = [-29.0,-6.0,17.0,38.0,15.0,-9.0,-33.0,-11.0,12.0,35.0,11.0,-12.0]
	# On the analyzed recording, two beats form a dense, reachable row cadence.
	# The global cycle ID preserves the serpentine pattern across chunks.
	var profile := int(section.get("profile_mode",-1))
	var measured := SongAudioProfile.DATA.has(profile)
	var spacing := 0.70
	var low := maxf(2.8,begin+0.15-pre)
	var high := finish-0.31-pre
	if high < low:
		return result
	var first := maxi(0,ceili((low-2.8)/spacing))
	var last := floori((high-2.8)/spacing)
	if measured:
		first = ceili(SongAudioProfile.beat_cycles(profile,low,2.0,1.0)-0.000001)
		last = floori(SongAudioProfile.beat_cycles(profile,high,2.0,1.0)+0.000001)
	for row in range(first,last+1):
		var time := pre+2.8+float(row)*spacing
		if measured:
			var left := low
			var right := high
			for iteration in range(18):
				var middle := (left+right)*0.5
				if SongAudioProfile.beat_cycles(profile,middle,2.0,1.0)<float(row):
					left=middle
				else:
					right=middle
			time=pre+(left+right)*0.5
		if time < song_intro_duration or SongChoreography.checkpoint_clearance(time,song_duration,pre):
			continue
		var at := (song_distance_at(time)-chunk_starts[index])/step_length
		if at < 2.0 or at > float(STEPS)-2.0:
			continue
		var opening := lanes[posmod(row,lanes.size())]
		var half := width_for_kind(kind,at/float(STEPS))
		var gap := lerpf(14.0,9.5,float(section.get("energy",0.58)))
		result.append({"at":at,"lane":clampf(opening,-half+gap*0.5+2.0,half-gap*0.5-2.0),"gap":gap,"gate":true,"vegas":true,"half_width":half,"row":row})
	return result

func _spawn_vegas_row(node: Node3D, hazards: Array[Dictionary], frame: Transform3D, at: float, item: Dictionary) -> void:
	var opening := float(item["lane"])
	var gap := float(item["gap"])
	var half := float(item["half_width"])
	var row := int(item["row"])
	var group := {"used":false,"rewarded":false,"shape":11,"gate":true,"opening":opening,"gap_width":gap}
	var tint := _material(track_color(at,0.46,0.94,1.0))
	var secondary := _material(track_color(at,0.63,0.70,1.0))
	var marker := _material(Color(0.20,1.0,0.65))
	for side in range(2):
		var lo := -half-1.0 if side==0 else opening+gap*0.5
		var hi := opening-gap*0.5 if side==0 else half+1.0
		var count := maxi(1,ceili((hi-lo)/15.0))
		var width := (hi-lo)/float(count)
		for column in range(count):
			var center := lo+(float(column)+0.5)*width
			var tall := 7.0+float(posmod(row*3+column*5+side,5))*4.0
			var depth := 8.0+float(posmod(row+column,3))*3.0
			_part(node,frame,center,0.0,width,tall,depth,_box_mesh(Vector3(width,tall,depth)),tint if column%2==0 else secondary,hazards,at,group)
	for edge: float in [opening-gap*0.5,opening+gap*0.5]:
		var post := MeshInstance3D.new()
		post.mesh = _box_mesh(Vector3(0.30,9.0,1.0))
		post.material_override = marker
		post.transform = Transform3D(frame.basis,frame.origin+frame.basis.x*edge+frame.basis.y*4.5)
		node.add_child(post)
