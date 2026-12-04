extends RefCounted
## The chant gets a literal vertical road. Times are relative to the
## matched recording; world distance comes from the common music clock.
const Opening = preload("res://scripts/queen_opening.gd")
const START := 119.61
const CREST := 131.73
const FINISH := 139.0
const WALL := "QUEEN VERTICAL ASCENT"
const DROP := "QUEEN FREEFALL HILL"
const ENTRY_EASE := 0.13
const LIP_EASE := 0.052
const LIP_PITCH := 0.14 # radians; near horizontal at the vocal cue
const CREST_EASE := 0.102
const EXIT_EASE := 0.24
const DROP_FACE := -0.87 # about 50 degrees below horizontal

static func is_section(kind: String) -> bool:
	return kind == WALL or kind == DROP

static func window(duration: float, pre: float) -> Vector3:
	var scale := Opening.scale(duration,pre)
	return Vector3(pre+START*scale,pre+CREST*scale,pre+FINISH*scale)

static func _replace(sections: Array[Dictionary], start: float, finish: float, kind: String, title: String) -> void:
	var updated: Array[Dictionary] = []
	var inserted := false
	for section: Dictionary in sections:
		var a := float(section["start"])
		var b := float(section["end"])
		if b <= start or a >= finish:
			updated.append(section)
			continue
		if a < start:
			var approach := section.duplicate()
			approach["end"] = start
			updated.append(approach)
		if not inserted:
			var staged := section.duplicate()
			staged.merge({"start": start,"end": finish,"checkpoint": false,"kind": kind,"cue_accent": "","label": title},true)
			staged.erase("set_piece")
			updated.append(staged)
			inserted = true
		if b > finish:
			var resume := section.duplicate()
			resume.merge({"start": finish,"checkpoint": false,"cue_accent": ""},true)
			resume.erase("set_piece")
			updated.append(resume)
	if inserted:
		sections.assign(updated)

static func apply_sections(sections: Array[Dictionary], duration: float, pre: float) -> void:
	var bounds := window(duration,pre)
	if bounds.z >= duration:
		return
	# Preserve all campaign checkpoints even if the cue data is retimed.
	for section: Dictionary in sections:
		var at := float(section["start"])
		if at >= bounds.x and at < bounds.z and bool(section.get("checkpoint",false)):
			return
	_replace(sections,bounds.x,bounds.y,WALL,"Vertical Ascent")
	_replace(sections,bounds.y,bounds.z,DROP,"Freefall Hill")

static func _incline(kind: String, u: float, slope: float) -> float:
	if kind == WALL:
		if u < ENTRY_EASE:
			return PI*0.5*smoothstep(0.0,ENTRY_EASE,u)
		# Start rounding the lip just before the sustained vocal so the
		# downhill is already perceptible on its first half-second.
		return lerpf(PI*0.5,LIP_PITCH,smoothstep(1.0-LIP_EASE,1.0,u))
	if u < CREST_EASE:
		return lerpf(LIP_PITCH,DROP_FACE,smoothstep(0.0,CREST_EASE,u))
	var grade := lerpf(DROP_FACE,slope,smoothstep(0.31,0.61,u))
	return grade*(1.0-smoothstep(1.0-EXIT_EASE,1.0,u))

static func _vertical_displacement(kind: String, length: float, slope: float, steps: int) -> float:
	var rise := 0.0
	for i in range(steps):
		rise += sin(_incline(kind,(float(i)+0.5)/float(steps),slope))
	return rise*length/float(steps)

static func _rejoin_slope(climb_length: float, descent_length: float, steps: int) -> float:
	var target := -_vertical_displacement(WALL,climb_length,0.0,steps)
	# Return near the approach altitude with the actual current pace plan.
	# If a preview raises the climbing speed, keep a readable descent
	# rather than using a near-vertical plunge just to match the height.
	var low := deg_to_rad(-72.0)
	var high := deg_to_rad(-12.0)
	for i in range(14):
		var slope := (low+high)*0.5
		if _vertical_displacement(DROP,descent_length,slope,steps) > target:
			high = slope
		else:
			low = slope
	return (low+high)*0.5

static func points(kind: String, base: Basis, step_length: float, steps: int, climb_length: float) -> Array[Transform3D]:
	var slope := _rejoin_slope(climb_length,step_length*steps,steps) if kind == DROP else 0.0
	var result: Array[Transform3D] = []
	var position := Vector3.ZERO
	for i in range(steps + 1):
		var turn := _incline(kind,float(i)/float(steps),slope)
		result.append(Transform3D(base.rotated(base.x,turn).orthonormalized(),position))
		if i < steps:
			var midpoint := _incline(kind,(float(i)+0.5)/float(steps),slope)
			position += (-base.z).rotated(base.x,midpoint)*step_length
	return result
