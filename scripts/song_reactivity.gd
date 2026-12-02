extends RefCounted
const Director = preload("res://scripts/song_director.gd")
## Artist-authored choreography, not a pitch or amplitude classifier.
## Each gesture is [slope keyframes, stage intensity, sky register, color richness].
## Grade samples are signed radians. Keyframes are evenly spaced inside the
## corresponding arrangement cue, with smooth interpolation between them.
const GESTURES := {
	"coast": [[0.0,-0.035,0.0],0.18,0.28,0.22],
	"lift": [[0.0,0.12,0.18,0.04,-0.13,0.0],0.62,0.78,0.62],
	"fall": [[0.0,-0.16,-0.12,0.05,0.0],0.42,0.30,0.42],
	"vocal": [[0.0,0.22,0.05,-0.19,0.04,0.24,-0.16,0.0],0.82,0.87,0.78],
	"answer": [[0.0,-0.16,0.20,-0.05,0.15,-0.17,0.0],0.72,0.56,0.78],
	"glide": [[0.0,0.045,0.09,0.0,-0.09,-0.045,0.0],0.40,0.48,0.45],
	"groove": [[0.0,0.08,-0.08,0.08,-0.08,0.05,0.0],0.60,0.54,0.72],
	"riff": [[0.0,0.13,-0.09,0.16,-0.12,0.08,0.0],0.75,0.60,0.84],
	"drive": [[0.0,-0.10,-0.18,-0.12,0.04,0.0],0.90,0.62,0.75],
	"piano": [[0.0,0.10,-0.09,0.05,0.14,-0.12,0.0],0.72,0.71,0.80],
	"storm": [[0.0,0.10,-0.16,0.12,-0.17,0.0],0.72,0.43,0.55],
	"build": [[0.0,0.04,0.09,0.14,0.18,0.0],0.54,0.65,0.62],
	"release": [[0.0,0.12,-0.20,-0.12,0.0],0.95,0.85,0.92],
	"finale": [[0.0,0.15,-0.10,0.20,-0.20,0.0],1.0,0.88,0.88],
	"practice": [[0.0,0.025,-0.025,0.0],0.30,0.40,0.32],
	"spotlight": [[0.0,0.10,0.15,-0.07,-0.08,0.0],0.82,0.78,0.64]
}
# One authored gesture for each cue in song_cue_chart.gd, in cue order.
# These are creative arrangements on existing cue candidates, not claims
# that individual notes or sound effects have been transcribed by ear.
const ARRANGEMENTS := {
	6: ["coast","glide","lift","glide","lift","finale","fall"],
	7: ["coast","groove","answer","lift","groove","spotlight","lift","groove","answer","glide","spotlight","answer","groove","fall"],
	8: ["coast","build","spotlight","release","groove","lift","release","answer","build","finale","spotlight","fall"],
	9: ["coast","vocal","answer","vocal","lift","vocal","answer","fall"],
	10: ["coast","vocal","answer","glide","vocal","answer","vocal","glide","finale","release","fall"],
	11: ["coast","drive","release","riff","release","groove","finale","drive","fall"],
	12: ["coast","build","storm","storm","lift","storm","glide","lift","storm","release","lift","storm","storm","finale","fall"],
	13: ["coast","build","lift","release","groove","lift","release","finale","fall"],
	14: ["coast","riff","drive","release","riff","groove","release","drive","finale","fall"],
	15: ["piano","build","drive","release","glide","drive","riff","release","piano","drive","finale","piano","fall"],
	16: ["riff","build","riff","drive","riff","release","groove","riff","drive","riff","finale","release","riff","drive","finale","fall"],
	17: ["coast","groove","build","spotlight","piano","glide","spotlight","groove","piano","spotlight","drive","release","piano","build","finale","groove","fall"],
	18: ["drive","drive","release","riff","drive","groove","release","drive","drive","riff","coast","build","release","finale","fall"],
	19: ["piano","fall","piano","drive","piano","release","drive","piano","finale"],
	20: ["coast","groove","answer","release","finale","fall"],
	21: ["coast","groove","spotlight","riff","spotlight","drive","answer","finale","groove","fall"],
	22: ["coast","riff","lift","glide","riff","release","drive","riff","glide","drive","finale","fall"],
	23: ["coast","riff","release","riff","release","drive","build","riff","drive","release","riff","drive","finale","fall"],
	24: ["drive","answer","riff","answer","drive","groove","riff","fall","drive","groove","release","answer","finale","riff","fall","coast"],
	25: ["practice","practice","groove","practice","groove","lift","coast"],
	26: ["coast","groove","answer","spotlight","groove","release","fall"],
	27: ["coast","build","lift","groove","lift","finale","fall"]
}
# Explicit designer-selected accent times already present in the arrangement
# chart. Do not treat these as verified thunder recordings. To add actual
# thunder strikes, edit the exact-second cue chart with lightning accents.
static func phase(mode: int, cues: Array, time: float, duration: float) -> Dictionary:
	if cues.is_empty() or time < float(cues[0].get("time",0.0)) or not ARRANGEMENTS.has(mode):
		return {}
	var index := 0
	for i in range(1,cues.size()):
		if float(cues[i]["time"]) > time:
			break
		index = i
	var cue: Dictionary = cues[index]
	var start := float(cue["time"])
	var finish := float(cues[index+1]["time"]) if index+1 < cues.size() else duration
	var names: Array = ARRANGEMENTS[mode]
	var name := str(cue.get("gesture",names[mini(index,names.size()-1)]))
	var spec: Array = GESTURES.get(name,GESTURES["coast"])
	var previous: Array = spec
	if index > 0:
		var prior: Dictionary = cues[index-1]
		var prior_name := str(prior.get("gesture",names[mini(index-1,names.size()-1)]))
		previous = GESTURES.get(prior_name,GESTURES["coast"])
	return {"spec":spec,"previous":previous,"index":index,"u":clampf((time-start)/maxf(0.01,finish-start),0.0,1.0),"age":maxf(0.0,time-start),"cue":cue}

static func grade(mode: int, cues: Array, time: float, duration: float) -> float:
	var state := phase(mode,cues,time,duration)
	if state.is_empty():
		return 0.0
	var spec: Array = state["spec"]
	var cue: Dictionary = state["cue"]
	var keys: Array = cue.get("grade_keys",spec[0])
	if keys.size() < 2:
		keys = spec[0]
	var pos := float(state["u"])*float(keys.size()-1)
	var i := mini(int(pos),keys.size()-2)
	var blend := smoothstep(0.0,1.0,pos-float(i))
	var limit := 0.25 if mode in [9,10] else (0.045 if mode == 25 else 0.15)
	var base := lerpf(float(keys[i]),float(keys[i+1]),blend)
	# Explicit custom notes win; otherwise use the finer hand-authored
	# phrase contour, blended with the existing macro gesture.
	if not cue.has("grade_keys") and not cue.has("gesture") and str(cue.get("timing_source",""))!="custom":
		var detail := Director.from_phase(mode,state)
		base = lerpf(base,detail.x,0.65)
	return clampf(base,-limit,limit)

static func visual(mode: int, cues: Array, time: float, duration: float) -> Vector3:
	var state := phase(mode,cues,time,duration)
	if state.is_empty():
		return Vector3(0.0,0.0,0.5)
	var spec: Array = state["spec"]
	var prior: Array = state["previous"]
	var blend := smoothstep(0.0,0.9,float(state["age"]))
	var energy := lerpf(float(prior[1]),float(spec[1]),blend)
	var color := lerpf(float(prior[3]),float(spec[3]),blend)
	var register := lerpf(float(prior[2]),float(spec[2]),blend)
	var detail := Director.from_phase(mode,state)
	if str(state["cue"].get("timing_source",""))!="custom":
		energy = lerpf(energy,detail.z,0.58)
		color = lerpf(color,detail.z,0.32)
	if mode in [9,10]:
		register = clampf(0.5+grade(mode,cues,time,duration)*1.7,0.0,1.0)
	return Vector3(energy,color,register)

# Return the actual event and its envelope. All renderers use this single
# timing source: no pre-flash and no accumulating missed events after seek.
static func lightning_event(mode: int, cues: Array, time: float) -> Dictionary:
	if mode not in [12,16] or cues.is_empty():
		return {}
	var events: Array = []
	if cues[0].has("visual_events"):
		events = cues[0]["visual_events"]
	else:
		# Legacy estimates remain explicitly provisional until a listening
		# pass replaces them with a separate master-bound event chart.
		for cue: Dictionary in cues:
			if str(cue.get("accent",""))=="lightning" and str(cue.get("timing_source",""))!="provisional":
				events.append({"time":float(cue["time"]),"duration":0.85,"side":-1 if int(float(cue["time"]))%2==0 else 1,"effect":"lightning","verified":false})
	for event: Dictionary in events:
		var age := time-float(event["time"])
		var duration := float(event.get("duration",0.85))
		if age>=0.0 and age<duration:
			var strength := 1.0-smoothstep(0.05,duration,age)
			var result := event.duplicate()
			result["strength"] = strength
			return result
	return {}

static func lightning(mode: int, cues: Array, time: float) -> float:
	return float(lightning_event(mode,cues,time).get("strength",0.0))
