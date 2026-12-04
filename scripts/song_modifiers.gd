extends Node3D
const Preview = preload("res://scripts/game_preview.gd")
## Deterministic song-only gameplay modifiers; physics progression stays on the audio clock.
const SongChart = preload("res://scripts/song_cue_chart.gd")
const SongReactivity = preload("res://scripts/song_reactivity.gd")
const AudioProfile = preload("res://scripts/song_audio_profile.gd")
const HazardBounds = preload("res://scripts/song_hazard_bounds.gd")
const HazardVisual = preload("res://scripts/song_hazard_visual.gd")
const STEER_SPEED := 54.0
const STEER_RESPONSE := 300.0
const PROFILES := {
	6: {"name":"LOW GRAVITY", "hint":"Ballistic low-gravity jumps vary with speed and crest shape; reduced traction.", "steering":"lunar"},
	7: {"name":"DANCE FLOOR", "hint":"A gentle rhythmic side-to-side pull.", "steering":"sway"},
	8: {"name":"RISING LIGHT", "hint":"Start on a dim but readable stage. The entire road brightens as the song progresses."},
	9: {"name":"MAGIC TRICK", "hint":"Gate openings follow a center-left-right pattern.", "steering":"magic"},
	10: {"name":"ENCHANTMENT", "hint":"Purple warning: steering reverses briefly.", "steering":"mirror"},
	11: {"name":"HOT FOOT", "hint":"Avoid glowing heated patches.", "hazard":"heat"},
	12: {"name":"RAIN SLICK", "hint":"Release steering early; wet roads retain lateral momentum.", "steering":"rain"},
	13: {"name":"UPHILL GROOVE", "hint":"Banked slopes pull you sideways; countersteer.", "steering":"slope"},
	14: {"name":"AMPLIFIER", "hint":"Avoid the marked soundwave lane.", "hazard":"wave"},
	15: {"name":"COMET CHASE", "hint":"Watch the comet's marked crossing point.", "hazard":"comet"},
	16: {"name":"LIGHTNING", "hint":"Avoid the warned lightning strike.", "hazard":"lightning"},
	17: {"name":"ROYAL MEDLEY", "hint":"Alternate between familiar hazards and steering effects.", "steering":"medley", "hazard":"medley"},
	18: {"name":"HEARTBEAT", "hint":"Steering response pulses rhythmically.", "steering":"pulse"},
	19: {"name":"FIREBALL SHOWER", "hint":"Dodge the marked falling fireballs.", "hazard":"meteor"},
	20: {"name":"DISCO RHYTHM", "hint":"Three-step gate pattern: left, center, right.", "steering":"disco"},
	21: {"name":"JACKPOT TIME", "hint":"Thread narrow gaps through dense obstacles. Space / A / touch slows the song and forward speed to 25% for 5s, with double steering.", "steering":"marquee"},
	22: {"name":"LIFELINE SLALOM", "hint":"Cross every green safe zone. The safe lane alternates left and right; staying in the middle will crash.", "hazard":"spotlight"},
	23: {"name":"BASS PUSH", "hint":"A predictable side-to-side bass pulse pushes you across the road.", "steering":"bass"},
	24: {"name":"CALL AND RESPONSE", "hint":"Read the announced lane pattern; sharp changes follow musical cues.", "steering":"call_response"},
	25: {"name":"The Classics", "hint":"Standard controls and physics. No special effects."},
	26: {"name":"GROOVE CONTROL", "hint":"Small steering inputs give precise movement; stronger inputs sweep across the road.", "steering":"groove"},
	27: {"name":"FORMATION", "hint":"Follow the repeating four-position formation gates.", "steering":"formation"}
}
var profile: Dictionary = {}
var hazard_visual: Node3D
var struck_events: Dictionary = {}
var rain: MultiMeshInstance3D
var current_status := ""
var cue_bolt: Node3D

static func for_mode(mode: int, duration: float = 0.0, master_matches: bool = true) -> Dictionary:
	var result: Dictionary = PROFILES.get(mode, {}).duplicate()
	if not result.is_empty():
		result["mode"] = mode
		result["profile_mode"] = AudioProfile.profile_mode(mode,duration,master_matches)
	return result

static func musical_pulse(p: Dictionary, time: float, beats: float, fallback_seconds: float) -> float:
	var audio_time := maxf(0.0,time-float(p.get("pre_roll",0.0)))
	return sin(TAU*AudioProfile.beat_cycles(int(p.get("profile_mode",p.get("mode",-1))),audio_time,beats,fallback_seconds))

# Snap switch boundaries to nearby measured beats, not every simulation
# frame. Both controls and the HUD use exactly the same boundary clock.
static func switch_boundary(p: Dictionary, nominal: float) -> float:
	if nominal <= 0.0:
		return 0.0
	return AudioProfile.beat_in_window(int(p.get("profile_mode",p.get("mode",-1))),nominal,maxf(0.0,nominal-0.40),nominal+0.40)

static func switch_cycle(p: Dictionary, audio_time: float, interval: float) -> int:
	var cycle := maxi(0,floori(audio_time/interval))
	if audio_time < switch_boundary(p,float(cycle)*interval):
		cycle = maxi(0,cycle-1)
	elif audio_time >= switch_boundary(p,float(cycle+1)*interval):
		cycle += 1
	return cycle

static func audio_clock(p: Dictionary, time: float) -> float:
	return maxf(0.0,time-float(p.get("pre_roll",0.0)))

static func mirror_phase(p: Dictionary, time: float) -> Vector2:
	var clock := audio_clock(p,time)
	var cycle := switch_cycle(p,clock,18.0)
	var begin := switch_boundary(p,float(cycle)*18.0+14.0)
	var finish := switch_boundary(p,float(cycle+1)*18.0)
	return Vector2(begin-clock,finish-clock)

static func steering_kind(p: Dictionary, time: float) -> String:
	var kind := str(p.get("steering", ""))
	if kind == "medley":
		var cycle := posmod(switch_cycle(p,audio_clock(p,time),14.0),4)
		return ["", "sway", "rain", "pulse"][cycle]
	return kind

static func steering(p: Dictionary, time: float, input: float, bank: float) -> Vector2:
	var target := input * STEER_SPEED
	var response := STEER_RESPONSE
	match steering_kind(p,time):
		"lunar":
			response = 220.0
			target -= bank * 2.0
		"sway":
			target += musical_pulse(p,time,8.0,3.6) * 5.5
		"mirror":
			if mirror_phase(p,time).x <= 0.0:
				target = -target
		"rain":
			response = 125.0
		"slope":
			target -= bank * 15.0
		"pulse":
			response = 215.0 + 150.0 * (0.5 + 0.5*musical_pulse(p,time,5.0,1.7))
		"bass":
			target += musical_pulse(p,time,8.0,2.8)*9.0
		"groove":
			# Fine control near neutral, full baseline steering at the edge.
			var magnitude := absf(input)
			target = signf(input)*STEER_SPEED*(0.45*magnitude+0.55*magnitude*magnitude)
			response = lerpf(190.0,340.0,magnitude)
	var handling := Preview.factor(int(p.get("mode",-1)),"steering")
	return Vector2(clampf(target*handling,-62.0,62.0), response*handling)

static func status(p: Dictionary, time: float) -> String:
	var kind := steering_kind(p,time)
	if kind == "mirror":
		var remaining := mirror_phase(p,time).x
		if remaining <= 0.0:
			return "MIRRORED STEERING"
		if remaining <= 3.0:
			return "MIRROR IN %d" % ceili(remaining)
	if str(p.get("steering","")) == "medley":
		var clock := audio_clock(p,time)
		var cycle := switch_cycle(p,clock,14.0)
		var remaining := switch_boundary(p,float(cycle+1)*14.0)-clock
		if remaining <= 2.0:
			var next_kind := steering_kind(p,time+remaining+0.01)
			return "NEXT: " + ("NORMAL" if next_kind.is_empty() else next_kind.to_upper())
		return "MEDLEY: " + ("NORMAL" if kind.is_empty() else kind.to_upper())
	return str(p.get("name",""))

func _ready() -> void:
	hazard_visual = HazardVisual.new()
	add_child(hazard_visual)
	rain = MultiMeshInstance3D.new()
	var streak := BoxMesh.new()
	streak.size = Vector3(0.09,4.2,0.09)
	streak.material = _material(Color(0.40,0.75,1.0,0.45),true)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = streak
	mm.instance_count = 128
	rain.multimesh = mm
	add_child(rain)
	cue_bolt = Node3D.new()
	add_child(cue_bolt)
	HazardVisual.make_bolt(cue_bolt,104729,150.0,Color(0.42,0.74,1.0))
	reset({})

func _material(ink: Color, transparent: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = ink
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func reset(p: Dictionary) -> void:
	profile = p
	current_status = ""
	struck_events.clear()
	if is_instance_valid(hazard_visual):
		hazard_visual.clear()
		rain.hide()
		cue_bolt.hide()

# Shared swept footprints prevent missed high-speed contacts and align
# the scored hazard with its ground warning rather than its decorative tail.
func update(course: Node3D, old_s: float, new_s: float, old_lane: float, new_lane: float, time: float, speed: float, score: bool = true) -> int:
	# Campaign charts can still call for authored hazards even with no active modifier.
	if profile.is_empty() and not bool(course.get("song_layout")):
		hazard_visual.hide()
		rain.hide()
		cue_bolt.hide()
		return 0
	current_status = status(profile,time)
	_update_rain(course,new_s,time)
	_update_cue_accent(course,new_s,time)
	hazard_visual.hide()
	var hits := 0
	var nearest: Dictionary = {}
	var collided: Dictionary = {}
	var lookahead := maxf(80.0,speed*4.5)
	var first: int = course.call("chunk_index_at",old_s-HazardBounds.MAX_HALF_LENGTH-2.0)
	var last: int = course.call("chunk_index_at",new_s+lookahead)
	for i in range(first,last+1):
		var event: Dictionary = course.call("song_hazard_event",i)
		if event.is_empty():
			continue
		var at := float(event["s"])
		var kind := str(event["kind"])
		var depth := HazardBounds.half_length(kind)
		var key := "%d:%0.3f:%s" % [i,at,kind]
		if score and not struck_events.has(key) and HazardBounds.swept_hit(event,old_s,new_s,old_lane,new_lane):
			struck_events[key] = true
			hits += 1
			collided = event
		if at+depth >= new_s and (nearest.is_empty() or at < float(nearest["s"])):
			nearest = event
	if not collided.is_empty():
		_draw_event(course,collided,new_s,speed,time)
	elif not nearest.is_empty():
		_draw_event(course,nearest,new_s,speed,time)
	# Retire hit keys once their entire chunk is behind us; reset on retry.
	for key in struck_events.keys():
		if int(str(key).get_slice(":",0)) < first-1:
			struck_events.erase(key)
	return hits

func _draw_event(course: Node3D, event: Dictionary, distance: float, speed: float, time: float) -> void:
	var at := float(event["s"])
	var kind := str(event["kind"])
	# Land the projectile as the leading edge becomes dangerous, not after
	# a high-speed player has already entered the marked impact zone.
	var entry := float(event.get("cue_s",at if kind == "spotlight" else at-HazardBounds.half_length(kind)-HazardBounds.RIDER_RADIUS))
	var left := (entry-distance)/maxf(speed,1.0)
	if bool(course.get("song_layout")):
		left = float(course.call("song_time_at",entry))-float(course.call("song_time_at",distance))
	if left > 4.0 or not bool(course.call("has_distance",at)):
		return
	hazard_visual.draw_event(course,event,left,time)
	if kind == "spotlight":
		if bool(event.get("lifeline",false)):
			var direction := "LEFT" if float(event["lane"])<0.0 else "RIGHT"
			current_status = "SAFE ZONE %s • %.1fs" % [direction,maxf(0.0,left)]
		else:
			current_status = "FOLLOW THE GREEN SPOTLIGHT"
	elif kind == "heat":
		current_status = "HEATED PATCH AHEAD"
	else:
		current_status = kind.to_upper()+" • AVOID THE MARKED ZONE"

func _update_rain(course: Node3D, distance: float, time: float) -> void:
	rain.visible = steering_kind(profile,time) == "rain"
	if not rain.visible:
		return
	var frame: Transform3D = course.call("sample",distance)
	for i in range(rain.multimesh.instance_count):
		var x := fposmod(float(i)*23.71,140.0)-70.0
		var z := fposmod(float(i)*41.17,160.0)-115.0
		var y := fposmod(float(i)*13.71-time*34.0,75.0)
		var pos := frame.origin + frame.basis.x*x + frame.basis.z*z + Vector3.UP*y
		rain.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.FORWARD,-0.20).scaled(Vector3(1.0,0.65+float(i%5)*0.18,1.0)),pos))

# Musical lightning is also visible during the introductory route or a roll,
# where it deliberately carries no collision penalty. No full-screen strobe.
func _update_cue_accent(course: Node3D, distance: float, time: float) -> void:
	cue_bolt.hide()
	var cues: Array = course.get("song_cues")
	var mode := int(profile.get("mode",course.get("song_mode_id")))
	var event := SongReactivity.lightning_event(mode,cues,time)
	if event.is_empty():
		return
	var event_s := distance
	if bool(course.get("song_layout")):
		event_s = float(course.call("song_distance_at",float(event["time"])))
	var frame: Transform3D = course.call("sample",event_s+110.0)
	var side := float(event.get("side",1))
	cue_bolt.position = frame.origin + frame.basis.x*side*145.0+Vector3.UP*25.0
	var remaining := float(event["strength"])
	cue_bolt.scale = Vector3(0.45+remaining*0.55,0.9+remaining*0.1,0.45+remaining*0.55)
	cue_bolt.show()
