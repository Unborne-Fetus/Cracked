extends Node
## One song per run. Music assets are supplied separately by the developer.
const AUDIO_PATH := "res://audio/levels/shes_a_lady.ogg"
const LOCAL_AUDIO_PATH := "user://shes_a_lady.ogg"
const TITLE := "She's a Lady"
const ARTIST := "Tom Jones"
const LEVEL_SEED := 7391971
const PREVIEW_SECONDS := 165.0
# Provisional arrangement cues. Replace with measured cue times for the supplied master.
const CUE_FRACTIONS := [0.0, 0.10, 0.27, 0.43, 0.60, 0.77, 0.91]
const CUE_NAMES := ["INTRO", "BUILD", "CHORUS", "GROOVE", "CHORUS II", "FINALE", "OUTRO"]
var player: AudioStreamPlayer
var duration := PREVIEW_SECONDS
var elapsed := 0.0
var preview := true
var complete := false
var running := false

func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	player.finished.connect(_on_finished)

func start(music_enabled: bool) -> void:
	stop()
	elapsed = 0.0
	complete = false
	var clip: AudioStreamOggVorbis
	if ResourceLoader.exists(AUDIO_PATH):
		clip = load(AUDIO_PATH) as AudioStreamOggVorbis
	elif FileAccess.file_exists(LOCAL_AUDIO_PATH):
		clip = AudioStreamOggVorbis.load_from_file(LOCAL_AUDIO_PATH)
	preview = clip == null or DisplayServer.get_name() == "headless"
	duration = PREVIEW_SECONDS if preview else clip.get_length()
	if duration <= 0.0:
		preview = true
		duration = PREVIEW_SECONDS
	running = true
	if not preview:
		clip.loop = false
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
