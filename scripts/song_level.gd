extends Node
## One song per run. Music assets are supplied separately by the developer.
const Catalog = preload("res://scripts/song_catalog.gd")
const STARMAN := 0
const TUTORIAL := 19
const CHALLENGE := 1
const FAME := 2
const LEVELS := [
	{"title": "Starman", "artist": "David Bowie", "file": "starman", "seed": 19720728, "preview_seconds": 254.282},
	{"title": "She's a Lady", "artist": "Tom Jones", "file": "shes_a_lady", "seed": 7391971, "preview_seconds": 174.150},
	{"title": "Fame", "artist": "Irene Cara", "file": "fame", "seed": 19800516, "preview_seconds": 316.082}
]
const UPLOAD_ALIASES := {
	"cant_stop_the_music": "Can't Stop The Music (From _Can't Stop The Music_ Soundtrack)",
	"old_time_rock_and_roll": "Old Time Rock & Roll 4",
	"sexbomb": "Sexbomb 4",
	"ymca": "Y.M.C.A.",
	"cum_on_feel_the_noize": "Quiet_Riot_-_Cum_On_Feel_The_Noize_HQ",
	"viva_las_vegas": "Viva_Las_Vegas",
	"burning_love": "Burning_Love_EPiC_Version",
	"its_raining_men": "Its_Raining_Men",
	"move_on_up": "Move_On_Up",
	"fame": "Fame",
	"great_balls_of_fire": "Great_Balls_Of_Fire",
	"keep_yourself_alive": "Keep_Yourself_Alive",
	"rock_and_roll_all_nite": "Rock_And_Roll_All_Nite_2025_Remaster",
	"dont_stop_me_now": "dontstopmenow",
	"kickstart_my_heart": "kickstartmyheart",
	"king_of_rock_and_roll": "kingofrockandroll"
}
const MASTER_SHA256 := {
	20: "de21f7703ecccec35ccaff9b5f9924598d8540198e9a72a86a46ebda7fbf04ff",
	25: "d725f541f636f7d96ff4b2bb661c44e81d966bf65961ffab4f386c2bd3fb9bf6",
	26: "f95b8828ab196efc464295d7541b23db0b3a01ac5ec282eca15f94c488ef2315",
	27: "891f770006fd61eb3541e51243b1bbfa0f1f86e9333f350d92645e5bfc48e795",
	6: "0fd5d5fccbc866ecd823c47e588a40caf0191ffaaddfab4f4d48e533bac59070",
	7: "73d99e4444f703133d8d7c16e279533c485a70afb6f68c9676907ce0e2d1f5f5",
	8: "a25ed584816cf083b5c6f29aa722c1d6b8452086b33b8754bd8f52f3fd56dcd6",
	9: "4b88981ef6ee7f6f0d70142a1c9eeba3b27e639dd36bb47e90d0448537a4d574",
	10: "804afcd90ceeb82de04009f48fa486538cadd7cc6d174b25e94b2835ce8a6a1e",
	11: "251d989ba331d6bc84affec20107d6f7a20c978598cc8fafd72829f8b74cb9d3",
	12: "ec2eacef311033a09aa2f1df0c45fd58ee9fdc46978bf52506610b6eaee88106",
	13: "59ed38dd5e32268c7e7fde3f9f85b50bfe694e5538d1fce2c6490b3cd077f655",
	14: "63341e3715ebb2e6aac4ab453e3c1b229aa5aee86ba26b11b60c94474481f580",
	15: "61fe7b17e2fbbfd4905916ed06c363f287a1612dfce9473860efd142faf07442",
	16: "e4f0bd3a51eaec36f0455e08f4ab84801d3b52aed78ab7c7f450bea8495a37e8",
	17: "04fab91f971c12f9802bc0d0ab33a54ebefbf3042916cfda1eab4a104b34ecf2",
	18: "a4fdc90bcd650bc41406ee1c381f63b8c2c2ca7a732245162867f43f5e216ec2",
	19: "436ca929949a7bb6315dcd93f3d36e8c33e7c95eda8bb7cc7ee651e15d2b4b91",
	21: "458c7a76146ce9a56569bbaeb4d8c0fb4cd29faff4e7c75edd2cbb843062cc9c",
	22: "f4f6885b6f189469d249b379a836e3062938d1046e660c6571deabd8a9fe2e74",
	23: "f72fb7bb45b40a7363987287bcbf76e84b152dd3e6c34b7faa3da10e5e7b948f",
	24: "d4ca012d2c91cac8124b59818c755723bb724bc76538e4b87e5ba175344d035d"
}
const STARMAN_SPEED := 65.0
const TUTORIAL_SPEED := 45.0
const CHALLENGE_SPEED := 70.0
const FAME_SPEED := 80.0
var level_index := -1
var prepared_clip: AudioStream
var master_matches := false
var master_outro_trim := 0.0
var master_wall_clock := false
var _master_epoch_usec := 0
var _master_epoch_pos := 0.0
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
var pre_roll := 0.0
var pre_elapsed := 0.0
var intro_seconds := 0.0
var intro_title := ""
var audio_started := false
var preview := true
var complete := false
var running := false
var playback_rate := 1.0
var _clock_last_reading := -1.0
var _clock_reading_age := 0.0
var _clock_consistent_seconds := 0.0
var _clock_reseek_cooldown := 0.0

func _ready() -> void:
	_replace_player()

# A new playback instance cannot inherit a previous stream's playhead or
# delayed finished signal, including when restarting the same song.
func _replace_player() -> void:
	if is_instance_valid(player):
		player.stop()
		remove_child(player)
		player.queue_free()
	player = AudioStreamPlayer.new()
	add_child(player)
	player.finished.connect(_on_finished.bind(player))

static func metadata_for(index: int) -> Dictionary:
	if index >= 0 and index < LEVELS.size():
		return LEVELS[index]
	return Catalog.get_extra(index)

static func seed_for(index: int) -> int:
	return int(metadata_for(index)["seed"])

# Keep canonical stems for level IDs and cue charts, but accept original upload names.
static func bundled_paths(stem: String) -> Array[String]:
	var stems: Array[String] = [stem]
	if UPLOAD_ALIASES.has(stem):
		var alias := str(UPLOAD_ALIASES[stem])
		# Windows may resolve a wrong-case resource and warn, while Web/Linux
		# require exact case. Prefer the actual shipped spelling in this case.
		if alias.to_lower() == stem.to_lower():
			stems.push_front(alias)
		else:
			stems.append(alias)
	var paths: Array[String] = []
	for name: String in stems:
		for extension: String in ["mp3","ogg","wav"]:
			var path: String = "res://audio/levels/"+name+"."+extension
			paths.append(path)
			paths.append(path+"."+extension)
	return paths

func _load_clip(stem: String) -> AudioStream:
	# A recording selected locally takes precedence over packaged resources.
	var mp3_path := "user://"+stem+".mp3"
	if FileAccess.file_exists(mp3_path):
		var local_clip := AudioStreamMP3.load_from_file(mp3_path)
		if local_clip != null:
			return local_clip
	var ogg_path := "user://" + stem + ".ogg"
	if FileAccess.file_exists(ogg_path):
		var local_ogg := AudioStreamOggVorbis.load_from_file(ogg_path)
		if local_ogg != null:
			return local_ogg
	for path: String in bundled_paths(stem):
		if ResourceLoader.exists(path):
			var imported := load(path) as AudioStream
			if imported != null:
				return imported
	return null

# Check availability without loading every recording into memory.
func has_recording(index: int) -> bool:
	var stem := str(metadata_for(index)["file"])
	for path: String in bundled_paths(stem):
		if ResourceLoader.exists(path):
			return true
	return FileAccess.file_exists("user://"+stem+".mp3") or FileAccess.file_exists("user://"+stem+".ogg")

static func speed_for(index: int) -> float:
	if index >= LEVELS.size():
		return float(metadata_for(index)["speed"])
	if index == FAME:
		return FAME_SPEED
	return STARMAN_SPEED if index == STARMAN else CHALLENGE_SPEED

# Only the analyzed recording may use the measured beat/intensity profile.
# Re-encoded or edited versions use a provisional route until recalibrated.
static func matches_master(mode: int, clip: AudioStream) -> bool:
	if not MASTER_SHA256.has(mode) or not clip is AudioStreamMP3:
		return false
	var ctx := HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK:
		return false
	if ctx.update(clip.data) != OK:
		return false
	return ctx.finish().hex_encode() == str(MASTER_SHA256[mode])

func prepare(index: int, apply_master_trim: bool = true) -> void:
	level_index = clampi(index, 0, LEVELS.size() + Catalog.EXTRA_LEVELS.size() - 1)
	var metadata: Dictionary = metadata_for(level_index)
	var fallback := float(metadata["preview_seconds"])
	prepared_clip = _load_clip(str(metadata["file"]))
	master_matches = matches_master(level_index+6,prepared_clip)
	# War has sub-frame choreography on this specific mastered recording.
	# On Web the clip plays on the audio thread, even when render/physics
	# drops frames. Decoder readings may trail the audible playback.
	master_wall_clock = master_matches and apply_master_trim and bool(metadata.get("master_wall_clock",false))
	preview = prepared_clip == null or DisplayServer.get_name() == "headless"
	duration = fallback if prepared_clip == null else prepared_clip.get_length()
	master_outro_trim = 0.0
	if duration <= 0.0:
		preview = true
		duration = fallback
	elif master_matches and apply_master_trim:
		master_outro_trim = clampf(float(metadata.get("master_outro_trim",0.0)),0.0,maxf(0.0,duration-10.0))
	pre_roll = maxf(0.0, float(metadata.get("pre_roll", 0.0)))
	intro_seconds = clampf(float(metadata.get("song_intro", 0.0)), 0.0, maxf(0.0, duration - 10.0))
	intro_title = str(metadata.get("intro_title", ""))

func start(index: int, music_enabled: bool) -> void:
	_start_at(index,music_enabled,0.0)

func _start_at(index: int, music_enabled: bool, timeline: float) -> void:
	stop()
	if level_index != index:
		prepare(index)
	_replace_player()
	pre_elapsed = clampf(timeline,0.0,pre_roll)
	elapsed = clampf(timeline-pre_roll,0.0,playable_duration())
	audio_started = false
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
		player.volume_db = _volume_db(music_enabled)
		player.stream_paused = false
	if pre_elapsed >= pre_roll:
		_begin_audio()

func _begin_audio() -> void:
	if audio_started:
		return
	audio_started = true
	if not preview:
		player.play(elapsed)
		_start_master_epoch(Time.get_ticks_usec())

func _start_master_epoch(now_usec: int) -> void:
	_master_epoch_pos = elapsed
	_master_epoch_usec = now_usec

static func master_clock_position(previous: float, origin: float, since_usec: int, rate: float, finish: float) -> float:
	return clampf(maxf(previous,origin+maxi(since_usec,0)*.000001*rate),0.0,finish)

func in_pre_roll() -> bool:
	return not audio_started and pre_elapsed < pre_roll

func in_song_intro() -> bool:
	return audio_started and elapsed < intro_seconds

func timeline_elapsed() -> float:
	return pre_elapsed + elapsed

func timeline_duration() -> float:
	return pre_roll + duration

func playable_duration() -> float:
	return duration - master_outro_trim

func finish_time() -> float:
	return pre_roll+playable_duration()

func set_playback_rate(rate: float) -> void:
	var next := clampf(rate,0.25,1.0)
	if absf(playback_rate-next)<=0.00001:
		return
	_reset_clock_observation()
	playback_rate = next
	if is_instance_valid(player):
		player.pitch_scale = playback_rate

func _volume_db(music_enabled: bool) -> float:
	if not music_enabled:
		return -80.0
	if master_outro_trim <= 0.0:
		return -5.0
	var finish := playable_duration()
	var tail := 1.0-smoothstep(finish-.85,finish,elapsed)
	return -5.0+linear_to_db(maxf(tail,.00018))

func tick(delta: float, music_enabled: bool) -> void:
	if not running or complete:
		return
	var finish := playable_duration()
	_clock_reseek_cooldown = maxf(0.0,_clock_reseek_cooldown-maxf(0.0,delta))
	delta *= playback_rate
	if not audio_started:
		var remaining := maxf(0.0, pre_roll - pre_elapsed)
		var consumed := minf(delta, remaining)
		pre_elapsed = minf(pre_roll, pre_elapsed + consumed)
		if pre_elapsed < pre_roll:
			return
		_begin_audio()
		# Preview can consume fractional remainder; real playback has just started.
		delta = maxf(0.0, delta - consumed) if preview else 0.0
	if preview:
		elapsed = minf(finish, elapsed + delta)
		complete = elapsed >= finish
	else:
		player.volume_db = _volume_db(music_enabled)
		if player.stream_paused:
			return
		if player.playing:
			if master_wall_clock:
				elapsed = master_clock_position(elapsed,_master_epoch_pos,Time.get_ticks_usec()-_master_epoch_usec,playback_rate,finish)
				complete = elapsed >= finish
				return
			var reading := player.get_playback_position()
			var confirmed := observe_audio_clock(reading,delta)
			var mix_age := AudioServer.get_time_since_last_mix()*playback_rate
			var latency := AudioServer.get_output_latency()*playback_rate
			# A persistent large offset cannot be repaired by the bounded
			# clock integrator. Re-seek the music, never teleport the rider.
			# Reject stale/frozen samples and throttle unsupported backends.
			if confirmed and _clock_reseek_cooldown <= 0.0 and reading <= finish+0.1:
				var observed := maxf(0.0,reading+clampf(mix_age,0.0,0.10)-clampf(latency,0.0,0.50))
				if absf(observed-elapsed)>3.0:
					player.seek(clampf(elapsed,0.0,finish))
					_reset_clock_observation()
					_clock_reseek_cooldown = 2.0
					# The decoder seek is asynchronous on Web. Gameplay must
					# keep advancing while the audio backend catches up.
					elapsed = minf(finish,elapsed+maxf(delta,0.0))
					complete = elapsed >= finish
					return
			elapsed = clampf(_position_from_observation(elapsed,reading,mix_age,latency,delta,confirmed),0.0,finish)
			complete = elapsed >= finish
		elif not player.stream_paused:
			_reset_clock_observation()
			# Keep the level usable on devices with blocked audio playback.
			elapsed = minf(finish, elapsed + delta)
			complete = elapsed >= finish

# Require a short sequence of advancing decoder readings before accepting a
# persistent moderate offset. Repeated samples between mixer blocks are normal.
func _reset_clock_observation() -> void:
	_clock_last_reading = -1.0
	_clock_reading_age = 0.0
	_clock_consistent_seconds = 0.0

func observe_audio_clock(reading: float, delta: float) -> bool:
	if not is_finite(reading) or reading < 0.0:
		_reset_clock_observation()
		return false
	if _clock_last_reading < 0.0:
		_clock_last_reading = reading
		return false
	_clock_reading_age += maxf(delta,0.0)
	var advance := reading-_clock_last_reading
	if absf(advance) < 0.0001:
		if _clock_reading_age > 0.15:
			_clock_consistent_seconds = 0.0
		return _clock_consistent_seconds >= 0.12
	if advance > 0.0 and advance <= maxf(0.12,_clock_reading_age*2.5) and _clock_reading_age <= 0.25:
		_clock_consistent_seconds = minf(1.0,_clock_consistent_seconds+_clock_reading_age)
	else:
		_clock_consistent_seconds = 0.0
	_clock_last_reading = reading
	_clock_reading_age = 0.0
	return _clock_consistent_seconds >= 0.12

# A decoder can keep reporting the same sample while Web Audio is active.
# After a short grace period, keep the course clock monotonic until samples advance.
func _position_from_observation(previous: float, playhead: float, mix_age: float, latency: float, delta: float, confirmed: bool) -> float:
	var step := maxf(delta,0.0)
	if _clock_reading_age > 0.25:
		return previous+step
	var corrected := synchronized_position(previous,playhead,mix_age,latency,step,confirmed)
	# Even changing but invalid readings (tiny jitter, alternating offsets,
	# repeated decoder buffers) must not pin the road to a fixed timestamp.
	# Only a trusted clock can slow the correction, and never to zero.
	# delta is already scaled by the Vegas ability's playback rate.
	return maxf(previous+step*(0.5 if confirmed else 1.0),corrected)

# Reject discontinuous readings from a stale or suspended audio backend.
# Confirmed moderate drift can converge without teleporting the bike. A
# larger mismatch is treated as an invalid seek/backend reading instead.
static func synchronized_position(previous: float, playhead: float, mix_age: float, latency: float, delta: float, confirmed: bool = false) -> float:
	var step := maxf(delta,0.0)
	if not is_finite(playhead) or playhead < 0.0:
		return previous+step
	var mix := clampf(mix_age,0.0,0.10) if is_finite(mix_age) else 0.0
	var delay := clampf(latency,0.0,0.50) if is_finite(latency) else 0.0
	var observed := maxf(0.0,playhead+mix-delay)
	var error := observed-previous
	if absf(error) > 3.0:
		return previous+step
	if error > maxf(0.30,step*4.0) or error < -0.75:
		if not confirmed:
			return previous+step
		return previous+step*(2.0 if error > 0.0 else 0.5)
	if confirmed and error < -0.12:
		return previous+step*0.5
	return clampf(observed,previous,previous+step*2.0)

func _on_finished(source: AudioStreamPlayer) -> void:
	if source != player or not running or preview or not audio_started:
		return
	# Never allow a delayed finish notification to skip the rest of a new run.
	if elapsed >= duration-0.75:
		elapsed = duration
		complete = true

func set_paused(value: bool) -> void:
	if running and not preview and audio_started:
		if player.stream_paused != value:
			_reset_clock_observation()
			if master_wall_clock:
				var now_usec := Time.get_ticks_usec()
				if value and player.playing:
					elapsed = master_clock_position(elapsed,_master_epoch_pos,now_usec-_master_epoch_usec,playback_rate,playable_duration())
				_start_master_epoch(now_usec)
		player.stream_paused = value

func stop() -> void:
	_reset_clock_observation()
	_clock_reseek_cooldown = 0.0
	running = false
	if is_instance_valid(player):
		player.stop()
		player.stream_paused = false
		player.pitch_scale = 1.0
	playback_rate = 1.0

func progress() -> float:
	return clampf(elapsed / maxf(playable_duration(), 0.01), 0.0, 1.0)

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
		return "SCRIPTED SPEED • The music sets your pace; steer early as it accelerates."
	if p < 0.70:
		return "NAVIGATION • Move early to reach the next opening. Avoid obstacles."
	if p < 0.83:
		return ("SLIDE ✓ • In Endless, sliding builds momentum." if slide_practiced else "SLIDE • Hold Shift, B / trigger, or SLIDE. In Endless this builds speed.")
	if p < 0.94:
		return "PUT IT TOGETHER • Look ahead and steer smoothly through the gates."
	return "FINAL STRETCH • Ride until the song ends."

# Resume the audio and timeline together at the saved musical boundary.
func resume_at(timeline: float, music_enabled: bool) -> void:
	_start_at(level_index,music_enabled,clampf(timeline,0.0,timeline_duration()))
