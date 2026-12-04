extends RefCounted
## Recording-local landmarks for the ending ad-libs. Unlike the opening,
## the return tunnel stays enclosed through the finish and its lookahead.
const Opening = preload("res://scripts/queen_opening.gd")
const FLAT_START := 188.22
const TUNNEL_START := 192.75
const TUNNEL_CLOSED := 198.0
const FLAT := "QUEEN OUTRO FLAT"
const TUNNEL := "QUEEN OUTRO TUNNEL"

static func is_section(kind: String) -> bool:
	return kind == FLAT or kind == TUNNEL

static func closure(t: float) -> float:
	return smoothstep(TUNNEL_START,TUNNEL_CLOSED,t)

static func opening_equivalent(t: float) -> float:
	# Traverse the opening shell's existing shape backwards.
	return lerpf(Opening.reveal_end(),Opening.reveal_start(),clampf((t-TUNNEL_START)/(TUNNEL_CLOSED-TUNNEL_START),0.0,1.0))

static func road_half_width(t: float) -> float:
	return Opening.road_half_width(opening_equivalent(t))

static func ambient(t: float) -> float:
	return Opening.ambient(opening_equivalent(t))

static func apply_sections(sections: Array[Dictionary], duration: float, pre: float) -> void:
	var scale := Opening.scale(duration,pre)
	var start := pre+FLAT_START*scale
	var tunnel := pre+TUNNEL_START*scale
	if duration <= tunnel or duration < pre+TUNNEL_CLOSED*scale:
		return
	var updated: Array[Dictionary] = []
	var added := false
	for section: Dictionary in sections:
		var a := float(section["start"])
		var b := float(section["end"])
		# Keep any checkpoint if a custom timing map moves one into the outro.
		if a >= start and bool(section.get("checkpoint",false)):
			return
		if b <= start:
			updated.append(section)
			continue
		if a < start:
			var approach := section.duplicate()
			approach["end"] = start
			updated.append(approach)
		if not added:
			var flat := section.duplicate()
			flat.merge({"start": start,"end": tunnel,"checkpoint": false,"kind": FLAT,"cue_accent": "","label": "Outro Runway"},true)
			flat.erase("set_piece")
			updated.append(flat)
			var inside := flat.duplicate()
			inside.merge({"start": tunnel,"end": duration,"kind": TUNNEL,"label": "Final Tunnel"},true)
			updated.append(inside)
			added = true
	if added:
		sections.assign(updated)

static func points(base: Basis, step_length: float, steps: int) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for i in range(steps+1):
		result.append(Transform3D(base,-base.z*(float(i)*step_length)))
	return result
