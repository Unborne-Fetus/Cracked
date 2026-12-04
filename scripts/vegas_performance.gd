extends RefCounted
## The visual score is attached only to the master-matched Vegas level.
const MODE := 21
const FIRE_START := 9.71
const FIRE_END := 19.47
const CROWD_START := 20.045
const CROWD_END := 29.83
const ROULETTE_START := 43.15
const ROULETTE_END := 54.0
const SLOT_START := 52.80
const SLOT_END := 57.20
const SLOT_STRAIGHT := "VEGAS CASINO STRAIGHT"
const LOOP_PREFERRED := 85.5
const COIN_START := 89.55
const COIN_END := 94.0
const AFTERGLOW := 2.45
const DICE_START := 103.43
const DICE_END := 108.50
const FINALE_START := 110.0
# End of the final held word on the bundled Elvis master, not the
# instrumental fade or the later empty caption row.
const VOCAL_END := 129.750
const BURNOUT_DELAY := 3.0
const BURNOUT_LENGTH := .58
const WHITEOUT_LEAD := 3.20

static func reserve_casino_straight(sections: Array[Dictionary], pre: float) -> void:
	# Keep the whole approach and the fixed roadside anchor on the same
	# straight grade, without moving lyric cues, timing or checkpoints.
	for section: Dictionary in sections:
		if float(section["end"])-pre <= SLOT_START or float(section["start"])-pre >= SLOT_END+1.0:
			continue
		if not bool(section.get("checkpoint",false)) and not section.has("campaign_ride"):
			section["kind"] = SLOT_STRAIGHT
			section["set_piece"] = "CASINO STRAIGHT"

static func finale(t: float, duration: float) -> Vector2:
	if t < FINALE_START or duration < FINALE_START+4.0:
		return Vector2.ZERO
	var cutoff := minf(duration,VOCAL_END+BURNOUT_DELAY)
	var end_rise := cutoff-BURNOUT_LENGTH
	var ramp := smoothstep(FINALE_START,end_rise,t)
	var burn := smoothstep(end_rise,cutoff,t)
	return Vector2(ramp*(1.0-burn)*(1.0-finale_flicker(t,cutoff)),burn)

static func finale_flicker(t: float, cutoff: float) -> float:
	# Two uneven, smoothly eased power dips before a clean final peak.
	var first := 0.36*(1.0-smoothstep(0.0,.19,absf(t-(cutoff-1.24))))
	var second := 0.48*(1.0-smoothstep(0.0,.14,absf(t-(cutoff-.86))))
	return maxf(first,second)

# A separate late exposure curve keeps the long build gradual, then
# washes to near-white once before the half-second power-down.
static func finale_bloom(t: float, duration: float) -> float:
	if duration < FINALE_START+4.0:
		return 0.0
	var cutoff := minf(duration,VOCAL_END+BURNOUT_DELAY)
	var peak := cutoff-BURNOUT_LENGTH
	var pulse := smoothstep(peak-WHITEOUT_LEAD,peak,t)*(1.0-smoothstep(peak,cutoff,t))
	return pulse*(1.0-finale_flicker(t,cutoff))

const DUSK_START := 76.331
const MIDNIGHT := 77.66
const DAWN_START := 78.293
const DAWN_PEAK := 79.53
const PALETTE_END := 80.4

static func day_night(t: float) -> Vector3:
	if t < DUSK_START or t >= PALETTE_END:
		return Vector3.ZERO
	var strength := smoothstep(DUSK_START,DUSK_START+.28,t)*(1.0-smoothstep(DAWN_PEAK,PALETTE_END,t))
	var night := smoothstep(DUSK_START,MIDNIGHT,t)*(1.0-smoothstep(DAWN_START,DAWN_PEAK,t))
	return Vector3(strength,night,(t-DUSK_START)*5.4)


static func chorus_holds(lyrics: Array) -> Array[Vector3]:
	var holds: Array[Vector3] = []
	var refrain := 0
	for row: Array in lyrics:
		if row.size()<3:
			continue
		var line := str(row[1]).to_lower()
		if line.count("viva") < 2 or not line.contains("las vegas"):
			continue
		refrain += 1
		for word: Array in row[2]:
			var written := line.substr(int(word[0]),int(word[1])-int(word[0])).strip_edges().trim_suffix(",")
			if written != "viva":
				continue
			var a := float(word[2])/1000.0
			var b := float(word[3])/1000.0
			holds.append(Vector3(a,maxf(a+.40,b),1.0 if refrain==2 else 0.0))
	return holds

static func stage_light(t: float, holds: Array[Vector3]) -> Vector2:
	var amount := 0.0
	var rainbow := 0.0
	for hold: Vector3 in holds:
		if t < hold.x or t >= hold.y+AFTERGLOW:
			continue
		var hit := smoothstep(hold.x,hold.y,t)*(1.0-smoothstep(hold.y,hold.y+AFTERGLOW,t))
		amount = maxf(amount,hit)
		if hold.z>0.0:
			rainbow = maxf(rainbow,hit)
	return Vector2(amount,rainbow)
