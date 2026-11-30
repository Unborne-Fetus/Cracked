extends RefCounted
## Arrangement-driven road phrases, separate from the Endless generator.
## The first four cue charts contain measured audio transition candidates.
## Tempo estimates guide the gate placement, not a verified beat grid.
const TEMPO := {6:101.0,7:120.0,9:126.0,10:133.0}
const MOTIFS := {
	6:[["WIDE BASIN","LONG DESCENT","TURN"],["CREST RUN","WAVE RUN","BANKED TURN"],["GRAND TURN","BANKED BOWL","CREST RUN"],["DESCENDING SWEEP","HILLS","S CURVE"]],
	7:[["BANKED TURN","WAVE RUN","WIDE SLALOM"],["S CURVE","DOUBLE BEND","CHICANE"],["GRAND TURN","BANKED DESCENT","WAVE RUN"],["WIDE SLALOM","DOUBLE BEND","LONG DESCENT"]],
	9:[["WIDE BASIN","TURN","S CURVE"],["CHICANE","DOUBLE BEND","CAMBER WAVE"],["BANKED TURN","WIDE SLALOM","CHICANE"],["DESCENDING SWEEP","S CURVE","BANKED BOWL"]],
	10:[["CAMBER WAVE","S CURVE","BANKED TURN"],["DOUBLE BEND","BANKED BOWL","WAVE RUN"],["CHICANE","S CURVE","GRAND TURN"],["BANKED DESCENT","DESCENDING SWEEP","CAMBER WAVE"]]
}

static func build(mode: int, duration: float, intro: float, cues: Array, route: Array) -> Array[Dictionary]:
	var anchors := PackedFloat64Array([0.0])
	for cue: Dictionary in cues:
		var t := float(cue.get("time",0.0))
		if t > anchors[-1]+0.06 and t < duration-0.06:
			anchors.append(t)
	anchors.append(duration)
	var sections: Array[Dictionary] = []
	var patterns: Array = MOTIFS.get(mode,[])
	for phase in range(anchors.size()-1):
		var begin := anchors[phase]
		var end := anchors[phase+1]
		var span := end-begin
		var count := maxi(1,ceili(span/(4.6 if mode == 6 else 4.0)))
		var cue: Dictionary = {}
		for item: Dictionary in cues:
			if absf(float(item.get("time",0.0))-begin) < 0.06:
				cue = item
				break
		for sub in range(count):
			var start := lerpf(begin,end,float(sub)/float(count))
			var finish := lerpf(begin,end,float(sub+1)/float(count))
			var kind := str(route[posmod(phase*3+sub,route.size())]) if not route.is_empty() else "LONG DESCENT"
			if not patterns.is_empty():
				var phrase: Array = patterns[posmod(phase,patterns.size())]
				kind = str(phrase[posmod(sub,phrase.size())])
			if sub == 0 and not str(cue.get("geometry","")).is_empty():
				kind = str(cue["geometry"])
			if finish <= intro or start < 1.8:
				kind = "WIDE BASIN" if mode == 6 else "LONG DESCENT"
			if phase == anchors.size()-2 and sub == count-1:
				kind = "LONG DESCENT"
			sections.append({"start":start,"end":finish,"kind":kind,"phase":phase,"sub":sub,"cue_accent":str(cue.get("accent","")) if sub == 0 else ""})
	return sections

static func gate_time(mode: int, section: Dictionary, cues: Array) -> float:
	var start := float(section["start"])
	var finish := float(section["end"])
	var target := lerpf(start,finish,0.52)
	var bpm := float(TEMPO.get(mode,0.0))
	if bpm > 0.0:
		var anchor := start
		for cue: Dictionary in cues:
			var t := float(cue.get("time",0.0))
			if t <= start+0.001:
				anchor = t
			else:
				break
		var beat := 60.0/bpm
		target = anchor+roundf((target-anchor)/beat)*beat
	return clampf(target,lerpf(start,finish,0.35),lerpf(start,finish,0.65))

static func lane_for(mode: int, phase: int, sub: int, index: int, offset: float) -> float:
	var pattern: Array[float] = [-1.0,0.0,1.0,0.0]
	match mode:
		6: pattern.assign([0.0,-0.85,0.0,0.85])
		7: pattern.assign([-0.9,-0.35,0.35,0.9,0.35,-0.35])
		9: pattern.assign([0.0,-1.0,1.0,0.0,1.0,-1.0])
		10: pattern.assign([-1.0,0.0,1.0,0.0,1.0,0.0,-1.0,0.0])
		20: pattern.assign([-1.0,0.0,1.0])
		21: pattern.assign([-1.0,0.0,1.0,0.0])
		24: pattern.assign([-1.0,-1.0,1.0,1.0,0.0])
	var slot := sub+phase*2 if mode in [6,7,9,10,24] else index
	return pattern[posmod(slot,pattern.size())]*offset
