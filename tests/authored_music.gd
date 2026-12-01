extends SceneTree
const Score = preload("res://scripts/song_reactivity.gd")
const Chart = preload("res://scripts/song_cue_chart.gd")
const Level = preload("res://scripts/song_level.gd")

func _initialize() -> void:
	for mode in range(6,28):
		var entry := Level.metadata_for(mode-6)
		var duration := float(entry["preview_seconds"])
		var cues := Chart.resolve(mode,str(entry["file"]),duration,0.0,true)
		if Score.ARRANGEMENTS[mode].size() != cues.size():
			push_error("AUTHORED MUSIC: cue count mismatch mode=%d" % mode)
			quit(1)
			return
		for name: String in Score.ARRANGEMENTS[mode]:
			if not Score.GESTURES.has(name):
				push_error("AUTHORED MUSIC: unknown gesture")
				quit(1)
				return
		for i in range(101):
			var t := duration*float(i)/100.0
			var grade := Score.grade(mode,cues,t,duration)
			var visual := Score.visual(mode,cues,t,duration)
			if not is_finite(grade) or absf(grade)>0.251 or not visual.is_finite():
				push_error("AUTHORED MUSIC: invalid sampled chart")
				quit(1)
				return
	var rain := Chart.resolve(12,"its_raining_men",325.464,0.0,true)
	var alt := Chart.resolve(12,"its_raining_men",325.464,0.0,false)
	if Score.lightning(12,rain,97.30)<0.5 or Score.lightning(12,rain,98.50)!=0.0 or Score.lightning(12,alt,97.30)!=0.0:
		push_error("AUTHORED MUSIC: lightning timing regression")
		quit(1)
		return
	var custom := [{"time":0.0,"gesture":"vocal","grade_keys":[0.0,0.20,-0.20,0.0]}]
	if not Chart.valid_custom_chart(custom,10.0) or Score.grade(9,custom,10.0/3.0,10.0)<0.19:
		push_error("AUTHORED MUSIC: custom grade key regression")
		quit(1)
		return
	print("AUTHORED MUSIC PASS: 22 song scores and exact cue effects")
	quit()
