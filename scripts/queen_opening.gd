extends RefCounted
## Opening benchmark only. All times are recording-relative candidate cues;
## refine by ear against the shipped master, never against a different edit.
const MODE := 15
const REFERENCE_DURATION := 217.873
const REVEAL_START := 8.5
const REVEAL_END := 14.7
const OFF := [24.95,25.36,26.27,26.68]
const ON := [28.45,28.86,29.77,30.18]
const LAUNCH_START := 28.45
const SAFE_END := 37.5
const LIGHT_TRANSITION := 0.13
# Only the explicitly opted-in browser preview can override defaults.
# Bounded numeric data; never load or execute remote scripts.
static var preview: Dictionary = {}

static func value(key: String, fallback: float) -> float:
	return float(preview.get(key,fallback))

static func off_times() -> Array:
	return preview.get("lights_off",OFF)

static func on_times() -> Array:
	return preview.get("lights_on",ON)

static func reveal_start() -> float:
	return value("reveal_start",REVEAL_START)

static func reveal_end() -> float:
	return value("reveal_end",REVEAL_END)

static func launch_start() -> float:
	return value("launch_start",LAUNCH_START)

static func safe_end() -> float:
	return value("safe_end",SAFE_END)

static func valid_preview(data: Variant) -> bool:
	if not data is Dictionary or data.get("schema",0)!=1:
		return false
	var bounds := {"reveal_start":[0.0,20.0],"reveal_end":[1.0,30.0],"launch_start":[5.0,38.0],"safe_end":[12.0,45.0],"light_transition":[0.08,0.25],"initial_speed":[0.12,0.8],"opening_speed":[0.12,0.9],"launch_speed":[0.9,1.65],"hill_pitch":[0.1,0.68],"tunnel_exit_seconds":[0.5,5.0]}
	for key: String in bounds:
		var v: Variant = data.get(key,null)
		if not (v is float or v is int) or not is_finite(float(v)) or float(v)<float(bounds[key][0]) or float(v)>float(bounds[key][1]):
			return false
	# Optional tunnel controls retain compatibility with earlier preview files.
	for key: String in ["tunnel_half_width","tunnel_height","tunnel_dim"]:
		if data.has(key):
			var limits: Array = {"tunnel_half_width":[14.0,40.0],"tunnel_height":[10.0,32.0],"tunnel_dim":[0.18,0.65]}[key]
			var v: Variant = data[key]
			if not (v is int or v is float) or not is_finite(float(v)) or float(v)<float(limits[0]) or float(v)>float(limits[1]):
				return false
	for key: String in ["lights_off","lights_on"]:
		var times: Variant = data.get(key,null)
		if not times is Array or times.size()!=4:
			return false
		var prior := -1.0
		for t: Variant in times:
			if not (t is float or t is int) or not is_finite(float(t)) or float(t)<0.0 or float(t)>45.0 or float(t)-prior<0.30:
				return false
			prior=float(t)
	var off: Array = data["lights_off"]
	var on: Array = data["lights_on"]
	return float(data["reveal_end"])-float(data["reveal_start"])>=0.5 and float(off[0])>=float(data["reveal_end"]) and float(on[0])-float(off[3])>=0.6 and float(data["launch_start"])>=float(on[0])-0.5 and float(data["launch_start"])<=float(on[3])+1.0 and float(data["safe_end"])>=maxf(float(on[3])+1.0,float(data["launch_start"])+3.0) and float(data["opening_speed"])>=float(data["initial_speed"]) and float(data["launch_speed"])>float(data["opening_speed"])

static func configure_preview(data: Variant) -> bool:
	if not valid_preview(data):
		return false
	preview = data.duplicate(true)
	return true

static func reset_preview() -> void:
	preview.clear()

static func scale(duration: float, pre: float) -> float:
	var recording := maxf(0.01,duration-pre)
	return 1.0 if absf(recording-REFERENCE_DURATION)<2.0 else recording/REFERENCE_DURATION

static func local_time(t: float, duration: float, pre: float) -> float:
	return (t-pre)/scale(duration,pre)

static func end_time(duration: float, pre: float) -> float:
	return pre+safe_end()*scale(duration,pre)

static func light_state(t: float) -> Vector4:
	var value := Vector4.ONE
	var off := off_times()
	var on := on_times()
	var transition := float(preview.get("light_transition",LIGHT_TRANSITION))
	for i in range(4):
		value[i] = 1.0-smoothstep(float(off[i]),float(off[i])+transition,t)
		value[i] = maxf(value[i],smoothstep(float(on[i]),float(on[i])+transition,t))
	return value

static func exposure(t: float) -> float:
	var lights := light_state(t)
	return (lights.x+lights.y+lights.z+lights.w)*0.25

static func reveal(t: float) -> float:
	return smoothstep(reveal_start(),reveal_end(),t)

static func road_half_width(t: float) -> float:
	return lerpf(value("tunnel_half_width",18.0),60.0,reveal(t))

static func roof_height(t: float) -> float:
	return lerpf(value("tunnel_height",14.0),38.0,reveal(t))

static func ambient(t: float) -> float:
	return lerpf(value("tunnel_dim",0.28),1.0,reveal(t))

static func tunnel_remaining(t: float) -> float:
	return 1.0-smoothstep(launch_start(),launch_start()+value("tunnel_exit_seconds",2.5),t)

static func grade(t: float) -> float:
	# A single continuous hill, independent of the underlying chunk seams.
	var u := clampf((t-launch_start())/(safe_end()-launch_start()),0.0,1.0)
	return -value("hill_pitch",0.49)*sin(PI*u)

static func velocity_factor(t: float) -> float:
	if t < launch_start():
		return lerpf(value("initial_speed",0.19),value("opening_speed",0.27),smoothstep(0.0,reveal_end(),t))
	return lerpf(value("opening_speed",0.27),value("launch_speed",1.42),smoothstep(launch_start(),safe_end(),t))

static func apply_sections(sections: Array[Dictionary], duration: float, pre: float) -> void:
	var limit := end_time(duration,pre)
	for i in range(sections.size()):
		var section := sections[i]
		if float(section["start"])>=limit-0.0001:
			break
		if float(section["end"])>limit+0.0001:
			var continuation := section.duplicate(true)
			continuation["start"] = limit
			continuation["checkpoint"] = false
			continuation["cue_accent"] = ""
			continuation.erase("set_piece")
			sections.insert(i+1,continuation)
			section["end"] = limit
		section["kind"] = "QUEEN OPENING"
		section["queen_opening"] = true
		section["cue_accent"] = ""
		section.erase("set_piece")
