extends Node
## One song per run. Music assets are supplied separately by the developer.
const Catalog = preload("res://scripts/song_catalog.gd")
const TUTORIAL := 0
const CHALLENGE := 1
const FAME := 2
const LEVELS := [
	{"title": "Starman", "artist": "David Bowie", "file": "starman", "seed": 19720728, "preview_seconds": 250.0},
	{"title": "She's a Lady", "artist": "Tom Jones", "file": "shes_a_lady", "seed": 7391971, "preview_seconds": 165.0},
	{"title": "Fame", "artist": "Irene Cara", "file": "fame", "seed": 19800516, "preview_seconds": 315.0}
]
const TUTORIAL_SPEED := 45.0
const CHALLENGE_SPEED := 70.0
const FAME_SPEED := 80.0
var level_index := TUTORIAL
var prepared_clip: AudioStream
var slide_practiced := false
var steer_practiced := false
var slide_seconds := 0.0
var steer_seconds := 0.0
# Provisional arrangement cues. Replace with measured cue times for the supplied master.
const CUE_FRACTIONS := [0.0, 0.10, 0.27, 0.43, 0.60, 0.77, 0.91]
const CUE_NAMES := ["INTRO", "BUILD", "CHORUS", "GROOVE", "CHORUS II", "FINALE", "OUTRO"]
var player: AudioStreamPlayer
var duration := 250.0
var elapsed := 0.0
var preview := true
var complete := false
var running := false

func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	player.finished.connect(_on_finished)

static func metadata_for(index: int) -> Dictionary:
	if index >= 0 and index < LEVELS.size():
		return LEVELS[index]
	return Catalog.get_extra(index)

static func seed_for(index: int) -> int:
	return int(metadata_for(index)["seed"])

func _load_clip(stem: String) -> AudioStream:
	for extension in ["mp3", "ogg", "wav"]:
		var path := "res://audio/levels/" + stem + "." + extension
		if ResourceLoader.exists(path):
			var imported := load(path) as AudioStream
			if imported != null:
				return imported
	var mp3_path := "user://" + stem + ".mp3"
	if FileAccess.file_exists(mp3_path):
		return AudioStreamMP3.load_from_file(mp3_path)
	var ogg_path := "user://" + stem + ".ogg"
	if FileAccess.file_exists(ogg_path):
		return AudioStreamOggVorbis.load_from_file(ogg_path)
	return null

static func speed_for(index: int) -> float:
	if index >= LEVELS.size():
		return float(metadata_for(index)["speed"])
	if index == FAME:
		return FAME_SPEED
	return TUTORIAL_SPEED if index == TUTORIAL else CHALLENGE_SPEED

func prepare(index: int) -> void:
	level_index = clampi(index, 0, LEVELS.size() + Catalog.EXTRA_LEVELS.size() - 1)
	var metadata: Dictionary = metadata_for(level_index)
	var fallback := float(metadata["preview_seconds"])
	prepared_clip = _load_clip(str(metadata["file"]))
	preview = prepared_clip == null or DisplayServer.get_name() == "headless"
	duration = fallback if preview else prepared_clip.get_length()
	if duration <= 0.0:
		preview = true
		duration = fallback

func start(index: int, music_enabled: bool) -> void:
	stop()
	if level_index != index:
		prepare(index)
	elapsed = 0.0
	complete = false
	slide_practiced = false
	steer_practiced = false
	slide_seconds = 0.0
	steer_seconds = 0.0
	var clip := prepared_clip
	running = true
	if not preview:
		if clip is AudioStreamOggVorbis or clip is AudioStreamMP3:
			clip.set("loop", false)
		elif clip is AudioStreamWAV:
			clip.set("loop_mode", AudioStreamWAV.LOOP_DISABLED)
		player.stream = clip
		player.volume_db = -5.0 if music_enabled else -80.0
		player.stream_paused = false
		player.play(0.0)

func tick(delta: float, music_enabled: bool) -> void:
	if not running or complete:
		return
	if preview:
		elapsed = minf(duration, elapsed + delta)
		complete = elapsed >= duration
	else:
		player.volume_db = -5.0 if music_enabled else -80.0
		if player.playing:
			var position := player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
			elapsed = clampf(maxf(elapsed, position), 0.0, duration)
		elif not player.stream_paused:
			# Keep the level usable on devices with blocked audio playback.
			elapsed = minf(duration, elapsed + delta)
			complete = elapsed >= duration

func _on_finished() -> void:
	if running and not preview:
		elapsed = duration
		complete = true

func set_paused(value: bool) -> void:
	if running and not preview:
		player.stream_paused = value

func stop() -> void:
	running = false
	if is_instance_valid(player):
		player.stop()
		player.stream_paused = false

func progress() -> float:
	return clampf(elapsed / maxf(duration, 0.01), 0.0, 1.0)

func cue_name() -> String:
	var cue := 0
	for i in range(CUE_FRACTIONS.size()):
		if progress() >= float(CUE_FRACTIONS[i]):
			cue = i
	return CUE_NAMES[cue]

func track_practice(delta: float, sliding: bool, lateral_speed: float) -> void:
	if level_index != TUTORIAL:
		return
	if sliding:
		slide_seconds += delta
	if absf(lateral_speed) > 2.0:
		steer_seconds += delta
	slide_practiced = slide_seconds >= 2.0
	steer_practiced = steer_seconds >= 0.7

func tutorial_hint() -> String:
	var p := progress()
	if p < 0.09:
		return "WELCOME TO VECTOR VELOCITY • You move forward automatically."
	if p < 0.24:
		return ("STEERING ✓ • Release to straighten." if steer_practiced else "STEER • A / D, arrows, left stick, or touch arrows.")
	if p < 0.40:
		return "GATES • Aim for the glowing opening, not the wall."
	if p < 0.55:
		return "FIXED SPEED • Turns and slopes never change your forward pace."
	if p < 0.70:
		return "NAVIGATION • Move early to reach the next opening. Avoid obstacles."
	if p < 0.83:
		return ("SLIDE ✓ • In Endless, sliding builds momentum." if slide_practiced else "SLIDE • Hold Shift, B / trigger, or SLIDE. In Endless this builds speed.")
	if p < 0.94:
		return "PUT IT TOGETHER • Look ahead and steer smoothly through the gates."
	return "FINAL STRETCH • Ride until the song ends."
