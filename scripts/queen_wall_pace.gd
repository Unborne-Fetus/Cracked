extends RefCounted
## Recording-local cue boundaries for this hand-authored ride.
const CLIMB_START := 119.61
const CLIMB_CRUISE := 120.52
const CREST := 131.73
const DROP_PEAK := 133.45
const DROP_EASE := 136.65
const DROP_END := 139.0
const UPHILL_FACTOR := 0.52
const DOWNHILL_FACTOR := 2.05

static func time_knots() -> Array:
	return [
		CLIMB_START, CLIMB_START+0.4, CLIMB_CRUISE,
		CREST, CREST+0.35, CREST+0.86, CREST+1.35, DROP_PEAK,
		DROP_EASE, DROP_EASE+0.7, DROP_END-0.7, DROP_END,
	]

static func factor(time: float, underlying: float) -> float:
	if time < CLIMB_START or time >= DROP_END:
		return underlying
	if time < CLIMB_CRUISE:
		return lerpf(underlying, UPHILL_FACTOR, smoothstep(CLIMB_START, CLIMB_CRUISE, time))
	if time < CREST:
		return UPHILL_FACTOR
	if time < DROP_PEAK:
		return lerpf(UPHILL_FACTOR, DOWNHILL_FACTOR, smoothstep(CREST, DROP_PEAK, time))
	return lerpf(DOWNHILL_FACTOR, underlying, smoothstep(DROP_EASE, DROP_END, time))
