extends RefCounted
## The Las Vegas approach dives immediately, then carries the rider into
## the strip. Geometry and speed share the normal recording clock.
const MODE := 21
const KIND := "VEGAS STRIP DROP"
const PEAK := 4.70
const JOIN := 6.73
const SETTLE := 10.75

static func _pitch(at: float) -> float:
	var steep := lerpf(-0.39,-1.04,smoothstep(0.0,0.70,at))
	return steep*(1.0-smoothstep(1.90,JOIN,at))

static func speed_factor(at: float, ordinary: float) -> float:
	if at < 0.0 or at >= SETTLE:
		return ordinary
	if at < PEAK:
		return lerpf(0.55,2.04,smoothstep(0.0,PEAK,at))
	if at < JOIN:
		return lerpf(2.04,1.91,smoothstep(PEAK,JOIN,at))
	return lerpf(1.91,ordinary,smoothstep(JOIN,SETTLE,at))

static func apply_sections(sections: Array[Dictionary], duration: float, pre: float) -> void:
	var join := pre+JOIN
	if sections.is_empty() or duration <= join:
		return
	for section: Dictionary in sections:
		if float(section["start"]) >= join:
			break
		if bool(section.get("checkpoint",false)) or section.has("campaign_ride"):
			return
	var start := sections[0].duplicate()
	start.merge({"start": 0.0,"end": join,"kind": KIND,"label": "Strip Drop","cue_accent": "","checkpoint": false},true)
	start.erase("set_piece")
	var updated: Array[Dictionary] = [start]
	for section: Dictionary in sections:
		var a := float(section["start"])
		if float(section["end"]) <= join+0.0001:
			continue
		if a < join-0.0001:
			var resume := section.duplicate()
			resume.merge({"start": join,"checkpoint": false,"cue_accent": ""},true)
			resume.erase("set_piece")
			updated.append(resume)
		else:
			updated.append(section)
	sections.assign(updated)

static func points(base: Basis, start: float, step: float, count: int, sample_time: Callable, pre: float) -> Array[Transform3D]:
	var samples: Array[Transform3D] = []
	var position := Vector3.ZERO
	for i in range(count+1):
		var at := float(sample_time.call(start + float(i)*step))-pre
		var basis := base.rotated(base.x,_pitch(at)).orthonormalized()
		samples.append(Transform3D(basis,position))
		if i<count:
			var midpoint := float(sample_time.call(start+(float(i)+0.5)*step))-pre
			position += (-base.z).rotated(base.x,_pitch(midpoint))*step
	return samples
