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
	24: [Vector2(0,0),Vector2(5,12),Vector2(10,0),Vector2(15,12),Vector2(20,0) ],
	25: [Vector2(0,0),Vector2(0,14),Vector2(3,20),Vector2(15,20),Vector2(18,14),Vector2(18,0)],
	26: [Vector2(0,0),Vector2(3,7),Vector2(8,19),Vector2(13,19),Vector2(18,7),Vector2(21,0)],
	27: [Vector2(0,0),Vector2(4,19),Vector2(9,10),Vector2(14,19),Vector2(18,0),Vector2(23,14)]
}

# Each road's surface has an independent visual rhythm. Geometry and
# colliders are not modified by this purely decorative layer.
# [pattern, distance per band, column group, cross-grid stride, hue offset]
const ROAD_STYLES := {
	6: [0,84.0,5,4,0.04], # spaced orbital runway
	7: [1,32.0,3,3,0.09], # dance floor
	8: [2,68.0,4,4,0.02], # stage-light chevrons
	9: [3,38.0,5,3,0.13], # diamond illusion
	10: [4,55.0,4,3,0.10], # hypnotic diagonal weave
	11: [2,42.0,3,2,0.04], # flame tongues
	12: [5,54.0,2,4,0.08], # rain streaks
	13: [6,48.0,5,3,0.07], # ascending brass steps
	14: [5,30.0,4,3,0.11], # guitar fretboard
	15: [0,112.0,3,5,0.12], # launch runway
	16: [4,28.0,2,3,0.06], # lightning zigzag
	17: [6,72.0,2,2,0.04], # royal piano keys
	18: [7,66.0,4,4,0.02], # racing shoulders
	19: [3,46.0,3,3,0.04], # fireball tiles
	20: [1,24.0,5,2,0.15], # disco checkerboard
	21: [3,58.0,4,3,0.09], # marquee diamonds
	22: [0,76.0,6,3,0.10], # broad lifeline corridor
	23: [6,36.0,3,3,0.12], # equalizer stairs
	24: [7,44.0,3,2,0.08], # warning shoulders
	25: [5,88.0,6,4,0.03], # jukebox grooves
	26: [4,43.0,5,4,0.16], # funk diagonals
	27: [1,35.0,2,5,0.23] # disco tiles
}

static func road_style(mode: int) -> Array:
	return ROAD_STYLES.get(mode,[])

# Authored visual subdivisions of the estimated beat, not inferred meter.
const ROAD_BANDS_PER_BEAT := {6:1,7:3,8:1,9:3,10:2,11:2,12:2,13:2,14:3,15:1,16:4,17:2,18:2,19:2,20:4,21:2,22:1,23:3,24:2,25:1,26:2,27:4}

static func road_band(mode: int, profile: int, audio_time: float, distance: float) -> int:
	var style: Array = road_style(mode)
	if style.is_empty():
		return 0
	if AudioProfile.DATA.has(profile) and audio_time >= 0.0:
		var subdivisions := int(ROAD_BANDS_PER_BEAT.get(mode,1))
		return floori(AudioProfile.beat_cycles(profile,audio_time,1.0,1.0)*float(subdivisions)+0.000001)
	return floori(distance/float(style[1]))

static func road_weights(style: Array, band: int, columns: int) -> PackedFloat32Array:
	var weights := PackedFloat32Array()
	weights.resize(columns)
	if style.is_empty():
		return weights
	var pattern := int(style[0])
	var group := maxi(1,int(style[2]))
	for column in range(columns):
		var mirror := mini(column,columns-1-column)
		var block := int(column/group)
		var mirrored_block := int(mirror/group)
		var lit := false
		match pattern:
			0: lit = posmod(block,3)==1 and posmod(band,4)!=3
			1: lit = posmod(block+band,2)==0
			2: lit = posmod(mirrored_block+band,4)==0
			3: lit = posmod(mirrored_block+mini(posmod(band,4),4-posmod(band,4)),4)==0
			4: lit = posmod(block+mini(posmod(band,6),6-posmod(band,6)),4)==0
			5: lit = posmod(block,3)==0 and posmod(band+block,4)!=0
			6: lit = posmod(block,5)<posmod(band,4)+1
			7: lit = mirror<group and posmod(band,3)!=2
		weights[column]=0.72 if lit else 0.0
	return weights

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

