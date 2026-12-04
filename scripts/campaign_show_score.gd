extends RefCounted
## The show runs only against the actual soundtrack bytes, not title or duration.
const SongLevel = preload("res://scripts/song_level.gd")
const SHAPES := ["gate","tower","fountain","comet","orbit","laser","cloud","wave","road","car","spark","disc","burst","shard"]
const QUEEN := 15
const Ride = preload("res://scripts/campaign_ride.gd")

static func load_for(mode: int, duration: float, pre: float, master_matches: bool) -> Dictionary:
	if not master_matches or mode < 6 or mode > 27 or mode == QUEEN:
		return {}
	var stem := str(SongLevel.metadata_for(mode-6).get("file", ""))
	var path := "res://audio/levels/"+stem+".show.json"
	var f := FileAccess.open(path,FileAccess.READ) if FileAccess.file_exists(path) else null
	if f == null or f.get_length() > 32768:
		return {}
	var score: Variant = JSON.parse_string(f.get_as_text())
	if not valid(score,mode,duration):
		return {}
	score["pre"] = pre
	return score

static func _finite(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func valid(score: Variant, mode: int, length: float) -> bool:
	if not score is Dictionary or score.get("schema",0) != 1 or score.get("mode",0) != mode:
		return false
	if not SongLevel.MASTER_SHA256.has(mode) or score.get("master_sha256","") != SongLevel.MASTER_SHA256[mode]:
		return false
	if score.get("stem","") != SongLevel.metadata_for(mode-6).get("file",""):
		return false
	var duration: Variant = score.get("duration",null)
	if not _finite(duration) or absf(float(duration)-length) > .75:
		return false
	var label: Variant = score.get("master_label","")
	var cues: Variant = score.get("cues",null)
	if not label is String or label.is_empty() or label.length() > 160 or not cues is Array or cues.size() < 4 or cues.size() > 16:
		return false
	if score.has("rides") and not Ride.validate(score["rides"],length):
		return false
	var end := 0.0
	for raw: Variant in cues:
		if not raw is Dictionary:
			return false
		var at: Variant = raw.get("at",null)
		var span: Variant = raw.get("span",null)
		var scale: Variant = raw.get("scale",null)
		if not _finite(at) or not _finite(span) or not _finite(scale):
			return false
		if float(at) < end-.001 or not is_finite(float(at)+float(span)) or float(span) < 2.0 or float(span) > 18.0 or float(scale) < .6 or float(scale) > 2.4:
			return false
		end = float(at)+float(span)
		var side: Variant = raw.get("side",null)
		if end > length+.05 or not raw.get("shape","") in SHAPES or not _finite(side) or absi(int(side)) > 1 or float(side) != float(int(side)):
			return false
		var tint: Variant = raw.get("color","")
		var title: Variant = raw.get("label","")
		if not tint is String or tint.length()!=7 or not tint.begins_with("#") or not Color.html_is_valid(tint):
			return false
		if not title is String or title.strip_edges().is_empty() or title.length()>70:
			return false
	return true

static func active(score: Dictionary, timeline: float) -> Dictionary:
	if score.is_empty():
		return {}
	var t := timeline-float(score.get("pre",0.0))
	for cue: Dictionary in score["cues"]:
		var start := float(cue["at"])
		if start > t:
			return {}
		if t < start+float(cue["span"]):
			return cue
	return {}
