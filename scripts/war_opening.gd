extends RefCounted
## Original opening for the bundled Edwin Starr recording. Each side
## answers the other: early downbeats lean left, replies bank right.
const MODE := 24
const START := 6.85
const END := 22.60
const CALLS := [7.10,15.45]
const ANSWERS := [11.82,20.35]
const LEAD := .22
const HOLD := 1.28

static func _accent(t: float, peak: float) -> float:
	return smoothstep(peak-LEAD,peak+.17,t)*(1.0-smoothstep(peak+.29,peak+HOLD,t))

static func lights(t: float) -> Vector2:
	if t<START or t>=END:
		return Vector2.ZERO
	var left := 0.0
	var right := 0.0
	for call_time: float in CALLS:
		left=maxf(left,_accent(t,call_time))
	for answer_time: float in ANSWERS:
		right=maxf(right,_accent(t,answer_time))
	return Vector2(left,right)

static func _frame(base: Basis,t: float) -> Basis:
	var pulses := lights(t)
	var turn := pulses.x-pulses.y
	var heading := base.rotated(Vector3.UP, .42*turn)
	var grade := -.13*pulses.x+.17*pulses.y
	return heading.rotated(heading.x,grade).rotated(-heading.z,-.28*turn).orthonormalized()

static func points(base: Basis, start: float, step: float, count: int, time_at: Callable, pre: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var origin := Vector3.ZERO
	for i in range(count+1):
		var at := float(time_at.call(start+float(i)*step))-pre
		result.append(Transform3D(_frame(base,at),origin))
		if i<count:
			var mid := float(time_at.call(start+(float(i)+.5)*step))-pre
			origin += -_frame(base,mid).z*step
	return result
