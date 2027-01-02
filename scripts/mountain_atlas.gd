extends Control
## North-up, one metre is the same length on both axes. The survey plate is
## an offline orthographic capture of the assembled, public mountain.
signal exit_pan
signal pin_selected(id:String)
signal view_changed
const BOUNDS := Rect2(Vector2(-260.,-1030.),Vector2(660.,1150.))
const SURVEY_PATH := "res://assets/map/world_orthographic.jpg"
const HIGH_LAKE := preload("res://scripts/high_lake_landform.gd")
const STUMP := preload("res://scripts/world/stump_wood.gd")
const DARK := Color("#14202a")
const HONEY := Color("#ffd36a")
const JADE := Color("#78e4ce")
const PAPER := Color("#f7e6c3")
const FILTERS := ["All landmarks","Settlements","Shops & services","Checkpoints","Dolphin docks"]
## The only non-ledger shop here is the real 2 Spoons counter service.
## Other storefront landmarks keep their pins and pictures, not a fake till.
const SHOPS := ["two_spoons"]
static var _survey:Texture2D
var survey:Texture2D
var entries:Array=[]
var features:Array=[]
var at:=Vector2.ZERO
var has_position:=false
var zoom:=1.0
var center:=Vector2(.5,.5)
var filter:=0
var _drag:=false
var _drag_start:=Vector2.ZERO
var _drag_distance:=0.0
var _touches:Dictionary={}
var _selected:=""
var _photo_ids:Dictionary={}
var _labels:Array[Rect2]=[]
var _slot:=1
var seat_pan_focus:=false
var controller_hint:=false
var _regions:Array=[]
var sampled_ms:=0
var fog_ms:=0

func _ready()->void:
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	resized.connect(_changed)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

static func uv(pos:Vector2)->Vector2:
	return (pos-BOUNDS.position)/BOUNDS.size

# The nominal Stump Wood rectangle meets the bog; the public side of
# that boundary must not vanish. The cottage at High Lake is also hidden.
static func _private(p:Vector2)->bool:
	return (STUMP.BOX.has_point(p) and p.x < -218.) or p.distance_to(Vector2(HIGH_LAKE.HOME.x,HIGH_LAKE.HOME.z))<24.

func _changed()->void:
	queue_redraw()
	view_changed.emit()

func set_pan_focus(active:bool)->void:
	if seat_pan_focus==active:return
	seat_pan_focus=active
	queue_redraw()

func set_controller_hint(active:bool)->void:
	controller_hint=active
	queue_redraw()

func visible_pin_positions()->Array[Vector2]:
	var out:Array[Vector2]=[]
	for e in features:
		if pin_visible(e.id):out.append(_project(e.pos))
	if has_position and _safe_rect().has_point(_project(at)):out.append(_project(at))
	return out

func reset_view()->void:
	# The atlas opens on the whole world, never a cropped starting area.
	zoom=1.
	center=Vector2(.5,.5)
	_changed()

func here()->void:
	if not has_position:reset_view();return
	zoom=3.0
	center=uv(at)
	_clamp_center();_changed()

func zoom_by(mult:float)->void:
	zoom_at(mult,_center_pixel())

func zoom_at(mult:float,pixel:Vector2)->void:
	var target:=clampf(zoom*mult,1.,8.)
	if is_equal_approx(target,zoom):return
	var delta:=pixel-_center_pixel()
	var focal:=center+delta/(_extent()*zoom)
	zoom=target
	center=focal-delta/(_extent()*zoom)
	_clamp_center();_changed()

func pan(dir:Vector2)->void:
	center+=dir*.12/zoom
	_clamp_center();_changed()

func cycle_filter()->void:
	filter=posmod(filter+1,FILTERS.size())
	if not pin_visible(_selected):set_selected("")
	_changed()

func _clamp_center()->void:
	var margin:=Vector2.ONE*.5/zoom
	center=center.clamp(margin,Vector2.ONE-margin)

func set_selected(id:String)->void:
	_selected=id
	queue_redraw()

func set_photo_selection(ids:Array)->void:
	_photo_ids.clear()
	for id in ids:_photo_ids[id]=true
	queue_redraw()

func refresh(level,snapshot:Dictionary,player_at:Vector3,slot:int)->void:
	_slot=slot
	entries=snapshot.get("entries",[]).duplicate(true)
	at=Vector2(player_at.x,player_at.z)
	has_position=BOUNDS.has_point(at) and player_at.is_finite() and player_at.y>=-100. and not _private(at)
	features.clear()
	_regions.clear()
	for e:Dictionary in entries:
		if not e.has("at"):continue
		var p:Vector3=e.at
		var where:=Vector2(p.x,p.z)
		if not p.is_finite() or not BOUNDS.has_point(where) or _private(where):continue
		_regions.append([where,clampf(float(e.get("radius",20.))+40.,50.,105.)])
		features.append({"id":e.id,"title":e.title,"kind":e.kind,"pos":where,"category":"dock" if e.kind=="dock" else ("shop" if e.id in SHOPS else ("town" if e.kind=="town" or e.kind=="camp" else "landmark"))})
	# Preserve the existing discovery-gated checkpoint information; never
	# chart the hidden home, underground rooms or another player's marker.
	if has_position:_regions.append([at,35.])
	if level:
		# Actual retailer observations belong to the existing sign adapter;
		# never infer cashiers from decorative shops or logical SKU aliases.
		var owner=level.get_parent()
		var folk=owner.get("folk") if is_instance_valid(owner) and "folk" in owner else null
		var signs=folk.get("cosmetic_signs") if is_instance_valid(folk) else null
		if is_instance_valid(signs):
			for row:Dictionary in signs.chart_rows(snapshot.get("visited",{})):
				var p:Vector3=row.at
				var v:=Vector2(p.x,p.z)
				if p.is_finite() and p.y>=-100. and BOUNDS.has_point(v) and not _private(v):
					features.append({"id":row.id,"title":row.title,"kind":"shop","category":"shop","pos":v})
		for fire in level.campfires:
			if not is_instance_valid(fire):continue
			var p:Vector3=fire.checkpoint_position()
			var v:=Vector2(p.x,p.z)
			var site:=String(fire.get_meta("checkpoint_site",""))
			if site.contains("home") or _private(v):continue
			var active:=Game.has_seat_checkpoint(slot) and p.distance_to(Game.checkpoint_for(slot))<2.
			if not active and not site.is_empty() and not snapshot.get("visited",{}).has(site):continue
			if p.y<-100. or not BOUNDS.has_point(v) or not _revealed(v):continue
			if absf(p.y-_height(level,p.x,p.z))>12.:continue
			features.append({"id":"checkpoint %s"%v,"title":"My checkpoint" if active else "Checkpoint","kind":"checkpoint","category":"checkpoint","pos":v})
	var began:=Time.get_ticks_msec()
	if _survey==null and ResourceLoader.exists(SURVEY_PATH,"Texture2D"):
		_survey=load(SURVEY_PATH) as Texture2D
	survey=_survey
	sampled_ms=Time.get_ticks_msec()-began
	fog_ms=0
	_selected=""
	seat_pan_focus=false
	reset_view()

static func _height(level,x:float,z:float)->float:
	if z<HighMountain.Z1 and is_instance_valid(level.high) and not level.high.heights.is_empty():
		return level.high.ground_y(x,z)
	if is_instance_valid(level.terrain) and not level.terrain.heights.is_empty() and x>=Terrain.X0 and x<=Terrain.X1 and z>=Terrain.Z0 and z<=Terrain.Z1:
		return level.terrain.ground_y(x,z)
	return 0.

func _revealed(p:Vector2)->bool:
	for region in _regions:
		if p.distance_to(region[0])<region[1]:return true
	return false

func _extent()->Vector2:
	var ratio:=BOUNDS.size.x/BOUNDS.size.y
	var available:Vector2=(size-Vector2(12.,76.)).max(Vector2.ONE)
	return Vector2(minf(available.x,available.y*ratio),minf(available.x/ratio,available.y))

func _center_pixel()->Vector2:
	return size*.5+Vector2(0.,10.)

func _project(p:Vector2)->Vector2:
	return _center_pixel()+(uv(p)-center)*_extent()*zoom

func _safe_rect()->Rect2:
	return Rect2(Vector2(5.,44.),(size-Vector2(10.,68.)).max(Vector2.ZERO))

func _shown(e:Dictionary)->bool:
	return filter==0 or e.category==["","town","shop","checkpoint","dock"][filter]

func _feature(id:String)->Dictionary:
	for e:Dictionary in features:
		if e.id==id:return e
	return {}

func pin_position(id:String)->Vector2:
	var e:=_feature(id)
	return _project(e.pos) if not e.is_empty() else Vector2.INF

func pin_visible(id:String)->bool:
	var e:=_feature(id)
	return not e.is_empty() and _shown(e) and _safe_rect().has_point(_project(e.pos))

func focus_pin(id:String)->bool:
	var e:=_feature(id)
	if e.is_empty():return false
	filter=0
	if not pin_visible(id):
		center=uv(e.pos)
		zoom=maxf(zoom,2.)
		_clamp_center()
	_selected=id
	_changed()
	return true

func select_at(pos:Vector2,reach:=22.0)->bool:
	var nearest:=reach*reach
	var id:=""
	for e:Dictionary in features:
		if not _shown(e):continue
		var p:=_project(e.pos)
		if not _safe_rect().has_point(p):continue
		# The tip is at the position, the pin head slightly above it.
		var ds:=minf(p.distance_squared_to(pos),(p-Vector2(0.,7.)).distance_squared_to(pos))
		if ds<nearest:
			nearest=ds;id=e.id
	if id.is_empty():return false
	_selected=id
	_changed()
	pin_selected.emit(id)
	return true

func inspect_center()->bool:
	# Controller pan is a reticle. A inspects the closest actually visible
	# pin rather than inventing a cursor location or opening a hidden site.
	return select_at(_center_pixel(),minf(size.length()*.28,120.))

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),DARK)
	if size.x<60. or size.y<60.:return
	var extent:=_extent()
	if survey:
		var rect:=Rect2(_center_pixel()-center*extent*zoom,extent*zoom)
		draw_texture_rect(survey,rect,false)
	else:
		draw_string(ThemeDB.fallback_font,Vector2(16.,size.y*.55),"World survey unavailable",HORIZONTAL_ALIGNMENT_LEFT,-1,16,PAPER)
	draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color("#70828a"),false,1.)
	var font:=ThemeDB.fallback_font
	draw_rect(Rect2(8,7,minf(size.x-16.,292.),36.),Color(0.06,.10,.14,.89))
	draw_string(font,Vector2(14,23),"N ↑   WORLD SURVEY",HORIZONTAL_ALIGNMENT_LEFT,-1,16,PAPER)
	var hint:=("D-pad pan • A photo • LT/RT zoom" if controller_hint else "Arrows pan • Enter photo • ± zoom") if (has_focus() or seat_pan_focus) else "%.1f×   %s"%[zoom,FILTERS[filter]]
	draw_string(font,Vector2(14,39),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,12,JADE)
	_labels.clear()
	var selected_label:Dictionary={}
	for e:Dictionary in features:
		if not _shown(e):continue
		var p:=_project(e.pos)
		if not _safe_rect().has_point(p):continue
		_draw_pin(p,_color(e),e.id==_selected or _photo_ids.has(e.id))
		if e.id==_selected:selected_label=e;continue
		_draw_label(e,p,false)
	if not selected_label.is_empty():_draw_label(selected_label,_project(selected_label.pos),true)
	if has_position:
		var p:=_project(at)
		if _safe_rect().has_point(p):
			draw_circle(p,8.,DARK)
			draw_circle(p,5.,HONEY)
			draw_arc(p,12.,0.,TAU,32,HONEY,2.,true)
			draw_string(font,p+Vector2(-14,-15),"P%d"%_slot,HORIZONTAL_ALIGNMENT_LEFT,-1,17,HONEY)
	var span:=100. if zoom<3. else 25.
	var bar:=span*extent.x/BOUNDS.size.x*zoom
	var begin:=Vector2(13,size.y-15)
	draw_rect(Rect2(begin-Vector2(5,19),Vector2(maxf(72.,bar+10.),27.)),Color(0.06,.10,.14,.9))
	draw_line(begin,begin+Vector2(bar,0),PAPER,2.)
	draw_line(begin-Vector2(0,3),begin+Vector2(0,3),PAPER,2.)
	draw_line(begin+Vector2(bar,-3),begin+Vector2(bar,3),PAPER,2.)
	draw_string(font,begin-Vector2(0,5),"%dm"%int(span),HORIZONTAL_ALIGNMENT_LEFT,-1,12,PAPER)
	if has_focus() or seat_pan_focus:
		var c:=_center_pixel()
		draw_arc(c,12.,0.,TAU,24,HONEY,1.,true)
		draw_line(c-Vector2(17.,0.),c-Vector2(9.,0.),HONEY,1.5,true)
		draw_line(c+Vector2(9.,0.),c+Vector2(17.,0.),HONEY,1.5,true)
		draw_rect(Rect2(Vector2(2,2),size-Vector2(4,4)),HONEY,false,2.)

func _color(e:Dictionary)->Color:
	return HONEY if e.category=="checkpoint" else (Color("#75b9ff") if e.category=="dock" else (JADE if e.category=="shop" else Color("#e6ac65")))

func _draw_pin(p:Vector2,color:Color,selected:bool)->void:
	var head:=p-Vector2(0.,7.)
	# Every stalk tip is the unrounded world-coordinate projection.
	draw_line(p+Vector2(1.,0.),head+Vector2(2.,1.),DARK,3.8,true)
	draw_line(p,head,PAPER,2.,true)
	draw_circle(head,6.5 if selected else 5.5,DARK)
	draw_circle(head,4.8 if selected else 3.8,HONEY if selected else color)
	draw_circle(head-Vector2(1.2,1.4),1.1,Color(1.,.96,.85))
	if selected:draw_arc(head,9.,0.,TAU,30,HONEY,1.5,true)

func _draw_label(e:Dictionary,p:Vector2,force:bool)->void:
	var font:=ThemeDB.fallback_font
	var fontsize:=14 if zoom>=2. or force else 12
	var width:=font.get_string_size(e.title,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize).x
	var rect:=Rect2(p+Vector2(9.,-15.),Vector2(width+8.,fontsize+5.))
	if rect.end.x>size.x-5.:rect.position.x=p.x-width-16.
	if not force:
		for prev:Rect2 in _labels:
			if prev.intersects(rect):return
	_labels.append(rect)
	draw_rect(rect,Color(.06,.10,.14,.88))
	draw_string(font,rect.position+Vector2(4.,fontsize),e.title,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,HONEY if force else PAPER)

func _drag_by(relative:Vector2)->void:
	_drag_distance+=relative.length()
	center-=relative/(_extent()*zoom)
	_clamp_center();_changed()

func _gui_input(e:InputEvent)->void:
	if e.is_action_pressed("ui_accept"):
		if not inspect_center():exit_pan.emit()
		accept_event();return
	for pair in [["ui_left",Vector2.LEFT],["ui_right",Vector2.RIGHT],["ui_up",Vector2.UP],["ui_down",Vector2.DOWN]]:
		if e.is_action_pressed(pair[0]):pan(pair[1]);accept_event();return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP and e.pressed:zoom_at(1.35,e.position)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN and e.pressed:zoom_at(1./1.35,e.position)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if not _touches.is_empty():return
			if e.pressed:
				_drag=true;_drag_start=e.position;_drag_distance=0.;grab_focus()
			elif _drag:
				_drag=false
				if _drag_distance<7. and _drag_start.distance_to(e.position)<7.:select_at(e.position)
		accept_event()
	elif e is InputEventMouseMotion and _drag and _touches.is_empty():
		_drag_by(e.relative);accept_event()
	elif e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index]=e.position
			if _touches.size()==1:_drag_start=e.position;_drag_distance=0.
			else:_drag_distance=999.
		elif _touches.has(e.index):
			if _touches.size()==1 and _drag_distance<7. and _drag_start.distance_to(e.position)<7.:select_at(e.position)
			_touches.erase(e.index)
		accept_event()
	elif e is InputEventScreenDrag and _touches.has(e.index):
		if _touches.size()==2:
			var ids:=_touches.keys()
			var other:Vector2=_touches[ids[1] if ids[0]==e.index else ids[0]]
			var old:Vector2=_touches[e.index]
			var d0:=old.distance_to(other)
			if d0>4.:zoom_at(clampf(e.position.distance_to(other)/d0,.5,2.),(e.position+other)*.5)
			_drag_distance=999.
		elif _touches.size()==1:_drag_by(e.relative)
		_touches[e.index]=e.position
		accept_event()
