extends RefCounted
## Piecewise-linear scripted velocity. Integrate once, then invert the same
## curve for distance-based geometry, gates, hazards and musical colors.
## Mean velocity is exactly the requested double-speed target.

static func build(mode: int, duration: float, mean_speed: float, cues: Array) -> Dictionary:
	var times := PackedFloat64Array([0.0])
	for cue: Dictionary in cues:
		var t := float(cue.get("time",0.0))
		if t > times[-1]+0.05 and t < duration-0.05:
			times.append(t)
	if times.size() < 3:
		times = PackedFloat64Array([0.0,duration*0.12,duration*0.29,duration*0.46,duration*0.63,duration*0.80,duration*0.94])
	times.append(duration)
	var pattern: Array[float] = [0.86,1.14,0.92,1.23,0.88,1.15,1.04,0.78]
	if mode == 6:
		pattern.assign([0.68,1.18,0.84,1.34,0.78,1.28,1.06,0.72])
	var speeds := PackedFloat64Array()
	for i in range(times.size()):
		speeds.append(pattern[posmod(i,pattern.size())])
	var area := 0.0
	for i in range(times.size()-1):
		area += (times[i+1]-times[i])*(speeds[i]+speeds[i+1])*0.5
	var scale := mean_speed*duration/maxf(area,0.001)
	for i in range(speeds.size()):
		speeds[i] *= scale
	var distances := PackedFloat64Array([0.0])
	for i in range(times.size()-1):
		distances.append(distances[-1]+(times[i+1]-times[i])*(speeds[i]+speeds[i+1])*0.5)
	return {"times":times,"speeds":speeds,"distances":distances}

static func _segment(values: PackedFloat64Array, value: float) -> int:
	var lo := 0
	var hi := values.size()-1
	while hi-lo > 1:
		var mid := (lo+hi)/2
		if values[mid] <= value:
			lo = mid
		else:
			hi = mid
	return lo

static func speed_at(plan: Dictionary, t: float) -> float:
	var times: PackedFloat64Array = plan["times"]
	var speeds: PackedFloat64Array = plan["speeds"]
	t = clampf(t,0.0,times[-1])
	var i := _segment(times,t)
	return lerpf(speeds[i],speeds[i+1],(t-times[i])/(times[i+1]-times[i]))

static func distance_at(plan: Dictionary, t: float) -> float:
	var times: PackedFloat64Array = plan["times"]
	var speeds: PackedFloat64Array = plan["speeds"]
	var distances: PackedFloat64Array = plan["distances"]
	t = clampf(t,0.0,times[-1])
	var i := _segment(times,t)
	var dt := t-times[i]
	var a := (speeds[i+1]-speeds[i])/(times[i+1]-times[i])
	return distances[i]+speeds[i]*dt+0.5*a*dt*dt

static func time_at(plan: Dictionary, distance: float) -> float:
	var times: PackedFloat64Array = plan["times"]
	var speeds: PackedFloat64Array = plan["speeds"]
	var distances: PackedFloat64Array = plan["distances"]
	distance = clampf(distance,0.0,distances[-1])
	var i := _segment(distances,distance)
	var dx := distance-distances[i]
	var a := (speeds[i+1]-speeds[i])/(times[i+1]-times[i])
	var dt := 2.0*dx/maxf(0.001,speeds[i]+sqrt(maxf(0.0,speeds[i]*speeds[i]+2.0*a*dx)))
	return clampf(times[i]+dt,times[i],times[i+1])
