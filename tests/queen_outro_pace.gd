extends SceneTree
const Geometry = preload("res://scripts/queen_outro.gd")
const Opening = preload("res://scripts/queen_opening.gd")
const Outro = preload("res://scripts/queen_outro_pace.gd")
const Pace = preload("res://scripts/song_pace.gd")

func _initialize() -> void:
	assert(Geometry.FLAT_START == Outro.FLAT and Geometry.TUNNEL_START == Outro.TUNNEL and Geometry.TUNNEL_CLOSED == Outro.SETTLED)
	var preroll := 2.125
	var duration := Opening.REFERENCE_DURATION + preroll
	var plan := Pace.build(15, duration, 100.0, [], preroll)
	var approach := Pace.speed_at(plan, Outro.FLAT+preroll)
	var tunnel := Pace.speed_at(plan, Outro.TUNNEL+preroll)
	var deep := Pace.speed_at(plan, Outro.SETTLED+preroll)
	var final := Pace.speed_at(plan, duration)
	assert(tunnel < approach*0.45 and deep < tunnel and final < deep and final > 0.0)
	for seconds in range(1883, 2178):
		var t := float(seconds)*.1+preroll
		var d := Pace.distance_at(plan,t)
		assert(absf(Pace.time_at(plan,d)-t)<0.00001)
	assert(Pace.distance_at(plan,duration) == plan["distances"][-1])
	assert(absf(Pace.distance_at(plan,duration)-100.0*duration)<0.00001)
	print("QUEEN OUTRO PACE PASS: %.1f approach, %.1f tunnel entry, %.1f settled, %.1f at finish" % [approach,tunnel,deep,final])
	quit()
