extends RefCounted
## Deterministic audio-derived data; never confuse an alternate edit with its master.
const PATH := "res://audio/generated/song_reactivity.json"
static var _loaded := false
static var _profiles: Dictionary = {}

static func profile(mode: int) -> Dictionary:
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if parsed is Dictionary:
				_profiles = parsed
	return _profiles.get(str(mode),{})

static func sample(data: Dictionary, key: String, time: float, fallback: float = 0.0) -> float:
	var curve := str(data.get(key,""))
	if curve.is_empty() or time < 0.0:
		return fallback
	var position := clampf(time/maxf(0.01,float(data.get("step",0.25))),0.0,float(curve.length()-1))
	var i := int(position)
	return lerpf(float(curve.substr(i,1)),float(curve.substr(mini(i+1,curve.length()-1),1)),position-float(i))/9.0

static func grade(data: Dictionary, mode: int, time: float) -> float:
	if data.is_empty() or time < 0.0:
		return 0.0
	var lead := sample(data,"pitch",time+0.65,0.5)-sample(data,"pitch",maxf(0.0,time-0.65),0.5)
	var energy := sample(data,"energy",time+0.8)-sample(data,"energy",maxf(0.0,time-0.8))
	var weight := 0.68 if mode in [9,10] else 0.32
	var limit := 0.20 if mode in [9,10] else (0.045 if mode == 25 else 0.12)
	return clampf(lead*weight+energy*0.16,-limit,limit)

static func lightning(data: Dictionary, mode: int, time: float) -> float:
	if mode != 12 or time < 0.0:
		return 0.0
	var result := 0.0
	for event: float in data.get("strikes",[]):
		var age := time-event
		if age >= 0.0 and age < 0.85:
			result = maxf(result,smoothstep(0.0,0.10,age)*(1.0-smoothstep(0.12,0.85,age)))
	return result
