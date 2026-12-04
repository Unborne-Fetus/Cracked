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
const WORD_TIMING_PATH := "res://audio/levels/dont_stop_me_now.words.json"
const CAPTION_LOOKAHEAD := 0.22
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
	var current: Array = lyrics[lo-1]
	return [start, finish, str(current[1]), current[2] if current.size()>2 else []]

static func sung_characters(t: float, span: Array) -> int:
	if span.size() < 4 or t < float(span[0]):
		return 0
	var at := (t+KARAOKE_LEAD)*1000.0
	var highlighted := 0
	for word: Array in span[3]:
		if at < float(word[2]):
			break
		if at < float(word[3]):
			var proportion := inverse_lerp(float(word[2]),float(word[3]),at)
			return clampi(int(lerpf(float(word[0]),float(word[1]),proportion))+1,int(word[0])+1,int(word[1]))
		highlighted = int(word[1])
	var timings: Array = span[3]
	if not timings.is_empty() and at >= float(timings[-1][3]):
		return str(span[2]).length()
	return highlighted

static func load_lyrics() -> Array:
	return load_for_stem("dont_stop_me_now")

static func load_for_stem(stem: String) -> Array:
	if not stem.is_valid_identifier():
		return []
	var lyric_path := "res://audio/levels/"+stem+".lrc"
	var word_path := "res://audio/levels/"+stem+".words.json"
	if not FileAccess.file_exists(lyric_path):
		return []
	var source := FileAccess.open(lyric_path, FileAccess.READ)
	if source == null or source.get_length() > 65536:
		return []
	var lyrics := parse_lyrics(source.get_as_text())
	var timing := FileAccess.open(word_path, FileAccess.READ) if FileAccess.file_exists(word_path) else null
	if timing == null or timing.get_length() > 65536:
		return lyrics
	var parsed: Variant = JSON.parse_string(timing.get_as_text())
	if not parsed is Dictionary or parsed.get("schema",0) != 1 or not parsed.get("rows") is Dictionary:
		return lyrics
	return apply_word_timing(lyrics,parsed["rows"])

static func apply_word_timing(lyrics: Array, timed: Dictionary) -> Array:
	var result: Array = []
	var prior := -1.0
	var prior_sung_until := -1.0
	for row: Array in lyrics:
		var cue := float(row[0])
		var line := str(row[1])
		var raw: Variant = timed.get(str(roundi(cue*1000.0)), [])
		var words: Array = []
		if raw is Array and raw.size() <= 64:
			var position := 0
			var last_t := 0.0
			for word: Variant in raw:
				if not word is Array or word.size() != 4 or not (word[0] is float or word[0] is int) or not (word[1] is float or word[1] is int) or not (word[2] is float or word[2] is int) or not (word[3] is float or word[3] is int):
					continue
				var a := int(word[0])
				var b := int(word[1])
				var from := float(word[2])
				var to := float(word[3])
				if not is_finite(from) or not is_finite(to) or a < position or b <= a or b > line.length() or from < last_t or to <= from or to > 240000.0:
					continue
				words.append([a,b,from,to])
				position = b
				last_t = from
		# Show the upcoming text just ahead of the attack. With separated
		# lead/backing rows, the next utterance takes over when it starts.
		if not words.is_empty():
			var attack := float(words[0][2])/1000.0
			var earliest := attack-CAPTION_LOOKAHEAD
			# Don't cut the preceding held word short just to preview
			# this line. If vocals overlap, switch on the new attack.
			cue = maxf(0.05,maxf(earliest,minf(prior_sung_until,attack)-KARAOKE_LEAD))
			prior_sung_until = float(words[-1][3])/1000.0
		else:
			prior_sung_until = -1.0
		cue = maxf(cue,prior+0.01)
		result.append([cue,line,words])
		prior = cue
	return result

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
