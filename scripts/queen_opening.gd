extends RefCounted
## Opening benchmark only. All times are recording-relative candidate cues;
## refine by ear against the shipped master, never against a different edit.
const MODE := 15
const REFERENCE_DURATION := 217.873
const REVEAL_START := 8.5
const REVEAL_END := 14.7
const OFF := [16.45,16.86,17.27,17.68]
const ON := [19.95,20.36,20.77,21.18]
const LAUNCH_START := 19.95
const SAFE_END := 29.0
const LIGHT_TRANSITION := 0.13

static func scale(duration: float, pre: float) -> float:
	var recording := maxf(0.01,duration-pre)
	return 1.0 if absf(recording-REFERENCE_DURATION)<2.0 else recording/REFERENCE_DURATION

static func local_time(t: float, duration: float, pre: float) -> float:
	return (t-pre)/scale(duration,pre)

static func end_time(duration: float, pre: float) -> float:
	return pre+SAFE_END*scale(duration,pre)

static func light_state(t: float) -> Vector4:
	var value := Vector4.ONE
	for i in range(4):
		value[i] = 1.0-smoothstep(float(OFF[i]),float(OFF[i])+LIGHT_TRANSITION,t)
		value[i] = maxf(value[i],smoothstep(float(ON[i]),float(ON[i])+LIGHT_TRANSITION,t))
	return value

static func exposure(t: float) -> float:
	var lights := light_state(t)
	return (lights.x+lights.y+lights.z+lights.w)*0.25

static func reveal(t: float) -> float:
	return smoothstep(REVEAL_START,REVEAL_END,t)

static func tunnel_remaining(t: float) -> float:
	return 1.0-smoothstep(LAUNCH_START,LAUNCH_START+2.5,t)

static func grade(t: float) -> float:
	# A single continuous hill, independent of the underlying chunk seams.
	var u := clampf((t-LAUNCH_START)/(SAFE_END-LAUNCH_START),0.0,1.0)
	return -0.49*sin(PI*u)

static func velocity_factor(t: float) -> float:
	if t < LAUNCH_START:
		return lerpf(0.19,0.27,smoothstep(0.0,REVEAL_END,t))
	return lerpf(0.27,1.42,smoothstep(LAUNCH_START,SAFE_END,t))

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
