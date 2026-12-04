extends RefCounted
## Piecewise-linear scripted velocity. Integrate once, then invert the same
## curve for distance-based geometry, gates, hazards and musical colors.
## Mean velocity is exactly the requested travel-speed target.
const AudioProfile = preload("res://scripts/song_audio_profile.gd")
const QueenOpening = preload("res://scripts/queen_opening.gd")

const QueenShow = preload("res://scripts/queen_show.gd")
const QueenWallPace = preload("res://scripts/queen_wall_pace.gd")
const QueenOutroPace = preload("res://scripts/queen_outro_pace.gd")
const VegasLaunch = preload("res://scripts/vegas_launch.gd")

static func build(mode: int, duration: float, mean_speed: float, cues: Array, pre_roll: float = 0.0, master_matches: bool = true, queen_show: bool = true) -> Dictionary:
	var profile := AudioProfile.profile_mode(mode,duration-pre_roll,master_matches)
	var times := PackedFloat64Array([0.0])
	for cue: Dictionary in cues:
		var t := float(cue.get("time",0.0))
		if t > times[-1]+0.05 and t < duration-0.05:
			times.append(t)
	if times.size() < 3:
		times = PackedFloat64Array([0.0,duration*0.12,duration*0.29,duration*0.46,duration*0.63,duration*0.80,duration*0.94])
	times.append(duration)
	if AudioProfile.DATA.has(profile):
		var interval := AudioProfile.pace_interval(profile)
		var sample_count := ceili((duration-pre_roll)/interval)
		for sample in range(sample_count):
			var at := (float(sample)+0.5)*interval+pre_roll
			if at < duration-0.1:
				var nearest := false
				for existing: float in times:
					if absf(existing-at)<0.15:
						nearest = true
						break
				if not nearest:
					times.append(at)
		var ordered: Array[float] = []
		for value: float in times:
			ordered.append(value)
		ordered.sort()
		times = PackedFloat64Array(ordered)
	if mode == QueenOpening.MODE and master_matches:
		var factor := QueenOpening.scale(duration,pre_roll)
		var knots := [0.0,QueenOpening.reveal_start(),QueenOpening.reveal_end(),QueenOpening.launch_start(),QueenOpening.launch_start()+2.0,QueenOpening.launch_start()+4.0,QueenOpening.launch_start()+6.0,QueenOpening.safe_end(),QueenOpening.safe_end()+2.0]
		if queen_show:
			knots.append_array(QueenShow.boost_knots())
			knots.append_array(QueenWallPace.time_knots())
			knots.append_array(QueenOutroPace.time_knots())
		for at: float in knots:
			var knot := pre_roll+at*factor
			if knot>0.001 and knot<duration-0.001:
				var exists := false
				for value: float in times:
					if absf(value-knot)<0.0001:
						exists = true
						break
				if not exists:
					times.append(knot)
		var sorted: Array[float] = []
		sorted.assign(times)
		sorted.sort()
		times = PackedFloat64Array(sorted)
	if mode == VegasLaunch.MODE and master_matches:
		var anchors: Array[float] = [VegasLaunch.PEAK,VegasLaunch.JOIN,VegasLaunch.SETTLE]
		for i in range(ceili(VegasLaunch.SETTLE*5.0)):
			anchors.append(float(i)*0.20)
		for at: float in anchors:
			var knot := pre_roll+at
			if knot >= duration:
				continue
			var exists := false
			for time: float in times:
				if absf(time-knot)<0.0001:
					exists = true
					break
			if not exists:
				times.append(knot)
		var sorted: Array[float] = []
		sorted.assign(times)
		sorted.sort()
		times = PackedFloat64Array(sorted)
	var pattern: Array[float] = [0.86,1.14,0.92,1.23,0.88,1.15,1.04,0.78]
	if mode == 6:
		pattern.assign([0.68,1.18,0.84,1.34,0.78,1.28,1.06,0.72])
	elif mode == 25:
		pattern.assign([0.90,1.0,0.96,1.06,0.96,1.04,1.02,0.94])
	var speeds := PackedFloat64Array()
	for i in range(times.size()):
		if AudioProfile.DATA.has(profile):
			var intensity := AudioProfile.pace_intensity(profile,maxf(0.0,times[i]-pre_roll))
			speeds.append(lerpf(0.90,1.06,intensity) if mode == 25 else lerpf(0.58,1.34,intensity))
		else:
			speeds.append(pattern[posmod(i,pattern.size())])
	if mode == QueenOpening.MODE and master_matches:
		for i in range(times.size()):
			var at := QueenOpening.local_time(times[i],duration,pre_roll)
			if at<=QueenOpening.safe_end():
				speeds[i]=QueenOpening.velocity_factor(at)
			elif at<QueenOpening.safe_end()+2.0:
				speeds[i]=lerpf(QueenOpening.velocity_factor(QueenOpening.safe_end()),speeds[i],smoothstep(QueenOpening.safe_end(),QueenOpening.safe_end()+2.0,at))
			if queen_show:
				speeds[i] = QueenOutroPace.factor(at, QueenWallPace.factor(at, speeds[i] * QueenShow.pace(at)))
	if mode == VegasLaunch.MODE and master_matches:
		for i in range(times.size()):
			speeds[i] = VegasLaunch.speed_factor(times[i]-pre_roll,speeds[i])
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
