extends RefCounted
const Preview = preload("res://scripts/game_preview.gd")
const SongLevel = preload("res://scripts/song_level.gd")
## Arrangement charts. Thirteen modes use measured recording transition candidates; checkpoint flags remain estimates.
## Other fractions are design placeholders; cue labels describe game choreography, not transcribed song sections.
const CHARTS := {
	6: [{"time":0,"label":"Lunar arrival","hue":0.6,"geometry":"","accent":""},{"time":20.51,"label":"Open starlight","hue":0.69,"geometry":"WIDE BASIN","accent":""},{"time":56.46,"label":"Orbital lift","hue":0.79,"geometry":"CREST RUN","accent":""},{"time":99.89,"label":"Starlight passage","hue":0.53,"geometry":"BANKED TURN","accent":""},{"time":135.84,"label":"Orbital sweep","hue":0.62,"geometry":"WAVE RUN","accent":""},{"time":186.26,"label":"Final orbit","hue":0.69,"geometry":"WIDE BASIN","accent":""},{"time":242.17,"label":"Return to orbit","hue":0.6,"geometry":"LONG DESCENT","accent":""}],
	7: [{"time":0,"label":"Stage entrance","hue":0.94,"geometry":"","accent":"","checkpoint":false},{"time":13.53,"label":"Dance floor","hue":0.09,"geometry":"WAVE RUN","accent":"","checkpoint":false},{"time":40.98,"label":"Disco sweep","hue":0.86,"geometry":"BANKED TURN","accent":"","checkpoint":false},{"time":51.5,"label":"Recurring passage candidate","hue":0.12,"geometry":"WAVE RUN","accent":"","checkpoint":true},{"time":59.5,"label":"Instrumental continuation","hue":0.86,"geometry":"","accent":"","checkpoint":false},{"time":72.43,"label":"Golden groove","hue":0.12,"geometry":"WIDE SLALOM","accent":"","checkpoint":false},{"time":105,"label":"Recurring passage candidate","hue":0.12,"geometry":"WAVE RUN","accent":"","checkpoint":true},{"time":113,"label":"Instrumental continuation","hue":0.94,"geometry":"","accent":"","checkpoint":false},{"time":126,"label":"Recurring passage B candidate","hue":0.86,"geometry":"BANKED TURN","accent":"","checkpoint":true,"hook_variant":1},{"time":134,"label":"Instrumental continuation","hue":0.94,"geometry":"","accent":"","checkpoint":false},{"time":139.33,"label":"Closing dance","hue":0.48,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":142,"label":"Recurring passage B candidate","hue":0.86,"geometry":"BANKED TURN","accent":"","checkpoint":true,"hook_variant":1},{"time":150,"label":"Instrumental continuation","hue":0.48,"geometry":"","accent":"","checkpoint":false},{"time":167.29,"label":"Final bow","hue":0.09,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	8: [{"time":0,"label":"Stage opening","hue":0.78,"geometry":"","accent":"","checkpoint":false},{"time":8.78,"label":"First lights","hue":0.11,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":42.49,"label":"Stage sweep","hue":0.98,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":64.97,"label":"Spotlight hook","hue":0.78,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":88.98,"label":"Dance break","hue":0.15,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":118.61,"label":"Center stage","hue":0.11,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":146.19,"label":"Spotlight return","hue":0.78,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":178.89,"label":"Stage change","hue":0.98,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":208,"label":"Curtain rise","hue":0.15,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":243.25,"label":"Final spotlight","hue":0.78,"geometry":"BANKED BOWL","accent":"","checkpoint":true},{"time":281.57,"label":"Encore","hue":0.11,"geometry":"WAVE RUN","accent":"","checkpoint":false},{"time":306.09,"label":"Curtain","hue":0.78,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	9: [{"time":0,"label":"Magic entrance","hue":0.78,"geometry":"","accent":""},{"time":8.03,"label":"The reveal","hue":0.91,"geometry":"WIDE BASIN","accent":""},{"time":29,"label":"Card shuffle","hue":0.13,"geometry":"S CURVE","accent":""},{"time":69.44,"label":"Illusion","hue":0.53,"geometry":"CHICANE","accent":""},{"time":116.37,"label":"Grand reveal","hue":0.91,"geometry":"DOUBLE BEND","accent":""},{"time":173.78,"label":"Final trick","hue":0.78,"geometry":"BANKED DESCENT","accent":""},{"time":223.2,"label":"Closing illusion","hue":0.53,"geometry":"WAVE RUN","accent":""},{"time":239.18,"label":"Exit","hue":0.78,"geometry":"LONG DESCENT","accent":""}],
	10: [{"time":0,"label":"Enchantment","hue":0.73,"geometry":"","accent":""},{"time":18.52,"label":"Spiral","hue":0.83,"geometry":"CAMBER WAVE","accent":""},{"time":54.46,"label":"Spell break","hue":0.46,"geometry":"DOUBLE BEND","accent":""},{"time":83.42,"label":"Mystic sweep","hue":0.6,"geometry":"BANKED BOWL","accent":""},{"time":112.87,"hook_variant":1,"label":"Enchantment returns","hue":0.73,"geometry":"S CURVE","accent":""},{"time":139.33,"label":"Hypnotic turn","hue":0.83,"geometry":"WAVE RUN","accent":""},{"time":177.77,"label":"Second spell","hue":0.46,"geometry":"CHICANE","accent":""},{"time":206.23,"label":"Mystic passage","hue":0.6,"geometry":"BANKED TURN","accent":""},{"time":235.18,"hook_variant":1,"label":"Final enchantment","hue":0.73,"geometry":"DESCENDING SWEEP","accent":""},{"time":282.61,"label":"Release","hue":0.46,"geometry":"WIDE BASIN","accent":""},{"time":304.08,"label":"Exit","hue":0.73,"geometry":"LONG DESCENT","accent":""}],
	11: [{"time":0,"label":"Warmup","hue":0.01,"geometry":"","accent":"","checkpoint":false},{"time":21.55,"label":"Ignition","hue":0.06,"geometry":"BANKED DESCENT","accent":"","checkpoint":false},{"time":50.16,"label":"Flame hook","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":true},{"time":60.88,"label":"Fire break","hue":0.98,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":88.98,"label":"Flame return","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":true},{"time":112.48,"label":"Heat wave","hue":0.06,"geometry":"WAVE RUN","accent":"","checkpoint":false},{"time":141.08,"label":"Final flame hook","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":true},{"time":163.56,"label":"Ember sweep","hue":0.98,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":193.7,"label":"Embers","hue":0.08,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	12: [{"time":0,"label":"Weather report","hue":0.63,"geometry":"","accent":"","checkpoint":false},{"time":11.33,"label":"Cloud gathering","hue":0.56,"geometry":"","accent":"","checkpoint":false},{"time":24.1,"label":"Storm arrival","hue":0.78,"geometry":"BANKED DESCENT","accent":"","checkpoint":false},{"time":46.07,"label":"Rain surge","hue":0.88,"geometry":"WAVE RUN","accent":"","checkpoint":false},{"time":72.63,"label":"Rain hook candidate","hue":0.53,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":97.11,"label":"Percussive strike","hue":0.68,"geometry":"CAMBER WAVE","accent":"lightning","checkpoint":false},{"time":115.03,"label":"Storm passage","hue":0.56,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":137,"label":"Rain hook return","hue":0.53,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":156.41,"label":"Storm bank","hue":0.88,"geometry":"360 BANK","accent":"","checkpoint":false},{"time":179.4,"label":"Cloud break","hue":0.78,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":211.07,"label":"Rain hook candidate","hue":0.53,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":221.33,"label":"Percussive strike","hue":0.68,"geometry":"CAMBER WAVE","accent":"lightning","checkpoint":false},{"time":249.89,"label":"Final downpour","hue":0.78,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":281.57,"label":"Storm finale","hue":0.53,"geometry":"BANKED TURN","accent":"","checkpoint":false},{"time":310.17,"label":"Clearing skies","hue":0.6,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	13: [{"time":0,"label":"Sunrise","hue":0.1,"geometry":"","accent":"","checkpoint":false},{"time":13.37,"label":"Ascent","hue":0.15,"geometry":"HILLS","accent":"","checkpoint":false},{"time":26.66,"label":"Brass sweep","hue":0.35,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":40.45,"label":"Brass refrain candidate","hue":0.49,"geometry":"CREST RUN","accent":"","checkpoint":true},{"time":54.24,"label":"Higher groove","hue":0.12,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":84.38,"label":"Open horizon","hue":0.15,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":108.9,"label":"Brass refrain return","hue":0.49,"geometry":"CREST RUN","accent":"","checkpoint":true},{"time":130.87,"label":"Summit drive","hue":0.35,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":156.41,"label":"Summit","hue":0.15,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	14: [{"time":0,"label":"Concert entrance","hue":0.77,"geometry":"","accent":"","checkpoint":false},{"time":4.18,"label":"Guitar launch","hue":0.01,"geometry":"BANKED DESCENT","accent":"","checkpoint":false},{"time":23.08,"label":"Stage sweep","hue":0.1,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":43,"label":"Crowd hook candidate","hue":0.95,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":62.93,"label":"Guitar break","hue":0.77,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":73.14,"label":"Stage turn","hue":0.01,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":106.35,"label":"Crowd hook return","hue":0.95,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":126.27,"label":"Encore","hue":0.77,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":136.49,"label":"Final crowd hook","hue":0.95,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":155.9,"label":"Closing stage","hue":0.1,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	15: [{"time":0,"label":"Piano opening","hue":0.58,"geometry":"WIDE BASIN","accent":"","checkpoint":false},{"time":16,"label":"Piano build","hue":0.64,"geometry":"CREST RUN","accent":"","checkpoint":false},{"time":32,"label":"Rocket ignition","hue":0.79,"geometry":"LONG DESCENT","accent":"comet","checkpoint":false},{"time":52,"label":"Rocket hook candidate","hue":0.93,"geometry":"GRAND TURN","accent":"comet","checkpoint":true},{"time":68,"label":"Orbital sweep","hue":0.58,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":90,"label":"Rocket boost candidate","hue":0.79,"geometry":"DESCENDING SWEEP","accent":"comet","checkpoint":true},{"time":102,"label":"Comet passage","hue":0.12,"geometry":"DOUBLE BEND","accent":"comet","checkpoint":false},{"time":120,"label":"Orbital run","hue":0.93,"geometry":"WAVE RUN","accent":"","checkpoint":false},{"time":134,"label":"Piano and guitar passage","hue":0.58,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":148,"label":"Rocket return candidate","hue":0.79,"geometry":"LONG DESCENT","accent":"comet","checkpoint":true},{"time":166,"label":"Final drive","hue":0.12,"geometry":"GRAND TURN","accent":"comet","checkpoint":false},{"time":190,"label":"Piano cooldown","hue":0.58,"geometry":"WIDE BASIN","accent":"","checkpoint":false},{"time":208,"label":"Arrival","hue":0.64,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	16: [{"time":0,"label":"Guitar opening","hue":0.64,"geometry":"WIDE BASIN","accent":"","checkpoint":false},{"time":28,"label":"Voltage rising","hue":0.58,"geometry":"CAMBER WAVE","accent":"","checkpoint":false},{"time":52,"label":"Rhythm surge","hue":0.15,"geometry":"BANKED DESCENT","accent":"lightning","checkpoint":false},{"time":65.0,"label":"First voltage hook candidate","hue":0.08,"geometry":"WIDE SLALOM","accent":"lightning","checkpoint":false},{"time":106,"label":"Electric passage","hue":0.64,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":118,"label":"Power hook candidate","hue":0.08,"geometry":"WIDE SLALOM","accent":"lightning","checkpoint":false},{"time":150,"label":"Voltage break","hue":0.15,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":164,"label":"Voltage riff candidate","hue":0.08,"geometry":"WIDE SLALOM","accent":"lightning","checkpoint":true},{"time":175.0,"label":"Electric passage","hue":0.58,"geometry":"","accent":"","checkpoint":false},{"time":178,"label":"Guitar drive","hue":0.64,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":206,"label":"Final voltage hook candidate","hue":0.08,"geometry":"WIDE SLALOM","accent":"lightning","checkpoint":false},{"time":222,"label":"Electric finale","hue":0.15,"geometry":"GRAND TURN","accent":"lightning","checkpoint":false},{"time":224.0,"label":"Voltage riff candidate","hue":0.08,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":236.0,"label":"Electric passage","hue":0.15,"geometry":"","accent":"","checkpoint":false},{"time":250,"label":"Storm peak","hue":0.58,"geometry":"BANKED DESCENT","accent":"lightning","checkpoint":false},{"time":282,"label":"Afterglow","hue":0.64,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	17: [{"time":0,"label":"Royal entrance","hue":0.1,"geometry":"WIDE BASIN","accent":"","checkpoint":false},{"time":14,"label":"Stage entrance","hue":0.14,"geometry":"TURN","accent":"","checkpoint":false},{"time":26,"label":"Royal buildup","hue":0.94,"geometry":"BANKED TURN","accent":"","checkpoint":false},{"time":46.75,"label":"Coronation hook candidate","hue":0.1,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":58,"label":"Piano passage","hue":0.94,"geometry":"CHICANE","accent":"wave","checkpoint":false},{"time":70,"label":"Royal roll","hue":0.78,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":81.5,"label":"Recurring passage candidate","hue":0.1,"geometry":"GRAND TURN","accent":"","checkpoint":true},{"time":89.5,"label":"Instrumental continuation","hue":0.1,"geometry":"","accent":"","checkpoint":false},{"time":100,"label":"Piano turn","hue":0.94,"geometry":"DOUBLE BEND","accent":"wave","checkpoint":false},{"time":106,"label":"Recurring passage candidate","hue":0.1,"geometry":"GRAND TURN","accent":"","checkpoint":true},{"time":114,"label":"Medley drive","hue":0.14,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":126,"label":"Crown return candidate","hue":0.1,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":138,"label":"Encore","hue":0.78,"geometry":"CREST RUN","accent":"","checkpoint":false},{"time":150,"label":"Crown finale","hue":0.14,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":154.5,"label":"Recurring passage candidate","hue":0.1,"geometry":"GRAND TURN","accent":"","checkpoint":true},{"time":162.5,"label":"Instrumental continuation","hue":0.14,"geometry":"","accent":"","checkpoint":false},{"time":182,"label":"Final bow","hue":0.94,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	18: [{"time":0,"label":"Engine ignition","hue":0.99,"geometry":"LONG DESCENT","accent":"","checkpoint":false},{"time":16,"label":"Launch","hue":0.06,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":36,"label":"Redline hook candidate","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":false},{"time":48,"label":"High gear","hue":0.99,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":64.5,"label":"Recurring passage candidate","hue":0.12,"geometry":"LONG DESCENT","accent":"","checkpoint":true},{"time":76.5,"label":"Instrumental continuation","hue":0.06,"geometry":"","accent":"","checkpoint":false},{"time":86,"label":"Redline return candidate","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":false},{"time":104,"label":"High gear sweep","hue":0.99,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":126,"label":"Recurring passage candidate","hue":0.12,"geometry":"LONG DESCENT","accent":"","checkpoint":true},{"time":138,"label":"Instrumental continuation","hue":0.06,"geometry":"","accent":"","checkpoint":false},{"time":148.0,"label":"Pit-lane break","hue":0.55,"geometry":"WIDE BASIN","accent":"","checkpoint":false},{"time":172.75,"label":"Restart build","hue":0.99,"geometry":"LONG DESCENT","accent":"","checkpoint":false},{"time":184,"label":"Restart hook candidate","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":false},{"time":256,"label":"Final heartbeat","hue":0.06,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":274,"label":"Finish","hue":0.55,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	19: [{"time":0,"label":"Piano entrance","hue":0.01,"geometry":"","accent":"","checkpoint":false},{"time":12.35,"label":"Fireball drop","hue":0.06,"geometry":"DESCENDING SWEEP","accent":"meteor","checkpoint":false},{"time":31.76,"label":"Piano hook candidate","hue":0.12,"geometry":"CHICANE","accent":"","checkpoint":true},{"time":48.62,"label":"Meteor rush","hue":0.98,"geometry":"WIDE SLALOM","accent":"meteor","checkpoint":false},{"time":63.95,"label":"Piano break","hue":0.05,"geometry":"BANKED DESCENT","accent":"","checkpoint":false},{"time":81.32,"label":"Piano hook return","hue":0.12,"geometry":"CHICANE","accent":"","checkpoint":true},{"time":101.75,"label":"Fireball rush","hue":0.98,"geometry":"DOUBLE BEND","accent":"meteor","checkpoint":false},{"time":114.52,"label":"Piano finale","hue":0.06,"geometry":"BANKED TURN","accent":"","checkpoint":false},{"time":130.87,"label":"Final fireball","hue":0.05,"geometry":"DESCENDING SWEEP","accent":"meteor","checkpoint":false}],
	20: [{"fraction":0,"label":"Disco entrance","hue":0.13,"geometry":"","accent":""},{"fraction":0.18,"label":"Dance floor","hue":0.91,"geometry":"WAVE RUN","accent":""},{"fraction":0.39,"label":"Rhythm change","hue":0.52,"geometry":"S CURVE","accent":""},{"fraction":0.61,"label":"Disco roll","hue":0.78,"geometry":"360 BANK","accent":""},{"fraction":0.82,"label":"Final dance","hue":0.13,"geometry":"WIDE SLALOM","accent":""},{"fraction":0.94,"label":"Closing lights","hue":0.91,"geometry":"LONG DESCENT","accent":""}],
	21: [{"time":0,"label":"Marquee entrance","hue":0.1,"geometry":"","accent":"","checkpoint":false},{"time":6.73,"label":"Strip lights","hue":0.95,"geometry":"BANKED TURN","accent":"","checkpoint":false},{"time":28.7,"label":"Showtime hook","hue":0.48,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":49.64,"label":"Neon jackpot","hue":0.08,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":60.37,"label":"Showtime return","hue":0.48,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":73.65,"label":"Marquee sweep","hue":0.1,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":84.0,"label":"Stage break","hue":0.95,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":108.39,"label":"Final showtime hook","hue":0.48,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":128.82,"label":"Closing sign","hue":0.1,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":139.55,"label":"Exit","hue":0.95,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	22: [{"time":0,"label":"Pulse check","hue":0.36,"geometry":"","accent":"","checkpoint":false},{"time":12.86,"label":"Guitar build","hue":0.52,"geometry":"BANKED TURN","accent":"","checkpoint":false},{"time":25.12,"label":"Life line hook candidate","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":true},{"time":52.2,"label":"Recovery lane","hue":0.92,"geometry":"WIDE BASIN","accent":"","checkpoint":false},{"time":73.65,"label":"Guitar lift","hue":0.52,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":88.47,"label":"Life line return","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":true},{"time":105.33,"label":"Stage drive","hue":0.36,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":135.47,"label":"Guitar break","hue":0.92,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":151.81,"label":"Recovery passage","hue":0.52,"geometry":"BANKED DESCENT","accent":"","checkpoint":false},{"time":173.27,"label":"Final drive","hue":0.36,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":194.72,"label":"Life line candidate","hue":0.12,"geometry":"CREST RUN","accent":"","checkpoint":true},{"time":220.26,"label":"Safe arrival","hue":0.52,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	23: [{"time":0,"label":"Amplifiers on","hue":0.83,"geometry":"","accent":"","checkpoint":false},{"time":4.5,"label":"Bass launch","hue":0.96,"geometry":"WAVE RUN","accent":"wave","checkpoint":false},{"time":28.7,"label":"Crowd hook candidate","hue":0.1,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":53.73,"label":"Bass passage","hue":0.61,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":76.72,"label":"Crowd hook return","hue":0.1,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":97.66,"label":"Speaker wall","hue":0.83,"geometry":"BANKED BOWL","accent":"","checkpoint":false},{"time":122.18,"label":"Guitar build","hue":0.96,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":134.95,"label":"Solo break","hue":0.61,"geometry":"360 BANK","accent":"","checkpoint":false},{"time":165.6,"label":"Amplifier sweep","hue":0.83,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":180.42,"label":"Crowd hook candidate","hue":0.1,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":203.41,"label":"Bass break","hue":0.96,"geometry":"BANKED DESCENT","accent":"wave","checkpoint":false},{"time":230.48,"label":"Encore","hue":0.61,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":262.15,"label":"Final crowd hook candidate","hue":0.1,"geometry":"WIDE SLALOM","accent":"","checkpoint":true},{"time":282.59,"label":"Closing lights","hue":0.83,"geometry":"LONG DESCENT","accent":"","checkpoint":false}],
	24: [{"time":0,"label":"Opening call","hue":0.02,"geometry":"LONG DESCENT","accent":"","checkpoint":false},{"time":8,"label":"Response","hue":0.11,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":30,"label":"Call hook candidate","hue":0.02,"geometry":"WIDE SLALOM","accent":"","checkpoint":false},{"time":50,"label":"Rhythm contrast","hue":0.57,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":60.5,"label":"Recurring passage candidate","hue":0.02,"geometry":"CHICANE","accent":"","checkpoint":true},{"time":68.5,"label":"Instrumental continuation","hue":0.11,"geometry":"","accent":"","checkpoint":false},{"time":74,"label":"Call hook candidate","hue":0.02,"geometry":"WIDE SLALOM","accent":"","checkpoint":false},{"time":94,"label":"Break passage","hue":0.57,"geometry":"BANKED DESCENT","accent":"","checkpoint":false},{"time":104.5,"label":"Recurring passage candidate","hue":0.02,"geometry":"CHICANE","accent":"","checkpoint":true},{"time":112.5,"label":"Instrumental continuation","hue":0.57,"geometry":"","accent":"","checkpoint":false},{"time":118,"label":"Final call candidate","hue":0.02,"geometry":"WIDE SLALOM","accent":"","checkpoint":false},{"time":138,"label":"Rhythm contrast","hue":0.11,"geometry":"CHICANE","accent":"","checkpoint":false},{"time":150,"label":"Final response","hue":0.57,"geometry":"GRAND TURN","accent":"","checkpoint":false},{"time":162,"label":"Reprise","hue":0.02,"geometry":"DOUBLE BEND","accent":"","checkpoint":false},{"time":180,"label":"Release","hue":0.11,"geometry":"DESCENDING SWEEP","accent":"","checkpoint":false},{"time":192,"label":"Exit","hue":0.57,"geometry":"LONG DESCENT","accent":"","checkpoint":false}]
}

# Candidate chorus/hook entries; measured transition candidates still require listening verification.
const CHORUS_CUES := {6:[2,4],7:[],8:[1,3,4],9:[4,5],10:[2,4,6,8],11:[1,3],12:[2,4,5],13:[2,4],14:[1,3,4],15:[1,3,4],16:[2,4],17:[1,4,5],18:[2,4],19:[1,3],20:[1,3,4],21:[1,3,4],22:[1,3,4],23:[1,3,4],24:[1,3,5,7]}

const VALID_GEOMETRY := ["", "WIDE BASIN","TURN","BANKED TURN","LONG DESCENT","HILLS","S CURVE","CHICANE","CAMBER WAVE","BANKED DESCENT","GRAND TURN","DESCENDING SWEEP","DOUBLE BEND","WAVE RUN","CREST RUN","WIDE SLALOM","BANKED BOWL","360 BANK"]
const VALID_ACCENTS := ["","lightning","meteor","comet","wave"]
const SongReactivity = preload("res://scripts/song_reactivity.gd")

# Reject invalid charts as a unit rather than creating a partial arrangement.
# Unsorted valid entries are supported; identical times would be ambiguous.
static func valid_custom_chart(candidate: Array, duration: float) -> bool:
	if candidate.is_empty() or not is_finite(duration) or duration <= 0.0:
		return false
	var seen: Dictionary = {}
	for item in candidate:
		if not item is Dictionary or not item.has("time") or not (item["time"] is float or item["time"] is int):
			return false
		var seconds := float(item["time"])
		if not is_finite(seconds) or seconds < 0.0 or seconds > duration or seen.has(seconds):
			return false
		seen[seconds] = true
		var hue: Variant = item.get("hue",0.6)
		if not (hue is float or hue is int) or not is_finite(float(hue)):
			return false
		if not item.get("label","MUSICAL CUE") is String or not item.get("geometry","") is String or not item.get("accent","") is String:
			return false
		if not item.get("geometry","") in VALID_GEOMETRY or not item.get("accent","") in VALID_ACCENTS:
			return false
		if item.has("set_piece") and (not item["set_piece"] is String or not item["set_piece"] in ["LOOP ROUTE","CORKSCREW TUNNEL","HALFPIPE","STACKED ROUTES","SPLIT ROUTE","360 BANK","GRAND TURN","DESCENDING SWEEP","BANKED BOWL","WAVE RUN","CREST RUN","HILLS","BANKED TURN"]):
			return false
		if item.has("gesture") and (not item["gesture"] is String or not SongReactivity.GESTURES.has(item["gesture"])):
			return false
		if item.has("grade_keys"):
			if not item["grade_keys"] is Array or item["grade_keys"].size() < 2 or item["grade_keys"].size() > 128:
				return false
			for value: Variant in item["grade_keys"]:
				if not (value is int or value is float) or not is_finite(float(value)) or absf(float(value)) > 0.25:
					return false
		if item.has("checkpoint") and not item["checkpoint"] is bool:
			return false
		if item.has("hook_variant"):
			var variant: Variant = item["hook_variant"]
			if not (variant is int or variant is float) or not float(variant) in [0.0,1.0]:
				return false
	return true

# A separate, master-bound effects track never adds terrain seams or
# changes checkpoint positions. Times are seconds from the recording start.
static func valid_visual_events(events: Array, duration: float) -> bool:
	var previous := -3.0
	for item: Variant in events:
		if not item is Dictionary or str(item.get("effect",""))!="lightning":
			return false
		var at: Variant = item.get("time",-1.0)
		var length: Variant = item.get("duration",0.85)
		if not (at is float or at is int) or not (length is float or length is int):
			return false
		if not is_finite(float(at)) or not is_finite(float(length)) or float(at)<0.0 or float(at)>=duration or float(at)-previous<1.5 or float(length)<0.25 or float(length)>1.2:
			return false
		if not int(item.get("side",1)) in [-1,1]:
			return false
		previous = float(at)
	return true

static func attach_visual_events(cues: Array[Dictionary], events: Array, duration: float, pre_roll: float) -> bool:
	if cues.is_empty() or not valid_visual_events(events,duration):
		return false
	var shifted: Array[Dictionary] = []
	for event: Dictionary in events:
		var copy := event.duplicate(true)
		copy["time"] = float(copy["time"])+pre_roll
		shifted.append(copy)
	# Store in existing archived cue array so replays restore exact effects.
	cues[0]["visual_events"] = shifted
	return true

static func resolve(mode: int, stem: String, duration: float, pre_roll: float, master_matches: bool = true) -> Array[Dictionary]:
	var raw: Array = CHARTS.get(mode, [])
	if mode >= 25 and mode <= 27:
		var entry := SongLevel.metadata_for(mode-6)
		var colors: Array = entry.get("hues",[0.6])
		for i in range(7):
			raw.append({"fraction":float([0.0,0.10,0.27,0.43,0.60,0.77,0.91][i]),"label":"Provisional stage %02d" % (i+1),"hue":colors[i%colors.size()],"checkpoint":false})
	var custom := false
	# Optional manually measured cue chart, in seconds from the audio start.
	# Use user:// for local masters; project JSON must be included in exports.
	for path in ["user://"+stem+".cues.json", "res://audio/levels/"+stem+".cues.json"]:
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.get("cues",[]) is Array and not parsed.get("cues",[]).is_empty():
			var candidate: Array = parsed["cues"]
			if valid_custom_chart(candidate,duration):
				raw = candidate
				custom = true
				break
	# A different-length local recording must not collapse all later cues
	# onto its endpoint. Preserve relative positions as a provisional chart;
	# a supplied custom chart always retains its exact authored seconds.
	var reference := duration
	if mode >= 6 and mode <= 27:
		reference = float(SongLevel.metadata_for(mode-6).get("preview_seconds",duration))
	var time_scale := 1.0
	if not custom and reference > 0.0 and absf(reference-duration) > maxf(2.0,reference*0.01):
		time_scale = duration/reference
	var cues: Array[Dictionary] = []
	for index in range(raw.size()):
		var item: Dictionary = raw[index]
		var seconds := clampf(float(item["time"])*time_scale if item.has("time") else float(item.get("fraction",0.0))*duration,0.0,duration)
		var cue := {"time":pre_roll+seconds,"label":str(item.get("label","MUSICAL CUE")),"hue":fposmod(float(item.get("hue",0.6)),1.0),"geometry":str(item.get("geometry","")),"accent":str(item.get("accent",""))}
		# Keep authored visual identities for alternate edits, but do not
		# present old master-specific hooks or transient accents as aligned.
		var calibrated := custom or (master_matches and SongLevel.MASTER_SHA256.has(mode) and not mode in [20,25,26,27])
		cue["timing_source"] = "custom" if custom else ("master" if calibrated else "provisional")
		var chorus := bool(item.get("checkpoint",str(cue["label"]).to_lower().contains("chorus") or (not custom and index in CHORUS_CUES.get(mode,[]))))
		if not calibrated and SongLevel.MASTER_SHA256.has(mode) and not mode in [20,25,26,27]:
			chorus = false
			cue["accent"] = ""
			cue["label"] = "Provisional stage %02d" % (index+1)
		cue["checkpoint"] = chorus and seconds > 3.0 and seconds < duration-5.0
		cue["hook_variant"] = int(item.get("hook_variant",0)) if cue["checkpoint"] else 0
		if item.has("set_piece"):
			cue["set_piece"] = item["set_piece"]
		if item.has("gesture"):
			cue["gesture"] = item["gesture"]
		if item.has("grade_keys"):
			cue["grade_keys"] = item["grade_keys"]
		cues.append(cue)
	cues.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["time"]) < float(b["time"]))
	var hues: Array = Preview.track(mode,"hues",[])
	if hues.size()==cues.size():
		for i in range(cues.size()):
			cues[i]["hue"] = float(hues[i])
	if master_matches and SongLevel.MASTER_SHA256.has(mode):
		for path in ["user://"+stem+".visuals.json","res://audio/levels/"+stem+".visuals.json"]:
			if not FileAccess.file_exists(path):
				continue
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary and str(parsed.get("sha256",""))==str(SongLevel.MASTER_SHA256[mode]) and parsed.get("events",null) is Array:
				if attach_visual_events(cues,parsed["events"],duration,pre_roll):
					break
	if master_matches and mode in [12,16]:
		var events: Variant = Preview.track(mode,"visual_events",null)
		if events is Array:
			attach_visual_events(cues,events,duration,pre_roll)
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
