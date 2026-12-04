extends RefCounted
## Timecode of the shipped studio recording, not race distance or wall time.
const STARS := 34.71
const RACE := 42.69
const FIRE := 51.95
const LIGHT := 59.61
const PEAK := 59.83
const LIGHT_END := 62.15
const BOOST_END := 62.48
const SECOND_FIRE := 105.35
const SECOND_LIGHT := 113.48
const SECOND_LIGHT_END := 115.74
const MARS := 88.45
const MARS_END := 93.06
# On the last sung word of the buildup, not on the opening of the line.
const EXPLODE := 103.92
const BLAST_DURATION := 5.15
const TRACK_FIRE := 149.14
const TRACK_FIRE_END := 157.89
const THIRD_LIGHT := TRACK_FIRE_END
const THIRD_LIGHT_END := 160.05

static func blast_age(t: float) -> float:
	var age := t - EXPLODE
	return maxf(0.0, age) if t >= EXPLODE and t < EXPLODE + BLAST_DURATION else -1.0
# Color only: keep caption boundaries and all choreography at their cues.
const KARAOKE_LEAD := 0.12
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

static func rider_burning(t: float) -> bool:
	return (t >= FIRE and t < LIGHT) or (t >= SECOND_FIRE and t < SECOND_LIGHT)

static func white_trail(t: float) -> bool:
	return (t >= LIGHT and t < LIGHT_END) or (t >= SECOND_LIGHT and t < SECOND_LIGHT_END)

static func boost_knots() -> Array:
	var entries: Array = []
	for span: Array in [[LIGHT, LIGHT_END], [SECOND_LIGHT, SECOND_LIGHT_END]]:
		var start := float(span[0])
		var finish := float(span[1])
		entries.append_array([start, start+PEAK-LIGHT, finish, finish+BOOST_END-LIGHT_END])
	return entries

static func pace(t: float) -> float:
	var start := SECOND_LIGHT if t >= SECOND_LIGHT else LIGHT
	var finish := SECOND_LIGHT_END if t >= SECOND_LIGHT else LIGHT_END
	return 1.0 + 0.35 * smoothstep(start, start+PEAK-LIGHT, t) * (1.0 - smoothstep(finish, finish+BOOST_END-LIGHT_END, t))

static func caption(t: float, lyrics: Array) -> String:
	var span := caption_window(t, lyrics)
	return "" if span.is_empty() else str(span[2])

static func caption_window(t: float, lyrics: Array) -> Array:
	if lyrics.is_empty():
		for row: Array in CUE_CAPTIONS:
			if t >= float(row[0]) and t < float(row[1]):
				return row
		return []
	var lo := 0
	var hi := lyrics.size()
	while lo < hi:
		var mid := (lo + hi) >> 1
		if float(lyrics[mid][0]) <= t:
			lo = mid + 1
		else:
			hi = mid
	if lo == 0 or t - float(lyrics[lo-1][0]) >= 9.0:
		return []
	var start := float(lyrics[lo-1][0])
	var finish := minf(start+9.0, float(lyrics[lo][0])) if lo < lyrics.size() else start+9.0
	return [start, finish, str(lyrics[lo-1][1])]

static func sung_characters(t: float, span: Array) -> int:
	if span.is_empty():
		return 0
	var start := float(span[0])
	var finish := float(span[1])
	var line := str(span[2])
	if t < start or line.is_empty():
		return 0
	t += KARAOKE_LEAD
	# Use known internal vocal anchors on lines with named events. Most
	# lines have a line timestamp only, so interpolate their karaoke fill.
	var next_mark := -1.0
	var split_at := -1
	if is_equal_approx(start, 0.05):
		next_mark = 1.65
		split_at = line.find("I'm")
	elif is_equal_approx(start, 38.06):
		next_mark = 38.72
		split_at = line.find("defying")
	elif is_equal_approx(start, 101.47):
		next_mark = EXPLODE
		split_at = line.find("explode")
	var pace_end := finish - minf(0.25,(finish-start)*0.09)
	if split_at > 0 and next_mark > start and next_mark < finish:
		if t < next_mark:
			return clampi(int(remap(t,start,next_mark,0.0,float(split_at)))+1,1,split_at)
		return clampi(int(remap(t,next_mark,maxf(pace_end,next_mark+0.01),float(split_at),float(line.length())))+1,split_at,line.length())
	return clampi(int(remap(t,start,maxf(pace_end,start+0.01),0.0,float(line.length())))+1,1,line.length())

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
