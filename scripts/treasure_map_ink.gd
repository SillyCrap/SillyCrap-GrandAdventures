extends Control
class_name TreasureMapInk
## Parchment survey sketch. Routes and landmarks are only inked after a visit.
## Projected positions are authored by the map data, not live GPS coordinates.

const PAPER := Color("#e9cc92")
const SEPIA := Color("#482d20")
const FRAME := Color("#795338")
const TRACK := Color("#963f30")
const SKY_ROUTE := Color("#28656a")
const WASH := Color(0.35, 0.23, 0.14, 0.18)
const HALO := Color("#f6e1ae")

var _entries: Array[Dictionary] = []
var _known := {}
var _here := ""
var _page := Rect2()
var _map := Rect2()
var _font: Font
var _type_size := 12
var _pen := 1.0
var _labeled: Array[Rect2] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)
	queue_redraw()


func set_map(entries: Array, visited: Dictionary, marker_id: String) -> void:
	_entries.clear()
	_known.clear()
	_here = marker_id
	# Copy just the discovered entries so drawing cannot reveal unknown landmarks.
	for value in entries:
		if not (value is Dictionary):
			continue
		var entry: Dictionary = value
		var id := str(entry.get("id", ""))
		var uv: Variant = entry.get("uv")
		if id.is_empty() or not bool(visited.get(id, false)) or not (uv is Vector2) or _known.has(id):
			continue
		var copy := entry.duplicate(true)
		copy["uv"] = (uv as Vector2).clamp(Vector2.ZERO, Vector2.ONE)
		_entries.append(copy)
		_known[id] = copy
	queue_redraw()


func _draw() -> void:
	if size.x < 92.0 or size.y < 76.0:
		return
	_font = ThemeDB.fallback_font
	_pen = clampf(minf(size.x, size.y) / 255.0, 0.63, 1.65)
	_type_size = clampi(roundi(minf(size.x * 0.045, size.y * 0.048)), 11, 20)
	_page = Rect2(Vector2(5, 4), size - Vector2(11, 10))
	_paper()
	var top := float(_type_size) + 16.0
	var bottom := float(_type_size) + 10.0
	_map = Rect2(Vector2(_page.position.x + 19.0 * _pen, _page.position.y + top),
		Vector2(_page.size.x - 38.0 * _pen, _page.size.y - top - bottom))
	_landscape()
	_routes()
	_labeled.clear()
	for entry in _entries:
		var uv: Vector2 = entry["uv"]
		var p := _at(uv)
		_labeled.append(Rect2(p - Vector2.ONE * (9.0 * _pen), Vector2.ONE * (18.0 * _pen)))
		_pin(entry, p)
	# Give the current location priority when there is little room for labels.
	if _known.has(_here):
		var current: Dictionary = _known[_here]
		_caption(current, _at(current["uv"]))
	for entry in _entries:
		if str(entry["id"]) != _here and str(entry["kind"]) == "dock":
			_caption(entry, _at(entry["uv"]))
	for entry in _entries:
		if str(entry["id"]) != _here and str(entry["kind"]) != "dock":
			_caption(entry, _at(entry["uv"]))
	_text("THE MOUNTAIN", _page.position + Vector2(10.0, float(_type_size) + 6.0),
		_type_size + 1, SEPIA)
	if _page.size.x > 220.0:
		var subtitle := "EXPEDITION CHART"
		var sub_size := maxi(9, _type_size - 3)
		_text(subtitle, Vector2(_page.end.x - 10.0 - _width(subtitle, sub_size),
			_page.position.y + float(_type_size) + 5.0), sub_size, FRAME)
	_footer()


func _paper() -> void:
	var tl := _page.position
	var br := _page.end
	var cut := 5.0 * _pen
	var outline := PackedVector2Array([
		tl + Vector2(cut, 0), Vector2(br.x - cut, tl.y + 1),
		Vector2(br.x, tl.y + cut), Vector2(br.x - 1, br.y - cut),
		br - Vector2(cut * 1.5, 1), Vector2(tl.x + cut, br.y),
		Vector2(tl.x, br.y - cut), tl + Vector2(1, cut)])
	var shadow := PackedVector2Array()
	for v in outline:
		shadow.append(v + Vector2(2, 4) * _pen)
	draw_colored_polygon(shadow, Color(0.10, 0.06, 0.04, 0.63))
	draw_colored_polygon(outline, PAPER)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14772
	for i in range(54):
		var pos := tl + Vector2(rng.randf_range(8.0, _page.size.x - 8.0),
			rng.randf_range(8.0, _page.size.y - 8.0))
		var radius := rng.randf_range(1.3, 6.5) * _pen
		draw_circle(pos, radius, Color(0.40, 0.22, 0.09, rng.randf_range(0.015, 0.05)), true, -1.0, true)
	outline.append(tl + Vector2(cut, 0))
	draw_polyline(outline, FRAME, 1.6 * _pen, true)
	var inset := _page.grow(-5.0 * _pen)
	draw_rect(inset, Color(0.47, 0.30, 0.17, 0.45), false, _pen)


func _at(uv: Vector2) -> Vector2:
	return _map.position + uv * _map.size


func _landscape() -> void:
	# Generic mountain wash: independent of undiscovered pins and crossings.
	for y in range(1, 5):
		draw_line(_at(Vector2(0, float(y) * 0.2)), _at(Vector2(1, float(y) * 0.2)),
			Color(0.49, 0.33, 0.19, 0.12), _pen, true)
	for x in range(1, 7):
		draw_line(_at(Vector2(float(x) / 7.0, 0)), _at(Vector2(float(x) / 7.0, 1)),
			Color(0.49, 0.33, 0.19, 0.11), _pen, true)
	var mountains: Array[Vector3] = [Vector3(0.13, 0.22, 0.78), Vector3(0.22, 0.14, 1.10),
		Vector3(0.34, 0.25, 0.71), Vector3(0.47, 0.12, 0.90), Vector3(0.60, 0.23, 1.0),
		Vector3(0.75, 0.10, 0.78), Vector3(0.86, 0.25, 0.83), Vector3(0.92, 0.42, 0.64),
		Vector3(0.06, 0.55, 0.65), Vector3(0.30, 0.46, 0.72)]
	var extent := minf(_map.size.x, _map.size.y)
	for m in mountains:
		var p := _at(Vector2(m.x, m.y))
		var w := extent * 0.10 * m.z
		var h := extent * 0.14 * m.z
		var shape := PackedVector2Array([p + Vector2(-w * 0.65, h * 0.42), p + Vector2(-w * 0.14, -h * 0.36),
			p + Vector2(w * 0.14, -h * 0.14), p + Vector2(w * 0.64, h * 0.44)])
		draw_polyline(shape, WASH, 1.15 * _pen, true)
		draw_line(p + Vector2(-w * 0.14, -h * 0.36), p + Vector2(w * 0.09, h * 0.38),
			WASH, _pen, true)
		for i in range(3):
			var a := p + Vector2(w * (0.03 + i * 0.13), h * (0.01 + i * 0.10))
			draw_line(a, a + Vector2(w * 0.13, h * 0.19), WASH, _pen, true)
	if _map.size.x >= 200.0 and _map.size.y >= 120.0:
		var compass := _at(Vector2(0.92, 0.13))
		var r := 12.0 * _pen
		draw_arc(compass, r, 0, TAU, 24, FRAME, _pen, true)
		draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -r),
			compass + Vector2(-r * 0.26, 0), compass, compass + Vector2(r * 0.26, 0)]), TRACK)
		draw_line(compass - Vector2(r * 0.65, 0), compass + Vector2(r * 0.65, 0), FRAME, _pen, true)
		draw_line(compass, compass + Vector2(0, r * 0.69), FRAME, _pen, true)
		_text("N", compass + Vector2(-3.5 * _pen, -r - 2), maxi(10, _type_size - 2), FRAME)


func _routes() -> void:
	var inked := {}
	for entry in _entries:
		var a := str(entry["id"])
		for key in ["links", "ferry_links"]:
			var links: Variant = entry.get(key, [])
			if not links is Array:
				continue
			var sky: bool = key == "ferry_links"
			for linked in links:
				var b := str(linked)
				if a == b or not _known.has(b):
					continue
				var pair := a + "|" + b if a < b else b + "|" + a
				if inked.has(pair):
					continue
				inked[pair] = true
				_route_line(_at(entry["uv"]), _at(_known[b]["uv"]), sky)


func _route_line(start: Vector2, finish: Vector2, sky: bool) -> void:
	var span := start.distance_to(finish)
	if span < 3.0:
		return
	var normal := (finish - start).orthogonal().normalized()
	var bow := normal * minf(span * (0.24 if sky else 0.16), (39.0 if sky else 24.0) * _pen)
	var strokes := maxi(2, ceili(span / (6.6 * _pen)))
	for k in range(0, strokes, 2):
		var t0 := float(k) / float(strokes)
		var t1 := float(k + 1) / float(strokes)
		var from := start.lerp(finish,t0) + bow * sin(PI*t0)
		var to := start.lerp(finish,t1) + bow * sin(PI*t1)
		if sky:
			draw_circle((from + to) * 0.5, 1.23 * _pen, SKY_ROUTE, true, -1.0, true)
		else:
			draw_line(from,to,TRACK,1.35 * _pen,true)


func _pin(entry: Dictionary, at: Vector2) -> void:
	var current := str(entry["id"]) == _here
	var r := (8.4 if current else 6.5) * _pen
	draw_circle(at, r, HALO, true, -1.0, true)
	draw_arc(at, r, 0, TAU, 24, TRACK if current else FRAME, (2.0 if current else 1.0) * _pen, true)
	var k := str(entry.get("kind", "")).to_lower()
	if k == "peak" or k == "mountain":
		var mountain := PackedVector2Array([at + Vector2(-3.6, 2.6) * _pen,
			at + Vector2(0, -3.6) * _pen, at + Vector2(3.6, 2.6) * _pen])
		draw_polyline(mountain, SEPIA, 1.25 * _pen, true)
	elif k == "dock" or k == "ferry" or k == "bog" or k == "lake":
		for i in range(2):
			var wave := (float(i) * 3.0 - 1.5) * _pen
			draw_polyline(PackedVector2Array([at + Vector2(-3.8 * _pen, wave),
				at + Vector2(-1.4 * _pen, wave - _pen), at + Vector2(1.3 * _pen, wave + _pen),
				at + Vector2(3.7 * _pen, wave)]), SEPIA, _pen, true)
	elif k == "cave" or k == "mine":
		draw_arc(at + Vector2(0, 1.5 * _pen), 3.5 * _pen, PI, TAU, 12, SEPIA, 1.25 * _pen, true)
	elif k == "town" or k == "shrine":
		draw_polyline(PackedVector2Array([at + Vector2(-4.1, -0.5) * _pen,
			at + Vector2(0, -3.7) * _pen, at + Vector2(4.1, -0.5) * _pen]), SEPIA, 1.25 * _pen, true)
		draw_rect(Rect2(at + Vector2(-2.8, -0.45) * _pen, Vector2(5.6, 3.1) * _pen), SEPIA)
	else:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-3.8, 0) * _pen,
			at + Vector2(0, -3.8) * _pen, at + Vector2(3.8, 0) * _pen,
			at + Vector2(0, 3.8) * _pen]), SEPIA)


func _caption(entry: Dictionary, at: Vector2) -> void:
	var title := str(entry.get("title", ""))
	var w := _width(title, _type_size)
	if title.is_empty() or w + 7.0 > _page.size.x:
		return
	var current := str(entry["id"]) == _here
	var line_h := _font.get_height(_type_size)
	var gap := 11.0 * _pen
	var padded := Vector2(w + 5.0, line_h + 2.0)
	var positions: Array[Vector2] = [at + Vector2(gap, -line_h * 0.55),
		at + Vector2(-gap - padded.x, -line_h * 0.55), at + Vector2(-padded.x * 0.5, gap),
		at + Vector2(-padded.x * 0.5, -padded.y - gap)]
	var bounds := _map.grow_individual(7, 0, 7, 0)
	for pos in positions:
		var box := Rect2(pos, padded)
		if not bounds.encloses(box):
			continue
		var blocked := false
		for old in _labeled:
			if old.intersects(box):
				blocked = true
				break
		if blocked:
			continue
		_labeled.append(box)
		draw_rect(box, Color(0.97, 0.86, 0.64, 0.88))
		_text(title, pos + Vector2(2.1, _font.get_ascent(_type_size) + 1.0), _type_size,
			TRACK if current else SEPIA)
		return


func _footer() -> void:
	var fs := maxi(10, _type_size - 1)
	var line := "Explore to chart the mountain" if _entries.is_empty() else "%d places charted" % _entries.size()
	var y := _page.end.y - 7.0
	_text(line, Vector2(_page.position.x + 10.0, y), fs, FRAME)
	var seen_ferry := false
	for entry in _entries:
		if not entry.get("ferry_links", []).is_empty():
			seen_ferry = true
	var legend_x := _page.position.x + 22.0 + _width(line, fs)
	var legend := "Sky ferry"
	if seen_ferry and _page.size.x >= 365.0:
		draw_circle(Vector2(legend_x,y-3.0),1.9* _pen,SKY_ROUTE,true,-1.0,true)
		_text(legend, Vector2(legend_x+6.0,y),fs,SKY_ROUTE)
	if _known.has(_here):
		var current: Dictionary = _known[_here]
		var caption := "Here: " + str(current.get("title", ""))
		var w := _width(caption, fs)
		if w + _width(line, fs) + (46.0 + _width(legend, fs) if seen_ferry else 31.0) <= _page.size.x:
			_text(caption, Vector2(_page.end.x - 10.0 - w, y), fs, TRACK)


func _width(message: String, font_size: int) -> float:
	return _font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _text(message: String, at: Vector2, font_size: int, color: Color) -> void:
	draw_string(_font, at, message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
