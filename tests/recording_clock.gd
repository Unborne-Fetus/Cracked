extends SceneTree
const SongLevel = preload("res://scripts/song_level.gd")
const Profile = preload("res://scripts/song_audio_profile.gd")
const Pace = preload("res://scripts/song_pace.gd")
const Choreography = preload("res://scripts/song_choreography.gd")
const Modifiers = preload("res://scripts/song_modifiers.gd")

func _initialize() -> void:
	call_deferred("_audit")

func fail(message: String) -> void:
	printerr("AUDIO CLOCK REGRESSION: "+message)
	quit(1)

func _audit() -> void:
	var song: Node = SongLevel.new()
	root.add_child(song)
	await process_frame
	# Inject consistent decoder drift in both directions. The old guard
	# rejected every sample forever once the offset crossed its threshold.
	var dt := 1.0/60.0
	for offset: float in [0.65,-0.95,1.75,-1.75]:
		song.call("_reset_clock_observation")
		var simulated := 20.0
		var observed := simulated+offset
		for frame in range(300):
			observed += dt
			var confirmed := bool(song.call("observe_audio_clock",observed,dt))
			var next := SongLevel.synchronized_position(simulated,observed,0.0,0.0,dt,confirmed)
			if next < simulated or next > simulated+2.0*dt+0.000001:
				fail("drift recovery jumped or reversed time")
				return
			simulated = next
		if absf(simulated-observed)>0.035:
			fail("persistent decoder drift %.3f not corrected: residual %.3f" % [offset,simulated-observed])
			return
	song.call("_reset_clock_observation")
	var stalled := 0.0
	for frame in range(60):
		if bool(song.call("observe_audio_clock",120.0,dt)):
			fail("frozen stale reading was trusted")
			return
		stalled = SongLevel.synchronized_position(stalled,120.0,0.0,0.0,dt,false)
	if absf(stalled-1.0)>0.0001:
		fail("stale reading changed the simulated clock")
		return
	# A stationary playhead close to the expected time must not freeze gameplay.
	# Exercise both the song start and a mid-song position.
	for origin: float in [0.0, 30.0]:
		song.call("_reset_clock_observation")
		var position := origin
		for frame in range(180):
			var confirmed := bool(song.call("observe_audio_clock", origin, dt))
			position = float(song.call("_position_from_observation", position, origin, 0.01, 0.05, dt, confirmed))
		if position < origin + 2.70 or position > origin + 3.001:
			fail("stationary playhead pinned or skipped timeline: %.3f" % position)
			return
	# A nonstationary but stale decoder can reset the old stationary
	# detector every frame. Exercise this at both normal and quarter speed.
	for rate: float in [1.0,0.25]:
		song.call("_reset_clock_observation")
		var position := 30.0
		for frame in range(360):
			var step := dt*rate
			var reading := 30.0 + (0.005 if frame%2==0 else 0.0)
			var confirmed := bool(song.call("observe_audio_clock",reading,step))
			var next: float = song.call("_position_from_observation",position,reading,0.01*rate,0.05*rate,step,confirmed)
			if next<position+0.499*step or next>position+2.001*step:
				fail("jittering decoder froze or skipped the timeline at rate %.2f" % rate)
				return
			position=next
		if position<30.0+5.9*rate:
			fail("jittering decoder stalled gameplay at rate %.2f" % rate)
			return
	print("CLOCK DRIFT PASS: bounded recovery, no frozen or jittering playhead stall at normal or quarter speed")
	var recorded := 0
	for index in range(22):
		song.call("prepare",index)
		var clip: AudioStream = song.get("prepared_clip")
		var duration := float(song.get("duration"))
		var mode := index+6
		if clip != null and SongLevel.MASTER_SHA256.has(mode):
			if not bool(song.get("master_matches")):
				fail("analyzed recording fingerprint mismatch: %d" % mode)
				return
			if SongLevel.matches_master(20 if mode != 20 else 25,clip) or SongLevel.matches_master(6 if mode != 6 else 7,clip):
				fail("different recording accepted as a calibrated master")
				return
			# Same nominal duration, but unknown content must not reuse the grid.
			if Profile.profile_mode(mode,duration,false) != -1 or int(Modifiers.for_mode(mode,duration,false).get("profile_mode",-2)) != -1:
				fail("unknown master reused measured timing")
				return
			var fallback: Dictionary = Pace.build(mode,duration,100.0,[],0.0,false)
			if fallback["times"].size() != 8:
				fail("unknown master reused measured pacing samples")
				return
			var sections := Choreography.build(mode,duration,0.0,[],["LONG DESCENT"],0.0,false)
			for section: Dictionary in sections:
				if int(section["profile_mode"]) != -1:
					fail("unknown master reused measured terrain grid")
					return
		elif bool(song.get("master_matches")):
			fail("missing or unknown master matched a measured recording")
			return
		if clip == null:
			song.call("start",index,false)
			song.call("tick",1.0,false)
			if not bool(song.get("preview")) or absf(float(song.call("timeline_elapsed"))-1.0)>0.01:
				fail("missing track preview clock: %d" % (index+6))
				return
			print("PREVIEW CLOCK PASS mode=%d (recording unavailable)" % (index+6))
			song.call("stop")
			continue
		# Explicitly exercise the real AudioStreamPlayer branch with the
		# headless Dummy audio backend. This checks timing, not audibility.
		song.set("preview",false)
		song.call("start",index,false)
		var player: AudioStreamPlayer = song.get("player")
		await create_timer(0.35).timeout
		song.call("tick",0.35,false)
		var first := float(song.get("elapsed"))
		if not player.playing or first <= 0.02 or first >= 2.0:
			fail("mode %d start playback position %.3f" % [index+6,first])
			return
		song.call("set_paused",true)
		var before := player.get_playback_position()
		await create_timer(0.25).timeout
		if not player.stream_paused or absf(player.get_playback_position()-before)>0.12:
			fail("mode %d pause did not freeze playback" % (index+6))
			return
		song.call("set_paused",false)
		await create_timer(0.25).timeout
		song.call("tick",0.25,false)
		if float(song.get("elapsed")) <= first:
			fail("mode %d did not advance after resume" % (index+6))
			return
		if index == 15:
			song.call("set_playback_rate",0.25)
			var start_position := player.get_playback_position()
			var start_clock := float(song.get("elapsed"))
			await create_timer(0.80).timeout
			song.call("tick",0.80,false)
			var advance := player.get_playback_position()-start_position
			var clock_advance := float(song.get("elapsed"))-start_clock
			if absf(player.pitch_scale-0.25)>0.0001 or advance<0.08 or advance>0.38 or clock_advance<0.0 or clock_advance>0.40:
				fail("Vegas quarter-speed decoder advance %.3f clock %.3f" % [advance,clock_advance])
				return
			song.call("set_playback_rate",1.0)
			print("VEGAS AUDIO PASS: quarter-speed playback and bounded song clock")
		if index == 0:
			# Inject genuine decoder discontinuities in both directions.
			# The gameplay clock must remain monotone and bounded as the
			# soundtrack seeks back to the current road position.
			for offset: float in [5.0,-5.0]:
				song.call("resume_at",float(song.get("pre_roll"))+30.0,false)
				player = song.get("player")
				await create_timer(0.25).timeout
				player.seek(30.0+offset)
				var last_tick := Time.get_ticks_usec()
				for frame in range(90):
					await create_timer(1.0/60.0).timeout
					var now := Time.get_ticks_usec()
					var step := float(now-last_tick)/1000000.0
					last_tick=now
					var prior := float(song.get("elapsed"))
					song.call("tick",step,false)
					var after := float(song.get("elapsed"))
					if after<prior-0.000001 or after>prior+step*2.0+0.000001:
						fail("large drift recovery skipped or reversed gameplay")
						return
				var residual := player.get_playback_position()-float(song.get("elapsed"))
				if absf(residual)>0.35:
					fail("persistent large decoder offset %.2f remained %.3f" % [offset,residual])
					return
			print("LARGE CLOCK DRIFT PASS: real decoder recovered both directions without gameplay jumps")
		for quarter: float in [0.25,0.50,0.75]:
			var seek := float(song.get("pre_roll"))+duration*quarter
			song.call("resume_at",seek,false)
			# A seek creates a fresh playback instance. Don't hold the retired node.
			player = song.get("player")
			if absf(float(song.call("timeline_elapsed"))-seek)>0.01 or absf(float(song.call("progress"))-quarter)>0.000001:
				fail("mode %d quarter %.2f did not restore timeline" % [index+6,quarter])
				return
			await create_timer(0.35).timeout
			song.call("tick",0.35,false)
			if absf(player.get_playback_position()-duration*quarter)>1.5 or float(song.call("timeline_elapsed"))<seek:
				fail("mode %d decoder seek mismatch %.3f vs %.3f" % [index+6,player.get_playback_position(),duration*quarter])
				return
		song.call("resume_at",maxf(0.0,duration-0.20),false)
		await create_timer(0.75).timeout
		song.call("tick",0.75,false)
		if not bool(song.get("complete")) or absf(float(song.get("elapsed"))-duration)>0.02:
			fail("mode %d completion not triggered" % (index+6))
			return
		song.call("stop")
		recorded += 1
		print("AUDIO CLOCK PASS mode=%d duration=%.3f start/pause/resume/seek/finish" % [index+6,duration])
	print("AUDIO CLOCK PASS: %d available recordings" % recorded)
	song.queue_free()
	await process_frame
	quit(0)

