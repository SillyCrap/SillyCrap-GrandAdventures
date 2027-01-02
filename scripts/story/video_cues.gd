extends RefCounted
## Timed subtitle cues for a baked opening film.
## Accepts the owner's cues_v2 shape (`lines` with start/end/text) and a
## simpler `cues` array. A missing or unreadable file yields no subtitles.

static func load_cues(path: String) -> Array:
	if path.is_empty() or not FileAccess.file_exists(path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	var rows: Array = []
	if parsed.get("lines") is Array:
		rows = parsed.lines
	elif parsed.get("cues") is Array:
		rows = parsed.cues
	var cues: Array = []
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var start := float(row.get("start", row.get("t", -1.0)))
		var finish := float(row.get("end", -1.0))
		if finish < 0.0:
			finish = start + float(row.get("duration", 0.0))
		var text := String(row.get("text", row.get("line", ""))).strip_edges()
		if text.is_empty() or start < 0.0 or finish <= start:
			continue
		cues.append({
			"start": start,
			"end": finish,
			"text": text,
			"speaker": String(row.get("speaker", "")),
		})
	cues.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.start) < float(b.start))
	return cues


static func cue_at(cues: Array, time: float) -> Dictionary:
	for cue in cues:
		if time >= float(cue.start) and time < float(cue.end):
			return cue
	return {}


static func sidecar_for(video_path: String) -> String:
	if video_path.is_empty():
		return ""
	var base := video_path.get_basename()
	for candidate in [base + "_cues.json", base + ".json", video_path.get_base_dir().path_join("opening_cues.json")]:
		if FileAccess.file_exists(candidate):
			return candidate
	return ""
