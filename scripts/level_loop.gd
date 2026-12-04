extends RefCounted
## Full-width vertical loop used by fixed-speed Levels. Endless keeps the
## existing choose-your-branch loop and bypass.
const WarWheel = preload("res://scripts/war_wheel.gd")
const Queen = preload("res://scripts/queen_loop.gd")
const KIND := "LEVEL VERTICAL LOOP"

static func is_required(kind: String) -> bool:
	return kind == KIND or kind == Queen.KIND or kind == WarWheel.KIND

static func pitch(u: float) -> float:
	var phase := TAU * clampf(u,0.0,1.0)
	# θ−sin θ has zero entry and exit curvature. An arc-length integral
	# of its tangent rises and inverts without folding the return ramp
	# onto the entry, as it would on a perfectly circular vertical track.
	return phase - sin(phase)

static func points(base: Basis, step_length: float, steps: int) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var position := Vector3.ZERO
	for i in range(steps + 1):
		var turn := pitch(float(i) / float(steps))
		result.append(Transform3D(base.rotated(base.x,turn).orthonormalized(),position))
		if i < steps:
			var midpoint := pitch((float(i) + 0.5) / float(steps))
			position += (-base.z).rotated(base.x,midpoint) * step_length
	return result

static func require_every_level(sections: Array[Dictionary], intro: float, pre: float, duration: float, preferred_time: float = -1.0) -> void:
	var has_loop := false
	for section: Dictionary in sections:
		if str(section["kind"]) == "LOOP ROUTE":
			section["kind"] = KIND
		if is_required(str(section["kind"])):
			has_loop = true
	if has_loop:
		return
	# Songs without an authored loop get one on an ordinary musical
	# phrase beyond the intro. Keep checkpoint seams and cue accents.
	var preferred := preferred_time if preferred_time >= 0.0 else lerpf(maxf(pre,intro),duration,0.40)
	var best: Dictionary = {}
	var best_score := INF
	for section: Dictionary in sections:
		var a := float(section["start"])
		var b := float(section["end"])
		if a < maxf(pre,intro)+1.0 or b > duration-1.0 or b-a < 2.8:
			continue
		if bool(section.get("checkpoint",false)) or bool(section.get("queen_opening",false)) or section.has("campaign_ride"):
			continue
		if str(section["kind"]) in ["360 BANK","180 BANK","SPLIT ROUTE","STACKED ROUTES","HALFPIPE","CORKSCREW TUNNEL","GAP CROSSING"]:
			continue
		var near_checkpoint := false
		for fraction: float in [0.25,0.50,0.75]:
			var checkpoint := lerpf(pre,duration,fraction)
			if a < checkpoint+1.5 and b > checkpoint-1.5:
				near_checkpoint = true
				break
		if near_checkpoint:
			continue
		var penalty := 30.0 if section.has("set_piece") else 0.0
		penalty += 10.0 if not str(section.get("cue_accent","")).is_empty() else 0.0
		var score := absf((a+b)*0.5-preferred)+penalty
		if score < best_score:
			best = section
			best_score = score
	if not best.is_empty():
		best["kind"] = KIND
		best["set_piece"] = "VERTICAL LOOP"
