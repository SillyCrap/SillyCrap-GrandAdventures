extends Control
class_name TreasureMapInk
## Parchment survey sketch. Routes and discoveries are inked after a visit.
## The signed public mine entrance is a waypoint, not a discovered landmark.
## Projected positions are authored by the map data, not live GPS coordinates.

signal plate_selected(id:String)

const WORLD_PLATE := "res://assets/concept_atlas/world_overview.jpg"
const WORLD_FLYOVER := "res://assets/atlas_survey/whole_mountain.jpg"
# Screen projection of selected playable landmarks in the World View photograph.
# Keep in sync with the orthographic survey camera, not the hand-drawn chart.
const WORLD_LABELS := {
	"mount_gloom": Vector2(0.53003,0.18352),
	"bears_peak": Vector2(0.60661,0.23124),
	"jade_mine": Vector2(0.52134,0.25860),
	"monastery": Vector2(0.54937,0.31519),
	"wind_bell": Vector2(0.49864,0.49687),
	"summit_camp": Vector2(0.46716,0.71617),
	"cloud_dock": Vector2(0.46343,0.80265),
	"lantern_town": Vector2(0.43244,0.82934),
	"jade_valley": Vector2(0.40238,0.75945),
	"honey_bog": Vector2(0.38702,0.72607),
}
const TILE_DIR := "res://assets/atlas_survey/"
const SCRAPS := [
	# id, survey center within the painted projection, paper span, turn (radians)
	["mount_gloom",Vector2(.149,.238),Vector2(.36,.45),-.107],
	["bears_peak",Vector2(.593,.231),Vector2(.36,.43),.048],
	["glacier_overlook",Vector2(.863,.397),Vector2(.32,.33),-.067],
	["wind_bell",Vector2(.731,.318),Vector2(.22,.30),.091],
	["jade_mine",Vector2(.320,.484),Vector2(.255,.31),-.111],
	["monastery",Vector2(.649,.399),Vector2(.245,.28),-.046],
	["bee_cave",Vector2(.118,.669),Vector2(.25,.33),-.045],
	["honey_bog",Vector2(.199,.805),Vector2(.365,.425),.061],
	["jade_valley",Vector2(.626,.566),Vector2(.355,.45),-.071],
	["cloud_dock",Vector2(.886,.621),Vector2(.329,.40),.075],
	["alfs_plateau",Vector2(.846,.863),Vector2(.32,.34),-.088],
	["lantern_town",Vector2(.503,.812),Vector2(.365,.385),.050],
]
# Chart-only bends, in the same projection as the scraps. Never used as world coordinates.
const TRAIL_BENDS := {
	"lantern_town|west_pass": [Vector2(.457,.825), Vector2(.398,.783)],
	"jade_valley|west_pass": [Vector2(.548,.581), Vector2(.467,.655), Vector2(.398,.684)],
	"ice_canyon|lantern_town": [Vector2(.512,.706), Vector2(.522,.566), Vector2(.536,.501)],
	"east_terraces|lantern_town": [Vector2(.704,.72), Vector2(.604,.725), Vector2(.560,.767)],
	"ice_canyon|summit_camp": [Vector2(.572,.501), Vector2(.606,.553), Vector2(.597,.582)],
	"lantern_pass|wind_bell": [Vector2(.520,.405), Vector2(.600,.335), Vector2(.672,.300)],
	"lantern_pass|summit_camp": [Vector2(.457,.492), Vector2(.489,.548), Vector2(.539,.578)],
	"east_terraces|glacier_overlook": [Vector2(.777,.575), Vector2(.828,.556), Vector2(.876,.505)],
	"cloud_dock|east_terraces": [Vector2(.857,.661), Vector2(.801,.683)],
	"honey_bog|jade_valley": [Vector2(.286,.797), Vector2(.411,.777), Vector2(.533,.705), Vector2(.604,.621)],
	"bee_cave|honey_bog": [Vector2(.129,.756), Vector2(.165,.815)],
}
const TORN := [
	Vector2(.01,.037),Vector2(.211,.018),Vector2(.381,.028),Vector2(.611,.005),Vector2(.738,.022),Vector2(.91,.008),Vector2(.983,.036),
	Vector2(.999,.284),Vector2(.978,.46),Vector2(.992,.656),Vector2(.984,.918),Vector2(.953,.967),
	Vector2(.711,.986),Vector2(.57,.957),Vector2(.439,.981),Vector2(.21,.964),Vector2(.047,.99),Vector2(.020,.934),
	Vector2(.037,.793),Vector2(.02,.605),Vector2(.031,.44),Vector2(.008,.233),
]
const PAPER := Color("#17212a")
const SEPIA := Color("#172431")
const FRAME := Color("#a8bdc8")
const TRACK := Color("#f1ba64")
const SKY_ROUTE := Color("#8dd9e6")
const WASH := Color(0.35, 0.23, 0.14, 0.18)
const HALO := Color("#e4e6e2")
const CONTOUR := Color(0.54, 0.34, 0.18, 0.17)
const LOW_WASH := Color(0.18, 0.40, 0.39, 0.093)
const RELIEF := [
	Vector4(0.25, 0.17, 0.19, 0.115), Vector4(0.53, 0.18, 0.22, 0.145),
	Vector4(0.67, 0.40, 0.16, 0.136), Vector4(0.42, 0.46, 0.23, 0.147),
	Vector4(0.72, 0.67, 0.145, 0.12), Vector4(0.16, 0.60, 0.13, 0.115)]


const PUBLIC_MINE := {"id":"jade_mine", "title":"Jadeite Mine entrance", "kind":"cave", "uv":Vector2(.318,.518)}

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
var _world_flyover:Texture2D
var _show_world:=false
var _world_paint:Texture2D
var _survey_tiles:Dictionary={}
var _paper_grain:Texture2D
var _selected:String=""
var _inspected := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	mouse_exited.connect(_inspect.bind(""))
	resized.connect(queue_redraw)
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	var noise:=Image.create_empty(96,96,false,Image.FORMAT_RGBA8)
	var rng:=RandomNumberGenerator.new()
	rng.seed=489149
	for y in 96:
		for x in 96:
			var rand:=rng.randf()
			var v:=1.0 if rand>.49 else 0.0
			var fibre:=.020 if sin(float(y)*.63+float(x)*.024)>.94 else 0.0
			noise.set_pixel(x,y,Color(v,v,v,(absf(rand-.5)*.14)+fibre))
	_paper_grain=ImageTexture.create_from_image(noise)
	queue_redraw()


func has_world_view()->bool:
	return _world_flyover!=null or ResourceLoader.exists(WORLD_FLYOVER)


func set_world_view(on:bool)->void:
	# Don't decode the panorama for every pause menu at game startup.
	if on and _world_flyover==null and ResourceLoader.exists(WORLD_FLYOVER):
		_world_flyover=load(WORLD_FLYOVER) as Texture2D
	_inspected = ""
	_show_world=on and _world_flyover!=null
	queue_redraw()


func set_map(entries: Array, visited: Dictionary, marker_id: String, rumors:Array = []) -> void:
	_rumors.clear()
	for hint in rumors:
		if hint is Vector2 and hint.is_finite():
			_rumors.append(hint.clamp(Vector2.ZERO,Vector2.ONE))
	_inspected = ""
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


# At high completion some labels cannot fit beside one another. Give
# the nearest discovered pin first choice of caption space on hover or tap.
func _inspect(id: String) -> void:
	if _inspected != id:
		_inspected = id
		queue_redraw()


func _gui_input(event:InputEvent)->void:
	if _show_world:
		return
	var mouse_click:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	var touch_click:bool=event is InputEventScreenTouch and event.pressed
	var clicked:=mouse_click or touch_click
	if not clicked and not event is InputEventMouseMotion:
		return
	var aim:Vector2=event.position
	var best:=clampf(15.*_pen,12.,25.)
	var found:=""
	for e in _entries:
		var distance:=aim.distance_to(_at(e["uv"]))
		if distance<=best:
			best=distance
			found=e["id"]
	_inspect(found)
	if clicked and _known.has(found) and not _known[found].plate.is_empty():
		plate_selected.emit(found)
		accept_event()


func set_plans(entries:Array[Dictionary])->void:
	_draft=entries.duplicate(true)
	queue_redraw()


func _planning_marks()->void:
	var color:=Color("#9ddbe5")
	for record:Dictionary in _draft:
		var p:=_at(record["uv"])
		var r:=6.4*_pen
		var dx:=Vector2(r,0.)
		var dy:=dx.orthogonal()
		var points:=PackedVector2Array([p+dy,p+dx,p-dy,p-dx,p+dy])
		draw_circle(p,r,Color(PAPER,.92),true,-1.,true)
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


func set_selected(id:String)->void:
	_selected=id
	queue_redraw()


func pin_position(id:String)->Vector2:
	if not _known.has(id):
		return size*.5
	_layout_paper()
	return _at(_known[id]["uv"])


func _layout_paper()->void:
	_pen=clampf(minf(size.x,size.y)/255.0,.63,1.65)
	_type_size=clampi(roundi(minf(size.x*.033,size.y*.048)),11,20)
	if not _show_world and _entries.size() > 23:
		_type_size=clampi(roundi(size.y*.023),11,18)
	_page=Rect2(Vector2(3.,3.),size-Vector2(6.,6.))
	var header:=float(_type_size)+15.
	var footer:=float(_type_size)+13.
	var available:=Rect2(_page.position+Vector2(4.,header),_page.size-Vector2(8.,header+footer))
	var ratio:=1.78
	var w:=minf(available.size.x,available.size.y*ratio)
	var span:=Vector2(w,w/ratio)
	_map=Rect2(available.get_center()-span*.5,span)


func _draw()->void:
	if size.x<92.0 or size.y<76.0: return
	_font=ThemeDB.fallback_font
	_layout_paper()
	draw_rect(_page,PAPER)
	draw_rect(_page,Color("#526471"),false,1.0)
	if _show_world and _world_flyover:
		draw_texture_rect(_world_flyover,_map,false)
		draw_rect(_map,Color("#526471"),false,1.0)
		_text("THE MOUNTAIN",_page.position+Vector2(11.,float(_type_size)+6.),_type_size+1,Color("#f0e9d8"))
		if _page.size.x>=315.:
			var subtitle := "WORLD VIEW"
			var sub_size := maxi(9,_type_size-3)
			_text(subtitle,Vector2(_page.end.x-11.-_width(subtitle,sub_size),_page.position.y+float(_type_size)+5.),sub_size,FRAME)
		_labeled.clear()
		if not _known.has("jade_mine"):
			_public_mine_pin(_at(WORLD_LABELS["jade_mine"]))
		for site_id:String in WORLD_LABELS:
			if not _known.has(site_id):
				continue
			var at:=_at(WORLD_LABELS[site_id])
			draw_circle(at,3.5*_pen,Color("#172431"),true,-1.0,true)
			draw_circle(at,1.85*_pen,TRACK if site_id==_here else HALO,true,-1.0,true)
			_caption(_known[site_id],at)
		_text("Aerial view • switch to Atlas for routes",Vector2(_page.position.x+10.,_page.end.y-9.),maxi(10,_type_size-1),FRAME)
		return
	if _world_paint:
		draw_texture_rect(_world_paint,_map,false,Color(.70,.74,.77,.45))
	draw_rect(_map,Color(.015,.040,.064,.36))
	_mosaic()
	_routes()
	_survey_marks()
	_labeled.clear()
	for entry in _entries:
		var p:=_at(entry["uv"])
		_labeled.append(Rect2(p-Vector2.ONE*(9.0*_pen),Vector2.ONE*(18.0*_pen)))
		_pin(entry,p)
	if not _known.has("jade_mine"):
		_public_mine_pin(_at(PUBLIC_MINE.uv))
	if _known.has(_inspected):
		_caption(_known[_inspected],_at(_known[_inspected].uv))
	if _known.has(_here) and _here!=_inspected:
		var current:Dictionary=_known[_here]
		_caption(current,_at(current["uv"]))
	if _known.has(_selected) and _selected!=_here and _selected!=_inspected:
		var active:Dictionary=_known[_selected]
		_caption(active,_at(active["uv"]))
	for entry in _entries:
		if entry.id!=_inspected and entry.id!=_here and entry.id!=_selected and entry.kind=="dock":
			_caption(entry,_at(entry["uv"]))
	for entry in _entries:
		if entry.id!=_inspected and entry.id!=_here and entry.id!=_selected and entry.kind!="dock":
			_caption(entry,_at(entry["uv"]))
	_text("THE MOUNTAIN",_page.position+Vector2(11.,float(_type_size)+6.),_type_size+1,Color("#f0e9d8"))
	if _page.size.x>250.:
		var subtitle:="PROPOSED SITES" if not _draft.is_empty() else "ASSEMBLED FIELD SURVEY"
		var sub_size:=maxi(9,_type_size-3)
		_text(subtitle,Vector2(_page.end.x-11.-_width(subtitle,sub_size),_page.position.y+float(_type_size)+5.),sub_size,FRAME)
	_planning_marks()
	_footer()


func _at(uv:Vector2)->Vector2:
	return _map.position+uv*_map.size


func _mosaic()->void:
	for row:Array in SCRAPS:
		var id:String=row[0]
		var file:=TILE_DIR+id+".jpg"
		# Survey photographs describe geography, not unlockable concept plates.
		if not _survey_tiles.has(id):
			_survey_tiles[id]=load(file) as Texture2D if ResourceLoader.exists(file,"Texture2D") else null
		var image:Texture2D=_survey_tiles[id]
		if not image: continue
		var center:=_at(row[1])
		var span:Vector2=row[2]*_map.size
		# The torn scraps are arranged loosely, not presented as a seamless orthographic projection.
		var shape:=PackedVector2Array()
		var uv:=PackedVector2Array()
		var shade:=PackedVector2Array()
		var available:bool=_known.has(id)
		var tone:=.89 if available else .58
		for p in TORN:
			var position:Vector2=center+((p-Vector2.ONE*.5)*span).rotated(float(row[3]))
			position=position.clamp(_map.position+Vector2.ONE,_map.end-Vector2.ONE)
			shape.append(position)
			shade.append(position+Vector2(2,4)*_pen)
			uv.append(p)
		draw_colored_polygon(shade,Color(0,0,0,.68))
		draw_polygon(shape,PackedColorArray([Color(tone,tone,tone,1.)]),uv,image)
		if _paper_grain:
			var grain_uv:=PackedVector2Array()
			for p in uv:
				grain_uv.append(p*maxf(1.,span.x/85.)+row[1]*17.)
			draw_polygon(shape,PackedColorArray([Color(1.,1.,1.,.72)]),grain_uv,_paper_grain)
		shape.append(shape[0])
		draw_polyline(shape,Color(.86,.87,.87,.76 if available else .42),1.15*_pen,true)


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
				var start_id := a if a < b else b
				var end_id := b if a < b else a
				var c0 := _at(_known[start_id]["uv"])
				var c1 := _at(_known[end_id]["uv"])
				var progress := _route_t if _fresh_id in [start_id,end_id] else 1.0
				_route_line(c0,c1,sky,progress,start_id==_fresh_id,pair)


func _route_line(start: Vector2, finish: Vector2, sky: bool, progress:float, reverse:bool, pair:String) -> void:
	var span := start.distance_to(finish)
	if span < 3.0:
		return
	var nodes := PackedVector2Array([start])
	if not sky and TRAIL_BENDS.has(pair):
		for bend:Vector2 in TRAIL_BENDS[pair]:
			nodes.append(_at(bend))
	else:
		var normal := (finish-start).orthogonal().normalized()
		nodes.append(start.lerp(finish,.5)+normal*minf(span*(.24 if sky else .12),(39.0 if sky else 16.0)*_pen))
	nodes.append(finish)
	var curve:=Curve2D.new()
	curve.bake_interval=3.0
	for k in nodes.size():
		var bend:= Vector2.ZERO
		if k>0 and k<nodes.size()-1:
			bend=(nodes[k+1]-nodes[k-1]).normalized()*minf(nodes[k].distance_to(nodes[k-1]),nodes[k].distance_to(nodes[k+1]))*.29
		curve.add_point(nodes[k],-bend,bend)
	var length:=curve.get_baked_length()
	var step:=(8.7 if sky else 8.1)*_pen
	var lo:=maxf(8.0*_pen,length*(1.-progress) if reverse else 0.)
	var hi:=minf(length-8.0*_pen,length if reverse else length*progress)
	if hi<=lo:
		return
	for dash in ceili(length/step):
		var d0:=maxf(float(dash)*step,lo)
		var d1:=minf((float(dash)+.55)*step,hi)
		if d1<=d0:
			continue
		var p0:=curve.sample_baked(d0)
		var p1:=curve.sample_baked(d1)
		if sky:
			draw_circle((p0+p1)*.5,1.20*_pen,Color(SKY_ROUTE,.82),true,-1.0,true)
		else:
			draw_line(p0,p1,Color(.04,.055,.065,.76),2.35*_pen,true)
			draw_line(p0,p1,Color(TRACK,.91),1.12*_pen,true)


func _pin(entry: Dictionary, at: Vector2) -> void:
	var current := str(entry["id"]) in [_here,_inspected] or str(entry["id"])==_selected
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


## Named public landmark, not selectable, counted, unlocked or saved as a
## discovery. The only pre-discovery named pin is the ordinary mine entrance.
func _public_mine_pin(at: Vector2) -> void:
	var r := 6.8*_pen
	draw_circle(at,r,Color(PAPER,.94),true,-1.,true)
	draw_arc(at,r,0.,TAU,24,TRACK,1.8*_pen,true)
	draw_arc(at+Vector2(0,1.5*_pen),3.9*_pen,PI,TAU,12,TRACK,1.3*_pen,true)
	_labeled.append(Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2.))
	_caption(PUBLIC_MINE,at)


func _caption(entry: Dictionary, at: Vector2) -> void:
	var title := str(entry.get("title", ""))
	var w := _width(title, _type_size)
	if title.is_empty() or w + 7.0 > _page.size.x:
		return
	var current := str(entry["id"]) in [_here,_inspected]
	var line_h := _font.get_height(_type_size)
	var gap := 11.0 * _pen
	var padded := Vector2(w + 5.0, line_h + 2.0)
	var positions: Array[Vector2] = [at + Vector2(gap, -line_h * 0.55),
		at + Vector2(-gap - padded.x, -line_h * 0.55), at + Vector2(-padded.x * 0.5, gap),
		at + Vector2(-padded.x * 0.5, -padded.y - gap)]
	for x in [-padded.x+gap,-gap]:
		positions.append(at+Vector2(x,gap))
		positions.append(at+Vector2(x,-padded.y-gap))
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
		draw_rect(box, Color(.032,.052,.070,.91))
		_text(title, pos + Vector2(2.1, _font.get_ascent(_type_size) + 1.0), _type_size,
			TRACK if current else Color("#eef1ee"))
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
