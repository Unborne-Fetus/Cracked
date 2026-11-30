extends RefCounted
## Arrangement charts. Modes 6, 7, 9 and 10 use measured recording transition candidates.
## Other fractions are design placeholders; cue labels describe game choreography, not transcribed song sections.
const CHARTS := {
	6: [{"time":0,"label":"Lunar arrival","hue":0.6,"geometry":"","accent":""},{"time":20.51,"label":"Open starlight","hue":0.69,"geometry":"WIDE BASIN","accent":""},{"time":56.46,"label":"Orbital lift","hue":0.79,"geometry":"CREST RUN","accent":""},{"time":99.89,"label":"Starlight passage","hue":0.53,"geometry":"BANKED TURN","accent":""},{"time":135.84,"label":"Orbital sweep","hue":0.62,"geometry":"WAVE RUN","accent":""},{"time":186.26,"label":"Final orbit","hue":0.69,"geometry":"WIDE BASIN","accent":""},{"time":242.17,"label":"Return to orbit","hue":0.6,"geometry":"LONG DESCENT","accent":""}],
	7: [{"time":0,"label":"Stage entrance","hue":0.94,"geometry":"","accent":""},{"time":13.53,"label":"Dance floor","hue":0.09,"geometry":"WAVE RUN","accent":""},{"time":40.98,"label":"Disco sweep","hue":0.86,"geometry":"BANKED TURN","accent":""},{"time":72.43,"label":"Golden groove","hue":0.12,"geometry":"WIDE SLALOM","accent":""},{"time":109.88,"label":"Stage change","hue":0.94,"geometry":"DOUBLE BEND","accent":""},{"time":139.33,"label":"Closing dance","hue":0.48,"geometry":"DESCENDING SWEEP","accent":""},{"time":167.29,"label":"Final bow","hue":0.09,"geometry":"LONG DESCENT","accent":""}],
	8: [{"fraction":0,"label":"Stage opening","hue":0.78,"geometry":"","accent":""},{"fraction":0.2,"label":"Spotlight reveal","hue":0.11,"geometry":"GRAND TURN","accent":""},{"fraction":0.42,"label":"Stage break","hue":0.98,"geometry":"CHICANE","accent":""},{"fraction":0.63,"label":"Center stage","hue":0.78,"geometry":"BANKED BOWL","accent":""},{"fraction":0.83,"label":"Final spotlight","hue":0.15,"geometry":"DESCENDING SWEEP","accent":""},{"fraction":0.95,"label":"Curtain","hue":0.11,"geometry":"LONG DESCENT","accent":""}],
	9: [{"time":0,"label":"Magic entrance","hue":0.78,"geometry":"","accent":""},{"time":8.03,"label":"The reveal","hue":0.91,"geometry":"WIDE BASIN","accent":""},{"time":29,"label":"Card shuffle","hue":0.13,"geometry":"S CURVE","accent":""},{"time":69.44,"label":"Illusion","hue":0.53,"geometry":"CHICANE","accent":""},{"time":116.37,"label":"Grand reveal","hue":0.91,"geometry":"DOUBLE BEND","accent":""},{"time":173.78,"label":"Final trick","hue":0.78,"geometry":"BANKED DESCENT","accent":""},{"time":223.2,"label":"Closing illusion","hue":0.53,"geometry":"WAVE RUN","accent":""},{"time":239.18,"label":"Exit","hue":0.78,"geometry":"LONG DESCENT","accent":""}],
	10: [{"time":0,"label":"Enchantment","hue":0.73,"geometry":"","accent":""},{"time":18.52,"label":"Spiral","hue":0.83,"geometry":"CAMBER WAVE","accent":""},{"time":54.46,"label":"Spell break","hue":0.46,"geometry":"DOUBLE BEND","accent":""},{"time":83.42,"label":"Mystic sweep","hue":0.6,"geometry":"BANKED BOWL","accent":""},{"time":112.87,"label":"Enchantment returns","hue":0.73,"geometry":"S CURVE","accent":""},{"time":139.33,"label":"Hypnotic turn","hue":0.83,"geometry":"WAVE RUN","accent":""},{"time":177.77,"label":"Second spell","hue":0.46,"geometry":"CHICANE","accent":""},{"time":206.23,"label":"Mystic passage","hue":0.6,"geometry":"BANKED TURN","accent":""},{"time":235.18,"label":"Final enchantment","hue":0.73,"geometry":"DESCENDING SWEEP","accent":""},{"time":282.61,"label":"Release","hue":0.46,"geometry":"WIDE BASIN","accent":""},{"time":304.08,"label":"Exit","hue":0.73,"geometry":"LONG DESCENT","accent":""}],
	11: [{"fraction":0,"label":"Warmup","hue":0.01,"geometry":"","accent":""},{"fraction":0.19,"label":"Ignition","hue":0.06,"geometry":"BANKED DESCENT","accent":""},{"fraction":0.39,"label":"Fireline","hue":0.12,"geometry":"CREST RUN","accent":""},{"fraction":0.63,"label":"Heat wave","hue":0.98,"geometry":"WAVE RUN","accent":""},{"fraction":0.87,"label":"Embers","hue":0.08,"geometry":"LONG DESCENT","accent":""}],
	12: [{"fraction":0,"label":"Weather report","hue":0.63,"geometry":"","accent":""},{"fraction":0.07,"label":"Thunderclap I","hue":0.56,"geometry":"","accent":"lightning"},{"fraction":0.22,"label":"Thunderclap II","hue":0.78,"geometry":"BANKED DESCENT","accent":"lightning"},{"fraction":0.41,"label":"Thunderclap III","hue":0.88,"geometry":"360 BANK","accent":"lightning"},{"fraction":0.63,"label":"Thunderclap IV","hue":0.53,"geometry":"DESCENDING SWEEP","accent":"lightning"},{"fraction":0.84,"label":"Thunderclap finale","hue":0.68,"geometry":"BANKED BOWL","accent":"lightning"},{"fraction":0.95,"label":"Clearing skies","hue":0.6,"geometry":"LONG DESCENT","accent":""}],
	13: [{"fraction":0,"label":"Sunrise","hue":0.1,"geometry":"","accent":""},{"fraction":0.18,"label":"Ascent","hue":0.15,"geometry":"HILLS","accent":""},{"fraction":0.37,"label":"Brass sweep","hue":0.35,"geometry":"GRAND TURN","accent":""},{"fraction":0.58,"label":"Higher groove","hue":0.49,"geometry":"CREST RUN","accent":""},{"fraction":0.79,"label":"Open horizon","hue":0.12,"geometry":"DESCENDING SWEEP","accent":""},{"fraction":0.93,"label":"Summit","hue":0.15,"geometry":"WIDE BASIN","accent":""}],
	14: [{"fraction":0,"label":"Concert entrance","hue":0.77,"geometry":"","accent":""},{"fraction":0.19,"label":"Guitar surge","hue":0.01,"geometry":"GRAND TURN","accent":""},{"fraction":0.43,"label":"Stage break","hue":0.1,"geometry":"CHICANE","accent":""},{"fraction":0.66,"label":"Crowd sweep","hue":0.95,"geometry":"WIDE SLALOM","accent":""},{"fraction":0.86,"label":"Encore","hue":0.77,"geometry":"DESCENDING SWEEP","accent":""}],
	15: [{"fraction":0,"label":"Launch","hue":0.58,"geometry":"","accent":""},{"fraction":0.19,"label":"Rocket boost","hue":0.79,"geometry":"LONG DESCENT","accent":"comet"},{"fraction":0.38,"label":"Orbital turn","hue":0.93,"geometry":"360 BANK","accent":""},{"fraction":0.62,"label":"Comet field","hue":0.12,"geometry":"DOUBLE BEND","accent":"comet"},{"fraction":0.83,"label":"Final orbit","hue":0.58,"geometry":"GRAND TURN","accent":""},{"fraction":0.95,"label":"Arrival","hue":0.79,"geometry":"LONG DESCENT","accent":""}],
	16: [{"fraction":0,"label":"Electric intro","hue":0.64,"geometry":"","accent":""},{"fraction":0.17,"label":"First surge","hue":0.58,"geometry":"BANKED DESCENT","accent":"lightning"},{"fraction":0.35,"label":"Voltage rise","hue":0.15,"geometry":"WIDE SLALOM","accent":"lightning"},{"fraction":0.57,"label":"Power break","hue":0.08,"geometry":"360 BANK","accent":"lightning"},{"fraction":0.78,"label":"Final surge","hue":0.58,"geometry":"DESCENDING SWEEP","accent":"lightning"},{"fraction":0.93,"label":"Afterglow","hue":0.64,"geometry":"LONG DESCENT","accent":""}],
	17: [{"fraction":0,"label":"Royal entrance","hue":0.1,"geometry":"","accent":""},{"fraction":0.18,"label":"The coronation","hue":0.14,"geometry":"GRAND TURN","accent":""},{"fraction":0.36,"label":"Piano break","hue":0.94,"geometry":"CHICANE","accent":"wave"},{"fraction":0.54,"label":"Royal roll","hue":0.78,"geometry":"360 BANK","accent":""},{"fraction":0.7,"label":"Medley climax","hue":0.1,"geometry":"DESCENDING SWEEP","accent":"lightning"},{"fraction":0.86,"label":"Crown finale","hue":0.14,"geometry":"BANKED BOWL","accent":"meteor"},{"fraction":0.96,"label":"Final bow","hue":0.94,"geometry":"LONG DESCENT","accent":""}],
	18: [{"fraction":0,"label":"Ignition","hue":0.99,"geometry":"","accent":""},{"fraction":0.18,"label":"Pulse launch","hue":0.06,"geometry":"LONG DESCENT","accent":""},{"fraction":0.38,"label":"High gear","hue":0.12,"geometry":"WIDE SLALOM","accent":""},{"fraction":0.6,"label":"Redline","hue":0.55,"geometry":"360 BANK","accent":""},{"fraction":0.82,"label":"Final heartbeat","hue":0.99,"geometry":"GRAND TURN","accent":""},{"fraction":0.94,"label":"Finish","hue":0.06,"geometry":"LONG DESCENT","accent":""}],
	19: [{"fraction":0,"label":"Piano entrance","hue":0.01,"geometry":"","accent":""},{"fraction":0.2,"label":"Fireball drop","hue":0.06,"geometry":"DESCENDING SWEEP","accent":"meteor"},{"fraction":0.42,"label":"Piano break","hue":0.12,"geometry":"CHICANE","accent":"meteor"},{"fraction":0.64,"label":"Meteor rush","hue":0.98,"geometry":"WIDE SLALOM","accent":"meteor"},{"fraction":0.84,"label":"Final fireball","hue":0.05,"geometry":"BANKED DESCENT","accent":"meteor"}],
	20: [{"fraction":0,"label":"Disco entrance","hue":0.13,"geometry":"","accent":""},{"fraction":0.18,"label":"Dance floor","hue":0.91,"geometry":"WAVE RUN","accent":""},{"fraction":0.39,"label":"Rhythm change","hue":0.52,"geometry":"S CURVE","accent":""},{"fraction":0.61,"label":"Disco roll","hue":0.78,"geometry":"360 BANK","accent":""},{"fraction":0.82,"label":"Final dance","hue":0.13,"geometry":"WIDE SLALOM","accent":""},{"fraction":0.94,"label":"Closing lights","hue":0.91,"geometry":"LONG DESCENT","accent":""}],
	21: [{"fraction":0,"label":"Marquee entrance","hue":0.1,"geometry":"","accent":""},{"fraction":0.19,"label":"Strip lights","hue":0.95,"geometry":"WIDE SLALOM","accent":""},{"fraction":0.38,"label":"Showtime","hue":0.48,"geometry":"GRAND TURN","accent":""},{"fraction":0.59,"label":"Neon jackpot","hue":0.08,"geometry":"CHICANE","accent":""},{"fraction":0.79,"label":"Marquee finale","hue":0.1,"geometry":"DESCENDING SWEEP","accent":""},{"fraction":0.94,"label":"Closing sign","hue":0.95,"geometry":"LONG DESCENT","accent":""}],
	22: [{"fraction":0,"label":"Pulse check","hue":0.36,"geometry":"","accent":""},{"fraction":0.17,"label":"Life line","hue":0.52,"geometry":"CREST RUN","accent":""},{"fraction":0.38,"label":"Recovery lane","hue":0.12,"geometry":"WIDE BASIN","accent":""},{"fraction":0.58,"label":"Guitar lift","hue":0.92,"geometry":"BANKED BOWL","accent":""},{"fraction":0.77,"label":"Final drive","hue":0.36,"geometry":"GRAND TURN","accent":""},{"fraction":0.94,"label":"Safe arrival","hue":0.52,"geometry":"LONG DESCENT","accent":""}],
	23: [{"fraction":0,"label":"Amplifiers on","hue":0.83,"geometry":"","accent":""},{"fraction":0.17,"label":"Bass surge","hue":0.96,"geometry":"WAVE RUN","accent":"wave"},{"fraction":0.36,"label":"Crowd response","hue":0.1,"geometry":"CHICANE","accent":""},{"fraction":0.56,"label":"Speaker wall","hue":0.61,"geometry":"360 BANK","accent":"wave"},{"fraction":0.76,"label":"Final chorus","hue":0.83,"geometry":"DESCENDING SWEEP","accent":"wave"},{"fraction":0.94,"label":"Encore","hue":0.96,"geometry":"LONG DESCENT","accent":""}],
	24: [{"fraction":0,"label":"Opening call","hue":0.02,"geometry":"","accent":""},{"fraction":0.12,"label":"Response","hue":0.11,"geometry":"CHICANE","accent":""},{"fraction":0.24,"label":"Sharp break","hue":0.57,"geometry":"DOUBLE BEND","accent":""},{"fraction":0.37,"label":"Call returns","hue":0.02,"geometry":"WIDE SLALOM","accent":""},{"fraction":0.5,"label":"Sudden contrast","hue":0.11,"geometry":"BANKED DESCENT","accent":""},{"fraction":0.63,"label":"Response returns","hue":0.57,"geometry":"S CURVE","accent":""},{"fraction":0.76,"label":"Final call","hue":0.02,"geometry":"GRAND TURN","accent":""},{"fraction":0.88,"label":"Final response","hue":0.11,"geometry":"CHICANE","accent":""},{"fraction":0.96,"label":"Release","hue":0.57,"geometry":"LONG DESCENT","accent":""}]
}

# Candidate chorus/hook entries; confirm exact boundaries against each recording.
const CHORUS_CUES := {6:[2,4,5],7:[1,3,5],8:[1,3,4],9:[2,4,5,6],10:[2,4,6,8],11:[1,3],12:[2,4,5],13:[2,4],14:[1,3,4],15:[1,3,4],16:[2,4],17:[1,4,5],18:[2,4],19:[1,3],20:[1,3,4],21:[1,3,4],22:[1,3,4],23:[1,3,4],24:[1,3,5,7]}

const VALID_GEOMETRY := ["", "WIDE BASIN","TURN","BANKED TURN","LONG DESCENT","HILLS","S CURVE","CHICANE","CAMBER WAVE","BANKED DESCENT","GRAND TURN","DESCENDING SWEEP","DOUBLE BEND","WAVE RUN","CREST RUN","WIDE SLALOM","BANKED BOWL","360 BANK"]
const VALID_ACCENTS := ["","lightning","meteor","comet","wave"]

static func resolve(mode: int, stem: String, duration: float, pre_roll: float) -> Array[Dictionary]:
	var raw: Array = CHARTS.get(mode, [])
	var custom := false
	# Optional manually measured cue chart, in seconds from the audio start.
	# Use user:// for local masters; project JSON must be included in exports.
	for path in ["user://"+stem+".cues.json", "res://audio/levels/"+stem+".cues.json"]:
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.get("cues",[]) is Array and not parsed.get("cues",[]).is_empty():
			var candidate: Array = parsed["cues"]
			var valid := true
			for item in candidate:
				if not item is Dictionary or not item.has("time") or not (item["time"] is float or item["time"] is int):
					valid = false
					break
				if float(item["time"]) < 0.0 or float(item["time"]) > duration or not str(item.get("geometry","")) in VALID_GEOMETRY or not str(item.get("accent","")) in VALID_ACCENTS:
					valid = false
					break
			if valid:
				raw = candidate
				custom = true
				break
	var cues: Array[Dictionary] = []
	for index in range(raw.size()):
		var item: Dictionary = raw[index]
		var seconds := clampf(float(item.get("time",float(item.get("fraction",0.0))*duration)),0.0,duration)
		var cue := {"time":pre_roll+seconds,"label":str(item.get("label","MUSICAL CUE")),"hue":fposmod(float(item.get("hue",0.6)),1.0),"geometry":str(item.get("geometry","")),"accent":str(item.get("accent",""))}
		var chorus := bool(item.get("checkpoint",str(cue["label"]).to_lower().contains("chorus") or (not custom and index in CHORUS_CUES.get(mode,[]))))
		cue["checkpoint"] = chorus and seconds > 3.0 and seconds < duration-5.0
		cues.append(cue)
	cues.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["time"]) < float(b["time"]))
	return cues

static func phase_at(cues: Array, time: float) -> Dictionary:
	var current: Dictionary = {}
	for cue: Dictionary in cues:
		if float(cue["time"]) > time:
			break
		current = cue
	return current

static func hue_at(cues: Array, time: float, fallback: float) -> float:
	var prior := fallback
	var current := fallback
	var last := -100.0
	for cue: Dictionary in cues:
		if float(cue["time"]) > time:
			break
		prior = current
		current = float(cue["hue"])
		last = float(cue["time"])
	var blend := smoothstep(0.0,0.65,time-last)
	return fposmod(prior + wrapf(current-prior,-0.5,0.5)*blend,1.0)

static func accent_near(cues: Array, time: float) -> Dictionary:
	for cue: Dictionary in cues:
		var offset := time-float(cue["time"])
		if not str(cue.get("accent","")).is_empty() and offset >= -0.1 and offset <= 0.65:
			return cue
	return {}
