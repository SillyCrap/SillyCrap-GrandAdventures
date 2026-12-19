extends Control
class_name TreasureMapInk
## Parchment survey sketch. Routes and landmarks are only inked after a visit.
## Projected positions are authored by the map data, not live GPS coordinates.

signal plate_selected(id:String)

const PAPER := Color("#e9cc92")
const SEPIA := Color("#482d20")
const FRAME := Color("#795338")
const TRACK := Color("#963f30")
const SKY_ROUTE := Color("#28656a")
const WASH := Color(0.35, 0.23, 0.14, 0.18)
const HALO := Color("#f6e1ae")
const CONTOUR := Color(0.54, 0.34, 0.18, 0.17)
const LOW_WASH := Color(0.18, 0.40, 0.39, 0.093)
const RELIEF := [
	Vector4(0.25, 0.17, 0.19, 0.115), Vector4(0.53, 0.18, 0.22, 0.145),
	Vector4(0.67, 0.40, 0.16, 0.136), Vector4(0.42, 0.46, 0.23, 0.147),
	Vector4(0.72, 0.67, 0.145, 0.12), Vector4(0.16, 0.60, 0.13, 0.115)]


var _entries: Array[Dictionary] = []
var _known := {}
var _here := ""
var _page := Rect2()
var _map := Rect2()
var _font: Font
var _type_size := 12
var _pen := 1.0
var _labeled: Array[Rect2] = []
var _rumors:Array[Vector2]=[]
var _draft:Array[Dictionary]=[]
var _fresh_id := ""
var _route_t := 1.0
var _ink_tween:Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	resized.connect(queue_redraw)
	queue_redraw()


func set_map(entries: Array, visited: Dictionary, marker_id: String, rumors:Array = []) -> void:
	_rumors.clear()
	for hint in rumors:
		if hint is Vector2 and hint.is_finite():
			_rumors.append(hint.clamp(Vector2.ZERO,Vector2.ONE))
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


func ink_arrival(id:String) -> void:
	if _ink_tween:
		_ink_tween.kill()
	_fresh_id=id if _known.has(id) else ""
	_route_t=0.0 if not _fresh_id.is_empty() else 1.0
	if not _fresh_id.is_empty():
		_ink_tween=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_ink_tween.tween_method(_ink_progress,0.0,1.0,.62).set_trans(Tween.TRANS_SINE)
	queue_redraw()


func _ink_progress(amount:float)->void:
	_route_t=amount
	queue_redraw()


func _gui_input(event:InputEvent)->void:
	var mouse_click:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	var touch_click:bool=event is InputEventScreenTouch and event.pressed
	var clicked:=mouse_click or touch_click
	if not clicked:
		return
	var aim:Vector2=event.position
	var best:=clampf(15.*_pen,12.,25.)
	var found:=""
	for e in _entries:
		if e.get("plate",{}).is_empty(): continue
		var distance:=aim.distance_to(_at(e["uv"]))
		if distance<=best:
			best=distance
			found=e["id"]
	if not found.is_empty():
		plate_selected.emit(found)
		accept_event()


func set_plans(entries:Array[Dictionary])->void:
	_draft=entries.duplicate(true)
	queue_redraw()


func _planning_marks()->void:
	var color:=Color("#205663")
	for record:Dictionary in _draft:
		var p:=_at(record["uv"])
		var r:=6.4*_pen
		var dx:=Vector2(r,0.)
		var dy:=dx.orthogonal()
		var points:=PackedVector2Array([p+dy,p+dx,p-dy,p-dx,p+dy])
		draw_circle(p,r,Color(HALO,.9),true,-1.,true)
		draw_polyline(points,color,1.45*_pen,true)
		var title:=String(record["title"])
		var f:=maxi(10,_type_size-2)
		var tw:=_width(title,f)
		var h:=_font.get_height(f)
		for candidate in [p+Vector2(r+4.,-h*.45),p+Vector2(-r-tw-8.,-h*.45),p+Vector2(-tw*.5,r+4.),p+Vector2(-tw*.5,-h-r-4.)]:
			var box:=Rect2(candidate,Vector2(tw+4.,h+1.))
			if not _map.grow(7).encloses(box): continue
			var overlaps:=false
			for old in _labeled:
				if old.intersects(box):
					overlaps=true
					break
			if overlaps: continue
			_labeled.append(box)
			draw_rect(box,Color(PAPER,.92))
			_text(title,candidate+Vector2(2.,_font.get_ascent(f)),f,color)
			break


func _survey_marks()->void:
	for uv in _rumors:
		var p:=_at(uv)
		draw_arc(p,8.2*_pen,0.,TAU,24,Color(FRAME,.31),_pen,true)
		for n in 4:
			var a:=PI*.25+float(n)*PI*.5
			var d:=Vector2.from_angle(a)*9.8*_pen
			draw_line(p+d*.78,p+d,Color(FRAME,.39),_pen,true)
		draw_circle(p,1.45*_pen,Color(FRAME,.45),true,-1.,true)


func _draw() -> void:
	if size.x < 92.0 or size.y < 76.0:
		return
	_font = ThemeDB.fallback_font
	_pen = clampf(minf(size.x, size.y) / 255.0, 0.63, 1.65)
	_type_size = clampi(roundi(minf(size.x * 0.033, size.y * 0.048)), 11, 20)
	_page = Rect2(Vector2(5, 4), size - Vector2(11, 10))
	_paper()
	var top := float(_type_size) + 16.0
	var bottom := float(_type_size) + 15.0
	_map = Rect2(Vector2(_page.position.x + 19.0 * _pen, _page.position.y + top),
		Vector2(_page.size.x - 38.0 * _pen, _page.size.y - top - bottom))
	_landscape()
	_routes()
	_survey_marks()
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
	_planning_marks()
	_text("THE MOUNTAIN", _page.position + Vector2(10.0, float(_type_size) + 6.0),
		_type_size + 1, SEPIA)
	if _page.size.x > 220.0:
		var subtitle := "PROPOSED SITES" if not _draft.is_empty() else "FIELD SURVEY"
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
			Color(0.49, 0.33, 0.19, 0.085), _pen, true)
	for x in range(1, 7):
		draw_line(_at(Vector2(float(x) / 7.0, 0)), _at(Vector2(float(x) / 7.0, 1)),
			Color(0.49, 0.33, 0.19, 0.080), _pen, true)
	# Quiet engraved ridges: the climb is high in the north, while both
	# foothill basins read as low ground. No hidden pin is used to draw it.
	if _map.size.x > 270.0 and _map.size.y > 148.0:
		for i in RELIEF.size():
			_contour(RELIEF[i],float(i)*1.618)
		_watermark(Vector2(.19,.75),Vector2(.23,.13),0.6)
		_watermark(Vector2(.683,.825),Vector2(.211,.108),1.9)
	# The fire plume and icy summit sketches are only inked after discovery.
	if _known.has("mount_gloom"):
		_landmark_stamp(Vector2(.085,.185),true)
	if _known.has("bears_peak"):
		_landmark_stamp(Vector2(.588,.245),false)
	if _map.size.x >= 200.0 and _map.size.y >= 120.0:
		var compass := _at(Vector2(0.92, 0.13))
		var r := 12.0 * _pen
		draw_arc(compass, r, 0, TAU, 24, FRAME, _pen, true)
		draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -r),
			compass + Vector2(-r * 0.26, 0), compass, compass + Vector2(r * 0.26, 0)]), TRACK)
		draw_line(compass - Vector2(r * 0.65, 0), compass + Vector2(r * 0.65, 0), FRAME, _pen, true)
		draw_line(compass, compass + Vector2(0, r * 0.69), FRAME, _pen, true)
		_text("N", compass + Vector2(-3.5 * _pen, -r - 2), maxi(10, _type_size - 2), FRAME)


func _contour(crest: Vector4, seed_: float) -> void:
	for ring in 5:
		var curve := PackedVector2Array()
		var radius := .40+float(ring)*.135
		for j in 53:
			var a:=TAU*float(j)/52.0
			var g:=1.0+.13*sin(3.0*a+seed_+ring*.31)+.07*cos(6.0*a+seed_)
			var drift:=cos(a*2.0+seed_)*.019*radius
			var p:=Vector2(crest.x+cos(a)*crest.z*g*radius+drift,
				crest.y+sin(a)*crest.w*g*radius+sin(a*3.0+seed_)*.012*radius)
			curve.append(_at(p.clamp(Vector2(.003,.004),Vector2(.996,.993))))
		var ink := CONTOUR
		ink.a *= (1.0-float(ring)*.12)*(.8 if _map.size.x < 440 else 1.0)
		draw_polyline(curve,ink,maxf(.64,.72*_pen),true)


func _watermark(center: Vector2, span: Vector2, phase: float) -> void:
	for row in 5:
		var wet := PackedVector2Array()
		var width:=span.x*(1.0-float(row)*.115)
		for i in 24:
			var t:=float(i)/23.0
			var p := center + Vector2((t-.5)*width,
				(float(row)-2.35)*span.y*.19+sin(t*3.8+phase+row*.13)*span.y*.19)
			wet.append(_at(p))
		draw_polyline(wet,LOW_WASH,maxf(.73,.85*_pen),true)


func _landmark_stamp(uv: Vector2, fire: bool) -> void:
	if _map.size.y < 155.0 or _map.size.x < 300.0:
		return
	var at := _at(uv)
	var f := clampf(minf(_map.size.x*0.054,_map.size.y*0.122),16.0,46.0)
	var top := PackedVector2Array()
	for d: Vector2 in [Vector2(-.83,.40),Vector2(-.55,.18),Vector2(-.32,-.14),Vector2(-.13,-.47),
		Vector2(.04,-.31),Vector2(.19,-.45),Vector2(.43,-.12),Vector2(.60,.08),Vector2(.84,.40)]:
		top.append(at+d*f)
	draw_polyline(top,Color(0.44,0.29,0.18,0.42),1.05*_pen,true)
	var stem := PackedVector2Array()
	if fire:
		for d: Vector2 in [Vector2(.08,-.42),Vector2(-.18,-.62),Vector2(-.30,-.87),Vector2(-.58,-.99),Vector2(-.68,-1.18)]:
			stem.append(at+d*f)
		draw_polyline(stem,Color(0.52,0.28,0.20,0.27),.84*_pen,true)
	else:
		for side: float in [-1.0,1.0]:
			draw_arc(at+Vector2(side*.22,-.02)*f,.11*f,PI,TAU,12,WASH,.92*_pen,true)
		draw_arc(at+Vector2(0,.21)*f,.14*f,0,TAU,14,WASH,.88*_pen,true)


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
				var c0:=_at(entry["uv"])
				var c1:=_at(_known[b]["uv"])
				if a==_fresh_id:
					_route_line(c0,c1,sky,_route_t,true)
				elif b==_fresh_id:
					_route_line(c0,c1,sky,_route_t)
				else:
					_route_line(c0,c1,sky)


func _route_line(start: Vector2, finish: Vector2, sky: bool, progress:float=1.0, reverse:bool=false) -> void:
	var span := start.distance_to(finish)
	if span < 3.0:
		return
	var normal := (finish - start).orthogonal().normalized()
	var bow := normal * minf(span * (0.24 if sky else 0.16), (39.0 if sky else 24.0) * _pen)
	var strokes := maxi(2, ceili(span / (6.6 * _pen)))
	for k in range(0, strokes, 2):
		var t0 := maxf(float(k) / float(strokes),1.0-progress if reverse else 0.0)
		var t1 := minf(float(k + 1) / float(strokes),1.0 if reverse else progress)
		if t1<=t0: continue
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
	if not entry.get("plate",{}).is_empty():
		# Tiny illustrated-landmark lozenge. Anonymous marks never get one.
		var a:=at+Vector2(r*.77,-r*.77)
		var d:=Vector2(2.45,0.)*_pen
		draw_colored_polygon(PackedVector2Array([a-d,a+d.orthogonal(),a+d,a-d.orthogonal()]),TRACK)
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
	var line := "Survey proposals • not playable" if not _draft.is_empty() else ("Explore to chart the mountain" if _entries.is_empty() else "%d places charted" % _entries.size())
	var y := _page.end.y - 9.0
	_text(line, Vector2(_page.position.x + 10.0, y), fs, FRAME)
	var seen_ferry := false
	for entry in _entries:
		if not entry.get("ferry_links", []).is_empty():
			seen_ferry = true
	var legend_x := _page.position.x + 22.0 + _width(line, fs)
	var legend := "Sky ferry"
	var ferry_key:=seen_ferry and _page.size.x >= 365.0
	if ferry_key:
		draw_circle(Vector2(legend_x,y-3.0),1.9* _pen,SKY_ROUTE,true,-1.0,true)
		_text(legend, Vector2(legend_x+6.0,y),fs,SKY_ROUTE)
	var tail:=legend_x+(_width(legend,fs)+15.0 if ferry_key else 0.0)
	if _draft.is_empty() and _page.size.x>=600.:
		if not _rumors.is_empty():
			draw_arc(Vector2(tail,y-4.),4.1,0.,TAU,16,FRAME,1.,true)
			_text("Unsurveyed",Vector2(tail+8.,y),fs,FRAME)
			tail+=_width("Unsurveyed",fs)+26.
		var plate_icon:=Vector2(tail,y-4.)
		draw_colored_polygon(PackedVector2Array([plate_icon+Vector2(-3,0),plate_icon+Vector2(0,3),plate_icon+Vector2(3,0),plate_icon+Vector2(0,-3)]),TRACK)
		_text("Illustration",Vector2(tail+8.,y),fs,TRACK)
		tail+=_width("Illustration",fs)+12.
	if _known.has(_here):
		var current: Dictionary = _known[_here]
		var caption := "Here: " + str(current.get("title", ""))
		var w := _width(caption, fs)
		if tail + w + 14.0 <= _page.end.x:
			_text(caption, Vector2(_page.end.x - 10.0 - w, y), fs, TRACK)


func _width(message: String, font_size: int) -> float:
	return _font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _text(message: String, at: Vector2, font_size: int, color: Color) -> void:
	draw_string(_font, at, message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
