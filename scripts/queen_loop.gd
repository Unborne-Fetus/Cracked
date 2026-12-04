extends RefCounted
## Recording-local landmark for the studio master. Editable independently of
## the verified opening-light sequence; the pacing clock remains untouched.
const Opening = preload("res://scripts/queen_opening.gd")
const KIND := "QUEEN VERTICAL LOOP"
const ENTRY := 38.72
const EXIT := 42.65

static func apply_sections(sections: Array[Dictionary], duration: float, pre: float) -> void:
	var scale := Opening.scale(duration,pre)
	var start := maxf(Opening.end_time(duration,pre),pre + ENTRY * scale)
	var finish := minf(duration,pre + EXIT * scale)
	if finish - start < 2.5 * scale:
		return
	var updated: Array[Dictionary] = []
	var inserted := false
	for section: Dictionary in sections:
		var a := float(section["start"])
		var b := float(section["end"])
		if b <= start or a >= finish:
			updated.append(section)
			continue
		# Never erase a checkpoint if an authored/custom cue moves across it.
		if bool(section.get("checkpoint",false)) and a >= start:
			return
		if a < start - 0.0001:
			var approach := section.duplicate()
			approach["end"] = start
			updated.append(approach)
		if not inserted:
			var loop := section.duplicate()
			loop.merge({"start": start,"end": finish,"checkpoint": false,"kind": KIND,"cue_accent": "","label": "Gravity Loop"},true)
			loop.erase("set_piece")
			updated.append(loop)
			inserted = true
		if b > finish + 0.0001:
			var exit := section.duplicate()
			exit.merge({"start": finish,"checkpoint": false,"cue_accent": ""},true)
			exit.erase("set_piece")
			updated.append(exit)
	if inserted:
		sections.assign(updated)
