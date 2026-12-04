extends RefCounted
## Recording-relative coast-down for the final ad-libs and piano tail.
const FLAT := 188.22
const TUNNEL := 192.75
const SETTLED := 198.0
const TAIL := 208.0
const END := 217.873
const TUNNEL_SPEED := 0.27
const COAST_SPEED := 0.22
const CREDITS_SPEED := 0.18

static func time_knots() -> Array:
	return [FLAT, 189.05, 190.2, 191.30, TUNNEL, 194.4, 196.0, SETTLED, 203.0, TAIL, 213.0, END]

static func factor(t: float, base: float) -> float:
	if t < FLAT:
		return base
	if t < TUNNEL:
		return lerpf(base, TUNNEL_SPEED, smoothstep(FLAT,TUNNEL,t))
	if t < SETTLED:
		return lerpf(TUNNEL_SPEED, COAST_SPEED, smoothstep(TUNNEL,SETTLED,t))
	return lerpf(COAST_SPEED, CREDITS_SPEED, smoothstep(TAIL,END,t))
