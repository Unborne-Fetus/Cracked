extends RefCounted
## Timecode of the shipped studio recording, not race distance or wall time.
const STARS := 34.71
const RACE := 42.69
const FIRE := 51.95
const LIGHT := 59.61
const PEAK := 59.83
const LIGHT_END := 62.15
const BOOST_END := 62.48
const MARS := 88.45
const MARS_END := 93.06
# On the last sung word of the buildup, not on the opening of the line.
const EXPLODE := 103.92
const BLAST_DURATION := 5.15

static func blast_age(t: float) -> float:
	var age := t - EXPLODE
	return maxf(0.0, age) if t >= EXPLODE and t < EXPLODE + BLAST_DURATION else -1.0
const LYRICS_PATH := "res://audio/levels/dont_stop_me_now.lrc"
# Only supplied cue excerpts, until a timed lyric file is present.
const CUE_CAPTIONS := [
	[8.5, 13.0, "I feel alive"],
	[34.71, 38.72, "Shooting star"],
	[38.72, 42.69, "Defying the laws of gravity"],
	[42.69, 47.0, "Racing car"],
	[51.95, 55.5, "Burning through the sky"],
	[59.61, 62.15, "Traveling at the speed of light"],
	[88.45, 93.06, "Rocket ship on my way to Mars"],
]

static func pace(t: float) -> float:
	return 1.0 + 0.35 * smoothstep(LIGHT, PEAK, t) * (1.0 - smoothstep(LIGHT_END, BOOST_END, t))

static func caption(t: float, lyrics: Array) -> String:
	if lyrics.is_empty():
		for row: Array in CUE_CAPTIONS:
			if t >= float(row[0]) and t < float(row[1]):
				return str(row[2])
		return ""
	var lo := 0
	var hi := lyrics.size()
	while lo < hi:
		var mid := (lo + hi) >> 1
		if float(lyrics[mid][0]) <= t:
			lo = mid + 1
		else:
			hi = mid
	if lo == 0 or t - float(lyrics[lo-1][0]) >= 9.0:
		return ""
	return str(lyrics[lo-1][1])

static func load_lyrics() -> Array:
	if not FileAccess.file_exists(LYRICS_PATH):
		return []
	var source := FileAccess.open(LYRICS_PATH, FileAccess.READ)
	if source == null or source.get_length() > 65536:
		return []
	return parse_lyrics(source.get_as_text())

static func parse_lyrics(source: String) -> Array:
	var tag := RegEx.create_from_string("^\\[([0-9]{1,3}):([0-5][0-9])(?:[.:]([0-9]{1,3}))?\\]")
	var rows: Array = []
	for line: String in source.split("\n", false):
		var rest := line.strip_edges()
		var times: Array[float] = []
		while times.size() < 32:
			var stamp := tag.search(rest)
			if stamp == null:
				break
			var fractional := stamp.get_string(3)
			var fraction := float("0." + fractional) if not fractional.is_empty() else 0.0
			times.append(float(stamp.get_string(1))*60.0 + float(stamp.get_string(2)) + fraction)
			rest = rest.substr(stamp.get_end())
		for seconds: float in times:
			rows.append([seconds, rest.strip_edges().left(160)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return rows
