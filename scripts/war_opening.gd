extends RefCounted
## Original opening for the bundled Edwin Starr recording. Each side
## answers the other: early downbeats lean left, replies bank right.
const MODE := 24
const DRUM_STRAIGHT := "WAR DRUMROLL STRAIGHT"
const RELEASE := 4.66
const FIRST_CALL := 4.94
const SLAM_DIVE := 5.78
const FIRST_HUH := 6.06
const LIFT_HEIGHT := 10.5
const START := 6.85
const END := 22.60
const CALLS := [7.10,15.45]
const ANSWERS := [11.82,20.35]
const LEAD := .22
const HOLD := 1.28

static func reserve_drum_straight(sections: Array[Dictionary], pre: float) -> void:
	for section: Dictionary in sections:
		if float(section["start"])-pre>=START-.001:
			break
		if not bool(section.get("checkpoint",false)):
			section["kind"] = DRUM_STRAIGHT
			section["set_piece"] = "DRUMROLL STRAIGHT"

# Negative means attached. Height is an authored audio-clock envelope;
# the sharp descent reaches contact precisely at the response onset.
static func suspension(t: float) -> float:
	if t < RELEASE or t >= FIRST_HUH:
		return -1.0
	var rise := smoothstep(RELEASE,FIRST_CALL+.045,t)
	var fall := clampf((t-SLAM_DIVE)/(FIRST_HUH-SLAM_DIVE),0.0,1.0)
	return LIFT_HEIGHT*rise*(1.0-fall*fall*fall)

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
