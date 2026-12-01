extends RefCounted
## Track-edge silhouettes are original non-colliding musical decorations.
const AudioProfile = preload("res://scripts/song_audio_profile.gd")
const SHAPES := {
	6: [Vector2(0,0),Vector2(0,9),Vector2(5,16),Vector2(11,9),Vector2(11,0) ],
	7: [Vector2(0,0),Vector2(4,13),Vector2(9,4),Vector2(13,13),Vector2(17,0) ],
	8: [Vector2(0,0),Vector2(0,18),Vector2(12,18),Vector2(12,0) ],
	9: [Vector2(0,0),Vector2(3,12),Vector2(10,21),Vector2(16,12),Vector2(19,0) ],
	10: [Vector2(0,0),Vector2(5,8),Vector2(0,16),Vector2(8,24),Vector2(15,16),Vector2(10,8),Vector2(15,0) ],
	11: [Vector2(0,0),Vector2(4,11),Vector2(8,5),Vector2(12,20),Vector2(17,0) ],
	12: [Vector2(0,0),Vector2(2,15),Vector2(8,20),Vector2(14,15),Vector2(16,0) ],
	13: [Vector2(0,0),Vector2(0,6),Vector2(5,6),Vector2(5,12),Vector2(10,12),Vector2(10,18),Vector2(16,18) ],
	14: [Vector2(0,0),Vector2(0,10),Vector2(5,10),Vector2(5,21),Vector2(10,21),Vector2(10,14),Vector2(15,14),Vector2(15,0) ],
	15: [Vector2(0,0),Vector2(4,7),Vector2(8,19),Vector2(12,7),Vector2(16,0) ],
	16: [Vector2(0,0),Vector2(7,9),Vector2(3,11),Vector2(12,22),Vector2(9,9),Vector2(18,7),Vector2(11,0) ],
	17: [Vector2(0,0),Vector2(0,12),Vector2(5,7),Vector2(10,20),Vector2(15,7),Vector2(20,12),Vector2(20,0) ],
	18: [Vector2(0,0),Vector2(5,0),Vector2(9,7),Vector2(12,19),Vector2(15,3),Vector2(20,3) ],
	19: [Vector2(0,0),Vector2(4,8),Vector2(4,14),Vector2(10,20),Vector2(15,14),Vector2(15,8),Vector2(19,0) ],
	20: [Vector2(0,0),Vector2(0,8),Vector2(8,8),Vector2(8,16),Vector2(16,16),Vector2(16,0),Vector2(0,0) ],
	21: [Vector2(0,0),Vector2(0,15),Vector2(5,15),Vector2(5,9),Vector2(12,9),Vector2(12,15),Vector2(17,15),Vector2(17,0) ],
	22: [Vector2(0,0),Vector2(0,9),Vector2(4,9),Vector2(4,15),Vector2(10,15),Vector2(10,9),Vector2(14,9),Vector2(14,0) ],
	23: [Vector2(0,0),Vector2(3,8),Vector2(6,16),Vector2(9,8),Vector2(12,16),Vector2(15,8),Vector2(18,0) ],
	24: [Vector2(0,0),Vector2(5,12),Vector2(10,0),Vector2(15,12),Vector2(20,0) ]
}

static func shape_for(mode: int) -> Array:
	return SHAPES.get(mode,SHAPES[6])

# Use the same continuous beat phase as the physics and obstacle clock.
# Keep each decoration inside its section and preserve pre-roll/fallback timing.
static func marker_times(section: Dictionary, count: int) -> Array[float]:
	var result: Array[float] = []
	var begin := float(section["start"])
	var end := float(section["end"])
	var pre := float(section.get("pre_roll",0.0))
	var profile := int(section.get("profile_mode",-1))
	if count <= 0 or end <= begin:
		return result
	if AudioProfile.DATA.has(profile) and begin >= pre:
		# Use whole beats, not evenly spaced markers that only sometimes
		# happen to land on a beat. A short phrase may have fewer markers.
		var low := begin-pre+0.03
		var high := end-pre-0.03
		if high > low:
			var first := ceili(AudioProfile.beat_cycles(profile,low,1.0,1.0))
			var last := floori(AudioProfile.beat_cycles(profile,high,1.0,1.0))
			var available := last-first+1
			if available > 0:
				var take := mini(count,available)
				for j in range(take):
					var beat := first+floori((float(j)+0.5)*float(available)/float(take))
					var left := low
					var right := high
					for iteration in range(22):
						var middle := (left+right)*0.5
						if AudioProfile.beat_cycles(profile,middle,1.0,1.0)<float(beat):
							left=middle
						else:
							right=middle
					result.append(pre+(left+right)*0.5)
				return result
		# No complete beat fits: one quiet decorative marker, not a fake grid.
		result.append((begin+end)*0.5)
		return result
	var spacing := (end-begin)/float(count+1)
	for j in range(count):
		result.append(begin+float(j+1)*spacing)
	return result

