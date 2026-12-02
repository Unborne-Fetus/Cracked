extends RefCounted
## Data-only browser playtest overrides. No network calls or script execution
## in the engine. Empty settings preserve the stable game byte-for-byte.
const COUNTS := {6:7,7:14,8:12,9:8,10:11,11:9,12:15,13:9,14:10,15:13,16:16,17:17,18:15,19:9,20:6,21:10,22:12,23:14,24:16,25:7,26:7,27:7}
const ROAD_NOTES := "odhtbscmvgfxwrlu"
const DIRECTOR_NOTES := "qpabcdefghijklmnrst"
const ROAD_KINDS := ["WIDE BASIN","LONG DESCENT","HILLS","TURN","BANKED TURN","S CURVE","CHICANE","CAMBER WAVE","BANKED DESCENT","GRAND TURN","DESCENDING SWEEP","DOUBLE BEND","WAVE RUN","CREST RUN","WIDE SLALOM","BANKED BOWL"]
const ATTRACTIONS := ["LOOP ROUTE","CORKSCREW TUNNEL","HALFPIPE","STACKED ROUTES","SPLIT ROUTE","360 BANK"]
static var settings: Dictionary = {}

static func active() -> bool:
	return not settings.is_empty()

static func reset() -> void:
	settings.clear()

static func number(v: Variant, lo: float, hi: float) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)>=lo and float(v)<=hi

static func score_valid(v: Variant, count: int, letters: String, minimum: int) -> bool:
	if not v is Array or v.size()!=count:
		return false
	for phrase: Variant in v:
		if not phrase is String or phrase.length()<minimum or phrase.length()>32:
			return false
		for i in range(phrase.length()):
			if not letters.contains(phrase.substr(i,1)):
				return false
	return true

static func validate_track(data: Variant, mode: int) -> bool:
	if not data is Dictionary:
		return false
	var bounds := {"speed":[0.5,1.5],"grade":[0.0,1.35],"bank":[0.0,1.35],"light":[0.0,1.3],"scenery":[0.65,1.35],"obstacle_density":[0.0,1.5],"gap":[38.0,68.0],"steering":[0.7,1.3],"phrase_length":[0.8,1.2]}
	for key: String in data:
		var val: Variant = data[key]
		if bounds.has(key):
			if not number(val,float(bounds[key][0]),float(bounds[key][1])):
				return false
		elif key=="road":
			if not score_valid(val,int(COUNTS[mode]),ROAD_NOTES,1):
				return false
		elif key=="director":
			if not score_valid(val,int(COUNTS[mode]),DIRECTOR_NOTES,4):
				return false
		elif key=="hues":
			if not val is Array or val.size()!=int(COUNTS[mode]):
				return false
			for hue: Variant in val:
				if not number(hue,0.0,1.0):
					return false
		elif key=="set_pieces":
			if not val is Array or val.size()>24:
				return false
			for item: Variant in val:
				if not item is Array or item.size()!=4 or not number(item[0],0.0,float(COUNTS[mode]-1)) or float(item[0])!=floorf(float(item[0])) or not number(item[1],0.1,0.9) or not item[2] is String or not (item[2] in ROAD_KINDS or item[2] in ATTRACTIONS) or not item[3] is String or item[3].length()>64:
					return false
		elif key=="safe_windows":
			if not val is Array or val.size()>32:
				return false
			for window: Variant in val:
				if not window is Array or window.size()!=2 or not number(window[0],0.0,600.0) or not number(window[1],0.0,600.0) or float(window[1])<=float(window[0]):
					return false
		elif key=="visual_events":
			if not mode in [12,16] or not val is Array or val.size()>100:
				return false
			var last := -3.0
			for item: Variant in val:
				if not item is Dictionary or not number(item.get("time"),0.0,600.0) or not number(item.get("duration",0.85),0.25,1.2) or not item.get("side",1) in [-1,1] or item.get("effect")!="lightning" or float(item["time"])-last<1.5:
					return false
				last=float(item["time"])
		else:
			return false
	return true

static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("schema",0)!=2:
		return false
	var tracks: Variant = data.get("tracks",{})
	var common: Variant = data.get("global",{})
	var endless: Variant = data.get("endless",{})
	if not tracks is Dictionary or not common is Dictionary or not endless is Dictionary:
		return false
	for key: String in tracks:
		if not COUNTS.has(int(key)) or str(int(key))!=key or not validate_track(tracks[key],int(key)):
			return false
	for key: String in common:
		if not key in ["speed","grade","bank","light","scenery","obstacle_density","gap","steering","phrase_length"]:
			return false
	if not validate_track(common,6):
		return false
	for key: String in endless:
		if key=="route":
			if not endless[key] is Array or endless[key].is_empty() or endless[key].size()>32:
				return false
			for kind: Variant in endless[key]:
				if not kind in ROAD_KINDS:
					return false
		elif key=="obstacle_density":
			if not number(endless[key],0.0,1.5):
				return false
		else:
			return false
	return true

static func configure(data: Variant) -> bool:
	if not valid(data):
		return false
	settings=data.duplicate(true)
	return true

static func track(mode: int, key: String, fallback: Variant) -> Variant:
	if settings.is_empty() or not COUNTS.has(mode):
		return fallback
	var row: Dictionary = settings.get("tracks",{}).get(str(mode),{})
	return row.get(key,settings.get("global",{}).get(key,fallback))

static func factor(mode: int, key: String, fallback: float = 1.0) -> float:
	return float(track(mode,key,fallback))

static func safe(mode: int, start: float, end: float, pre: float) -> bool:
	for window: Array in track(mode,"safe_windows",[]):
		if start-pre<float(window[1]) and end-pre>float(window[0]):
			return true
	return false

static func endless(key: String, fallback: Variant) -> Variant:
	return settings.get("endless",{}).get(key,fallback)
