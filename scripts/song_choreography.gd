extends RefCounted
## Arrangement-driven road phrases, separate from the Endless generator.
## Thirteen cue charts contain measured audio transition candidates.
## Tempo estimates guide the gate placement, not a verified beat grid.
const TEMPO := {6:101.0,7:120.0,8:130.3,9:126.0,10:133.0,11:148.4,12:136.9,13:139.7,14:145.8,19:173.9,21:143.9,22:134.3,23:145.5}
const MOTIFS := {
	6:[["WIDE BASIN","LONG DESCENT","TURN"],["CREST RUN","WAVE RUN","BANKED TURN"],["GRAND TURN","BANKED BOWL","CREST RUN"],["DESCENDING SWEEP","HILLS","S CURVE"]],
	7:[["BANKED TURN","WAVE RUN","WIDE SLALOM"],["S CURVE","DOUBLE BEND","CHICANE"],["GRAND TURN","BANKED DESCENT","WAVE RUN"],["WIDE SLALOM","DOUBLE BEND","LONG DESCENT"]],
	9:[["WIDE BASIN","TURN","S CURVE"],["CHICANE","DOUBLE BEND","CAMBER WAVE"],["BANKED TURN","WIDE SLALOM","CHICANE"],["DESCENDING SWEEP","S CURVE","BANKED BOWL"]],
	10:[["CAMBER WAVE","S CURVE","BANKED TURN"],["DOUBLE BEND","BANKED BOWL","WAVE RUN"],["CHICANE","S CURVE","GRAND TURN"],["BANKED DESCENT","DESCENDING SWEEP","CAMBER WAVE"]],
	8:[["GRAND TURN","WAVE RUN","BANKED BOWL"],["WIDE SLALOM","DOUBLE BEND","CHICANE"],["BANKED DESCENT","GRAND TURN","CREST RUN"]],
	11:[["BANKED DESCENT","CREST RUN","HILLS"],["DESCENDING SWEEP","CHICANE","BANKED TURN"],["WAVE RUN","DOUBLE BEND","CREST RUN"]],
	12:[["CAMBER WAVE","BANKED DESCENT","WAVE RUN"],["WIDE SLALOM","BANKED BOWL","CHICANE"],["DESCENDING SWEEP","DOUBLE BEND","CAMBER WAVE"]],
	13:[["HILLS","CREST RUN","BANKED TURN"],["GRAND TURN","CREST RUN","WAVE RUN"],["BANKED BOWL","DESCENDING SWEEP","HILLS"]],
	14:[["BANKED DESCENT","GRAND TURN","DOUBLE BEND"],["WIDE SLALOM","CHICANE","BANKED TURN"],["CREST RUN","DESCENDING SWEEP","WAVE RUN"]],
	19:[["DESCENDING SWEEP","CREST RUN","BANKED DESCENT"],["CHICANE","DOUBLE BEND","WIDE SLALOM"],["BANKED TURN","WAVE RUN","GRAND TURN"]],
	21:[["WIDE SLALOM","S CURVE","BANKED TURN"],["GRAND TURN","DOUBLE BEND","CHICANE"],["BANKED BOWL","DESCENDING SWEEP","WAVE RUN"]],
	22:[["CREST RUN","BANKED TURN","WIDE BASIN"],["BANKED BOWL","WAVE RUN","HILLS"],["GRAND TURN","DOUBLE BEND","BANKED DESCENT"]],
	23:[["WAVE RUN","CAMBER WAVE","BANKED DESCENT"],["WIDE SLALOM","CHICANE","DOUBLE BEND"],["BANKED BOWL","DESCENDING SWEEP","GRAND TURN"]]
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
		var count := maxi(1,ceili(span/(3.8 if mode == 6 else 3.5)))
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
				kind = str(phrase[posmod(sub+int(sub/3),phrase.size())])
				if sub%4 == 3 and not route.is_empty():
					kind = str(route[posmod(phase*7+sub*3,route.size())])
			if sub > 0 and kind == "360 BANK":
				kind = "BANKED BOWL"
			if sub > 0 and not sections.is_empty() and kind == str(sections[-1]["kind"]):
				var alternate: Array[String] = ["WAVE RUN","DOUBLE BEND","BANKED DESCENT","CREST RUN","CHICANE"]
				kind = alternate[posmod(mode+phase*3+sub,alternate.size())]
			if sub == 0 and not str(cue.get("geometry","")).is_empty():
				kind = str(cue["geometry"])
			if finish <= intro or start < 1.8:
				kind = "WIDE BASIN" if mode == 6 else "LONG DESCENT"
			if phase == anchors.size()-2 and sub == count-1:
				kind = "LONG DESCENT"
			sections.append({"start":start,"end":finish,"kind":kind,"phase":phase,"sub":sub,"cue_accent":str(cue.get("accent","")) if sub == 0 else "", "chorus":bool(cue.get("checkpoint",false)), "checkpoint":sub == 0 and bool(cue.get("checkpoint",false))})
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

static func challenge(mode: int, phase: int, sub: int, chorus: bool) -> String:
	var patterns: Array[String] = ["slalom","gate","offset","pillars","gate","weave"]
	match mode:
		6: patterns.assign(["orbit","pillars","slalom","gate","orbit","weave"])
		7: patterns.assign(["weave","gate","slalom","offset","weave","pillars"])
		9: patterns.assign(["gate","offset","pillars","gate","weave","slalom"])
		10: patterns.assign(["offset","weave","gate","pillars","slalom","gate"])
		11,19: patterns.assign(["pillars","offset","slalom","gate","pillars","weave"])
		12,16: patterns.assign(["weave","pillars","gate","slalom","offset","gate"])
		13,22: patterns.assign(["orbit","slalom","gate","weave","pillars","offset"])
		14,23: patterns.assign(["pillars","gate","offset","weave","gate","slalom"])
		15,18: patterns.assign(["slalom","offset","gate","orbit","weave","gate"])
		20,21: patterns.assign(["weave","slalom","gate","offset","pillars","gate"])
		24: patterns.assign(["offset","gate","weave","gate","slalom","pillars"])
	return patterns[posmod(sub+phase*2+(2 if chorus else 0),patterns.size())]

static func obstacle_shape(mode: int, index: int) -> int:
	var pool: Array[int] = [10,11,12,13,3,8,9]
	match mode:
		6: pool.assign([3,10,12,8])
		7: pool.assign([8,11,13,1])
		9: pool.assign([11,12,3,13])
		10: pool.assign([12,10,13,3])
		11,19: pool.assign([10,3,9,12])
		14,23: pool.assign([11,13,8,10])
	return pool[posmod(index,pool.size())]
