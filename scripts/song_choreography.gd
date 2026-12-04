extends RefCounted
const Preview = preload("res://scripts/game_preview.gd")
## Arrangement-driven road phrases, separate from the Endless generator.
## Eighteen cue charts contain measured audio transition candidates.
## Tempo estimates guide the gate placement, not a verified beat grid.
const AudioProfile = preload("res://scripts/song_audio_profile.gd")
const RoadScore = preload("res://scripts/song_road_score.gd")
const QueenOpening = preload("res://scripts/queen_opening.gd")
const QueenLoop = preload("res://scripts/queen_loop.gd")
const LevelLoop = preload("res://scripts/level_loop.gd")
const CampaignRide = preload("res://scripts/campaign_ride.gd")
const WarWheel = preload("res://scripts/war_wheel.gd")
const WarOpening = preload("res://scripts/war_opening.gd")
const VegasPerformance = preload("res://scripts/vegas_performance.gd")
const VegasLaunch = preload("res://scripts/vegas_launch.gd")
const QueenAscent = preload("res://scripts/queen_ascent.gd")
const QueenOutro = preload("res://scripts/queen_outro.gd")
# Track fingerprints: each song owns its steering rhythm, obstacle vocabulary,
# low-energy breathing shapes and high-energy set-piece shapes. All lane values
# are normalized to the authored safe offset; these are design signatures, not
# claims that estimated beat grids are certified musical downbeats.
const SIGNATURES := {
	25: {"lanes":[0.0,-0.4,0.0,0.4],"challenges":["gate","pillars","gate","weave"],"shapes":[1,3,8],"calm":["WIDE BASIN","TURN","LONG DESCENT"],"surge":["TURN","HILLS","BANKED TURN"]},
	26: {"lanes":[-0.8,0.0,0.8,0.4,-0.4],"challenges":["weave","gate","offset","pillars"],"shapes":[8,13,4],"calm":["WAVE RUN","WIDE BASIN","S CURVE"],"surge":["DOUBLE BEND","BANKED BOWL","WIDE SLALOM"]},
	27: {"lanes":[-0.8,0.8,0.0,-0.4,0.4],"challenges":["gate","offset","weave","slalom"],"shapes":[6,10,11],"calm":["CAMBER WAVE","WIDE BASIN","TURN"],"surge":["CHICANE","WIDE SLALOM","BANKED DESCENT"]},
	6: {"lanes":[0.0,-0.72,0.0,0.72,0.28,-0.28],"challenges":["orbit","pillars","slalom","gate","orbit","weave"],"shapes":[3,10,12,8],"calm":["WIDE BASIN","LONG DESCENT","HILLS"],"surge":["CREST RUN","WAVE RUN","GRAND TURN"]},
	7: {"lanes":[-0.88,-0.42,0.42,0.88,0.42,-0.42],"challenges":["weave","gate","slalom","offset","weave","pillars"],"shapes":[8,11,13,1],"calm":["WIDE BASIN","WAVE RUN","S CURVE"],"surge":["WIDE SLALOM","DOUBLE BEND","BANKED TURN"]},
	8: {"lanes":[0.0,-0.95,-0.35,0.35,0.95,0.35,-0.35],"challenges":["spotlight","gate","pillars","orbit","weave","slalom"],"shapes":[6,11,4,13],"calm":["WIDE BASIN","LONG DESCENT","GRAND TURN"],"surge":["BANKED BOWL","CREST RUN","GRAND TURN"]},
	9: {"lanes":[0.0,-1.0,1.0,0.0,1.0,-1.0,0.5,-0.5],"challenges":["gate","offset","pillars","gate","weave","slalom"],"shapes":[11,12,3,13],"calm":["WIDE BASIN","S CURVE","TURN"],"surge":["CHICANE","DOUBLE BEND","BANKED TURN"]},
	10: {"lanes":[-1.0,0.0,1.0,0.5,-0.5,0.0,-1.0,1.0],"challenges":["offset","weave","gate","pillars","slalom","gate"],"shapes":[12,10,13,3],"calm":["WIDE BASIN","CAMBER WAVE","BANKED BOWL"],"surge":["GRAND TURN","WAVE RUN","CHICANE"]},
	11: {"lanes":[0.0,0.82,0.0,-0.82,0.45,-0.45],"challenges":["pillars","heat","slalom","gate","pillars","weave"],"shapes":[4,2,3,10],"calm":["LONG DESCENT","WIDE BASIN","WAVE RUN"],"surge":["CREST RUN","BANKED DESCENT","GRAND TURN"]},
	12: {"lanes":[-0.75,-0.25,0.25,0.75,0.25,-0.25,0.0],"challenges":["weave","pillars","gate","slalom","offset","gate"],"shapes":[13,4,6,7],"calm":["WIDE BASIN","WAVE RUN","CAMBER WAVE"],"surge":["WIDE SLALOM","DOUBLE BEND","BANKED BOWL"]},
	13: {"lanes":[0.0,0.45,0.9,0.45,0.0,-0.45,-0.9,-0.45],"challenges":["orbit","slalom","gate","weave","pillars","offset"],"shapes":[7,9,13,6],"calm":["WIDE BASIN","HILLS","LONG DESCENT"],"surge":["CREST RUN","GRAND TURN","BANKED TURN"]},
	14: {"lanes":[-0.9,-0.3,0.3,0.9,0.3,-0.3],"challenges":["pillars","gate","offset","weave","gate","slalom"],"shapes":[11,13,8,10],"calm":["WIDE BASIN","LONG DESCENT","WAVE RUN"],"surge":["GRAND TURN","WIDE SLALOM","CHICANE"]},
	15: {"lanes":[0.0,-1.0,1.0,0.0,1.0,-1.0,0.0,-0.5,0.5],"challenges":["slalom","offset","gate","orbit","weave","gate"],"shapes":[3,10,9,6],"calm":["LONG DESCENT","WIDE BASIN","CREST RUN"],"surge":["GRAND TURN","DESCENDING SWEEP","DOUBLE BEND"]},
	16: {"lanes":[-0.8,0.8,-0.2,0.2,-1.0,1.0,0.0],"challenges":["offset","pillars","gate","slalom","weave","pillars"],"shapes":[10,11,12,13],"calm":["WIDE BASIN","S CURVE","BANKED BOWL"],"surge":["CHICANE","DOUBLE BEND","WIDE SLALOM"]},
	17: {"lanes":[0.0,-0.65,0.65,-1.0,1.0,0.0,0.65,-0.65],"challenges":["gate","orbit","weave","pillars","spotlight","offset"],"shapes":[7,13,6,4],"calm":["WIDE BASIN","LONG DESCENT","BANKED BOWL"],"surge":["GRAND TURN","CREST RUN","CHICANE"]},
	18: {"lanes":[-1.0,0.0,1.0,0.75,-0.75,0.25,-0.25,0.0],"challenges":["slalom","gate","offset","pillars","orbit","weave"],"shapes":[10,11,9,12],"calm":["LONG DESCENT","WIDE BASIN","BANKED TURN"],"surge":["WIDE SLALOM","GRAND TURN","DOUBLE BEND"]},
	19: {"lanes":[0.0,-0.8,0.8,0.0,1.0,-1.0,0.5,-0.5],"challenges":["heat","orbit","pillars","slalom","gate","offset"],"shapes":[2,4,3,7],"calm":["WIDE BASIN","TURN","WAVE RUN"],"surge":["CREST RUN","BANKED DESCENT","CHICANE"]},
	20: {"lanes":[-1.0,0.0,1.0,-0.5,0.5,0.0,-1.0,1.0],"challenges":["weave","slalom","gate","offset","pillars","gate"],"shapes":[1,8,6,9],"calm":["WIDE BASIN","CAMBER WAVE","TURN"],"surge":["WIDE SLALOM","CAMBER WAVE","DOUBLE BEND"]},
	21: {"lanes":[-1.0,0.0,1.0,0.0,-1.0,0.0,1.0,0.5,-0.5],"challenges":["gate","slalom","gate","offset","weave","pillars"],"shapes":[11,2,9,7],"calm":["LONG DESCENT","WIDE BASIN","TURN"],"surge":["GRAND TURN","BANKED TURN","DOUBLE BEND"]},
	22: {"lanes":[0.0,0.7,0.0,-0.7,0.35,-0.35],"challenges":["spotlight","orbit","spotlight","gate","weave","orbit"],"shapes":[9,6,3,4],"calm":["WIDE BASIN","BANKED TURN","LONG DESCENT"],"surge":["WAVE RUN","CREST RUN","BANKED BOWL"]},
	23: {"lanes":[-0.9,-0.3,0.3,0.9,0.0,-0.6,0.6],"challenges":["pillars","offset","gate","slalom","weave","spotlight"],"shapes":[11,13,7,10],"calm":["WIDE BASIN","LONG DESCENT","CHICANE"],"surge":["CHICANE","WIDE SLALOM","DOUBLE BEND"]},
	24: {"lanes":[-0.85,-0.85,0.85,0.85,0.0,-0.45,0.45],"challenges":["offset","gate","weave","gate","slalom","pillars"],"shapes":[11,13,2,6],"calm":["WIDE BASIN","LONG DESCENT","S CURVE"],"surge":["CHICANE","DOUBLE BEND","BANKED DESCENT"]}
}
# Each hook has its own recognizable road, navigation phrase and silhouette.
# These recur with the hook but the intervening verses and solos use distinct motifs.
const HOOKS := {
	25: [["WIDE BASIN","TURN","LONG DESCENT","HILLS"],["gate","pillars","gate","weave"],[0.0,-0.4,0.0,0.4]],
	26: [["BANKED BOWL","DOUBLE BEND","WAVE RUN","S CURVE"],["weave","offset","pillars","gate"],[-0.75,0.25,0.75,-0.25]],
	27: [["CAMBER WAVE","GRAND TURN","WIDE SLALOM","BANKED DESCENT"],["gate","slalom","weave","offset"],[-0.7,0.7,-0.4,0.4]],
	6: [["CREST RUN","BANKED BOWL","WAVE RUN","GRAND TURN"],["orbit","gate","pillars","weave"],[0.0,-0.55,0.0,0.55]],
	7: [["WAVE RUN","WIDE SLALOM","S CURVE","DOUBLE BEND"],["weave","gate","offset","weave"],[-0.8,-0.25,0.5,0.8,0.25,-0.5]],
	8: [["GRAND TURN","WIDE SLALOM","BANKED BOWL","CREST RUN"],["spotlight","gate","spotlight","weave"],[0.0,-0.75,0.75,0.0]],
	9: [["S CURVE","CHICANE","DOUBLE BEND","CAMBER WAVE"],["gate","offset","gate","pillars"],[0.0,-0.9,0.9,0.0]],
	10: [["CAMBER WAVE","BANKED BOWL","S CURVE","DESCENDING SWEEP"],["offset","weave","gate","offset"],[-0.8,0.0,0.8,0.0]],
	11: [["CREST RUN","BANKED DESCENT","DESCENDING SWEEP","HILLS"],["pillars","heat","slalom","gate"],[-0.65,0.0,0.65,0.0]],
	12: [["WAVE RUN","CAMBER WAVE","WIDE SLALOM","BANKED BOWL"],["weave","gate","orbit","weave"],[0.0,-0.6,0.0,0.6]],
	13: [["CREST RUN","HILLS","GRAND TURN","BANKED TURN"],["orbit","slalom","pillars","gate"],[-0.7,-0.3,0.3,0.7]],
	14: [["WIDE SLALOM","GRAND TURN","BANKED DESCENT","DOUBLE BEND"],["pillars","gate","weave","offset"],[-0.8,0.8,0.0,0.0]],
	15: [["LONG DESCENT","DESCENDING SWEEP","CREST RUN","GRAND TURN"],["orbit","gate","slalom","pillars"],[0.0,0.65,0.0,-0.65]],
	16: [["BANKED DESCENT","CHICANE","WIDE SLALOM","CAMBER WAVE"],["offset","pillars","gate","slalom"],[-0.8,0.0,0.8,0.0]],
	17: [["GRAND TURN","CREST RUN","BANKED BOWL","CHICANE"],["gate","orbit","weave","pillars"],[0.0,-0.9,0.0,0.9]],
	18: [["LONG DESCENT","DOUBLE BEND","CREST RUN","DESCENDING SWEEP"],["offset","gate","offset","weave"],[-0.65,0.65,-0.65,0.65]],
	19: [["CHICANE","CREST RUN","DOUBLE BEND","BANKED DESCENT"],["pillars","slalom","gate","heat"],[0.0,-0.8,0.8,0.0]],
	20: [["WAVE RUN","S CURVE","CAMBER WAVE","WIDE SLALOM"],["weave","offset","gate","weave"],[-0.8,0.0,0.8,0.0]],
	21: [["WIDE SLALOM","CHICANE","GRAND TURN","DOUBLE BEND"],["gate","slalom","gate","offset"],[-0.9,0.0,0.9,0.0]],
	22: [["CREST RUN","WAVE RUN","WIDE BASIN","BANKED BOWL"],["spotlight","orbit","spotlight","gate"],[0.0,0.7,0.0,-0.7]],
	23: [["WIDE SLALOM","CAMBER WAVE","DOUBLE BEND","BANKED DESCENT"],["pillars","weave","gate","offset"],[-0.9,-0.3,0.3,0.9]],
	24: [["CHICANE","DOUBLE BEND","S CURVE","GRAND TURN"],["gate","offset","gate","weave"],[-0.85,-0.85,0.85,0.85,0.0]]
}
# More Spell on You has two acoustically recurring phrase families.
# Alternate hook uses a distinct road shape, challenge order and lane phrase.
const ALTERNATE_HOOKS := {7: [["BANKED TURN","CHICANE","WAVE RUN","CREST RUN"],["offset","pillars","slalom","gate"],[0.75,0.25,-0.25,-0.75]],10: [["GRAND TURN","WAVE RUN","BANKED TURN","DOUBLE BEND"],["gate","pillars","weave","offset"],[0.0,0.65,-0.65,0.0]]}

static func hook_for(mode: int, variant: int = 0) -> Array:
	if variant == 1 and ALTERNATE_HOOKS.has(mode):
		return ALTERNATE_HOOKS[mode]
	return HOOKS.get(mode,[])

const TEMPO := {6:101.0,7:120.0,8:130.3,9:126.0,10:133.0,11:148.4,12:136.9,13:139.7,14:145.8,19:173.9,21:143.9,22:134.3,23:145.5}
const MOTIFS := {
	25:[["WIDE BASIN","TURN","LONG DESCENT"],["HILLS","WIDE BASIN","BANKED TURN"],["LONG DESCENT","S CURVE","WIDE BASIN"]],
	26:[["WAVE RUN","S CURVE","DOUBLE BEND"],["BANKED BOWL","CAMBER WAVE","CHICANE"],["WIDE SLALOM","BANKED TURN","DESCENDING SWEEP"]],
	27:[["CAMBER WAVE","WIDE SLALOM","BANKED TURN"],["WAVE RUN","DOUBLE BEND","GRAND TURN"],["CHICANE","S CURVE","BANKED DESCENT"]],
	15:[["LONG DESCENT","CREST RUN","DESCENDING SWEEP"],["GRAND TURN","BANKED BOWL","WAVE RUN"],["DOUBLE BEND","CHICANE","CREST RUN"],["WIDE BASIN","BANKED TURN","LONG DESCENT"]],
	16:[["CAMBER WAVE","CHICANE","DOUBLE BEND"],["BANKED DESCENT","WIDE SLALOM","GRAND TURN"],["CHICANE","WAVE RUN","BANKED BOWL"]],
	17:[["WIDE BASIN","TURN","BANKED TURN"],["GRAND TURN","BANKED BOWL","CREST RUN"],["CHICANE","DOUBLE BEND","DESCENDING SWEEP"]],
	18:[["LONG DESCENT","BANKED DESCENT","CREST RUN"],["DESCENDING SWEEP","DOUBLE BEND","GRAND TURN"],["CHICANE","WIDE SLALOM","BANKED TURN"]],
	20:[["WAVE RUN","CAMBER WAVE","S CURVE"],["WIDE SLALOM","BANKED BOWL","WAVE RUN"],["DOUBLE BEND","S CURVE","BANKED TURN"]],
	24:[["CHICANE","DOUBLE BEND","S CURVE"],["WIDE SLALOM","BANKED TURN","CHICANE"],["BANKED DESCENT","DESCENDING SWEEP","GRAND TURN"]],
	6:[["WIDE BASIN","LONG DESCENT","TURN"],["CREST RUN","WAVE RUN","BANKED TURN"],["GRAND TURN","BANKED BOWL","CREST RUN"],["DESCENDING SWEEP","HILLS","S CURVE"]],
	7:[["BANKED TURN","WAVE RUN","WIDE SLALOM"],["S CURVE","DOUBLE BEND","CHICANE"],["GRAND TURN","BANKED DESCENT","WAVE RUN"],["WIDE SLALOM","DOUBLE BEND","LONG DESCENT"]],
	9:[["WIDE BASIN","TURN","S CURVE"],["CHICANE","DOUBLE BEND","CAMBER WAVE"],["BANKED TURN","WIDE SLALOM","CHICANE"],["DESCENDING SWEEP","S CURVE","BANKED BOWL"]],
	10:[["CAMBER WAVE","S CURVE","BANKED TURN"],["DOUBLE BEND","BANKED BOWL","WAVE RUN"],["CHICANE","S CURVE","GRAND TURN"],["BANKED DESCENT","DESCENDING SWEEP","CAMBER WAVE"]],
	8:[["GRAND TURN","WAVE RUN","BANKED BOWL"],["WIDE SLALOM","DOUBLE BEND","CHICANE"],["BANKED DESCENT","GRAND TURN","CREST RUN"]],
	11:[["BANKED DESCENT","CREST RUN","HILLS"],["DESCENDING SWEEP","CHICANE","BANKED TURN"],["WAVE RUN","DOUBLE BEND","CREST RUN"]],
	12:[["CAMBER WAVE","BANKED DESCENT","WAVE RUN"],["WIDE SLALOM","BANKED BOWL","CHICANE"],["DESCENDING SWEEP","DOUBLE BEND","CAMBER WAVE"]],
	13:[["HILLS","CREST RUN","BANKED TURN"],["GRAND TURN","CREST RUN","WAVE RUN"],["BANKED BOWL","DESCENDING SWEEP","HILLS"]],
	14:[["BANKED DESCENT","GRAND TURN","DOUBLE BEND"],["WIDE SLALOM","CHICANE","BANKED TURN"],["CREST RUN","DESCENDING SWEEP","WAVE RUN"]],
	19:[["DESCENDING SWEEP","CREST RUN","BANKED DESCENT"],["CHICANE","DOUBLE BEND","WIDE SLALOM"],["BANKED TURN","WAVE RUN","GRAND TURN"]],
	21:[["WIDE SLALOM","S CURVE","BANKED TURN"],["GRAND TURN","DOUBLE BEND","CHICANE"],["BANKED BOWL","DESCENDING SWEEP","WAVE RUN"]],
	22:[["CREST RUN","BANKED TURN","WIDE BASIN"],["BANKED BOWL","WAVE RUN","HILLS"],["GRAND TURN","DOUBLE BEND","BANKED DESCENT"]],
	23:[["WAVE RUN","CAMBER WAVE","BANKED DESCENT"],["WIDE SLALOM","CHICANE","DOUBLE BEND"],["BANKED BOWL","DESCENDING SWEEP","GRAND TURN"]]
}

# Preferred beats per terrain phrase, from spacious low-energy passages to
# the denser high-energy ones. These are design choices, not inferred bars.
# Preserve the proven special layouts for Vegas and Keep Yourself Alive.
const CADENCE_BEATS := {
	6: Vector2(8,5), 7: Vector2(8,6), 8: Vector2(9,7),
	9: Vector2(9,6), 10: Vector2(10,7), 11: Vector2(10,8),
	12: Vector2(9,7), 13: Vector2(10,7), 14: Vector2(10,8),
	15: Vector2(11,8), 16: Vector2(9,7), 17: Vector2(12,9),
	18: Vector2(10,7), 19: Vector2(12,9), 20: Vector2(8,6),
	23: Vector2(10,8), 24: Vector2(9,6)
}

static func phrase_seconds(mode: int, profile: int, activity: float) -> float:
	var baseline := lerpf(4.5,2.8,clampf(activity,0.0,1.0))
	if not CADENCE_BEATS.has(mode) or not AudioProfile.DATA.has(profile):
		return baseline
	var cadence: Vector2 = CADENCE_BEATS[mode]
	var beat_seconds := 60.0/float(AudioProfile.DATA[profile][0])
	var authored := lerpf(cadence.x,cadence.y,clampf(activity,0.0,1.0))*beat_seconds
	return clampf(authored,2.8,4.5)


# Hand-selected musical set pieces: cue index, position within that cue's
# phrase, track shape, unique stage name. No random selection of attractions.
# Existing cue timestamps are arrangement candidates, not listening-verified.
const SET_PIECES := {
	6: [[2,0.38,"GRAND TURN","ORBITAL SLINGSHOT"],[5,0.55,"CREST RUN","STAR RISE"]],
	7: [[3,0.45,"360 BANK","DISCO SPIN"],[8,0.55,"SPLIT ROUTE","DANCE FLOOR DUET"],[11,0.50,"LOOP ROUTE","FINAL TWIRL"]],
	8: [[3,0.56,"GRAND TURN","SPOTLIGHT SWEEP"],[6,0.50,"LOOP ROUTE","CENTER STAGE"],[9,0.55,"360 BANK","ENCORE SPIN"]],
	9: [[1,0.52,"LOOP ROUTE","THE FLOATING RING"],[3,0.55,"CORKSCREW TUNNEL","THE VANISHING ACT"],[4,0.64,"LOOP ROUTE","THE GRAND ILLUSION"],[5,0.45,"STACKED ROUTES","DOUBLE TAKE"],[6,0.42,"360 BANK","FINAL REVEAL"]],
	10: [[2,0.40,"CORKSCREW TUNNEL","HYPNOTIC SPIRAL"],[4,0.55,"LOOP ROUTE","SPELLBOUND RING"],[6,0.50,"STACKED ROUTES","MIRROR WORLDS"],[8,0.58,"360 BANK","ENCHANTMENT"]],
	11: [[2,0.50,"LOOP ROUTE","RING OF FIRE"],[4,0.50,"DESCENDING SWEEP","FLAME DIVE"],[6,0.55,"360 BANK","BLAZING SPIN"]],
	12: [[2,0.46,"BANKED BOWL","STORM FRONT"],[4,0.52,"LOOP ROUTE","CYCLONE"],[6,0.45,"HALFPIPE","RAIN CHANNEL"],[8,0.55,"360 BANK","THUNDER ROLL"],[12,0.58,"LOOP ROUTE","EYE OF THE STORM"]],
	13: [[3,0.50,"GRAND TURN","BRASS ASCENT"],[6,0.60,"LOOP ROUTE","SUMMIT RING"],[7,0.50,"DESCENDING SWEEP","SUNRISE GLIDE"]],
	14: [[3,0.48,"LOOP ROUTE","AMPLIFIER RING"],[6,0.50,"360 BANK","GUITAR SPIN"],[7,0.56,"HALFPIPE","ENCORE RAMP"]],
	15: [[3,0.52,"LOOP ROUTE","ORBITAL LOOP"],[5,0.50,"DESCENDING SWEEP","ROCKET DIVE"],[9,0.45,"CORKSCREW TUNNEL","COMET SPIRAL"],[10,0.55,"LOOP ROUTE","FINAL ORBIT"]],
	16: [[2,0.48,"CORKSCREW TUNNEL","VOLTAGE COIL"],[5,0.45,"LOOP ROUTE","ELECTRIC CIRCUIT"],[10,0.48,"360 BANK","THUNDER ROLL"],[14,0.50,"LOOP ROUTE","HIGH VOLTAGE"]],
	17: [[3,0.55,"GRAND TURN","ROYAL PROCESSION"],[6,0.50,"STACKED ROUTES","TWO THRONES"],[9,0.52,"LOOP ROUTE","CROWN JEWEL"],[14,0.45,"360 BANK","ROYAL ENCORE"]],
	18: [[2,0.50,"LOOP ROUTE","REDLINE LOOP"],[4,0.55,"DESCENDING SWEEP","HIGH GEAR"],[11,0.45,"CORKSCREW TUNNEL","RESTART COIL"],[13,0.58,"LOOP ROUTE","FINAL REDLINE"]],
	19: [[2,0.50,"HALFPIPE","PIANO RAMP"],[5,0.50,"LOOP ROUTE","FIREBALL RING"],[7,0.48,"360 BANK","PIANO SPIN"]],
	20: [[1,0.52,"360 BANK","MIRROR BALL"],[3,0.50,"LOOP ROUTE","DISCO RING"],[4,0.50,"SPLIT ROUTE","DANCE DUET"]],
	# Vegas retains its dense obstacle challenge; lifeline retains every safe zone.
	21: [[3,0.50,"GRAND TURN","JACKPOT SWEEP"],[6,0.50,"DESCENDING SWEEP","MARQUEE DROP"]],
	22: [[4,0.50,"BANKED BOWL","PULSE BOWL"],[7,0.50,"WAVE RUN","LIFELINE WAVE"]],
	23: [[2,0.50,"LOOP ROUTE","SPEAKER RING"],[5,0.55,"HALFPIPE","BASS BOWL"],[9,0.50,"CORKSCREW TUNNEL","AMPLIFIER COIL"],[12,0.50,"LOOP ROUTE","FINAL FEEDBACK"]],
	24: [[3,0.50,"SPLIT ROUTE","CALL AND RESPONSE"],[6,0.50,"360 BANK","RHYTHM REVERSAL"],[12,0.50,"LOOP ROUTE","FINAL RESPONSE"]],
	25: [[3,0.50,"HILLS","CLASSIC CRUISE"],[5,0.50,"BANKED TURN","JUKEBOX TURN"]],
	26: [[2,0.50,"HALFPIPE","FUNK BOWL"],[4,0.50,"LOOP ROUTE","GROOVE RING"],[5,0.50,"360 BANK","FINAL SPIN"]],
	27: [[2,0.50,"SPLIT ROUTE","FORMATION SPLIT"],[4,0.50,"360 BANK","DISCO SPIN"],[5,0.50,"LOOP ROUTE","CELEBRATION RING"]]
}
const COMPLEX_PIECES := ["LOOP ROUTE","CORKSCREW TUNNEL","HALFPIPE","STACKED ROUTES","SPLIT ROUTE","360 BANK"]

static func _place_set_pieces(mode: int, sections: Array[Dictionary], cues: Array, duration: float, intro: float, pre_roll: float) -> void:
	if sections.size() < 5:
		return
	# A custom arrangement can opt into named set pieces at its own exact cue.
	var requested: Array = []
	var custom := false
	for i in range(cues.size()):
		var cue: Dictionary = cues[i]
		if str(cue.get("timing_source","")) == "custom":
			custom = true
		if cue.has("set_piece"):
			requested.append([i,0.5,str(cue["set_piece"]),str(cue.get("label","SET PIECE"))])
	if not custom:
		requested = Preview.track(mode,"set_pieces",SET_PIECES.get(mode,[]))
	for design: Array in requested:
		var cue_index := int(design[0])
		if cue_index < 0 or cue_index >= cues.size():
			continue
		var kind := str(design[2])
		if mode in [6,21,22,25] and kind in COMPLEX_PIECES:
			continue
		var start := float(cues[cue_index]["time"])
		var finish := float(cues[cue_index+1]["time"]) if cue_index+1 < cues.size() else duration
		var target := lerpf(start,finish,float(design[1]))
		var best := -1
		var best_span := 1
		var best_error := INF
		# First use an existing musical section. If it is too short for
		# a full inversion, reserve two contiguous sections in that same
		# cue. This never crosses an accent or checkpoint.
		for span_count in [1,2]:
			for i in range(1,sections.size()-span_count):
				var section := sections[i]
				var last := sections[i+span_count-1]
				var a := float(section["start"])
				var b := float(last["end"])
				if a < maxf(start,maxf(intro+1.0,pre_roll+4.0))-0.001 or b > finish+0.001 or b-a < (2.8 if kind in COMPLEX_PIECES else 1.8):
					continue
				if span_count>1 and (mode in [6,21,22,25,27] or int(section["phase"])!=int(last["phase"]) or b-a>8.0):
					continue
				var safe := true
				for j in range(i,i+span_count):
					if bool(sections[j].get("checkpoint",false)) or not str(sections[j].get("cue_accent","")).is_empty() or sections[j].has("set_piece"):
						safe = false
				for checkpoint: float in checkpoint_times(duration,pre_roll):
					if a < checkpoint+1.5 and b > checkpoint-1.5:
						safe = false
				if sections[i-1].has("set_piece") or sections[i+span_count].has("set_piece"):
					safe = false
				if not safe:
					continue
				var error := absf((a+b)*0.5-target)
				if error < best_error:
					best = i
					best_span = span_count
					best_error = error
			if best>=0:
				break
		if best >= 0:
			if best_span==2:
				sections[best]["end"] = sections[best+1]["end"]
				sections.remove_at(best+1)
			sections[best]["kind"] = kind
			sections[best]["set_piece"] = str(design[3])

static func build(mode: int, duration: float, intro: float, cues: Array, route: Array, pre_roll: float = 0.0, master_matches: bool = true) -> Array[Dictionary]:
	var profile := AudioProfile.profile_mode(mode,duration-pre_roll,master_matches)
	var anchors := PackedFloat64Array([0.0])
	for cue: Dictionary in cues:
		var t := float(cue.get("time",0.0))
		if t > anchors[-1]+0.06 and t < duration-0.06:
			anchors.append(t)
	anchors.append(duration)
	var sections: Array[Dictionary] = []
	var patterns: Array = MOTIFS.get(mode,[])
	for phase in range(anchors.size()-1):
		var begin := anchors[phase]
		var end := anchors[phase+1]
		var span := end-begin
		var activity := AudioProfile.intensity(profile,maxf(0.0,(begin+end)*0.5-pre_roll))
		var count := maxi(1,ceili(span/(phrase_seconds(mode,profile,activity)*Preview.factor(mode,"phrase_length"))))
		var cue: Dictionary = {}
		var cue_index := -1
		for i in range(cues.size()):
			var item: Dictionary = cues[i]
			if absf(float(item.get("time",0.0))-begin) < 0.06:
				cue = item
				cue_index = i
				break
		var chorus := bool(cue.get("checkpoint",false))
		var hook_variant := int(cue.get("hook_variant",0))
		var hook: Array = hook_for(mode,hook_variant)
		# Internal terrain changes land on the same estimated beats as
		# gates and steering. Never move the authored phrase endpoints.
		var seams := PackedFloat64Array([begin])
		var nominal_span := span/float(count)
		for sub in range(1,count):
			var target := lerpf(begin,end,float(sub)/float(count))
			var tolerance := minf(0.38,nominal_span*0.18)
			var low := maxf(seams[-1]+nominal_span*0.60,target-tolerance)
			var high := minf(end-nominal_span*0.60,target+tolerance)
			var seam := target
			if profile >= 0 and target >= pre_roll and high > low:
				seam = AudioProfile.beat_in_window(profile,target-pre_roll,maxf(0.0,low-pre_roll),high-pre_roll)+pre_roll
			seams.append(seam)
		seams.append(end)
		for sub in range(count):
			var start := seams[sub]
			var finish := seams[sub+1]
			var kind := str(route[posmod(phase*3+sub,route.size())]) if not route.is_empty() else "LONG DESCENT"
			if not patterns.is_empty():
				var phrase: Array = patterns[posmod(phase,patterns.size())]
				kind = str(phrase[posmod(sub+int(sub/3),phrase.size())])
				if sub%4 == 3 and not route.is_empty():
					kind = str(route[posmod(phase*7+sub*3,route.size())])
			var energy := AudioProfile.intensity(profile,maxf(0.0,(start+finish)*0.5-pre_roll))
			var track_signature: Dictionary = SIGNATURES.get(mode,{})
			if chorus and not hook.is_empty():
				var hook_geometry: Array = hook[0]
				kind = str(hook_geometry[posmod(sub,hook_geometry.size())])
			elif energy < 0.22 and sub%2 == 0:
				var calm_shapes: Array = track_signature.get("calm",["LONG DESCENT","WIDE BASIN"])
				kind = str(calm_shapes[posmod(phase+sub,calm_shapes.size())])
			elif energy > 0.80 and sub%3 == 2:
				var surge_shapes: Array = track_signature.get("surge",["CREST RUN","GRAND TURN","DOUBLE BEND"])
				kind = str(surge_shapes[posmod(phase+sub,surge_shapes.size())])
			if sub > 0 and kind == "360 BANK":
				kind = "BANKED BOWL"
			if sub > 0 and not sections.is_empty() and kind == str(sections[-1]["kind"]):
				var alternate: Array[String] = ["WAVE RUN","DOUBLE BEND","BANKED DESCENT","CREST RUN","CHICANE"]
				kind = alternate[posmod(mode+phase*3+sub,alternate.size())]
			# Replace generic energy-selected terrain with the authored
			# road score for the actual cue. Retain the established special
			# hazard planners and exact cue entrance shapes. Custom charts
			# use their own geometry and do not inherit a mismatched score.
			var authored_kind := RoadScore.shape(mode,cue_index,sub)
			if not authored_kind.is_empty() and str(cue.get("timing_source",""))!="custom" and (not mode in [6,21,22,27] or Preview.track(mode,"road",null)!=null):
				kind = authored_kind
			if sub == 0 and not str(cue.get("geometry","")).is_empty():
				kind = str(cue["geometry"])
			if finish <= intro or start < 1.8:
				kind = "WIDE BASIN" if mode == 25 else "LONG DESCENT"
			if mode == 25 and not kind in ["WIDE BASIN","LONG DESCENT","TURN","HILLS","BANKED TURN","S CURVE"]:
				kind = "TURN" if sub%2 == 0 else "WIDE BASIN"
			if phase == anchors.size()-2 and sub == count-1:
				kind = "LONG DESCENT"
			sections.append({"start":start,"end":finish,"kind":kind,"phase":phase,"sub":sub,"cue_accent":str(cue.get("accent","")) if sub == 0 else "", "hue":float(cue.get("hue",0.60)), "chorus":chorus, "hook_variant":hook_variant, "checkpoint":false, "energy":energy, "pre_roll":pre_roll, "profile_mode":profile, "label":str(cue.get("label","Opening"))})
	_place_checkpoints(sections,duration,pre_roll)
	_place_set_pieces(mode,sections,cues,duration,intro,pre_roll)
	if mode == QueenOpening.MODE:
		QueenOpening.apply_sections(sections,duration,pre_roll)
		if master_matches:
			QueenLoop.apply_sections(sections,duration,pre_roll)
			QueenAscent.apply_sections(sections,duration,pre_roll)
			QueenOutro.apply_sections(sections,duration,pre_roll)
	if master_matches and mode != QueenOpening.MODE and not cues.is_empty():
		var score: Dictionary = cues[0].get("campaign_show",{})
		CampaignRide.compose(sections,score,duration,pre_roll,intro)
		if mode == WarOpening.MODE and not score.is_empty():
			WarOpening.reserve_drum_straight(sections,pre_roll)
			WarWheel.compose(sections,pre_roll)
	if master_matches and mode == VegasLaunch.MODE:
		VegasLaunch.apply_sections(sections,duration,pre_roll)
		VegasPerformance.reserve_casino_straight(sections,pre_roll)
	# Give the casino cue a clear road. The master-matched Vegas loop now
	# sits after the day/night lighting and before the coin shower.
	var loop_preference := pre_roll+VegasPerformance.LOOP_PREFERRED if master_matches and mode==VegasLaunch.MODE else -1.0
	LevelLoop.require_every_level(sections,intro,pre_roll,duration,loop_preference)
	if mode == 22:
		_place_lifelines(sections,duration,intro,pre_roll)
	return sections

# Keep Yourself Alive: mandatory off-center safe zones on a reachable
# musical cadence. Reserve the approach, not just the crossing plane.
static func _place_lifelines(sections: Array[Dictionary], duration: float, intro: float, pre_roll: float) -> void:
	var previous := -10.0
	var count := 0
	var lanes: Array[float] = [-32.0,30.0,-35.0,34.0,-28.0,36.0,-33.0,29.0]
	for index in range(1,sections.size()-1):
		var section: Dictionary = sections[index]
		if bool(section.get("checkpoint",false)) or CampaignRide.is_kind(str(section["kind"])) or LevelLoop.is_required(str(section["kind"])) or str(section["kind"]) in ["360 BANK","180 BANK","LOOP ROUTE","NARROW BRIDGE","SPLIT ROUTE","STACKED ROUTES"]:
			continue
		var begin := float(section["start"])
		var end := float(section["end"])
		if end-begin<1.30:
			continue
		var earliest := maxf(maxf(begin+0.35,previous+2.10),intro+3.0)
		for at: float in checkpoint_times(duration,pre_roll):
			if earliest>=at-0.25 and earliest<at+1.35:
				earliest=at+1.35
		var latest := end-0.35
		if latest<earliest:
			continue
		var span := end-begin
		var target := clampf(lerpf(begin,end,0.58),earliest,latest)
		var when := rhythmic_time(22,section,target,(earliest-begin)/span,(latest-begin)/span)
		when = clampf(when,earliest,latest)
		if checkpoint_clearance(when,duration,pre_roll):
			continue
		var radius := lerpf(16.0,12.5,float(section.get("energy",0.58)))
		section["lifeline"] = {"time":when,"lane":lanes[posmod(count,lanes.size())],"radius":radius}
		previous=when
		count+=1

# Checkpoints use recording progress, not world distance or estimated chorus cues.
static func checkpoint_times(timeline_duration: float, pre_roll: float = 0.0) -> Array[float]:
	var recording := maxf(0.0,timeline_duration-pre_roll)
	var result: Array[float] = []
	if recording > 0.0:
		for fraction: float in [0.25,0.50,0.75]:
			result.append(pre_roll+recording*fraction)
	return result

static func checkpoint_clearance(t: float, timeline_duration: float, pre_roll: float = 0.0) -> bool:
	for at: float in checkpoint_times(timeline_duration,pre_roll):
		if t >= at-0.0001 and t < at+1.25:
			return true
	return false

static func _place_checkpoints(sections: Array[Dictionary], duration: float, pre_roll: float) -> void:
	# Keep the musical phrase and chorus flags independent of checkpoint location.
	# Reuse nearby section seams to avoid creating tiny, sharply curved chunks.
	for at: float in checkpoint_times(duration,pre_roll):
		var nearest := -1
		var error := 0.65
		for i in range(1,sections.size()):
			var difference := absf(float(sections[i]["start"])-at)
			if int(sections[i]["sub"]) == 0 and int(sections[i]["phase"]) != int(sections[i-1]["phase"]) and difference > 0.000001:
				continue
			if difference <= error and at > float(sections[i-1]["start"])+0.01 and at < float(sections[i]["end"])-0.01:
				error = difference
				nearest = i
		if nearest >= 0:
			sections[nearest-1]["end"] = at
			sections[nearest]["start"] = at
			sections[nearest]["checkpoint"] = true
			continue
		for i in range(sections.size()):
			var section: Dictionary = sections[i]
			if at <= float(section["start"]) or at >= float(section["end"]):
				continue
			var continuation := section.duplicate(true)
			section["end"] = at
			continuation["start"] = at
			continuation["checkpoint"] = true
			continuation["cue_accent"] = ""
			# A checkpoint begins on a regular, readable road surface.
			if str(continuation["kind"]) in ["360 BANK","180 BANK","LOOP ROUTE","GAP CROSSING","SPLIT ROUTE","STACKED ROUTES"]:
				continuation["kind"] = "BANKED TURN"
			sections.insert(i+1,continuation)
			break

# The obstacle rows have different rhythmic phrases rather than the same
# equally spaced three-row pattern. Fractions are snapped to the estimated
# recording grid by rhythmic_time; the special Vegas and lifeline planners
# keep their separate rules.
const ROW_PHRASES := {
	25: [0.23,0.53,0.83],
	26: [0.18,0.43,0.71],
	27: [0.29,0.50,0.76],
	6: [0.25,0.5,0.75],
	7: [0.22,0.47,0.74],
	8: [0.27,0.52,0.78],
	9: [0.2,0.44,0.73],
	10: [0.26,0.56,0.8],
	11: [0.19,0.49,0.72],
	12: [0.24,0.54,0.78],
	13: [0.21,0.46,0.81],
	14: [0.28,0.55,0.79],
	15: [0.2,0.51,0.8],
	16: [0.23,0.48,0.77],
	17: [0.25,0.53,0.82],
	18: [0.18,0.45,0.76],
	19: [0.24,0.5,0.81],
	20: [0.22,0.54,0.76],
	21: [0.25,0.5,0.75],
	22: [0.25,0.5,0.75],
	23: [0.19,0.47,0.79],
	24: [0.21,0.55,0.77]
}

static func row_fraction(mode: int, row: int, count: int) -> float:
	var phrase: Array = ROW_PHRASES.get(mode,[0.25,0.5,0.75])
	if count == 1:
		return float(phrase[1])
	if count == 2:
		return float(phrase[0] if row == 0 else phrase[2])
	return float(phrase[clampi(row,0,2)])

static func row_lane(mode: int, section: Dictionary, index: int, row: int, count: int, offset: float) -> float:
	if bool(section.get("chorus",false)):
		return hook_lane(mode,section,row,offset)
	var phase := int(section.get("phase",0))
	var sub := int(section.get("sub",0))
	var base := lane_for(mode,phase,sub,index,offset)
	var next := lane_for(mode,phase,sub+1,index+1,offset)
	# Follow the song's lane motif through the phrase, with a bounded
	# movement budget so dense rhythmic rows remain readable.
	var blend := 0.0 if count <= 1 else float(row)/float(count-1)
	return base+clampf((next-base)*blend,-12.0,12.0)

static func gate_time(mode: int, section: Dictionary, cues: Array) -> float:
	var start := float(section["start"])
	var finish := float(section["end"])
	var target := lerpf(start,finish,0.52)
	return rhythmic_time(mode,section,target,0.35,0.65)

static func rhythmic_time(mode: int, section: Dictionary, target: float, low: float, high: float) -> float:
	var start := float(section["start"])
	var finish := float(section["end"])
	var pre_roll := float(section.get("pre_roll",0.0))
	var earliest := lerpf(start,finish,low)
	var latest := lerpf(start,finish,high)
	var profile := int(section.get("profile_mode",mode))
	if AudioProfile.DATA.has(profile) and target >= pre_roll:
		return AudioProfile.beat_in_window(profile,target-pre_roll,maxf(0.0,earliest-pre_roll),latest-pre_roll)+pre_roll
	return clampf(target,earliest,latest)

static func hook_lane(mode: int, section: Dictionary, row: int, offset: float) -> float:
	if not bool(section.get("chorus",false)) or not HOOKS.has(mode):
		return lane_for(mode,int(section["phase"]),int(section["sub"]),int(section["sub"])+row,offset)
	var hook: Array = hook_for(mode,int(section.get("hook_variant",0)))
	var lanes: Array = hook[2]
	return float(lanes[posmod(int(section["sub"])+row,lanes.size())])*offset

static func profile(mode: int) -> Dictionary:
	return SIGNATURES.get(mode,{}).duplicate(true)

static func lane_for(mode: int, phase: int, sub: int, index: int, offset: float) -> float:
	var signature: Dictionary = SIGNATURES.get(mode,{})
	var pattern: Array = signature.get("lanes",[-1.0,0.0,1.0,0.0])
	var slot := sub+phase*2
	return float(pattern[posmod(slot,pattern.size())])*offset

static func challenge(mode: int, phase: int, sub: int, chorus: bool, hook_variant: int = 0) -> String:
	if chorus and HOOKS.has(mode):
		var signature: Array = hook_for(mode,hook_variant)[1]
		return str(signature[posmod(sub,signature.size())])
	var track: Dictionary = SIGNATURES.get(mode,{})
	var patterns: Array = track.get("challenges",["slalom","gate","offset","pillars","gate","weave"])
	return str(patterns[posmod(sub+phase*2+(2 if chorus else 0),patterns.size())])

static func obstacle_shape(mode: int, index: int) -> int:
	var track: Dictionary = SIGNATURES.get(mode,{})
	var pool: Array = track.get("shapes",[10,11,12,13,3,8,9])
	return int(pool[posmod(index,pool.size())])
