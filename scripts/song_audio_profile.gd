extends RefCounted
const SongLevel = preload("res://scripts/song_level.gd")
## Aggregate intensity from 4-second windows (spectral energy and onset density).
## Tempo and local 16-second phase estimates from the supplied masters.
## These are approximate rhythmic grids, not verified musical downbeats.
const DATA := {
	24: [108.11,"057657578898687866788895877677899967786768899677000",[0.474,0.45,0.159,0.301,0.197,0.413,0.449,0.536,0.281,0.2,0.512,0.316,0.218]],
	18: [179.3,"21345788788888888888885888878888888881000025568898888899989998976678760",[0.171,0.105,0.08,0.088,0.156,0.086,0.097,0.149,0.201,0.157,0.052,0.124,0.266,0.253,0.282,0.275,0.062,0.21]],
	17: [156.83,"1675122332249899986888768898776777776888888872000",[0.172,0.372,0.148,0.112,0.003,0.37,0.018,0.071,0.074,0.066,0.149,0.219,0]],
	16: [133.71,"00001112334555556666666667767787777887775898778888887777898988899999997410",[0.128,0.149,0.198,0.264,0.303,0.326,0.364,0.429,0.05,0.107,0.304,0.343,0.366,0.215,0.09,0.358,0.433,0.264,0.405]],
	15: [154.64,"0123421078777888877778878898896779887999998888962222100",[0.349,0.008,0.09,0.177,0.113,0.07,0.066,0.008,0.267,0.25,0.175,0.142,0.06,0.336]],
	6: [100.8,"0000066657766067778666767676676641767777677787677787777776530000",[0.016,0.342,0.452,0.528,0.242,0.357,0.377,0.397,0.316,0.48,0.051,0.079,0.39,0.077,0.582,0.191]],
	7: [119.77,"34767466517576766386666888878878687787784000",[0.358,0.469,0.124,0.063,0.327,0.286,0.205,0.25,0.303,0.379,0.421]],
	8: [130.38,"03233356445364436655557667446555565336676666655675778677556757757675667876510000",[0.421,0.424,0.404,0.392,0.381,0.359,0.349,0.336,0.313,0.296,0.24,0.24,0.213,0.191,0.18,0.158,0.147,0.138,0.072,0.079]],
	9: [125.45,"44555744655456875656467658588567564465455996645535373545651000",[0.362,0.045,0.135,0.15,0.15,0.153,0.147,0.166,0.123,0.074,0.011,0.467,0.389,0.272,0.176,0.158]],
	10: [132.23,"444553454557657566556656657645355556464556767565545756775674554556559576473000",[0.325,0.42,0.008,0.034,0.066,0.135,0.151,0.201,0.196,0.173,0.25,0.236,0.26,0.258,0.237,0.174,0.068,0.396,0.209,0.145]],
	11: [148.25,"000236888887878787788787778778778888878999889988420",[0.341,0.365,0.013,0.088,0.119,0.19,0.121,0.163,0.237,0.219,0.138,0.063,0.153]],
	12: [136.84,"7452213445345467775766477885567588577743211357764465676644535589978888877998600000",[0.186,0.286,0.332,0.403,0.43,0.004,0.001,0.019,0.438,0.022,0.431,0.409,0.38,0.352,0.338,0.314,0.287,0.255,0.207,0.164,0.151]],
	13: [139.34,"032567655758777788888888887677777777672000",[0.15,0.215,0.143,0.056,0.143,0.213,0.259,0.001,0.131,0.314,0.409]],
	14: [145.96,"354555545656665666755666676756556665563000",[0.23,0.345,0.053,0.151,0.173,0.361,0.091,0.155,0.234,0.173,0.276]],
	19: [174.01,"102873672487567687572777589989985568600",[0.102,0.083,0.217,0.254,0.176,0.088,0.007,0.284,0.021,0.283]],
	21: [143.67,"1376788647678975576888978888556542000",[0.365,0.308,0.247,0.184,0.106,0.157,0.187,0.185,0.085,0.097]],
	22: [135.36,"022113775676676567546875567578667876665655722166656765300",[0.212,0.137,0.26,0.068,0.35,0.419,0.24,0.19,0.032,0.402,0.255,0.001,0.246,0.055,0.224]],
	23: [145.92,"0444676777678776777776776897667764367777676877777776766766787677767540000",[0.205,0.045,0.264,0.381,0.045,0.038,0.016,0.004,0.109,0.107,0.238,0.121,0.07,0.093,0.179,0.101,0.371,0.22,0.4]]
}

# Smooth residual phase corrections fitted on alternating audio onsets.
# Retained only where independent beats improve by >=5% and exceed half-beat controls.
const PHASE_CORRECTIONS := {
	6: [-0.17,-0.08,0.055,-0.02,-0.095,0.07,0.1,0.01,0.07,-0.02,-0.095,0.04,0.085,-0.02,-0.17,-0.005],
	7: [-0.005,0.17,0.0,0.085,-0.02,0.055,0.07,0.145,-0.05,-0.05,0.0],
	8: [-0.0007,-0.0007,0.0143,0.0143,0.0293,0.0143,0.0,-0.0007,0.0143,0.0143,0.0443,0.0143,0.0143,0.0293,-0.0007,0.0593,0.0,0.0293,0.0743,0.0143],
	9: [-0.095,-0.065,-0.02,0.025,0.01,0.01,0.025,-0.005,0.055,0.025,0.04,0.04,0.04,0.07,0.025,0.0],
	10: [-0.0434,0.0316,-0.0134,-0.0134,0.0016,-0.0134,0.0016,0.0,0.0316,-0.0134,-0.0284,0.0316,-0.0134,0.0316,0.0316,0.0616,0.0616,0.0616,0.1066,0.0],
	11: [-0.0707,-0.0107,-0.0107,0.0193,0.0,0.0193,0.0,-0.0107,-0.0407,0.0193,0.0943,0.1093,-0.1157],
	13: [-0.035,-0.065,0.07,0.085,0.04,0.155,0.115,0.04,0.04,0.04,0.115],
	14: [-0.028,-0.058,-0.043,-0.058,0.017,-0.148,-0.073,-0.013,0.0,0.017,-0.073],
	15: [-0.0347,-0.0797,-0.1097,-0.0797,0.0103,-0.0347,-0.0647,0.0,0.0553,-0.0647,-0.0047,-0.0347,-0.0497,-0.0047],
	16: [-0.0115,-0.0265,-0.0415,-0.0415,-0.0415,-0.0265,-0.0115,-0.0715,-0.0565,-0.0565,-0.1615,-0.0565,-0.0265,0.0185,0.0185,0.0335,0.1535,0.0635,0.0485],
	17: [-0.0027,-0.0177,-0.0477,-0.0177,0.0273,-0.0627,-0.0477,-0.0777,-0.0177,-0.0477,-0.1227,-0.0477,-0.0327],
	18: [-0.0305,-0.1055,-0.0755,-0.0905,-0.1205,-0.0455,-0.0455,-0.0755,-0.1055,-0.0455,0.0445,-0.0155,-0.1205,-0.1205,-0.1205,-0.1205,-0.0455,-0.0155],
	19: [-0.0491,0.0259,-0.1241,0.0,0.0409,0.0559,0.0409,0.0259,-0.0641,0.0109],
	21: [0.0447,0.0447,0.0747,0.0447,0.1047,-0.0603,0.0747,0.0597,0.0747,-0.0153],
	22: [0.0,-0.0246,-0.0696,0.1104,0.0054,0.0204,-0.0396,0.0,0.1596,0.0504,-0.0546,0.0,0.1554,-0.0696,-0.0246],
	23: [-0.043,-0.088,-0.088,-0.043,-0.028,0.032,0.002,0.002,-0.103,0.062,0.107,0.032,0.002,-0.058,-0.028,0.047,0.092,0.047,-0.028]
}

# An alternate edit is not necessarily a time-stretched copy of the master.
# Keep its route identity, but never claim the original measured beats fit it.
static func profile_mode(mode: int, duration: float) -> int:
	if not DATA.has(mode):
		return -1
	if duration <= 0.0:
		return mode
	var reference := float(SongLevel.metadata_for(mode-6).get("preview_seconds",duration))
	return mode if absf(reference-duration) <= maxf(2.0,reference*0.01) else -1

static func intensity(mode: int, audio_time: float) -> float:
	if not DATA.has(mode):
		return 0.58
	var data: Array = DATA[mode]
	var envelope: String = data[1]
	var position := maxf(0.0,audio_time/4.0-0.5)
	var index := clampi(int(position),0,envelope.length()-1)
	var next := mini(index+1,envelope.length()-1)
	return lerpf(float(envelope.substr(index,1)),float(envelope.substr(next,1)),fposmod(position,1.0))/9.0

static func nearest_beat(mode: int, audio_time: float) -> float:
	if not DATA.has(mode):
		return audio_time
	var period := 60.0/float(DATA[mode][0])
	return beat_in_window(mode,audio_time,audio_time-period,audio_time+period)

# Invert the same continuous beat phase used by steering pulses. A bounded
# search never introduces a discontinuity at a 16-second phase boundary.
static func beat_in_window(mode: int, target: float, low: float, high: float) -> float:
	if not DATA.has(mode) or high <= low:
		return clampf(target,low,high)
	var first := ceili(beat_cycles(mode,low,1.0,1.0)-0.000001)
	var last := floori(beat_cycles(mode,high,1.0,1.0)+0.000001)
	if first > last:
		return clampf(target,low,high)
	var beat := float(clampi(roundi(beat_cycles(mode,target,1.0,1.0)),first,last))
	var left := low
	var right := high
	for iteration in range(18):
		var middle := (left+right)*0.5
		if beat_cycles(mode,middle,1.0,1.0) < beat:
			left = middle
		else:
			right = middle
	return (left+right)*0.5

# Smoothly follow local beat phase estimates for continuous gameplay motion.
# Unwrap adjacent phases around one beat, so a phase near zero can blend with
# one near the end of the period without a visible or controllable jump.
static func beat_cycles(mode: int, audio_time: float, beats_per_cycle: float, fallback_seconds: float) -> float:
	if not DATA.has(mode):
		return audio_time/maxf(0.01,fallback_seconds)
	var data: Array = DATA[mode]
	var phases: Array = data[2]
	var period := 60.0/float(data[0])
	var block := clampi(int(maxf(0.0,audio_time)/16.0),0,phases.size()-1)
	var phase := float(phases[0])
	for i in range(1,block+1):
		phase += wrapf(float(phases[i])-phase,-period*0.5,period*0.5)
	var blend := smoothstep(0.0,16.0,maxf(0.0,audio_time)-float(block)*16.0)
	if block+1 < phases.size():
		var next_phase := phase+wrapf(float(phases[block+1])-phase,-period*0.5,period*0.5)
		phase = lerpf(phase,next_phase,blend)
	if PHASE_CORRECTIONS.has(mode):
		var corrections: Array = PHASE_CORRECTIONS[mode]
		phase += lerpf(float(corrections[block]),float(corrections[mini(block+1,corrections.size()-1)]),blend)
	return (audio_time-phase)/(period*maxf(1.0,beats_per_cycle))
