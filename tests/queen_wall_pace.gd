extends SceneTree
const Ascent = preload("res://scripts/queen_ascent.gd")
const Opening = preload("res://scripts/queen_opening.gd")
const Wall = preload("res://scripts/queen_wall_pace.gd")
const Pace = preload("res://scripts/song_pace.gd")

func _initialize() -> void:
	assert(Ascent.START == Wall.CLIMB_START and Ascent.CREST == Wall.CREST and Ascent.FINISH == Wall.DROP_END)
	var preroll := 2.125
	var duration := Opening.REFERENCE_DURATION + preroll
	var mean := 100.0
	var plan := Pace.build(15, duration, mean, [], preroll)
	var up := Pace.speed_at(plan, Wall.CREST+preroll)
	var fast := Pace.speed_at(plan, Wall.DROP_PEAK+preroll)
	assert(up >= 40.0 and up <= 65.0)
	assert(fast >= 175.0 and fast > up*3.7)
	for seconds in range(1180, 1401):
		var at := float(seconds)*.1+preroll
		var dist := Pace.distance_at(plan, at)
		assert(absf(Pace.time_at(plan, dist)-at)<0.00001)
		assert(Pace.speed_at(plan, at)>0)
	assert(absf(Pace.distance_at(plan, duration)-mean*duration)<0.0001)
	var other := Pace.build(14, duration, mean, [], preroll)
	var control := Pace.build(14, duration, mean, [], preroll, true, false)
	assert(other == control, "The Queen ride must not retime other recordings")
	print("QUEEN WALL PACE PASS: %.1f → %.1f at the crest; full recording clock unchanged" % [up, fast])
	quit()
