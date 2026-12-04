extends Node3D

const CourseScript = preload("res://scripts/course.gd")
const RunnerScript = preload("res://scripts/runner.gd")
const StormScript = preload("res://scripts/storm.gd")
const ExtrasScript = preload("res://scripts/run_extras.gd")
const EffectsScript = preload("res://scripts/run_effects.gd")
const ReplayScript = preload("res://scripts/replay.gd")
const SongLevelScript = preload("res://scripts/song_level.gd")
const FIRST_SONG_MODE := 6
const TUTORIAL_MODE := 25
const STARMAN_MODE := 6
const CHALLENGE_MODE := 7
const FAME_MODE := 8
# The old rules remain covered by headless regression tests. No live
# level, Endless run, or replay can enable this switch for now.
var song_modifiers_enabled := false
func _track_mods_allowed() -> bool:
	return DisplayServer.get_name()=="headless" and song_modifiers_enabled
const VEGAS_MODE := 21
const VEGAS_SLOW_RATE := 0.25
const VEGAS_SLOW_DURATION := 5.0
const VEGAS_RECHARGE := 10.0
var vegas_slow_left := 0.0
var vegas_recharge_left := 0.0
var vegas_power_label: Label
var vegas_power_button: Button
const FINAL_MODE := 17
const KICKSTART_MODE := 18
const FIRE_MODE := 19
const LAST_SONG_MODE := 27
const SongModifiers = preload("res://scripts/song_modifiers.gd")
const SongChart = preload("res://scripts/song_cue_chart.gd")
const SongSky = preload("res://scripts/song_sky.gd")
const SongReactivity = preload("res://scripts/song_reactivity.gd")
const SongStage = preload("res://scripts/song_stage.gd")
const SongInstallations = preload("res://scripts/song_installations.gd")
const SongDirector = preload("res://scripts/song_director.gd")
const QueenOpeningFX = preload("res://scripts/queen_opening_fx.gd")
const QueenPreview = preload("res://scripts/queen_opening.gd")
const LevelLoop = preload("res://scripts/level_loop.gd")
const QueenAscent = preload("res://scripts/queen_ascent.gd")
const QueenOutro = preload("res://scripts/queen_outro.gd")
const GamePreview = preload("res://scripts/game_preview.gd")
var preview_poll_left := 0.0
var browser_preview_enabled := false
var preview_initial_status := ""
const QueenShow = preload("res://scripts/queen_show.gd")
const QueenRaceFX = preload("res://scripts/queen_race_fx.gd")
const QueenTrackFire = preload("res://scripts/queen_track_fire.gd")
const QueenLightFX = preload("res://scripts/queen_light_fx.gd")
const CampaignScore = preload("res://scripts/campaign_show_score.gd")
const CampaignRide = preload("res://scripts/campaign_ride.gd")
const CampaignFX = preload("res://scripts/campaign_show_fx.gd")
const VegasPerformance = preload("res://scripts/vegas_performance.gd")
const VegasFireFX = preload("res://scripts/vegas_fire_fx.gd")
const VegasCrowdFX = preload("res://scripts/vegas_crowd_fx.gd")
const VegasRouletteFX = preload("res://scripts/vegas_roulette_fx.gd")
const VegasSlotsFX = preload("res://scripts/vegas_slots_fx.gd")
const WarOpening = preload("res://scripts/war_opening.gd")
const WarMemorial = preload("res://scripts/war_memorial_fx.gd")
const WarWisps = preload("res://scripts/war_wisp_fx.gd")
const WarProtests = preload("res://scripts/war_protest_fx.gd")
var war_memorial: Node3D
var war_wisps: Node3D
var war_protests: Node3D
const WarVerse = preload("res://scripts/war_verse.gd")
var war_verse: Node3D
const WarOpeningFX = preload("res://scripts/war_opening_fx.gd")
var war_opening_fx: Node3D
const VegasCoinsFX = preload("res://scripts/vegas_coins_fx.gd")
var vegas_fire_fx: Node3D
var vegas_crowd_fx: Node3D
var vegas_roulette_fx: Node3D
var vegas_slots_fx: Node3D
const VegasDiceFX = preload("res://scripts/vegas_dice_fx.gd")
var vegas_dice_fx: Node3D
var vegas_coins_fx: Node3D
var vegas_holds: Array[Vector3] = []
var vegas_stage_light := Vector2.ZERO
var vegas_palette := Vector3.ZERO
var vegas_finale := Vector2.ZERO
var vegas_finale_bloom := 0.0
var campaign_fx: Node3D
var campaign_title: Label
var campaign_lyrics: Array = []
var queen_opening_fx: Node3D
var queen_race_fx: Node3D
var queen_track_fire: Node3D
var queen_light_fx: Node3D
var queen_caption: RichTextLabel
var queen_caption_line := ""
var queen_caption_yellow := -1
var queen_lyrics: Array = []
var queen_blast_age := -1.0
const SongPace = preload("res://scripts/song_pace.gd")
const SongChoreography = preload("res://scripts/song_choreography.gd")
var choosing_initial_level := false
var modifiers: SongModifiers
const CAMPAIGN_MODES: Array[int] = [25, 7, 9, 10, 20, 26, 21, 11, 12, 13, 8, 19, 22, 27, 14, 23, 6, 15, 16, 18, 24, 17]
var tutorial_label: Label
var next_level_button: Button
var song_level
var endless_song_mode := -1
var endless_song_bag: Array[int] = []
var endless_song_available: Array[int] = []
var endless_song_rng := RandomNumberGenerator.new()
var song_import_mode := -1
var song_import_pending := false
var song_import_status := ""
var song_import_dialog: FileDialog
var song_import_button: Button
var _web_focus_callback: JavaScriptObject
var _web_pause_pending := false
var fullscreen_button: Button
var fullscreen_option: Button
var touch_buttons: Array[Button] = []
var touch_ui_active := false
var reactive_sky: ShaderMaterial
var fame_blackout := false
var fame_brightness := 1.0
var last_sky_variant := -1.0
var mountain_mesh: MeshInstance3D
var mountain_material: ShaderMaterial
var sky_level := -1
var sky_clock := 0.0
var mountain_velocity := 0.0
var mountain_altitude := 0.0
var mountain_pose_ready := false
var replay
var replay_active := false
var replay_playing := false
var replay_time := 0.0
var replay_rate := 1.0
var replay_panel: PanelContainer
var replay_slider: HSlider
var replay_clock: Label
var replay_play_button: Button
var replay_speed_button: Button
var watch_replay_button: Button
var profile_replay_button: Button
var cosmetic_picker: OptionButton
const MODES: Array[String] = ["Endless","Daily seeded","Grounded (legacy)","First person","Fast storm","Practice","Level 17: Starman","Level 02: She’s a Lady","Level 11: Fame","Level 03: Magic Party","Level 04: More Spell on You","Level 08: Burning Love","Level 09: It's Raining Men","Level 10: Move On Up","Level 15: Rock and Roll All Nite","Level 18: Don't Stop Me Now","Level 19: Thunderstruck","Level 22: King of Rock and Roll — Finale","Level 20: Kickstart My Heart","Level 12: Great Balls of Fire","Level 05: Can't Stop the Music","Level 07: Viva Las Vegas","Level 13: Keep Yourself Alive","Level 16: Cum On Feel the Noize","Level 21: War","Level 01: Old Time Rock and Roll — Tutorial","Level 06: Sexbomb","Level 14: YMCA"]
var extras
var effects
var mode := 0
var run_day := ""
var extras_page: VBoxContainer
var menu_scroll: ScrollContainer
var extras_button: Button
var extra_items: Array[Control] = []
var option_items: Array[Control] = []
var control_items: Array[Control] = []
var controls_page: VBoxContainer
var binding_label: Label
var mode_picker: OptionButton
var profile_label: Label
var stats_label: Label
var binding_action := ""
var binding_kind := ""
var binding_picker: OptionButton
var keyboard_rebind: Button
var pad_rebind: Button
var audio_toggle: CheckButton
var music_toggle: CheckButton
var trails_toggle: CheckButton
var vibration_toggle: CheckButton
var board_request: HTTPRequest
var board_status := "Online leaderboard not configured"
var leaderboard_url := ""

var course
var runner
var storm
var view_camera: Camera3D
var first_person := false
var run_finished := false
var run_time := 0.0
var chorus_checkpoint := 0.0
var checkpoint_gates := 0
var checkpoint_notice_until := 0.0
var checkpoint_attempts := 0
var checkpoint_stats: Dictionary = {}
var best_distance := 0.0
var run_seed := 0
var paused := false
var imperial := false
var pause_overlay: Control
var pause_page: VBoxContainer
var options_page: VBoxContainer
var units_picker: OptionButton
var resume_button: Button
var options_button: Button
var back_button: Button
var pad_menu_index := 0
var pad_menu_axis := Vector2.ZERO
var distance_label: Label
var clock_label: Label
var record_label: Label
var minimap: Control
var camera_track_s := 0.0
var camera_track_clearance := 0.0
var camera_rotation_ready := false
var orbit_yaw := 0.0
var orbit_pitch := 0.0
var orbit_zoom := 1.0
var orbit_drag := false
var orbit_visual_yaw := 0.0
var orbit_visual_pitch := 0.0
var orbit_visual_zoom := 1.0
var last_camera_fp := false
var camera_arm_ready := false
var loop_camera_hold := 0.0
var loop_camera_ready := false
var loop_camera_arm := Vector3(0,5.5,12.0)
var loop_camera_frame := Basis.IDENTITY
const CAMERA_RESPONSE := 5.8
const CAMERA_ARM_RESPONSE := 6.5
var camera_goal := Basis.IDENTITY
var camera_height := 0.0
var slide_eye_height := 1.55
var camera_offset := Vector3.ZERO
var takeoff_camera_offset := Vector3.ZERO
var camera_was_grounded := true
const TAKEOFF_CAMERA_TIME := 0.45
var message_label: Label
var restart_button: Button

func _ready() -> void:
	QueenPreview.reset_preview()
	GamePreview.reset()
	if OS.has_feature("web"):
		browser_preview_enabled=bool(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('vv_preview')==='2'",true))
		if browser_preview_enabled:
			preview_initial_status="velocity-preview-ready" if _read_browser_preview() else "velocity-preview-invalid"
	var world := WorldEnvironment.new()
	var env := Environment.new()
	# A world-fixed sky makes vertical orientation visible even on an empty ribbon.
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/neon_sky.gdshader")
	reactive_sky=sky_mat
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	sky.sky_material = sky_mat
	_create_mountains()
	env.sky = sky
	world.environment = env
	add_child(world)
	course = CourseScript.new()
	add_child(course)
	runner = RunnerScript.new()
	add_child(runner)
	storm = StormScript.new()
	add_child(storm)
	view_camera = Camera3D.new()
	view_camera.current = true
	view_camera.fov = 82.0
	view_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	view_camera.near = 0.075
	view_camera.far = 5200.0
	add_child(view_camera)
	queen_opening_fx=QueenOpeningFX.new()
	add_child(queen_opening_fx)
	queen_race_fx = QueenRaceFX.new()
	add_child(queen_race_fx)
	queen_track_fire = QueenTrackFire.new()
	add_child(queen_track_fire)
	queen_light_fx = QueenLightFX.new()
	add_child(queen_light_fx)
	campaign_fx = CampaignFX.new()
	add_child(campaign_fx)
	vegas_fire_fx = VegasFireFX.new()
	add_child(vegas_fire_fx)
	vegas_crowd_fx = VegasCrowdFX.new()
	add_child(vegas_crowd_fx)
	vegas_roulette_fx = VegasRouletteFX.new()
	add_child(vegas_roulette_fx)
	vegas_slots_fx = VegasSlotsFX.new()
	add_child(vegas_slots_fx)
	vegas_coins_fx = VegasCoinsFX.new()
	add_child(vegas_coins_fx)
	vegas_dice_fx = VegasDiceFX.new()
	add_child(vegas_dice_fx)
	war_opening_fx = WarOpeningFX.new()
	add_child(war_opening_fx)
	war_verse = WarVerse.new()
	add_child(war_verse)
	war_memorial = WarMemorial.new()
	add_child(war_memorial)
	war_wisps = WarWisps.new()
	add_child(war_wisps)
	war_protests = WarProtests.new()
	add_child(war_protests)
	queen_lyrics = QueenShow.load_lyrics()
	extras = ExtrasScript.new()
	add_child(extras)
	effects = EffectsScript.new()
	add_child(effects)
	effects.make_trails()
	song_level = SongLevelScript.new()
	add_child(song_level)
	modifiers = SongModifiers.new()
	add_child(modifiers)
	replay = ReplayScript.new()
	add_child(replay)
	replay.load_last()
	_create_hud()
	_create_replay_panel()
	_create_pause_menu()
	_load_extras()
	board_request = HTTPRequest.new()
	add_child(board_request)
	board_request.request_completed.connect(_board_completed)
	_load_options()
	var record := ConfigFile.new()
	if record.load("user://endless_records.cfg") == OK:
		best_distance = float(record.get_value("records", "best_distance", 0.0))
	if DisplayServer.get_name() == "headless":
		_restart()
	else:
		# No audio or run starts before the player makes a selection.
		choosing_initial_level = true
		mode = TUTORIAL_MODE
		runner.reset_run(course)
		effects.set_song_mode(true)
		resume_button.disabled = true
		_set_paused(true)
		_show_extras()
		_update_camera(1.0)
	if OS.has_feature("web"):
		_install_web_focus_guard()
		if browser_preview_enabled:
			# Report only after the scene and level selector are actually ready.
			_preview_reply(preview_initial_status)

func _read_browser_preview() -> bool:
	var payload: Variant = JavaScriptBridge.eval("sessionStorage.getItem('vv-preview-game-v2')",true)
	if not payload is String or payload.is_empty() or payload.length()>65536:
		return false
	var parsed: Variant = JSON.parse_string(payload)
	if not GamePreview.valid(parsed) or not QueenPreview.valid_preview(parsed.get("queen",{})):
		return false
	GamePreview.configure(parsed)
	QueenPreview.configure_preview(parsed["queen"])
	return true

func _preview_reply(status: String) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window.parent.postMessage({type:"+JSON.stringify(status)+"},window.location.origin)",true)

func _poll_browser_preview(delta: float) -> void:
	if not browser_preview_enabled:
		return
	preview_poll_left-=delta
	if preview_poll_left>0.0:
		return
	preview_poll_left=0.25
	var pending: Variant = JavaScriptBridge.eval("(()=>{const pending=window.velocityPreviewPending===true;window.velocityPreviewPending=false;return pending})()",true)
	if not bool(pending):
		return
	if not _read_browser_preview():
		_preview_reply("velocity-preview-invalid")
		return
	# Reload only the selected run, not WASM, PCK, audio or the engine.
	if not choosing_initial_level:
		_restart()
	_preview_reply("velocity-preview-ready")

# A backgrounded browser or unfocused window can suspend physics without
# suspending the audio backend. Pause both clocks; resume is always explicit.
func _notification(what: int) -> void:
	# Web canvas focus changes are not equivalent to hiding the game tab.
	# The visibility event below is the sole browser background signal.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not OS.has_feature("web"):
		_pause_song_on_focus_loss()

func _pause_song_on_focus_loss() -> void:
	if not is_node_ready() or paused or run_finished or replay_active:
		return
	if _is_song_mode() or (mode == 0 and endless_song_mode >= 0):
		_set_paused(true)

# Browser tabs need explicit visibility events: Chromium can hide a tab
# without sending Godot's native application focus notification.
func _install_web_focus_guard() -> void:
	_web_focus_callback = JavaScriptBridge.create_callback(_on_web_focus_loss)
	var window := JavaScriptBridge.get_interface("window")
	window.velocityFocusCallback = _web_focus_callback
	JavaScriptBridge.eval("""(() => {
		window.velocityFocusCleanup?.();
		const visibility = () => {
			if (document.hidden) window.velocityFocusCallback?.();
		};
		document.addEventListener('visibilitychange', visibility);
		window.addEventListener('pagehide', visibility);
		window.velocityFocusCleanup = () => {
			document.removeEventListener('visibilitychange', visibility);
			window.removeEventListener('pagehide', visibility);
		};
	})()""",true)

func _on_web_focus_loss(_args: Array) -> void:
	# Do not mutate UI, pause audio, or reenter JavaScript from the
	# browser callback. Consume the event on the engine thread instead.
	_web_pause_pending = true
	_consume_web_focus_loss.call_deferred()

func _consume_web_focus_loss() -> void:
	if not _web_pause_pending:
		return
	_web_pause_pending = false
	_pause_song_on_focus_loss()

func _exit_tree() -> void:
	if OS.has_feature("web") and _web_focus_callback != null:
		JavaScriptBridge.eval("window.velocityFocusCleanup?.(); window.velocityFocusCallback = null;",true)
		_web_focus_callback = null

func _is_song_mode() -> bool:
	return mode >= FIRST_SONG_MODE and mode <= LAST_SONG_MODE

func _next_song_level() -> void:
	var index := CAMPAIGN_MODES.find(mode)
	if index >= 0 and index + 1 < CAMPAIGN_MODES.size():
		mode = CAMPAIGN_MODES[index + 1]
		_restart()

func _restart() -> void:
	_reset_vegas_power()
	chorus_checkpoint = 0.0
	checkpoint_gates = 0
	checkpoint_attempts = 0
	checkpoint_notice_until = 0.0
	checkpoint_stats.clear()
	choosing_initial_level = false
	resume_button.disabled = false
	song_level.stop()
	endless_song_mode = -1
	endless_song_bag.clear()
	endless_song_available.clear()
	course.endless_style = {}
	course.endless_song_events.clear()
	effects.set_song_mode(_is_song_mode())
	replay_active = false
	replay_playing = false
	replay_panel.visible = false
	watch_replay_button.visible = false
	next_level_button.hide()
	replay.reset_recording()
	_set_paused(false)
	run_finished = false
	run_time = 0.0
	camera_rotation_ready = false
	orbit_yaw = 0.0
	orbit_pitch = 0.0
	orbit_zoom = 1.0
	orbit_visual_yaw = 0.0
	orbit_visual_pitch = 0.0
	orbit_visual_zoom = 1.0
	camera_arm_ready = false
	loop_camera_ready=false
	loop_camera_hold=0.0
	orbit_drag = false
	camera_height = 0.0
	slide_eye_height = 1.55
	camera_offset = Vector3.ZERO
	camera_was_grounded = true
	run_day = Time.get_date_string_from_system(true)
	run_seed = ExtrasScript.daily_seed(run_day) if mode == 1 else randi()
	if _is_song_mode():
		run_seed = SongLevelScript.seed_for(mode - FIRST_SONG_MODE)
		song_level.prepare(mode - FIRST_SONG_MODE)
	course.song_speed = 4.0 * SongLevelScript.speed_for(mode - FIRST_SONG_MODE)*GamePreview.factor(mode,"speed") if _is_song_mode() else 0.0
	course.song_duration = song_level.timeline_duration() if _is_song_mode() else 0.0
	course.song_intro_duration = song_level.pre_roll + song_level.intro_seconds if _is_song_mode() else 0.0
	course.song_layout = _is_song_mode()
	course.tutorial_layout = mode == TUTORIAL_MODE
	course.fame_layout = mode == FAME_MODE
	course.extra_song = SongLevelScript.metadata_for(mode - FIRST_SONG_MODE) if mode > FAME_MODE else {}
	course.song_cues = SongChart.resolve(mode, str(SongLevelScript.metadata_for(mode - FIRST_SONG_MODE)["file"]), song_level.duration, song_level.pre_roll,song_level.master_matches) if _is_song_mode() else []
	campaign_lyrics.clear()
	vegas_holds.clear()
	if _is_song_mode() and mode != QueenPreview.MODE:
		var show_score := CampaignScore.load_for(mode,song_level.duration,song_level.pre_roll,song_level.master_matches)
		if not show_score.is_empty() and not course.song_cues.is_empty():
			# Cues are archived with the replay so older recordings do not
			# silently switch to another chart or a later score revision.
			course.song_cues[0]["campaign_show"] = show_score
			campaign_lyrics = QueenShow.load_for_stem(str(show_score["stem"]))
			if mode == VEGAS_MODE:
				show_score["vegas_show"] = true
				show_score["vegas_left_wins"] = bool(randi_range(0,1))
				show_score["vegas_dice_seed"] = randi()
				vegas_holds = VegasPerformance.chorus_holds(campaign_lyrics)
	course.song_pace = SongPace.build(mode,course.song_duration,course.song_speed,course.song_cues,song_level.pre_roll,song_level.master_matches) if _is_song_mode() else {}
	course.configure_song_sections(mode,song_level.pre_roll,song_level.master_matches)
	if _is_song_mode() and song_level.master_outro_trim>0.0:
		course.trim_song_finish(song_level.finish_time())
	course.song_modifier = SongModifiers.for_mode(mode,song_level.duration,song_level.master_matches) if _track_mods_allowed() and _is_song_mode() else {}
	if not course.song_modifier.is_empty():
		course.song_modifier["pre_roll"] = song_level.pre_roll
	modifiers.reset(course.song_modifier)
	if mode == 0 and DisplayServer.get_name() != "headless":
		endless_song_rng.seed = run_seed
		for id: int in CAMPAIGN_MODES:
			if song_level.has_recording(id-FIRST_SONG_MODE):
				endless_song_available.append(id)
		_next_endless_song()
	course.fixed_daily_layout = mode == 1
	course.set_dark_stage(mode == FAME_MODE or (mode == 0 and endless_song_mode == FAME_MODE))
	course.reset_course(run_seed)
	runner.show()
	runner.reset_run(course)
	if _is_song_mode():
		runner.speed = course.song_velocity_at(0.0)
	mountain_mesh.visible = not _is_song_mode()
	mountain_pose_ready = false
	runner.jumps_disabled = true
	if mode == 3:
		first_person = true
	runner.set_first_person(first_person)
	runner.apply_cosmetic(extras.cosmetic)
	extras.reset_stats()
	stats_label.visible = false
	effects.reset_run()
	storm.reset(runner.distance)
	storm.sync_pose(course)
	storm.visible = mode != 5 and not _is_song_mode() and storm.visible
	if _is_song_mode():
		song_level.start(mode - FIRST_SONG_MODE, extras.soundtrack)
	elif endless_song_mode < 0:
		effects.activate_audio()
	replay.record(0.0, 0.0, runner, course, storm, true)
	message_label.visible = false
	restart_button.visible = false
	_update_fame_lighting()
	_update_queen_opening()
	_update_camera(1.0)
	_update_hud()

func _physics_process(delta: float) -> void:
	# No synchronous JS calls in the hot physics loop. A latched browser
	# event is consumed locally before either simulation clock advances.
	_consume_web_focus_loss()
	if replay_active or paused or run_finished:
		return
	run_time += delta
	var vegas_rate := 1.0
	var vegas_steering := 1.0
	if _is_song_mode():
		if _track_mods_allowed() and mode == VEGAS_MODE:
			vegas_rate = _tick_vegas_power(delta)
			vegas_steering = 2.0 if vegas_rate < 1.0 else 1.0
			song_level.set_playback_rate(vegas_rate)
		song_level.tick(delta, extras.soundtrack)
		run_time = song_level.timeline_elapsed()
	elif mode == 0 and endless_song_mode >= 0:
		song_level.tick(delta,extras.soundtrack)
		if song_level.complete:
			_next_endless_song()
	course.set_pursuit_context(runner.distance, runner.lane, runner.speed, storm.gap_to(runner.distance), storm.speed, storm.elapsed)
	var previous_hits: int = runner.hits
	var was_grounded: bool = runner.is_grounded()
	var previous_speed: float = runner.speed
	if _is_song_mode():
		var old_s: float = runner.distance
		var old_lane: float = runner.lane
		var active_modifier: Dictionary = course.song_modifier if not song_level.in_pre_roll() and not song_level.in_song_intro() else {}
		var velocity: float = course.song_velocity_at(run_time)*vegas_rate
		var lift := WarOpening.suspension(song_level.elapsed) if mode==WarOpening.MODE and song_level.master_matches and not song_level.in_pre_roll() else -1.0
		runner.tick_song(delta, course, course.song_distance_at(run_time), velocity, active_modifier, run_time,vegas_steering,lift)
		var hazard_hits: int = modifiers.update(course,old_s,runner.distance,old_lane,runner.lane,run_time,velocity)
		if hazard_hits > 0:
			runner.hits += hazard_hits
			runner.hit_timer = 0.35
	else:
		var old_s: float = runner.distance
		var old_lane: float = runner.lane
		var profile: Dictionary = course.song_modifier if mode == 0 and endless_song_mode >= 0 else {}
		runner.tick(delta, course, profile, float(song_level.elapsed) if not profile.is_empty() else 0.0)
		if not profile.is_empty():
			var hazard_hits: int = modifiers.update(course,old_s,runner.distance,old_lane,runner.lane,float(song_level.elapsed),runner.speed)
			if hazard_hits > 0:
				runner.hits += hazard_hits
				runner.hit_timer = 0.35
	if mode == TUTORIAL_MODE:
		song_level.track_practice(delta, runner.is_sliding, runner.lateral_speed)
	extras.track(delta, runner, previous_speed)
	effects.update_run(runner.speed, runner.hits > previous_hits, not was_grounded and runner.is_grounded())
	if runner.hits > previous_hits:
		effects.explode(runner.global_transform,runner.speed)
		runner.hide()
		_lose("OBSTACLE HIT")
		return
	if _is_song_mode():
		_update_chorus_checkpoint()
	if _is_song_mode() and song_level.complete:
		_lose("LEVEL COMPLETE" if not song_level.preview else "PREVIEW COMPLETE")
		return
	if runner.fallen:
		replay.record(run_time, delta, runner, course, storm, true)
		_lose("FELL OFF THE TRACK")
		return
	if mode != 5 and not _is_song_mode():
		storm.advance(delta * (1.28 if mode == 4 else 1.0))
		storm.sync_pose(course)
		if storm.confirms_catch(delta,runner,course):
			replay.record(run_time, delta, runner, course, storm, true)
			_lose("THE STORM CAUGHT YOU")
			return
	replay.record(run_time, delta, runner, course, storm)

func _create_mountains() -> void:
	mountain_material=ShaderMaterial.new()
	mountain_material.shader=preload("res://shaders/neon_mountains.gdshader")
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(18):
		for sector in range(128):
			for corner:Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
				var u:float=(float(sector)+corner.x)/128.0
				var v:float=(float(ring)+corner.y)/18.0
				var radius:=lerpf(1900.0,3900.0,v)
				st.set_uv(Vector2(u,v))
				st.add_vertex(Vector3(cos(TAU*u)*radius,0,sin(TAU*u)*radius))
	mountain_mesh=MeshInstance3D.new()
	mountain_mesh.mesh=st.commit()
	mountain_mesh.material_override=mountain_material
	mountain_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mountain_mesh.custom_aabb=AABB(Vector3(-4000,-1000,-4000),Vector3(8000,2200,8000))
	add_child(mountain_mesh)

func _process(delta: float) -> void:
	_poll_browser_preview(delta)
	_poll_song_import()
	_update_fame_lighting()
	_update_queen_opening()
	_update_campaign_show()
	if is_instance_valid(mountain_mesh) and mountain_mesh.visible:
		# Follow the course altitude, not the rider's jumps, rolls or free fall.
		# Work in absolute altitude so floating-origin shifts cannot jerk the horizon.
		var floor_frame: Transform3D = course.surface_frame(float(runner.distance),0.0,1)
		var world_shift: Vector3 = course.origin_shift
		var target_altitude: float = floor_frame.origin.y+world_shift.y-180.0
		var target_velocity: float = clampf(float(runner.speed)/300.0,0.0,2.0)
		if not mountain_pose_ready:
			mountain_altitude=target_altitude
			mountain_velocity=target_velocity
			mountain_pose_ready=true
		elif not paused and (not run_finished or replay_active) and (not replay_active or replay_playing):
			mountain_altitude=lerpf(mountain_altitude,target_altitude,1.0-exp(-delta*0.65))
			mountain_velocity=lerpf(mountain_velocity,target_velocity,1.0-exp(-delta*0.85))
		mountain_mesh.position=Vector3(runner.position.x,mountain_altitude-world_shift.y,runner.position.z)
		mountain_material.set_shader_parameter("velocity",mountain_velocity)
		mountain_material.set_shader_parameter("progress",clampf(float(runner.distance)/18000.0,0.0,1.0))
	sky_clock-=delta
	if sky_clock<=0.0 and is_instance_valid(reactive_sky):
		sky_clock=0.25
		var level:=clampi(int(floor(float(runner.speed)/35.0)),0,12)
		if level!=sky_level:
			sky_level=level
			reactive_sky.set_shader_parameter("intensity",float(level)/12.0)
	if is_instance_valid(reactive_sky):
		var cue_time: float = replay_time if replay_active else (float(song_level.elapsed) if mode == 0 and endless_song_mode >= 0 else run_time)
		var cues: Array = course.song_cues
		var phase: Dictionary = SongChart.phase_at(cues,cue_time)
		var hue := SongChart.hue_at(cues,cue_time,0.60)
		var sky_variant := 0.0
		if course.song_layout:
			sky_variant = 1.0+float(course.extra_song.get("theme",0 if course.song_mode_id == STARMAN_MODE else (2 if course.fame_layout else 1)))
		elif not course.endless_style.is_empty():
			sky_variant = 1.0+float(course.endless_style.get("theme",0))
		elif replay_active:
			var replay_chunk: Dictionary = course.chunks.get(course.chunk_index_at(runner.distance),{})
			var replay_style: Dictionary = replay_chunk.get("endless_style",{})
			if not replay_style.is_empty():
				sky_variant = 1.0+float(replay_style.get("theme",0))
		var song_mix := 0.65 if (course.song_layout or (mode == 0 and endless_song_mode >= 0 and not replay_active)) and not phase.is_empty() else 0.0
		# Theme identity changes once per run; cue tint follows every later phrase.
		last_sky_variant = SongSky.apply(reactive_sky,sky_variant,last_sky_variant,hue,song_mix)
		var profile_id: int = int(course.song_mode_id) if course.song_layout else -1
		var visual_duration: float = float(course.song_duration)
		if mode == 0 and endless_song_mode >= 0 and not replay_active:
			profile_id = endless_song_mode
			visual_duration = float(song_level.duration)
		var visual := SongReactivity.visual(profile_id,cues,cue_time,visual_duration)
		var energy := visual.x
		var treble := visual.y
		var pitch := visual.z
		var strike := SongReactivity.lightning(profile_id,cues,cue_time)
		reactive_sky.set_shader_parameter("audio_energy",energy)
		reactive_sky.set_shader_parameter("audio_treble",treble)
		reactive_sky.set_shader_parameter("audio_pitch",pitch)
		reactive_sky.set_shader_parameter("audio_lightning",strike)
		var stage := SongStage.state(profile_id,cues,cue_time,visual_duration)
		reactive_sky.set_shader_parameter("stage_effect",float(stage["effect"]))
		reactive_sky.set_shader_parameter("stage_act",float(stage["act"])*0.5)
		reactive_sky.set_shader_parameter("stage_peak",float(stage["peak"]))
		reactive_sky.set_shader_parameter("song_clock",maxf(0.0,cue_time))
		SongInstallations.clock(cue_time,energy,strike)
		var detail := SongDirector.from_phase(profile_id,SongReactivity.phase(profile_id,cues,cue_time,visual_duration))
		reactive_sky.set_shader_parameter("director_light",detail.z)
		reactive_sky.set_shader_parameter("director_spread",detail.w)
		reactive_sky.set_shader_parameter("world_progress",clampf(cue_time/maxf(visual_duration,0.01),0.0,1.0) if profile_id>=0 else 0.0)
		if is_instance_valid(course.line_mat):
			var accent := Color.from_hsv(hue,0.24,1.0)
			course.line_mat.albedo_color = Color.WHITE.lerp(accent,(energy*0.22+strike*0.28) if not course.fame_layout else 0.0)
	if not paused and (not run_finished or replay_active):
		_poll_camera_stick(delta)
	if replay_active:
		if replay_playing:
			_seek_replay(minf(replay.duration(), replay_time + delta * replay_rate), false)
			_update_speed_trail(delta * replay_rate)
			if replay_time >= replay.duration():
				_set_replay_playing(false)
		_update_camera(delta)
		_update_hud()
		return
	if paused:
		return
	_update_camera(delta)
	if not run_finished:
		_update_speed_trail(delta)
	_update_hud()

func _update_speed_trail(delta: float) -> void:
	var pose: Transform3D = runner.avatar.global_transform
	# Sample the actual airborne/grounded visual rig, not a road anchor.
	pose.basis = pose.basis.orthonormalized()
	pose.origin += pose.basis.y * 0.75 + pose.basis.z * 0.95
	var t := _queen_time()
	effects.sample_trail(pose, course.origin_shift, float(runner.speed), delta, QueenShow.white_trail(t))

func _camera_line_clear(a: Vector3, b: Vector3, from_s: float, to_s: float) -> bool:
	# Check the actual bank frame along the sightline, not world-up.
	# This also works during origin rebases and before physics colliders sync.
	if course.near_loop(to_s,32.0) or course.near_loop(from_s,32.0):
		# Both directions catch either face regardless of travel direction.
		return course.loop_mesh_sweep(a,b).is_empty() and course.loop_mesh_sweep(b,a).is_empty()
	var sample_count:=16 if course.is_extreme_bank(course.section_name(to_s)) or course.is_curved_enclosure(to_s) else 8
	for i in range(1,sample_count):
		var t:=float(i)/float(sample_count)
		var s := lerpf(from_s, to_s, t)
		var projection: Vector3 = course.project_position(a.lerp(b, t), s)
		var clearance: float = course.surface_clearance(projection.x, projection.y, projection.z, int(runner.surface_side))
		if bool(course.support_at(projection.x, projection.y)) and clearance < 0.55:
			return false
	return true

func _level_camera_basis(direction: Vector3) -> Basis:
	var heading := direction.normalized()
	if heading.length_squared()<0.0001:
		heading=Vector3.FORWARD
	# Keep the horizon world-up even while the camera is physically beside
	# or underneath the track. Avoid a singularity for steep viewing angles.
	if absf(heading.y) > 0.94:
		var horizontal := Vector3(heading.x, 0.0, heading.z)
		if horizontal.length_squared() < 0.0001:
			horizontal = Vector3(-view_camera.basis.z.x, 0.0, -view_camera.basis.z.z)
		if horizontal.length_squared() < 0.0001:
			horizontal = Vector3.FORWARD
		heading = (horizontal.normalized() * 0.342 + Vector3.UP * signf(heading.y) * 0.94).normalized()
	return Basis.looking_at(heading, Vector3.UP)

func _aim_camera(target: Vector3, _up: Vector3) -> void:
	var direction := target - view_camera.position
	if direction.length_squared() > 0.0001:
		camera_goal = _level_camera_basis(direction)

func _update_camera(delta: float) -> void:
	var player_s: float = runner.distance
	var player_lane: float = runner.lane
	var frame: Transform3D = course.surface_frame(player_s, player_lane, int(runner.surface_side))
	var up := frame.basis.y
	var forward: Vector3 = -frame.basis.z
	var pos: Vector3 = runner.position
	var actively_sliding: bool = runner.is_grounded() and runner.is_sliding
	var tunnel_view: float = 0.0
	if course.song_layout and int(course.song_mode_id)==15:
		var pre := float(course.song_sections[0].get("pre_roll",0.0)) if not course.song_sections.is_empty() else 0.0
		var local_time := QueenPreview.local_time(replay_time if replay_active else run_time,course.song_duration,pre)
		tunnel_view = QueenOutro.closure(local_time) if course.section_name(player_s) == QueenOutro.TUNNEL else 1.0-QueenPreview.reveal(local_time)
	elif course.song_layout and course.section_name(player_s) == CampaignRide.TUNNEL:
		tunnel_view = (1.0-smoothstep(CampaignRide.MIN_TUNNEL,CampaignRide.STANDARD_WIDTH,float(course.half_width_at(player_s)))) * .58
	var near_loop: bool=course.near_loop(player_s,32.0) or course.loop_world_near(pos,pos,22.0)
	loop_camera_hold=0.45 if near_loop else maxf(0.0,loop_camera_hold-delta)
	var loop_view: bool=not first_person and loop_camera_hold>0.0
	runner.set_first_person(first_person)
	var mode_changed := last_camera_fp != first_person
	last_camera_fp = first_person
	var orbit_alpha := 1.0-exp(-delta*8.0)
	orbit_visual_yaw = lerp_angle(orbit_visual_yaw,orbit_yaw,orbit_alpha)
	orbit_visual_pitch = lerpf(orbit_visual_pitch,orbit_pitch,orbit_alpha)
	orbit_visual_zoom = lerpf(orbit_visual_zoom,orbit_zoom,orbit_alpha)
	slide_eye_height = lerpf(slide_eye_height, 0.85 if actively_sliding else 1.55, 1.0 - exp(-delta * 10.0))
	# Vertical set pieces use the road frame; the ordinary world-up
	# cockpit camera clamps before vertical.
	var section: String = course.section_name(player_s)
	if first_person and (LevelLoop.is_required(section) or QueenAscent.is_section(section)):
		camera_track_s = player_s
		view_camera.position = pos + up * (slide_eye_height + 0.30) + forward * 0.68
		var look := (forward - up * 0.20).normalized()
		camera_goal = Basis(frame.basis.x,frame.basis.x.cross(look),-look).orthonormalized()
		if camera_rotation_ready and not mode_changed and delta <= 0.25:
			view_camera.basis = view_camera.basis.orthonormalized().slerp(camera_goal,1.0-exp(-delta*20.0)).orthonormalized()
		else:
			view_camera.basis = camera_goal
		camera_offset = view_camera.position - pos
		camera_rotation_ready = true
		camera_arm_ready = true
		camera_was_grounded = true
		camera_track_clearance = slide_eye_height + 0.30
		view_camera.fov = lerpf(view_camera.fov,clampf(86.0+runner.speed*0.065,78.0,108.0),1.0-exp(-delta*3.0))
		runner.update_rider_sprite(view_camera,1.0 if replay_active else delta)
		return
	if loop_view:
		_update_loop_chase(delta,pos,frame,player_s,mode_changed)
		return
	loop_camera_ready=false
	# Camera stays on the correct side of the road; only orientation and
	# the additional chase height are damped, never the bank-relative base.
	camera_height = lerpf(camera_height,0.0 if runner.is_grounded() else clampf(float(runner.height)*float(runner.surface_side),0.0,2.0),1.0-exp(-delta*4.0))
	if not runner.is_grounded():
		if camera_was_grounded:
			takeoff_camera_offset = camera_offset if camera_offset.length_squared() > 0.01 else (up * 1.55 if first_person else -forward * 11.0 + up * 5.4)
		camera_was_grounded = false
		# Follow the free player's own pose, not the twisting road below.
		var air_up: Vector3 = runner.transform.basis.y
		var air_forward: Vector3 = -runner.transform.basis.z
		camera_track_s = player_s
		if first_person:
			var glide_view:float=smoothstep(0.0,0.9,float(runner.rider_glider))
			var cockpit_up:=air_up.lerp(Vector3.UP,glide_view).normalized()
			if cockpit_up.length_squared()<0.01:
				cockpit_up=Vector3.UP
			view_camera.position=pos+cockpit_up*lerpf(1.90,1.30,glide_view)+air_forward*lerpf(0.65,1.10,glide_view)
			_aim_camera(view_camera.position+(air_forward-cockpit_up*lerpf(0.34,0.08,glide_view))*25.0,cockpit_up)
		else:
			view_camera.position = pos - air_forward * 9.0 + air_up * 4.0
			_aim_camera(pos + air_up * 1.4 + air_forward * 4.0, air_up)
		# Retain the exact pre-takeoff camera arm, then ease toward flight.
		var blend := smoothstep(0.0, TAKEOFF_CAMERA_TIME, float(runner.air_time))
		view_camera.position = pos + takeoff_camera_offset.lerp(view_camera.position - pos, blend)
	elif first_person:
		camera_track_s = player_s
		var seated_eye: float=lerpf(slide_eye_height+0.30,1.65,float(runner.cycle_antigrav))
		view_camera.position=pos+up*seated_eye+forward*0.68
		_aim_camera(view_camera.position+(forward-up*0.34)*25.0,up)
	else:
		var focus := pos + up * 1.35
		# Sample the track AT the camera's trailing distance. Using the
		# player's up vector eleven metres behind it crossed twisting banks.
		# Shorten the arm if its sightline would cross the road.
		var selected := false
		for trail: float in [11.0, 8.0, 5.0, 3.0]:
			var s := maxf(0.0, player_s - trail*lerpf(1.0,0.48,tunnel_view))
			var rear_lane := clampf(player_lane, -float(course.lane_limit(s)), float(course.lane_limit(s)))*(1.0-tunnel_view)
			var rear: Transform3D = course.surface_frame(s, rear_lane, int(runner.surface_side))
			var candidate := rear.origin + rear.basis.y * (lerpf(5.4,2.8,tunnel_view) + camera_height)
			if _camera_line_clear(candidate, focus, s, player_s):
				camera_track_s = s
				view_camera.position = candidate
				_aim_camera(focus + forward * 0.8, rear.basis.y)
				selected = true
				break
		if not selected:
			# Local fallback cannot be on the underside, even on a full roll.
			camera_track_s = player_s
			view_camera.position = pos + up * 3.6
			_aim_camera(view_camera.position + forward * 22.0, up)
	# Blend the flight camera's relative arm into the grounded arm, rather
	# than abruptly switching between two different camera positions.
	# The offset follows the moving player, so even extreme speeds do not
	# create positional lag. Clamp only when needed to avoid the ribbon.
	if runner.is_grounded() and runner.landing_blend > 0.0 and not loop_view:
		var blend: float = runner.landing_fraction()
		var from_basis: Basis = runner.landing_from_basis
		var from_up := from_basis.y
		var from_forward := -from_basis.z
		var air_offset:=from_up*1.90+forward*0.65 if first_person else -forward*9.0+from_up*4.0
		var ground_offset := view_camera.position - pos
		var candidate := pos + air_offset.lerp(ground_offset, blend)
		var projected: Vector3 = course.project_position(candidate, lerpf(player_s, camera_track_s, blend))
		var surface: Transform3D = course.surface_frame(projected.x, projected.y, int(runner.surface_side))
		var clearance: float = course.surface_clearance(projected.x, projected.y, projected.z, int(runner.surface_side))
		if absf(projected.y) <= float(course.half_width_at(projected.x)) + 0.5 and clearance < 1.15:
			candidate += surface.basis.y * (1.15 - clearance)
		if first_person or _camera_line_clear(candidate, pos + up * 1.35, projected.x, player_s):
			view_camera.position = candidate
			camera_track_s = projected.x
		# Match the blended body orientation, preserving the pre-impact view.
		var air_look:=forward-up*0.34 if first_person else forward*13.0-from_up*2.6
		var air_goal := _level_camera_basis(air_look)
		camera_goal = air_goal.slerp(camera_goal, blend).orthonormalized()
	if first_person and runner.is_grounded():
		var eye_projection: Vector3=course.project_position(view_camera.position,player_s)
		var eye_gap: float=course.surface_clearance(eye_projection.x,eye_projection.y,eye_projection.z,int(runner.surface_side))
		if course.support_at(eye_projection.x,eye_projection.y) and eye_gap<1.22:
			var eye_surface: Transform3D=course.surface_frame(eye_projection.x,eye_projection.y,int(runner.surface_side))
			view_camera.position+=eye_surface.basis.y*(1.22-eye_gap)
	if tunnel_view<0.05:
		_apply_camera_orbit(pos, up, forward, player_s)
	# Damp the relative arm, not world coordinates (safe during rebases).
	var desired_arm := view_camera.position-pos
	if camera_arm_ready and not mode_changed and not first_person and not loop_view:
		var softened_arm := camera_offset.lerp(desired_arm,1.0-exp(-delta*CAMERA_ARM_RESPONSE))
		var softened_position: Vector3 = pos+softened_arm
		var soft_projection: Vector3 = course.project_position(softened_position,camera_track_s)
		var soft_clearance: float = course.surface_clearance(soft_projection.x,soft_projection.y,soft_projection.z,int(runner.surface_side))
		if not runner.is_grounded() or (soft_clearance>=1.05 and _camera_line_clear(softened_position,pos+up*1.35,soft_projection.x,player_s)):
			view_camera.position = softened_position
			camera_track_s = soft_projection.x
	camera_arm_ready = true
	var camera_projection: Vector3=course.project_position(view_camera.position,camera_track_s)
	camera_track_clearance=float(course.surface_clearance(camera_projection.x,camera_projection.y,camera_projection.z,int(runner.surface_side)))
	# All orbit, landing and damping adjustments must finish on the
	# correct side of the road. Project again after correcting position.
	if runner.is_grounded() and camera_track_clearance<1.15 and not loop_view:
		var camera_surface:Transform3D=course.surface_frame(camera_projection.x,camera_projection.y,int(runner.surface_side))
		view_camera.position+=camera_surface.basis.y*(1.30-camera_track_clearance)
		camera_projection=course.project_position(view_camera.position,camera_projection.x)
		camera_track_clearance=float(course.surface_clearance(camera_projection.x,camera_projection.y,camera_projection.z,int(runner.surface_side)))
		if camera_track_clearance<1.05:
			# Same-face fallback at the actual player cross-section.
			view_camera.position=frame.origin+up*(1.55 if first_person else 3.6)
			camera_projection=course.project_position(view_camera.position,player_s)
			camera_track_clearance=float(course.surface_clearance(camera_projection.x,camera_projection.y,camera_projection.z,int(runner.surface_side)))
		camera_track_s=camera_projection.x
	camera_offset = view_camera.position - pos
	camera_was_grounded = runner.is_grounded()
	# Quaternion interpolation avoids Euler flips near 180/360 degrees.
	# A short time constant removes sudden orientation kicks without a
	# long lag that would point the camera back through the ribbon.
	if not camera_rotation_ready:
		view_camera.basis = camera_goal
		camera_rotation_ready = true
	else:
		# Interpolate forward directions, then reconstruct a level basis.
		# Quaternion blending whole tilted frames can introduce unwanted roll.
		var heading := (-view_camera.basis.z).slerp(-camera_goal.z, 1.0-exp(-delta*CAMERA_RESPONSE))
		view_camera.basis = _level_camera_basis(heading)
	view_camera.fov = lerpf(view_camera.fov,clampf((86.0 if first_person else 78.0)+runner.speed*0.065,78.0,108.0),1.0-exp(-delta*3.0))
	runner.update_rider_sprite(view_camera,1.0 if replay_active else delta)

func _speed_display(meters_per_second: float) -> int:
	return int(meters_per_second * (2.2369362921 if imperial else 3.6))

func _speed_units() -> String:
	return "MPH" if imperial else "KM/H"

func _distance_display(meters: float) -> String:
	if imperial:
		if meters >= 1609.344:
			return "%.2f mi" % (meters / 1609.344)
		return "%d ft" % int(meters * 3.280839895)
	return "%d m" % int(meters)

func _update_hud() -> void:
	var active: bool = not replay_active and not run_finished and not paused
	if is_instance_valid(fullscreen_button):
		fullscreen_button.visible = not paused
		fullscreen_button.text = "EXIT FULLSCREEN" if _is_fullscreen() else "FULLSCREEN"
	for touch_button in touch_buttons:
		touch_button.visible = touch_ui_active and active
	if is_instance_valid(vegas_power_label):
		vegas_power_label.visible = _track_mods_allowed() and mode == VEGAS_MODE and active
		vegas_power_label.text = _vegas_power_text()
		vegas_power_button.visible = _track_mods_allowed() and touch_ui_active and active and mode == VEGAS_MODE
		vegas_power_button.disabled = vegas_slow_left>0.0 or vegas_recharge_left>0.0
	distance_label.text = "DISTANCE  " + _distance_display(maxf(0.0, runner.distance - 8.0))
	clock_label.text = "TIME  %02d:%05.2f" % [int(run_time / 60.0), fmod(run_time, 60.0)]
	var saved_best: float = extras.best_for(mode, run_day)
	if mode == 0:
		saved_best = maxf(saved_best, best_distance)
	record_label.text = "BEST  " + _distance_display(maxf(saved_best, runner.distance - 8.0))
	tutorial_label.visible = mode == TUTORIAL_MODE and active
	if mode == 0 and endless_song_mode >= 0 and active:
		var entry: Dictionary = SongLevelScript.metadata_for(endless_song_mode-FIRST_SONG_MODE)
		tutorial_label.show()
		tutorial_label.text = "%s — %s" % [entry["title"],entry["artist"]]
		if not modifiers.current_status.is_empty():
			tutorial_label.text += "  •  " + modifiers.current_status
	if mode == TUTORIAL_MODE and tutorial_label.visible:
		tutorial_label.text = song_level.tutorial_hint()
	if _is_song_mode() and not replay_active:
		if active and (song_level.in_pre_roll() or song_level.in_song_intro()):
			tutorial_label.show()
			tutorial_label.text = "%s • MUSIC STARTS IN %d" % [song_level.intro_title, ceili(song_level.pre_roll - song_level.pre_elapsed)] if song_level.in_pre_roll() else "%s • OPENING ROUTE" % song_level.intro_title
		clock_label.text = "SONG  %02d:%05.2f / %02d:%02d" % [int(song_level.elapsed / 60.0), fmod(song_level.elapsed, 60.0), int(song_level.playable_duration() / 60.0), int(fmod(song_level.playable_duration(), 60.0))]
		distance_label.text = "SPEED  %d %s" % [_speed_display(runner.speed), _speed_units()]
		record_label.text = "GATES %d  |  HITS %d  |  %d%%" % [runner.clean_gates, runner.hits, mini(100,floori(song_level.progress()*100.0+0.00001))]
		if song_level.in_pre_roll() and active:
			clock_label.text = "GET READY  %d" % ceili(song_level.pre_roll - song_level.pre_elapsed)
		elif song_level.in_song_intro() and active:
			record_label.text = "INTRO  •  OPEN COURSE  |  %d%%" % mini(100,floori(song_level.progress()*100.0+0.00001))
		if active and not song_level.in_pre_roll() and not song_level.in_song_intro():
			var phase: Dictionary = SongChart.phase_at(course.song_cues,run_time)
			if not phase.is_empty():
				clock_label.text += "  •  " + str(phase["label"]).to_upper()
			if not modifiers.current_status.is_empty():
				record_label.text += "  •  " + modifiers.current_status
			if not course.song_modifier.is_empty() and mode != TUTORIAL_MODE and run_time < 8.0:
				tutorial_label.show()
				tutorial_label.text = str(course.song_modifier.get("name","")) + " • " + str(course.song_modifier.get("hint",""))
		if chorus_checkpoint > 0.0:
			record_label.text += "  •  CHECKPOINT %d%%" % roundi(100.0*(chorus_checkpoint-float(song_level.pre_roll))/maxf(0.01,float(song_level.duration)))
		if active and run_time < checkpoint_notice_until:
			tutorial_label.show()
			tutorial_label.text = "CHECKPOINT SAVED" if checkpoint_attempts == 0 else "CHECKPOINT • RETRY %d" % checkpoint_attempts
		if song_level.preview:
			record_label.text += "  •  SILENT PREVIEW"
	if replay_active or not run_finished:
		message_label.visible = false

func _lose(reason: String) -> void:
	if run_finished:
		return
	run_finished = true
	if _is_song_mode() or endless_song_mode >= 0:
		song_level.stop()
	replay.record(run_time, 0.0, runner, course, storm, true)
	replay.finish(course,run_seed,mode,extras.cosmetic,reason,storm.gap_to(runner.distance))
	watch_replay_button.visible = replay.available()
	var meters: float = maxf(0.0, runner.distance - 8.0)
	extras.finish(mode, run_day, run_seed, meters, run_time, runner)
	stats_label.text = extras.summary(_distance_display(meters), _speed_display(extras.top_speed), _speed_units())
	if _is_song_mode():
		stats_label.text = "GATES CLEARED  %d\nCOLLISIONS  %d\n%s" % [runner.clean_gates, runner.hits, "PERFECT NAVIGATION" if runner.hits == 0 else "TRY AGAIN FOR A CLEAN RUN"]
	stats_label.visible = true
	if mode == 1:
		_submit_daily(meters)
	if mode == 0 and meters > best_distance:
		best_distance = meters
		var record := ConfigFile.new()
		record.set_value("records", "best_distance", best_distance)
		record.save("user://endless_records.cfg")
	message_label.text = reason + "  //  " + _distance_display(meters)
	message_label.visible = true
	restart_button.text = "RETRY CHECKPOINT" if _is_song_mode() and chorus_checkpoint > 0.0 and not reason in ["LEVEL COMPLETE","PREVIEW COMPLETE"] else "RUN AGAIN"
	restart_button.visible = true
	next_level_button.visible = _is_song_mode() and mode in CAMPAIGN_MODES and mode != FINAL_MODE and reason in ["LEVEL COMPLETE","PREVIEW COMPLETE"]

func _orbit_input(amount: Vector2) -> void:
	orbit_yaw = wrapf(orbit_yaw - amount.x, -PI, PI)
	orbit_pitch = clampf(orbit_pitch + amount.y, deg_to_rad(-70.0), deg_to_rad(78.0))

func _poll_camera_stick(delta: float) -> void:
	var motion := Vector2.ZERO
	for device in Input.get_connected_joypads():
		var candidate: Vector2 = Vector2(runner.pad_axis(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)), runner.pad_axis(Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)))
		if candidate.length_squared() > motion.length_squared():
			motion = candidate
	_orbit_input(motion * delta * 2.4)

func _first_person_look(forward: Vector3,up: Vector3,yaw_offset: float,pitch_offset: float) -> Vector3:
	var baseline:=_level_camera_basis(forward-up*0.34)
	var look:=(-baseline.z).rotated(Vector3.UP,yaw_offset)
	var right:=look.cross(Vector3.UP).normalized()
	if right.length_squared()>0.001:
		look=look.rotated(right,-pitch_offset)
	return look.normalized()

func _apply_camera_orbit(pos: Vector3, track_up: Vector3, track_forward: Vector3, player_s: float) -> void:
	if absf(orbit_visual_yaw) < 0.0001 and absf(orbit_visual_pitch) < 0.0001 and absf(orbit_visual_zoom - 1.0) < 0.0001:
		return
	var up: Vector3 = track_up
	var forward: Vector3 = track_forward
	if first_person:
		# Mouse right/down always means screen right/down. World-up
		# yaw and camera-right pitch remain consistent upside down.
		var look: Vector3=_first_person_look(forward,up,orbit_visual_yaw,orbit_visual_pitch)
		camera_goal=_level_camera_basis(look)
		return
	var focus: Vector3 = pos + up * 1.35
	# Orbit a track-relative hemisphere, allowing a full 360-degree yaw.
	# Limit downward pitch only when the actual track blocks the view.
	var base_arm: Vector3 = view_camera.position - focus
	var arm_length := clampf(base_arm.length() * orbit_visual_zoom, 2.5, 30.0)
	var azimuth: Vector3 = (-forward).rotated(up, orbit_visual_yaw)
	var base_pitch := atan2(base_arm.dot(up), maxf(0.01, (base_arm - up * base_arm.dot(up)).length()))
	var elevation := clampf(base_pitch + orbit_visual_pitch, deg_to_rad(-70.0), deg_to_rad(85.0))
	var direction: Vector3 = azimuth * cos(elevation) + up * sin(elevation)
	for scale_value: float in [1.0, 0.75, 0.50, 0.30]:
		var candidate: Vector3 = focus + direction * arm_length * scale_value
		var projection: Vector3 = course.project_position(candidate, player_s)
		var clearance: float = course.surface_clearance(projection.x, projection.y, projection.z, int(runner.surface_side))
		if bool(course.support_at(projection.x, projection.y)) and clearance < 0.7:
			continue
		if _camera_line_clear(candidate, focus, projection.x, player_s):
			view_camera.position = candidate
			camera_track_s = projection.x
			_aim_camera(focus, up)
			return

func _recenter_camera() -> void:
	orbit_yaw = 0.0
	orbit_pitch = 0.0
	orbit_zoom = 1.0
	orbit_drag = false
	_update_camera(1.0/60.0)

func _toggle_camera() -> void:
	if mode == 3 and not replay_active:
		return
	first_person = not first_person
	runner.set_first_person(first_person)
	_update_camera(1.0/60.0)

func _active_menu_items() -> Array[Control]:
	if controls_page.visible:
		return control_items
	if extras_page.visible:
		return extra_items
	if options_page.visible:
		return option_items
	return [resume_button, options_button, extras_button]

func _pad_focus() -> void:
	if not paused:
		return
	var items := _active_menu_items()
	if items.is_empty():
		return
	for offset in range(items.size()):
		var index := posmod(pad_menu_index+offset,items.size())
		var item: Control = items[index]
		if item is BaseButton and item.disabled:
			continue
		pad_menu_index = index
		item.grab_focus()
		if is_instance_valid(menu_scroll):
			menu_scroll.ensure_control_visible(item)
		break

func _pad_direction(x: int, y: int) -> void:
	var items := _active_menu_items()
	if items.is_empty():
		return
	if y != 0:
		for offset in range(1,items.size()+1):
			var index := posmod(pad_menu_index+y*offset,items.size())
			var item: Control = items[index]
			if item is BaseButton and item.disabled:
				continue
			pad_menu_index = index
			break
		_pad_focus()
	elif x != 0:
		var selected := items[clampi(pad_menu_index, 0, items.size() - 1)]
		if selected == units_picker:
			_set_units(1 if x > 0 else 0)
		elif selected is OptionButton:
			var picker := selected as OptionButton
			for offset in range(1,picker.item_count+1):
				var candidate:=posmod(picker.selected+x*offset,picker.item_count)
				if not picker.is_item_disabled(candidate) and not picker.is_item_separator(candidate):
					picker.select(candidate)
					picker.item_selected.emit(candidate)
					break

func _back_menu() -> void:
	if controls_page.visible:
		_show_options(true)
	elif options_page.visible or extras_page.visible:
		_show_options(false)
	else:
		_set_paused(false)

func _pad_button(button: int) -> bool:
	if replay_active:
		match button:
			JOY_BUTTON_START, JOY_BUTTON_A:
				_set_replay_playing(not replay_playing)
			JOY_BUTTON_B, JOY_BUTTON_BACK:
				_restart()
			JOY_BUTTON_Y:
				_toggle_camera()
			JOY_BUTTON_LEFT_STICK:
				_recenter_camera()
			JOY_BUTTON_DPAD_LEFT:
				_seek_replay(replay_time - 5.0)
			JOY_BUTTON_DPAD_RIGHT:
				_seek_replay(replay_time + 5.0)
			JOY_BUTTON_DPAD_UP:
				_cycle_replay_speed()
		return true
	if run_finished and button == JOY_BUTTON_BACK and replay.available():
		_start_replay()
		return true
	if button == JOY_BUTTON_START:
		if paused:
			_back_menu()
		else:
			_set_paused(true)
		return true
	if paused:
		match button:
			JOY_BUTTON_B, JOY_BUTTON_BACK:
				_back_menu()
			JOY_BUTTON_DPAD_UP:
				_pad_direction(0, -1)
			JOY_BUTTON_DPAD_DOWN:
				_pad_direction(0, 1)
			JOY_BUTTON_DPAD_LEFT:
				_pad_direction(-1, 0)
			JOY_BUTTON_DPAD_RIGHT:
				_pad_direction(1, 0)
			JOY_BUTTON_A:
				var items := _active_menu_items()
				var control := items[clampi(pad_menu_index, 0, items.size() - 1)]
				if control == units_picker:
					_set_units(0 if imperial else 1)
				elif control is OptionButton:
					_pad_direction(1, 0)
				elif control is CheckButton:
					control.button_pressed = not control.button_pressed
				elif control is Button and not control.disabled:
					control.pressed.emit()
		return true
	if _track_mods_allowed() and mode == VEGAS_MODE and not run_finished and button == JOY_BUTTON_A:
		_activate_vegas_power()
		return true
	if _bound_pad("recenter", button, JOY_BUTTON_LEFT_STICK):
		_recenter_camera()
		return true
	if _bound_pad("camera", button, JOY_BUTTON_Y):
		_toggle_camera()
		return true
	if run_finished and button == JOY_BUTTON_A and next_level_button.visible:
		_next_song_level()
		return true
	if _bound_pad("restart", button, JOY_BUTTON_X) or (run_finished and button == JOY_BUTTON_A):
		_retry_run()
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if paused or (run_finished and not replay_active):
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_orbit_input(drag.relative * 0.006)
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touch_ui_active = true
	if event is InputEventMouseButton and not paused and (not run_finished or replay_active):
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			orbit_drag = mouse.pressed
			get_viewport().set_input_as_handled()
			return
		if mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			orbit_zoom = clampf(orbit_zoom * (0.88 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1.14), 0.55, 2.4)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and orbit_drag and not paused:
		var motion_event := event as InputEventMouseMotion
		_orbit_input(motion_event.relative * 0.006)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		var pad := event as InputEventJoypadButton
		if pad.pressed:
			if not binding_action.is_empty() and binding_kind == "pad":
				_capture_binding(pad.button_index)
				get_viewport().set_input_as_handled()
				return
			effects.activate_audio()
			if _pad_button(pad.button_index):
				get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if paused and (motion.axis == JOY_AXIS_LEFT_X or motion.axis == JOY_AXIS_LEFT_Y):
			var value := signf(motion.axis_value) if absf(motion.axis_value) > 0.65 else 0.0
			var horizontal := motion.axis == JOY_AXIS_LEFT_X
			var prior := pad_menu_axis.x if horizontal else pad_menu_axis.y
			if horizontal:
				pad_menu_axis.x = value
			else:
				pad_menu_axis.y = value
			if value != 0.0 and value != prior:
				_pad_direction(int(value) if horizontal else 0, 0 if horizontal else int(value))
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11:
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if replay_active:
		match key.keycode:
			KEY_ESCAPE:
				_restart()
			KEY_SPACE:
				_set_replay_playing(not replay_playing)
			KEY_LEFT:
				_seek_replay(replay_time - 5.0)
			KEY_RIGHT:
				_seek_replay(replay_time + 5.0)
			KEY_TAB:
				_toggle_camera()
			KEY_G:
				_recenter_camera()
			KEY_UP:
				_cycle_replay_speed()
		get_viewport().set_input_as_handled()
		return
	if run_finished and key.keycode == KEY_V and replay.available():
		_start_replay()
		get_viewport().set_input_as_handled()
		return
	if not binding_action.is_empty() and binding_kind == "keyboard":
		if key.keycode == KEY_ESCAPE:
			binding_action = ""
			_refresh_profile()
		else:
			_capture_binding(key.keycode)
		get_viewport().set_input_as_handled()
		return
	effects.activate_audio()
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if paused:
			_back_menu()
		else:
			_set_paused(true)
		return
	if paused:
		return
	if _track_mods_allowed() and mode == VEGAS_MODE and not run_finished and key.keycode == KEY_SPACE:
		_activate_vegas_power()
		get_viewport().set_input_as_handled()
		return
	if _bound_key("recenter", key.keycode, KEY_G):
		get_viewport().set_input_as_handled()
		_recenter_camera()
	elif _bound_key("camera", key.keycode, KEY_TAB):
		# Consume Tab before UI focus navigation; C is exclusively slide.
		get_viewport().set_input_as_handled()
		_toggle_camera()
	elif _bound_key("restart", key.keycode, KEY_R):
		get_viewport().set_input_as_handled()
		if key.shift_pressed:
			_restart()
		else:
			_retry_run()

func _label(value: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _button(title: String, x_left: float, x_right: float, bottom: float, right: bool = false) -> Button:
	var b := Button.new()
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	if right:
		b.anchor_left = 1.0
		b.anchor_right = 1.0
	b.offset_left = x_left
	b.offset_right = x_right
	b.offset_top = -bottom
	b.offset_bottom = -bottom + 64.0
	b.add_theme_font_size_override("font_size", 21)
	return b

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	queen_caption = RichTextLabel.new()
	queen_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	queen_caption.scroll_active = false
	queen_caption.add_theme_font_size_override("normal_font_size", 23)
	queen_caption.add_theme_color_override("default_color", Color.WHITE)
	root.add_child(queen_caption)
	queen_caption.set_anchors_preset(Control.PRESET_TOP_WIDE)
	queen_caption.offset_left = 12
	queen_caption.offset_right = -12
	queen_caption.offset_top = 65
	queen_caption.offset_bottom = 127
	queen_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	queen_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	queen_caption.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.10))
	queen_caption.add_theme_constant_override("outline_size", 8)
	queen_caption.hide()
	campaign_title = _label("", 18, Color.WHITE)
	root.add_child(campaign_title)
	campaign_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	campaign_title.offset_left = 52
	campaign_title.offset_right = -52
	campaign_title.offset_top = 42
	campaign_title.offset_bottom = 67
	campaign_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	campaign_title.add_theme_color_override("font_outline_color", Color("#111326"))
	campaign_title.add_theme_constant_override("outline_size",5)
	campaign_title.hide()
	fullscreen_button = Button.new()
	fullscreen_button.text = "FULLSCREEN"
	fullscreen_button.focus_mode = Control.FOCUS_NONE
	root.add_child(fullscreen_button)
	fullscreen_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fullscreen_button.offset_left = -156.0
	fullscreen_button.offset_right = -16.0
	fullscreen_button.offset_top = 12.0
	fullscreen_button.offset_bottom = 42.0
	fullscreen_button.pressed.connect(_toggle_fullscreen)
	var stack := VBoxContainer.new()
	stack.position = Vector2(22, 18)
	stack.add_theme_constant_override("separation", 2)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stack)
	stack.name = "RunStats"
	tutorial_label = _label("", 19, Color(0.92, 0.96, 1.0))
	root.add_child(tutorial_label)
	tutorial_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tutorial_label.offset_left = -390
	tutorial_label.offset_right = 390
	tutorial_label.offset_top = -110
	tutorial_label.offset_bottom = -64
	tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	tutorial_label.add_theme_constant_override("outline_size", 7)
	tutorial_label.hide()
	distance_label = _label("", 23, Color(0.84, 0.96, 1.0))
	stack.add_child(distance_label)
	clock_label = _label("", 19, Color(0.84, 0.96, 1.0))
	stack.add_child(clock_label)
	record_label = _label("", 19, Color(0.99, 0.79, 0.41))
	stack.add_child(record_label)
	vegas_power_label = _label("",20,Color(1.0,0.82,0.36))
	# Keep the normal three-stat HUD unchanged; Vegas has its own overlay.
	root.add_child(vegas_power_label)
	vegas_power_label.position = Vector2(22, 108)
	vegas_power_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vegas_power_label.hide()
	for stat in [distance_label, clock_label, record_label]:
		stat.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		stat.add_theme_constant_override("shadow_offset_x", 1)
		stat.add_theme_constant_override("shadow_offset_y", 2)
	minimap = preload("res://scripts/elevation_map.gd").new()
	minimap.clip_contents = true
	root.add_child(minimap)
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -266.0
	minimap.offset_right = -16.0
	minimap.offset_top = 38.0
	minimap.offset_bottom = 278.0
	minimap.call("setup", course, runner, storm)
	minimap.hide()
	minimap.set_process(false)
	message_label = _label("", 25, Color(1.0, 0.84, 0.3))
	root.add_child(message_label)
	message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	message_label.offset_left = -260
	message_label.offset_right = 260
	message_label.offset_top = 65
	message_label.offset_bottom = 112
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.visible = false
	var left := _button("◀", 20, 100, 124)
	root.add_child(left)
	left.button_down.connect(func() -> void: runner.touch_axis = -1.0)
	left.button_up.connect(func() -> void: runner.touch_axis = 0.0)
	var right := _button("▶", 110, 190, 124)
	root.add_child(right)
	right.button_down.connect(func() -> void: runner.touch_axis = 1.0)
	right.button_up.connect(func() -> void: runner.touch_axis = 0.0)
	var slide := _button("SLIDE", 20, 190, 202)
	root.add_child(slide)
	slide.button_down.connect(func() -> void: runner.touch_slide = true)
	slide.button_up.connect(func() -> void: runner.touch_slide = false)
	var view := _button("VIEW", -138, -20, 202, true)
	root.add_child(view)
	view.pressed.connect(_toggle_camera)
	var recenter := _button("CENTER", -394, -276, 202, true)
	root.add_child(recenter)
	recenter.pressed.connect(_recenter_camera)
	vegas_power_button = _button("SLOW TIME", -266, -148, 202, true)
	root.add_child(vegas_power_button)
	vegas_power_button.pressed.connect(_activate_vegas_power)
	vegas_power_button.hide()
	touch_buttons.assign([left, right, slide, view, recenter])
	touch_ui_active = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	for touch_button in touch_buttons:
		touch_button.visible = touch_ui_active
	restart_button = Button.new()
	restart_button.text = "RUN AGAIN"
	restart_button.focus_mode = Control.FOCUS_NONE
	root.add_child(restart_button)
	restart_button.set_anchors_preset(Control.PRESET_CENTER)
	restart_button.offset_left = -180
	restart_button.offset_right = -6
	restart_button.offset_top = 8
	restart_button.offset_bottom = 65
	restart_button.visible = false
	restart_button.pressed.connect(_retry_run)
	watch_replay_button = Button.new()
	watch_replay_button.text = "WATCH REPLAY"
	watch_replay_button.focus_mode = Control.FOCUS_NONE
	root.add_child(watch_replay_button)
	watch_replay_button.set_anchors_preset(Control.PRESET_CENTER)
	watch_replay_button.offset_left = 6
	watch_replay_button.offset_right = 180
	watch_replay_button.offset_top = 8
	watch_replay_button.offset_bottom = 65
	watch_replay_button.visible = false
	watch_replay_button.pressed.connect(_start_replay)
	stats_label = _label("", 17, Color(0.81, 0.96, 1.0))
	root.add_child(stats_label)
	stats_label.set_anchors_preset(Control.PRESET_CENTER)
	stats_label.offset_left = -270
	stats_label.offset_right = 270
	stats_label.offset_top = 85
	stats_label.offset_bottom = 250
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.visible = false
	next_level_button = Button.new()
	next_level_button.text = "NEXT LEVEL  →"
	root.add_child(next_level_button)
	next_level_button.set_anchors_preset(Control.PRESET_CENTER)
	next_level_button.offset_left = -100
	next_level_button.offset_right = 100
	next_level_button.offset_top = 178
	next_level_button.offset_bottom = 222
	next_level_button.pressed.connect(_next_song_level)
	next_level_button.hide()

func _load_options() -> void:
	var settings := ConfigFile.new()
	if settings.load("user://velocity_options.cfg") == OK:
		imperial = bool(settings.get_value("display", "imperial", false))
	units_picker.select(1 if imperial else 0)

func _set_units(index: int, persist: bool = true) -> void:
	imperial = index == 1
	units_picker.select(1 if imperial else 0)
	if persist:
		var settings := ConfigFile.new()
		settings.set_value("display", "imperial", imperial)
		settings.save("user://velocity_options.cfg")
	_update_hud()
	if run_finished:
		# Preserve the original defeat reason while updating its distance.
		var reason := message_label.text.get_slice("  //  ", 0)
		message_label.text = reason + "  //  " + _distance_display(maxf(0.0, runner.distance - 8.0))

func _set_paused(value: bool) -> void:
	if choosing_initial_level and not value:
		return
	paused = value
	if is_instance_valid(fullscreen_button):
		fullscreen_button.visible = not value
	if not value:
		_web_pause_pending = false
	if value:
		orbit_drag = false
	effects.set_paused(value)
	if is_instance_valid(song_level):
		song_level.set_paused(value)
	pause_overlay.visible = value
	pad_menu_axis = Vector2.ZERO
	_show_options(false)
	if not value:
		var focused := get_viewport().gui_get_focus_owner()
		if is_instance_valid(focused):
			focused.release_focus()
	if value:
		# Avoid a stuck touch button if it was held when Escape was pressed.
		runner.touch_slide = false
		runner.touch_dive = false
		runner.touch_axis = 0.0
		runner.queued_jump = false

func _show_options(value: bool) -> void:
	pause_page.visible = not value
	options_page.visible = value
	if is_instance_valid(extras_page):
		extras_page.visible = false
	if is_instance_valid(controls_page):
		controls_page.visible = false
	if value and is_instance_valid(cosmetic_picker):
		for index in range(cosmetic_picker.item_count):
			cosmetic_picker.set_item_disabled(index,not extras.cosmetic_unlocked(index))
		cosmetic_picker.select(extras.cosmetic)
	binding_action = ""
	pad_menu_index = 0
	if is_instance_valid(menu_scroll):
		menu_scroll.scroll_vertical = 0
	_pad_focus()

func _menu_button(label_text: String) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(260, 44)
	button.add_theme_font_size_override("font_size", 18)
	button.focus_mode = Control.FOCUS_ALL
	return button

func _create_pause_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	pause_overlay = Control.new()
	layer.add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.008, 0.025, 0.84)
	pause_overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	pause_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.026, 0.045, 0.086, 0.98)
	style.border_color = Color(0.12, 0.77, 0.94)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation",10)
	panel.add_child(shell)
	var brand := _label("VECTOR VELOCITY", 18, Color(0.68,0.83,0.94))
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shell.add_child(brand)
	menu_scroll = ScrollContainer.new()
	menu_scroll.custom_minimum_size = Vector2(570,480)
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_scroll.follow_focus = true
	shell.add_child(menu_scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.add_theme_constant_override("separation", 10)
	menu_scroll.add_child(pages)
	pause_page = VBoxContainer.new()
	pause_page.add_theme_constant_override("separation", 14)
	pages.add_child(pause_page)
	var title := _label("PAUSED", 34, Color(0.1, 0.9, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_page.add_child(title)
	resume_button = _menu_button("RESUME")
	pause_page.add_child(resume_button)
	resume_button.pressed.connect(func() -> void: _set_paused(false))
	resume_button.focus_entered.connect(func() -> void: pad_menu_index = 0)
	options_button = _menu_button("OPTIONS")
	pause_page.add_child(options_button)
	options_button.pressed.connect(func() -> void: _show_options(true))
	options_button.focus_entered.connect(func() -> void: pad_menu_index = 1)
	extras_button = _menu_button("LEVEL SELECT")
	pause_page.add_child(extras_button)
	extras_button.pressed.connect(_show_extras)
	extras_button.focus_entered.connect(func() -> void: pad_menu_index = 2)
	options_page = VBoxContainer.new()
	options_page.add_theme_constant_override("separation", 14)
	pages.add_child(options_page)
	var options_title := _label("OPTIONS", 30, Color(0.1, 0.9, 1.0))
	options_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	options_page.add_child(options_title)
	options_page.add_child(_label("MEASUREMENT UNITS", 17, Color(0.75, 0.9, 1.0)))
	units_picker = OptionButton.new()
	units_picker.custom_minimum_size = Vector2(260, 48)
	units_picker.add_theme_font_size_override("font_size", 19)
	units_picker.add_item("Metric (km/h, m)")
	units_picker.add_item("Imperial (mph, ft, mi)")
	units_picker.item_selected.connect(func(index: int) -> void: _set_units(index))
	_add_option(units_picker)
	var pad_hint := _label("STICK / D-PAD  ·  A SELECT  ·  B BACK", 14, Color(0.55, 0.84, 0.96))
	pad_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shell.add_child(pad_hint)
	_create_extras_page(pages)
	_create_settings_pages(pages)
	_show_options(false)
	pause_overlay.visible = false

func _create_extras_page(pages: VBoxContainer) -> void:
	extras_page = VBoxContainer.new()
	extras_page.add_theme_constant_override("separation", 5)
	pages.add_child(extras_page)
	extras_page.add_child(_label("SELECT YOUR LEVEL", 28, Color(0.1, 0.9, 1.0)))
	extras_page.add_child(_label("CAMPAIGN & GAME MODES", 14, Color(0.55,0.75,0.88)))
	mode_picker = OptionButton.new()
	mode_picker.custom_minimum_size.y = 44
	mode_picker.add_theme_font_size_override("font_size",18)
	for id in CAMPAIGN_MODES:
		mode_picker.add_item(MODES[id],id)
	mode_picker.add_separator("OTHER MODES")
	for id in [0,1,3,4,5]:
		mode_picker.add_item(MODES[id],id)
	mode_picker.get_popup().max_size = Vector2i(570,480)
	mode_picker.item_selected.connect(func(_i: int) -> void: _refresh_profile())
	_add_extra(mode_picker)
	profile_label = _label("", 16, Color(0.76, 0.94, 1.0))
	profile_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	profile_label.custom_minimum_size.y = 106
	extras_page.add_child(profile_label)
	var start := _menu_button("PLAY LEVEL")
	start.custom_minimum_size.y = 48
	start.add_theme_color_override("font_color",Color(0.30,1.0,0.84))
	start.pressed.connect(func() -> void: mode = mode_picker.get_selected_id(); _restart())
	_add_extra(start)
	extras_page.add_child(_label("EXTRAS", 14, Color(0.55,0.75,0.88)))
	song_import_button = _menu_button("IMPORT LOCAL SONG")
	song_import_button.custom_minimum_size.y = 36
	song_import_button.pressed.connect(_choose_song_mp3)
	_add_extra(song_import_button)
	var credits_button := _menu_button("MUSIC CREDITS")
	credits_button.custom_minimum_size.y = 36
	credits_button.pressed.connect(_show_music_credits)
	_add_extra(credits_button)
	var changes := _menu_button("WHAT'S NEW")
	changes.custom_minimum_size.y = 34
	changes.pressed.connect(_show_changelog)
	_add_extra(changes)
	profile_replay_button = _menu_button("LAST REPLAY")
	profile_replay_button.custom_minimum_size.y = 36
	profile_replay_button.pressed.connect(_start_replay)
	_add_extra(profile_replay_button)
	var back := _menu_button("MAIN MENU")
	back.custom_minimum_size.y = 36
	back.pressed.connect(func() -> void: _show_options(false))
	_add_extra(back)
	extras_page.visible = false

func _create_settings_pages(pages: VBoxContainer) -> void:
	options_page.add_theme_constant_override("separation", 7)
	options_page.add_child(_label("DISPLAY", 16, Color(0.75, 0.9, 1.0)))
	fullscreen_option = _menu_button("TOGGLE FULLSCREEN (F11)")
	fullscreen_option.pressed.connect(_toggle_fullscreen)
	_add_option(fullscreen_option)
	options_page.add_child(_label("APPEARANCE", 16, Color(0.75, 0.9, 1.0)))
	cosmetic_picker=OptionButton.new()
	for palette_name in ["Original // White & Cyan","Amber // 1 km","Violet // 100 m/s","Emerald // 5 km"]:
		cosmetic_picker.add_item(palette_name)
	cosmetic_picker.item_selected.connect(_select_cosmetic)
	_add_option(cosmetic_picker)
	options_page.add_child(_label("AUDIO & EFFECTS", 16, Color(0.75, 0.9, 1.0)))
	music_toggle = CheckButton.new()
	music_toggle.text = "Soundtrack"
	music_toggle.toggled.connect(func(v: bool) -> void: extras.soundtrack = v; effects.music_enabled = v; effects.configure_music(); extras.save_profile(); effects.activate_audio())
	_add_option(music_toggle)
	audio_toggle = CheckButton.new()
	audio_toggle.text = "Adaptive soundtrack"
	audio_toggle.toggled.connect(func(v: bool) -> void: extras.music = v; effects.adaptive_music = v; effects.configure_music(); extras.save_profile(); effects.activate_audio())
	_add_option(audio_toggle)
	if OS.has_feature("web"):
		var local_music:=_menu_button("USE LOCAL MUSIC FILE")
		local_music.pressed.connect(func() -> void: JavaScriptBridge.eval("window.velocityMusic?.chooseLocal()",true))
		_add_option(local_music)
		var original_music:=_menu_button("RESTORE ORIGINAL ROCK SCORE")
		original_music.pressed.connect(func() -> void: JavaScriptBridge.eval("window.velocityMusic?.restoreOriginal()",true))
		_add_option(original_music)
	trails_toggle = CheckButton.new()
	trails_toggle.text = "Rider speed trail"
	trails_toggle.toggled.connect(func(v: bool) -> void: extras.trails = v; effects.set_trails_enabled(v); extras.save_profile())
	_add_option(trails_toggle)
	vibration_toggle = CheckButton.new()
	vibration_toggle.text = "Controller vibration"
	vibration_toggle.toggled.connect(func(v: bool) -> void: extras.vibration = v; effects.vibration_enabled = v; extras.save_profile())
	_add_option(vibration_toggle)
	var control_button := _menu_button("CONTROLS")
	control_button.custom_minimum_size.y = 36
	control_button.pressed.connect(_show_controls)
	_add_option(control_button)
	var changelog_button := _menu_button("CHANGELOG")
	changelog_button.custom_minimum_size.y = 34
	changelog_button.pressed.connect(_show_changelog)
	_add_option(changelog_button)
	back_button = _menu_button("BACK")
	back_button.custom_minimum_size.y = 36
	back_button.pressed.connect(func() -> void: _show_options(false))
	_add_option(back_button)
	controls_page = VBoxContainer.new()
	controls_page.add_theme_constant_override("separation", 8)
	pages.add_child(controls_page)
	controls_page.add_child(_label("CONTROLS", 28, Color(0.1, 0.9, 1.0)))
	binding_picker = OptionButton.new()
	for name_value in ["left", "right", "drift_left", "drift_right", "slide", "camera", "recenter", "restart"]:
		binding_picker.add_item(name_value)
	binding_picker.item_selected.connect(func(_i: int) -> void: _refresh_profile())
	_add_control(binding_picker)
	keyboard_rebind = _menu_button("REBIND KEY")
	keyboard_rebind.custom_minimum_size.y = 34
	keyboard_rebind.pressed.connect(func() -> void: _begin_binding("keyboard"))
	_add_control(keyboard_rebind)
	pad_rebind = _menu_button("REBIND PAD BUTTON")
	pad_rebind.custom_minimum_size.y = 34
	pad_rebind.pressed.connect(func() -> void: _begin_binding("pad"))
	_add_control(pad_rebind)
	var reset_bind := _menu_button("RESET BINDINGS")
	reset_bind.custom_minimum_size.y = 34
	reset_bind.pressed.connect(func() -> void: extras.keys.clear(); extras.pads.clear(); _apply_bindings(); extras.save_profile(); _refresh_profile())
	_add_control(reset_bind)
	binding_label = _label("", 14, Color(0.76, 0.94, 1.0))
	controls_page.add_child(binding_label)
	var controls_back := _menu_button("BACK TO OPTIONS")
	controls_back.custom_minimum_size.y = 36
	controls_back.pressed.connect(func() -> void: _show_options(true))
	_add_control(controls_back)
	controls_page.visible = false

func _add_option(control: Control) -> void:
	options_page.add_child(control)
	var idx := option_items.size()
	option_items.append(control)
	control.focus_entered.connect(func() -> void: pad_menu_index = idx)

func _add_control(control: Control) -> void:
	controls_page.add_child(control)
	var idx := control_items.size()
	control_items.append(control)
	control.focus_entered.connect(func() -> void: pad_menu_index = idx)

func _show_controls() -> void:
	pause_page.hide()
	options_page.hide()
	extras_page.hide()
	controls_page.show()
	menu_scroll.scroll_vertical = 0
	pad_menu_index = 0
	binding_action = ""
	_refresh_profile()
	_pad_focus()

func _add_extra(control: Control) -> void:
	extras_page.add_child(control)
	var idx := extra_items.size()
	extra_items.append(control)
	control.focus_entered.connect(func() -> void: pad_menu_index = idx)

func _load_extras() -> void:
	extras.load_profile()
	_apply_bindings()
	effects.music_enabled = extras.soundtrack
	effects.adaptive_music = extras.music
	effects.configure_music()
	effects.set_trails_enabled(extras.trails)
	effects.vibration_enabled = extras.vibration
	leaderboard_url = str(ProjectSettings.get_setting("velocity/leaderboard_url", ""))
	music_toggle.set_pressed_no_signal(extras.soundtrack)
	audio_toggle.set_pressed_no_signal(extras.music)
	trails_toggle.set_pressed_no_signal(extras.trails)
	vibration_toggle.set_pressed_no_signal(extras.vibration)

func _show_extras() -> void:
	pause_page.visible = false
	options_page.visible = false
	extras_page.visible = true
	var selected := mode_picker.get_item_index(mode)
	mode_picker.select(selected if selected >= 0 else 0)
	controls_page.hide()
	profile_replay_button.disabled = not replay.available()
	menu_scroll.scroll_vertical = 0
	pad_menu_index = 0
	_refresh_profile()
	_pad_focus()

func _select_cosmetic(index: int) -> void:
	if not extras.cosmetic_unlocked(index):
		cosmetic_picker.select(extras.cosmetic)
		return
	extras.cosmetic=index
	runner.apply_cosmetic(index)
	extras.save_profile()

func _refresh_profile() -> void:
	if not is_instance_valid(profile_label):
		return
	var action := binding_picker.get_item_text(binding_picker.selected)
	var key_text := str(extras.keys.get(action, []))
	var pad_text := str(extras.pads.get(action, []))
	profile_label.text = "Unlocked %d / 8  |  Daily best %s\n%s" % [extras.achievements.size(), _distance_display(extras.best_for(1, Time.get_date_string_from_system(true))), board_status]
	if mode_picker.get_selected_id() == 0:
		profile_label.text += "\nENDLESS SHUFFLE • Available recordings rotate with matching scenery."
	if mode_picker.get_selected_id() == TUTORIAL_MODE:
		profile_label.text = "OLD TIME ROCK AND ROLL • BOB SEGER\nLearn steering and gates with standard physics. No storm."
	elif mode_picker.get_selected_id() == STARMAN_MODE:
		profile_label.text = "STARMAN • DAVID BOWIE\nAdvanced course with faster turns and denser obstacles."
	elif mode_picker.get_selected_id() == CHALLENGE_MODE:
		profile_label.text = "SHE’S A LADY • TOM JONES\nScripted accelerations and slowdowns. Navigate alternating gates and obstacles."
	elif mode_picker.get_selected_id() == FAME_MODE:
		profile_label.text = "FAME • IRENE CARA\nDark opening stage with continuously rising brightness."
	elif mode_picker.get_selected_id() > FAME_MODE:
		var entry: Dictionary = SongLevelScript.metadata_for(mode_picker.get_selected_id() - FIRST_SONG_MODE)
		profile_label.text = "%s • %s\n%s" % [entry["title"], entry["artist"], entry["motif"]]
	if mode_picker.get_selected_id() >= FIRST_SONG_MODE:
		if _track_mods_allowed():
			var info := SongModifiers.for_mode(mode_picker.get_selected_id())
			if not info.is_empty():
				profile_label.text += "\n" + str(info.get("name","")) + ": " + str(info.get("hint",""))
		profile_label.text += "\n" + ("RECORDING AVAILABLE" if song_level.has_recording(mode_picker.get_selected_id()-FIRST_SONG_MODE) else "SILENT PREVIEW • IMPORT A RECORDING")
		if not song_import_status.is_empty():
			profile_label.text += "\n" + song_import_status
	if is_instance_valid(song_import_button):
		song_import_button.disabled = mode_picker.get_selected_id() < FIRST_SONG_MODE or song_import_pending
	if is_instance_valid(binding_label):
		binding_label.text = ("Press a new " + binding_kind + " input for " + binding_action if not binding_action.is_empty() else "%s: key %s  /  pad %s" % [action, key_text if key_text != "[]" else "default", pad_text if pad_text != "[]" else "default"])

func _begin_binding(kind: String) -> void:
	binding_kind = kind
	binding_action = binding_picker.get_item_text(binding_picker.selected)
	_refresh_profile()

func _capture_binding(code: int) -> void:
	if binding_kind == "pad" and code in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
		binding_action = ""
		_refresh_profile()
		return
	var target: Dictionary = extras.keys if binding_kind == "keyboard" else extras.pads
	target[binding_action] = [code]
	binding_action = ""
	_apply_bindings()
	extras.save_profile()
	_refresh_profile()

func _apply_bindings() -> void:
	runner.key_bindings = extras.keys
	runner.pad_bindings = extras.pads

func _bound_key(action: String, code: int, default_value: int) -> bool:
	return extras.keys.get(action, [default_value]).has(code)

func _bound_pad(action: String, code: int, default_value: int) -> bool:
	return extras.pads.get(action, [default_value]).has(code)

func _submit_daily(meters: float) -> void:
	if GamePreview.active():
		return
	if leaderboard_url.is_empty() or not is_instance_valid(board_request):
		return
	var body := {"day": run_day, "seed": run_seed, "distance": meters, "speed": extras.top_speed, "seconds": run_time, "player": extras.player_id}
	board_status = "Submitting daily score..."
	var error := board_request.request(leaderboard_url.trim_suffix("/") + "/scores", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if error != OK:
		board_status = "Leaderboard unavailable"

func _board_completed(_result: int, response: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response != 200:
		board_status = "Leaderboard unavailable"
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if data is Dictionary:
		board_status = "Daily global rank: %s" % str(data.get("rank", "?"))
	else:
		board_status = "Leaderboard unavailable"
	_refresh_profile()

func _create_replay_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 19
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	replay_panel = PanelContainer.new()
	root.add_child(replay_panel)
	replay_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	replay_panel.offset_left = -300
	replay_panel.offset_right = 300
	replay_panel.offset_top = -176
	replay_panel.offset_bottom = -50
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.01, 0.03, 0.08, 0.96)
	style.border_color = Color(0.12, 0.8, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	replay_panel.add_theme_stylebox_override("panel", style)
	var stack := VBoxContainer.new()
	replay_panel.add_child(stack)
	replay_clock = _label("REPLAY", 18, Color(0.24, 0.95, 1.0))
	stack.add_child(replay_clock)
	replay_slider = HSlider.new()
	replay_slider.step = 0.05
	replay_slider.custom_minimum_size.y = 24
	stack.add_child(replay_slider)
	replay_slider.value_changed.connect(func(value: float) -> void: _seek_replay(value))
	var row := HBoxContainer.new()
	stack.add_child(row)
	for caption_text in ["-5 SEC", "PAUSE", "+5 SEC", "1x", "CAMERA", "CENTER", "EXIT"]:
		var button := Button.new()
		button.text = caption_text
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
		match caption_text:
			"-5 SEC":
				button.pressed.connect(func() -> void: _seek_replay(replay_time - 5.0))
			"PAUSE":
				replay_play_button = button
				button.pressed.connect(func() -> void: _set_replay_playing(not replay_playing))
			"+5 SEC":
				button.pressed.connect(func() -> void: _seek_replay(replay_time + 5.0))
			"1x":
				replay_speed_button = button
				button.pressed.connect(_cycle_replay_speed)
			"CAMERA":
				button.pressed.connect(_toggle_camera)
			"CENTER":
				button.pressed.connect(_recenter_camera)
			"EXIT":
				button.pressed.connect(_restart)
	stack.add_child(_label("SPACE play/pause   ·   ← / → seek   ·   TAB camera   ·   G center   ·   ESC exit", 13, Color(0.75, 0.86, 1.0)))
	replay_panel.visible = false

func _start_replay() -> void:
	if not replay.available():
		return
	choosing_initial_level = false
	resume_button.disabled = false
	song_level.stop()
	_set_paused(false)
	replay_active = true
	run_finished = true
	replay_time = 0.0
	replay_rate = 1.0
	replay_speed_button.text = "1x"
	camera_rotation_ready = false
	orbit_yaw = 0.0
	orbit_pitch = 0.0
	orbit_zoom = 1.0
	orbit_drag = false
	camera_was_grounded = true
	camera_offset = Vector3.ZERO
	camera_height = 0.0
	first_person = false
	runner.set_first_person(false)
	runner.apply_cosmetic(int(replay.archived.get("cosmetic", 0)))
	var archived_mode := int(replay.archived.get("mode", 0))
	course.endless_style = {}
	endless_song_mode = -1
	course.endless_song_events.assign(replay.archived.get("endless_song_events",[]))
	course.song_layout = archived_mode >= FIRST_SONG_MODE and archived_mode <= LAST_SONG_MODE
	course.tutorial_layout = archived_mode == TUTORIAL_MODE
	course.fame_layout = archived_mode == FAME_MODE
	course.extra_song = SongLevelScript.metadata_for(archived_mode - FIRST_SONG_MODE) if archived_mode > FAME_MODE else {}
	course.song_cues = replay.archived.get("song_cues", [])
	course.song_modifier = replay.archived.get("song_modifier", {}) if _track_mods_allowed() else {}
	course.song_speed = float(replay.archived.get("song_speed",SongLevelScript.speed_for(archived_mode-FIRST_SONG_MODE) if course.song_layout else 0.0))
	course.song_duration = float(replay.archived.get("song_duration",0.0))
	course.song_pace = replay.archived.get("song_pace",{})
	course.song_sections.assign(replay.archived.get("song_sections",[]))
	course.song_mode_id = archived_mode
	effects.clear_explosion()
	runner.show()
	course.song_intro_duration = float(replay.archived.get("song_intro_duration",0.0))
	if archived_mode == FAME_MODE and not course.song_modifier.is_empty():
		course.song_modifier = SongModifiers.for_mode(FAME_MODE)
	modifiers.reset(course.song_modifier)
	mountain_mesh.visible = not course.song_layout
	course.set_dark_stage(archived_mode == FAME_MODE)
	course.begin_replay_layout(replay.archived["recipes"])
	stats_label.visible = false
	watch_replay_button.visible = false
	restart_button.visible = false
	next_level_button.hide()
	tutorial_label.hide()
	message_label.visible = false
	replay_panel.visible = true
	replay_slider.max_value = replay.duration()
	_set_replay_playing(true)
	_seek_replay(0.0)

func _set_replay_playing(value: bool) -> void:
	if value and replay_time >= replay.duration():
		_seek_replay(0.0)
	replay_playing = value
	replay_play_button.text = "PAUSE" if value else "PLAY"
	effects.set_paused(not value)

func _cycle_replay_speed() -> void:
	# Use the actual playback rate, not a formatted label.
	if replay_rate>=2.0:
		replay_rate=0.5
		replay_speed_button.text="0.5x"
	elif replay_rate>=1.0:
		replay_rate=2.0
		replay_speed_button.text="2x"
	else:
		replay_rate=1.0
		replay_speed_button.text="1x"

func _seek_replay(value: float, snap_camera: bool = true) -> void:
	if not replay_active:
		return
	replay_time = clampf(value, 0.0, replay.duration())
	var state: Dictionary = replay.sample(replay_time)
	var shift: Vector3 = state["shift"]
	course.replay_stream(float(state["s"]), shift)
	var pose: Transform3D = state["pose"]
	pose.origin -= shift
	runner.transform = pose
	runner.distance = float(state["s"])
	runner.lane = float(state["lane"])
	runner.surface_side = int(state["side"])
	runner.speed = float(state["speed"])
	if snap_camera:
		mountain_pose_ready = false
		effects.clear_trail()
	# Preserve already-recorded poses, not the old active modifier rules.
	var recorded_profile: Dictionary = replay.archived.get("song_modifier",{})
	var lunar_replay := str(recorded_profile.get("steering","")) == "lunar"
	runner.grounded = bool(state.get("grounded",true)) if lunar_replay else true
	runner.lunar_flight = lunar_replay and not runner.grounded
	runner.is_sliding = bool(state["sliding"])
	runner.diving = false
	runner.height = float(state.get("height",0.0)) if lunar_replay else 0.0
	runner.air_time = float(state.get("air_time",0.0)) if runner.lunar_flight else 0.0
	runner.air_basis = pose.basis
	runner.kickflip_progress = 1.0
	runner.rider_crouch = float(state.get("rider_crouch", 0.85 if runner.is_sliding else 0.0))
	runner.rider_phase = float(state.get("rider_phase", 0.0))
	runner.rider_steer = float(state.get("rider_steer", 0.0))
	runner.rider_landing = float(state.get("rider_landing", 0.0))
	runner.rider_impact = float(state.get("rider_impact", 0.0))
	runner.rider_clearance = float(state.get("rider_clearance",0.0))
	runner.rider_dive = 0.0
	runner.rider_flourish = float(state.get("rider_flourish",0.0))
	runner.rider_bank = float(state.get("rider_bank",0.0))
	runner.rider_brace = float(state.get("rider_brace",0.0))
	runner.rider_trick_mix = float(state.get("rider_trick_mix",0.0))
	runner.rider_trick_clock = float(state.get("rider_trick_clock",0.0))
	runner.steering_heading = float(state.get("steering_heading",0.0))
	runner.rider_ground_idle = float(state.get("rider_ground_idle",0.0))
	runner.rider_inverted = float(state.get("rider_inverted",0.0))
	runner.rider_glider=0.0
	runner.rider_glider_return=-1.0
	runner.rider_glider_entry=-1.0
	runner.rider_glider_gyro=-1.0
	runner.rider_glider_spin=1.0
	runner.glider_trick_clock=0.0
	runner.gyro_trick_clock=float(state.get("gyro_trick_clock",0.0))
	runner.drift_amount = float(state.get("drift_amount",0.0))
	runner.rider_ground_variant = int(state.get("rider_ground_variant",0))
	runner.cycle_fall=0.0
	runner.cycle_antigrav=float(state.get("cycle_antigrav",maxf(float(state.get("rider_inverted",0.0)),smoothstep(0.40,0.86,absf(pose.basis.x.y))) if runner.grounded else 0.0))
	runner.momentum_reserve = float(state["reserve"])
	runner.double_jump_available = false
	runner.landing_blend = 0.0
	# Keep legacy replay positions inside the actual support bounds.
	var edge: float = course.call("half_width_at",runner.distance)
	runner.lane = float(course.call("wrap_pipe_lane",runner.distance,runner.lane))
	if not bool(course.call("is_closed_pipe",runner.distance)):
		runner.lane = clampf(runner.lane,-edge+0.10,edge-0.10)
	runner.lane = float(course.call("guided_fork_lane",runner.distance,runner.lane,runner.lane,0.0))
	runner.sync_pose(course)
	runner.avatar.position = Vector3.ZERO
	# Legacy lunar replays stored elevation on the avatar instead of the root.
	if lunar_replay and runner.grounded:
		runner.avatar.position.y = float(state.get("height",0.0))
	if course.song_layout:
		modifiers.update(course,runner.distance,runner.distance,runner.lane,runner.lane,replay_time,course.song_speed,false)
	runner.avatar.scale.y = 0.55 if runner.is_sliding else 1.0
	storm.front_s = float(state["storm_s"])
	storm.speed = float(state["storm_speed"])
	storm.elapsed = float(state["storm_time"])
	storm.sync_pose(course)
	storm.visible = bool(state["storm_visible"]) and storm.visible
	run_time = replay_time
	effects.speed = runner.speed
	replay_slider.set_value_no_signal(replay_time)
	var replay_note: String="(recording limit)" if bool(replay.archived.get("truncated",false)) else ""
	if replay_time>=replay.duration()-0.01 and not bool(replay.archived.get("truncated",false)):
		replay_note=str(replay.archived.get("reason",""))
	replay_clock.text="REPLAY   %.1f / %.1f s   %s" % [replay_time,replay.duration(),replay_note]
	if snap_camera:
		camera_rotation_ready = false
		camera_arm_ready = false
		camera_was_grounded = runner.is_grounded()
		camera_offset = Vector3.ZERO
		_update_camera(1.0)

# Follow a single relative chase arm continuously, rather than jumping
# to the first valid candidate on each update. Local coordinates remain
# continuous through the crown and origin rebases.
func _loop_camera_clear(candidate: Vector3, focus: Vector3, pos: Vector3) -> bool:
	if candidate.distance_to(pos)<8.0:
		return false
	return course.loop_mesh_sweep(candidate,focus,true).is_empty() and course.loop_mesh_sweep(focus,candidate,true).is_empty()

func _update_loop_chase(delta: float, pos: Vector3, frame: Transform3D, player_s: float, mode_changed: bool) -> void:
	var target_basis: Basis=frame.basis if runner.is_grounded() else runner.transform.basis
	target_basis=target_basis.orthonormalized()
	var reset:=not loop_camera_ready or not camera_arm_ready or mode_changed or delta>0.25
	if reset:
		loop_camera_frame=target_basis
		loop_camera_arm=Vector3(0,5.5,12.0)
		if camera_arm_ready and not mode_changed and delta<=0.25 and camera_offset.length()>=8.0:
			loop_camera_arm=target_basis.inverse()*camera_offset
	else:
		# Filter the orientation separately from the player's translation.
		loop_camera_frame=loop_camera_frame.slerp(target_basis,1.0-exp(-delta*11.0)).orthonormalized()
	var focus:=pos+target_basis.y*1.35
	var elevation:=clampf(atan2(5.5,12.0)+orbit_visual_pitch,-0.65,1.2)
	var azimuth:=Vector3.BACK.rotated(Vector3.UP,orbit_visual_yaw)
	var ideal: Vector3=(azimuth*cos(elevation)+Vector3.UP*sin(elevation))*clampf(13.2*orbit_visual_zoom,10.0,26.0)
	var eased:=loop_camera_arm.lerp(ideal,1.0-exp(-delta*5.5))
	var candidate:=pos+loop_camera_frame*eased
	if not _loop_camera_clear(candidate,focus,pos):
		# Retain the previous local arm if the preferred path is blocked;
		# score alternatives by continuity, not arbitrary search order.
		var best_cost:=INF
		var best:=Vector3.ZERO
		for arm: Vector3 in [loop_camera_arm,ideal,ideal+Vector3(0,4,0),ideal+Vector3(-5,3,0),ideal+Vector3(5,3,0),Vector3(0,10,10),Vector3(-9,7,7),Vector3(9,7,7),Vector3(0,14,6),Vector3(-13,5,4),Vector3(13,5,4)]:
			var world_candidate:=pos+loop_camera_frame*arm
			if not _loop_camera_clear(world_candidate,focus,pos):
				continue
			var cost:=arm.distance_squared_to(eased)+0.4*arm.distance_squared_to(ideal)
			if cost<best_cost:
				best_cost=cost
				best=arm
		if is_finite(best_cost):
			eased=best
		else:
			# Retain a full third-person arm even if the mesh occludes it.
			eased=Vector3(0,12,8)
		candidate=pos+loop_camera_frame*eased
	loop_camera_arm=eased
	loop_camera_ready=true
	view_camera.position=candidate
	camera_track_s=player_s
	# Use the loop's lateral axis as the stable roll reference. Unlike
	# world-up look_at this never flips 180 degrees near a vertical view.
	var look: Vector3=(focus-candidate).normalized()
	var right: Vector3=loop_camera_frame.x.slide(look).normalized()
	if right.length_squared()<0.01:
		right=view_camera.basis.x.slide(look).normalized()
	if right.length_squared()<0.01:
		right=Vector3.UP.cross(look).normalized()
	if right.length_squared()<0.01:
		right=Vector3.RIGHT
	camera_goal=Basis(right,right.cross(look).normalized(),-look).orthonormalized()
	view_camera.basis=camera_goal
	camera_rotation_ready=true
	camera_arm_ready=true
	camera_offset=candidate-pos
	camera_was_grounded=runner.is_grounded()
	camera_track_clearance=1.30 if _loop_camera_clear(candidate,focus,pos) else 0.0
	view_camera.fov=lerpf(view_camera.fov,clampf(78.0+runner.speed*0.065,78.0,108.0),1.0-exp(-delta*3.0))
	runner.update_rider_sprite(view_camera,1.0 if replay_active else delta)

# Local recording import: never uploads the user's file to a server.
func _choose_song_mp3() -> void:
	if song_import_pending or mode_picker.get_selected_id() < FIRST_SONG_MODE:
		return
	song_import_mode = mode_picker.get_selected_id()
	song_import_pending = true
	song_import_status = "Choose an authorized MP3 for the selected song."
	_refresh_profile()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""(() => {
			window.velocitySongImportResult = null;
			const input = document.createElement('input');
			input.type = 'file';
			input.accept = '.mp3,audio/mpeg';
			input.style.display = 'none';
			document.body.appendChild(input);
			input.addEventListener('cancel', () => { window.velocitySongImportResult = 'CANCEL'; input.remove(); }, {once:true});
			input.addEventListener('change', () => {
				const file = input.files && input.files[0];
				input.remove();
				if (!file) { window.velocitySongImportResult = 'CANCEL'; return; }
				if (file.size > 32 * 1024 * 1024) { window.velocitySongImportResult = 'ERROR: MP3 exceeds 32 MB'; return; }
				const reader = new FileReader();
				reader.onload = () => { window.velocitySongImportResult = 'DATA:' + String(reader.result).split(',')[1]; };
				reader.onerror = () => { window.velocitySongImportResult = 'ERROR: Could not read MP3'; };
				reader.readAsDataURL(file);
			}, {once:true});
			input.click();
		})()""", true)
		return
	if not is_instance_valid(song_import_dialog):
		song_import_dialog = FileDialog.new()
		song_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
		song_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		song_import_dialog.filters = PackedStringArray(["*.mp3 ; MP3 audio"])
		song_import_dialog.file_selected.connect(_import_song_path)
		song_import_dialog.canceled.connect(func() -> void: _finish_song_import("Import canceled."))
		add_child(song_import_dialog)
	song_import_dialog.popup_centered_ratio(0.75)

func _poll_song_import() -> void:
	if not song_import_pending or not OS.has_feature("web"):
		return
	var result: Variant = JavaScriptBridge.eval("window.velocitySongImportResult",true)
	if not result is String:
		return
	JavaScriptBridge.eval("window.velocitySongImportResult = null",true)
	var value := str(result)
	if value.begins_with("DATA:"):
		_store_song_mp3(Marshalls.base64_to_raw(value.substr(5)))
	elif value == "CANCEL":
		_finish_song_import("Import canceled.")
	else:
		_finish_song_import(value)

func _import_song_path(path: String) -> void:
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length() > 32*1024*1024:
		_finish_song_import("Cannot read MP3, or file exceeds 32 MB.")
		return
	_store_song_mp3(f.get_buffer(f.get_length()))

func _store_song_mp3(bytes: PackedByteArray) -> void:
	if bytes.is_empty() or bytes.size() > 32*1024*1024:
		_finish_song_import("Invalid or oversized MP3.")
		return
	var clip := AudioStreamMP3.load_from_buffer(bytes)
	if clip == null or clip.get_length() <= 0.0:
		_finish_song_import("Could not decode MP3.")
		return
	var entry: Dictionary = SongLevelScript.metadata_for(song_import_mode-FIRST_SONG_MODE)
	var path := "user://"+str(entry["file"])+".mp3"
	var output := FileAccess.open(path,FileAccess.WRITE)
	if output == null:
		_finish_song_import("Could not save recording to local game data.")
		return
	output.store_buffer(bytes)
	output.close()
	_finish_song_import("Loaded "+str(entry["title"])+" locally. Select Play Level.")

func _finish_song_import(status: String) -> void:
	song_import_pending = false
	song_import_mode = -1
	song_import_status = status
	_refresh_profile()

func _show_music_credits() -> void:
	var lines := PackedStringArray(["VECTOR VELOCITY — MUSIC CREDITS", "Noncommercial game. All music rights belong to their respective holders.", ""])
	for id in CAMPAIGN_MODES:
		var entry: Dictionary = SongLevelScript.metadata_for(id-FIRST_SONG_MODE)
		lines.append("%s — %s" % [entry["title"],entry["artist"]])
	var dialog := AcceptDialog.new()
	dialog.title = "Music Credits"
	dialog.dialog_text = "\n".join(lines)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(620,560))

# Shuffle without replacement; a new bag cannot repeat the last track at its boundary.
func _next_endless_song() -> void:
	var previous := endless_song_mode
	while not endless_song_available.is_empty():
		if endless_song_bag.is_empty():
			endless_song_bag.assign(endless_song_available)
			for i in range(endless_song_bag.size()-1,0,-1):
				var j := endless_song_rng.randi_range(0,i)
				var swap := endless_song_bag[i]
				endless_song_bag[i] = endless_song_bag[j]
				endless_song_bag[j] = swap
			if endless_song_bag.size() > 1 and endless_song_bag[-1] == previous:
				var swap := endless_song_bag[0]
				endless_song_bag[0] = endless_song_bag[-1]
				endless_song_bag[-1] = swap
		var candidate: int = endless_song_bag.pop_back()
		song_level.prepare(candidate-FIRST_SONG_MODE,false)
		if song_level.preview:
			endless_song_available.erase(candidate)
			continue
		endless_song_mode = candidate
		var entry: Dictionary = SongLevelScript.metadata_for(candidate-FIRST_SONG_MODE)
		# No campaign pre-roll or fixed-speed movement in Endless.
		song_level.pre_roll = 0.0
		song_level.intro_seconds = 0.0
		course.song_modifier = SongModifiers.for_mode(candidate,song_level.duration,song_level.master_matches) if _track_mods_allowed() else {}
		course.song_cues = SongChart.resolve(candidate,str(entry["file"]),float(song_level.duration),0.0,song_level.master_matches)
		course.set_endless_style(candidate,entry,course.song_modifier,course.song_cues)
		course.endless_song_events.append({"time":run_time,"mode":candidate,"cues":course.song_cues.duplicate(true)})
		modifiers.reset(course.song_modifier)
		effects.set_song_mode(true)
		song_level.start(candidate-FIRST_SONG_MODE,extras.soundtrack)
		return
	endless_song_mode = -1
	song_level.stop()
	course.endless_style = {}
	course.song_modifier = {}
	course.song_cues = []
	modifiers.reset({})
	effects.set_song_mode(false)
	effects.activate_audio()

func _update_chorus_checkpoint() -> void:
	for at: float in SongChoreography.checkpoint_times(course.song_duration,song_level.pre_roll):
		if at > run_time:
			break
		if at <= chorus_checkpoint+0.0001:
			continue
		chorus_checkpoint = at
		checkpoint_gates = runner.clean_gates
		checkpoint_stats = {"top_speed":extras.top_speed,"airtime":extras.airtime,"slide_time":extras.slide_time,"momentum_lost":extras.momentum_lost}
		checkpoint_notice_until = run_time+2.5

func _retry_run() -> void:
	if not _is_song_mode() or not run_finished or next_level_button.visible or song_level.complete or chorus_checkpoint <= 0.0:
		_restart()
		return
	var at: float = chorus_checkpoint
	var distance: float = course.song_distance_at(at)
	if not course.restore_song_window(distance):
		_restart()
		return
	checkpoint_attempts += 1
	_reset_vegas_power()
	run_finished = false
	replay_active = false
	replay_playing = false
	replay_panel.hide()
	stats_label.hide()
	message_label.hide()
	restart_button.hide()
	watch_replay_button.hide()
	next_level_button.hide()
	run_time = at
	runner.reset_run(course,distance)
	runner.show()
	runner.clean_gates = checkpoint_gates
	runner.speed = course.song_velocity_at(at)
	runner.set_first_person(first_person)
	runner.apply_cosmetic(extras.cosmetic)
	extras.top_speed = float(checkpoint_stats.get("top_speed",runner.speed))
	extras.airtime = float(checkpoint_stats.get("airtime",0.0))
	extras.slide_time = float(checkpoint_stats.get("slide_time",0.0))
	extras.momentum_lost = float(checkpoint_stats.get("momentum_lost",0.0))
	modifiers.reset(course.song_modifier)
	effects.reset_run()
	effects.set_song_mode(true)
	_set_paused(false)
	song_level.resume_at(at,extras.soundtrack)
	replay.rewind_recording(at)
	replay.record(at,0.0,runner,course,storm,true)
	camera_rotation_ready = false
	camera_arm_ready = false
	loop_camera_ready = false
	camera_offset = Vector3.ZERO
	checkpoint_notice_until = at+2.5
	_update_fame_lighting()
	_update_camera(1.0)
	_update_hud()

func _show_changelog() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Vector Velocity — What's New"
	dialog.dialog_text = """NOVEMBER 30, 2026 • CAMPAIGN & CONTROLS

• Faster, more responsive steering and smaller controller deadzone.
• Campaign travel speed follows musical intensity.
• Individual song routes, rhythmic hazards and 25% / 50% / 75% checkpoints.
• Higher lunar jumps in Starman.
• Improved comet, lightning and meteor visuals.
• Swept impact zones, immediate crashes and neon shatter effects.
• Level Select opens first; Endless shuffles available songs.
• Expanded song-specific scenery and skybox objects.
• Fame starts dark and gradually brightens throughout the song.

Full history is available in the online changelog."""
	dialog.add_button("Full changelog",true,"history")
	dialog.custom_action.connect(func(action: StringName) -> void:
		if action == &"history":
			OS.shell_open("https://unborne-fetus.github.io/Cracked/changelog.html"))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(720,440))

# A deterministic musical lighting curve: checkpoints, replay seeks and
# Endless track switches derive the same exposure from song progress.
static func fame_exposure(progress: float) -> float:
	return lerpf(0.16,1.0,pow(clampf(progress,0.0,1.0),0.90))

func _queen_time() -> float:
	if choosing_initial_level or not course.song_layout or course.song_mode_id != QueenPreview.MODE or not song_level.master_matches:
		return -1.0
	var pre := float(course.song_sections[0].get("pre_roll",0.0)) if not course.song_sections.is_empty() else 0.0
	return QueenPreview.local_time(replay_time if replay_active else run_time,course.song_duration,pre)

func _update_queen_opening() -> void:
	if not is_instance_valid(queen_opening_fx) or not is_instance_valid(course) or not is_instance_valid(runner):
		return
	var pre := float(course.song_sections[0].get("pre_roll",0.0)) if not course.song_sections.is_empty() else 0.0
	var active: bool = not choosing_initial_level and bool(course.song_layout) and int(course.song_mode_id)==QueenPreview.MODE
	var timeline := replay_time if replay_active else run_time
	queen_opening_fx.update_scene(course, timeline, course.song_duration, pre, active, reactive_sky)
	var t := _queen_time()
	var showing := t >= 0.0 and (replay_active or not run_finished)
	queen_race_fx.update_scene(course, runner.avatar, runner.distance, t, showing,
		t >= QueenShow.STARS and t < 38.72, t >= QueenShow.RACE and t < QueenShow.FIRE,
		QueenShow.rider_burning(t), t >= QueenShow.MARS and t < QueenShow.MARS_END)
	queen_track_fire.update_scene(course, runner.distance, t, showing and t >= QueenShow.TRACK_FIRE and t < QueenShow.TRACK_FIRE_END)
	queen_light_fx.update_scene(course, runner.rider_model, runner.distance, t, showing and t >= QueenShow.THIRD_LIGHT and t < QueenShow.THIRD_LIGHT_END)
	_update_queen_blast(t, pre, showing)
	if course.song_mode_id == QueenPreview.MODE:
		_update_karaoke(t,queen_lyrics,showing)

func _update_karaoke(t: float, lyrics: Array, showing: bool) -> void:
	if not is_instance_valid(queen_caption):
		return
	var span := QueenShow.caption_window(t,lyrics) if showing else []
	var line := str(span[2]) if not span.is_empty() else ""
	var yellow := QueenShow.sung_characters(t,span)
	if queen_caption_line != line or queen_caption_yellow != yellow:
		queen_caption_line = line
		queen_caption_yellow = yellow
		queen_caption.clear()
		queen_caption.push_color(Color("#ffe35f"))
		queen_caption.add_text(line.left(yellow))
		queen_caption.pop()
		queen_caption.add_text(line.substr(yellow))
	queen_caption.visible = not line.is_empty()

func _update_campaign_show() -> void:
	if not is_instance_valid(campaign_fx) or not is_instance_valid(campaign_title):
		return
	var score: Dictionary = {}
	var show_completed: bool = course.song_mode_id in [VEGAS_MODE,WarOpening.MODE] and is_instance_valid(song_level) and song_level.complete
	if course.song_layout and course.song_mode_id != QueenPreview.MODE and not choosing_initial_level and (replay_active or not run_finished or show_completed) and not course.song_cues.is_empty():
		score = course.song_cues[0].get("campaign_show",{})
	var timeline := replay_time if replay_active else run_time
	var distance := float(runner.distance)
	war_verse.update_scene(course,score,distance,timeline)
	war_memorial.update_scene(course,score,distance,timeline)
	war_wisps.update_scene(course,score,distance,timeline)
	war_protests.update_scene(course,score,distance,timeline)
	var war_intro := int(score.get("mode",0))==WarOpening.MODE and timeline-float(score.get("pre",0.0))<WarOpening.START
	var war_story: bool = war_intro or war_verse.visible or war_memorial.visible or war_wisps.visible or war_protests.visible
	campaign_fx.update_scene(course,{} if war_story else score,distance,timeline)
	war_opening_fx.update_scene(course,score,float(runner.distance),timeline)
	_update_vegas_performance(score,timeline-float(score.get("pre",0.0)))
	var cue := CampaignScore.active(score,timeline)
	if cue.is_empty():
		campaign_title.hide()
	else:
		var t := timeline-float(score.get("pre",0.0))-float(cue["at"])
		campaign_title.text = str(cue["label"])
		campaign_title.modulate.a = smoothstep(0.0,.28,t)*(1.0-smoothstep(2.25,3.0,t))
		campaign_title.visible = campaign_title.modulate.a>.001
	if course.song_mode_id != QueenPreview.MODE:
		_update_karaoke(timeline-float(score.get("pre",0.0)),campaign_lyrics,not score.is_empty() and not campaign_lyrics.is_empty())

func _update_vegas_performance(score: Dictionary, t: float) -> void:
	var enabled := int(score.get("mode",0)) == VEGAS_MODE and bool(score.get("vegas_show",false))
	var distance := float(runner.distance)
	vegas_fire_fx.update_scene(course,distance,t,enabled and t >= VegasPerformance.FIRE_START and t < VegasPerformance.FIRE_END)
	vegas_crowd_fx.update_scene(course,distance,t,enabled and t >= VegasPerformance.CROWD_START and t < VegasPerformance.CROWD_END)
	vegas_roulette_fx.update_scene(course,distance,t,enabled and t >= VegasPerformance.ROULETTE_START and t < VegasPerformance.ROULETTE_END)
	vegas_slots_fx.update_scene(course,distance,t,enabled and t >= VegasPerformance.SLOT_START and t < VegasPerformance.SLOT_END,bool(score.get("vegas_left_wins",false)))
	var coins_active := enabled and t >= VegasPerformance.COIN_START and t < VegasPerformance.COIN_END
	var tail: Transform3D = runner.rider_model.coin_tail_frame() if coins_active else Transform3D.IDENTITY
	vegas_coins_fx.update_scene(course,distance,t,coins_active,float(runner.lane),tail)
	vegas_dice_fx.update_scene(course,distance,t,enabled and t >= VegasPerformance.DICE_START and t < VegasPerformance.DICE_END,int(score.get("vegas_dice_seed",0)))
	var light := VegasPerformance.stage_light(t,vegas_holds) if enabled else Vector2.ZERO
	if light != vegas_stage_light and is_instance_valid(reactive_sky):
		vegas_stage_light = light
		reactive_sky.set_shader_parameter("vegas_lighting",light)
	var palette := VegasPerformance.day_night(t) if enabled else Vector3.ZERO
	if palette != vegas_palette and is_instance_valid(reactive_sky):
		vegas_palette = palette
		reactive_sky.set_shader_parameter("vegas_day_night",palette)
	var final_light := VegasPerformance.finale(t,float(score.get("duration",0.0))) if enabled else Vector2.ZERO
	var bloom := VegasPerformance.finale_bloom(t,float(score.get("duration",0.0))) if enabled else 0.0
	if enabled or vegas_finale != Vector2.ZERO or course.line_mat.albedo_color != Color.WHITE:
		course.set_vegas_track_lights(light.x,light.y,final_light,t,bloom)
	if final_light != vegas_finale and is_instance_valid(reactive_sky):
		vegas_finale = final_light
		reactive_sky.set_shader_parameter("vegas_finale",final_light)
	if bloom != vegas_finale_bloom and is_instance_valid(reactive_sky):
		vegas_finale_bloom = bloom
		reactive_sky.set_shader_parameter("vegas_bloom",bloom)



# Sky-only display, with no physical object, shake, or whole-screen flash.
func _update_queen_blast(t: float, pre: float, showing: bool) -> void:
	if not is_instance_valid(reactive_sky):
		return
	var age := QueenShow.blast_age(t) if showing else -1.0
	if age >= 0.0:
		var anchor_time := pre + QueenShow.EXPLODE * QueenPreview.scale(course.song_duration, pre)
		var anchor_at: float = course.song_distance_at(anchor_time)
		if course.has_distance(anchor_at):
			var frame: Transform3D = course.sample(anchor_at)
			var aim := -frame.basis.z
			aim.y = 0.0
			if aim.length_squared() > 0.0001:
				var direction := aim.normalized().rotated(Vector3.UP, -0.32)
				reactive_sky.set_shader_parameter("queen_blast_heading", direction)
		elif queen_blast_age < 0.0:
			var aim: Vector3 = -runner.global_basis.z
			aim.y = 0.0
			if aim.length_squared() > 0.0001:
				reactive_sky.set_shader_parameter("queen_blast_heading", aim.normalized().rotated(Vector3.UP, -0.32))
	if age != queen_blast_age:
		queen_blast_age = age
		reactive_sky.set_shader_parameter("queen_blast_age", age)

func _update_fame_lighting() -> void:
	if not is_instance_valid(reactive_sky) or not is_instance_valid(runner):
		return
	var active: bool = bool(course.fame_layout) or (mode == 0 and endless_song_mode == FAME_MODE and not replay_active)
	if choosing_initial_level:
		active = false
	var progress := 0.0
	if active:
		var t: float = replay_time if replay_active else (run_time if course.song_layout else float(song_level.elapsed))
		var duration: float = course.song_duration if course.song_layout else float(song_level.duration)
		progress = clampf(t/maxf(duration,0.001),0.0,1.0)
	var exposure := fame_exposure(progress) if active else 1.0
	if active != fame_blackout or absf(exposure-fame_brightness)>0.0001:
		fame_blackout = active
		fame_brightness = exposure
		RenderingServer.global_shader_parameter_set("fame_brightness",exposure)
		reactive_sky.set_shader_parameter("blackout",0.96*(1.0-progress) if active else 0.0)
	course.set_dark_stage(active)
	mountain_mesh.visible = not active and not course.song_layout

func _reset_vegas_power() -> void:
	vegas_slow_left = 0.0
	vegas_recharge_left = 0.0
	if is_instance_valid(song_level):
		song_level.set_playback_rate(1.0)

func _activate_vegas_power() -> void:
	if not _track_mods_allowed() or mode != VEGAS_MODE or paused or run_finished or replay_active or vegas_slow_left>0.0 or vegas_recharge_left>0.0:
		return
	vegas_slow_left = VEGAS_SLOW_DURATION
	song_level.set_playback_rate(VEGAS_SLOW_RATE)

func _tick_vegas_power(delta: float) -> float:
	if vegas_slow_left>0.0:
		var active := minf(vegas_slow_left,delta)
		vegas_slow_left = maxf(0.0,vegas_slow_left-delta)
		if vegas_slow_left<0.00001:
			vegas_slow_left = 0.0
			vegas_recharge_left = maxf(0.0,VEGAS_RECHARGE-(delta-active))
		return lerpf(1.0,VEGAS_SLOW_RATE,active/maxf(delta,0.000001))
	vegas_recharge_left = maxf(0.0,vegas_recharge_left-delta)
	return 1.0

func _vegas_power_text() -> String:
	if vegas_slow_left>0.0:
		return "SLOW TIME  •  %.1fs  |  25%% SPEED  /  2× STEERING" % vegas_slow_left
	if vegas_recharge_left>0.0:
		return "SLOW TIME  •  RECHARGING %.1fs" % vegas_recharge_left
	return "SLOW TIME READY  •  SPACE / A / TOUCH"

func _is_fullscreen() -> bool:
	var current := DisplayServer.window_get_mode()
	return current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

func _toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Invoke directly from the button/key gesture, as browsers require.
	# Godot's Web DisplayServer owns the canvas fullscreen state.
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if _is_fullscreen() else DisplayServer.WINDOW_MODE_FULLSCREEN)
