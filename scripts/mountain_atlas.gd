extends Control
## Continuous north-up survey of the live terrain grids. All positions are world X/Z.
## The source terrain is sampled once per world, and only discovered regions are inked.
signal exit_pan
const BOUNDS := Rect2(Vector2(-260,-1000),Vector2(520,1110))
const GRID := Vector2i(260,555)
const HIGH_LAKE := preload("res://scripts/high_lake_landform.gd")
const FARM := preload("res://scripts/world/farm_land.gd")
const DARK := Color("#101820")
const HONEY := Color("#ffd36a")
const JADE := Color("#78e4ce")
static var _world_id := 0
static var _base: Image
var survey: Texture2D
var entries: Array = []
var features: Array = []
var at := Vector2.ZERO
var has_position := false
var zoom := 1.0
var center := Vector2(.5,.5)
var filter := 0
const FILTERS := ["All landmarks","Settlements","Shops & services","Checkpoints","Dolphin docks"]
var _drag := false
var _drag_start := Vector2.ZERO
var _last_touch := Vector2.ZERO
var _selected := ""
var _labels: Array[Rect2] = []
var _map_rect := Rect2()
var _slot := 1
var sampled_ms := 0
var fog_ms := 0
var _regions:Array = []

func _ready()->void:
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	resized.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

static func uv(pos: Vector2)->Vector2:
	return (pos-BOUNDS.position)/BOUNDS.size

func reset_view()->void:
	# Start near the player's real position at regional scale, with the entire mountain
	# still available from the minus button; current seat pan never affects others.
	zoom=3.0 if has_position else 1.0
	center=uv(at) if has_position else Vector2(.5,.5)
	_clamp_center(); queue_redraw()

func zoom_by(mult:float)->void:
	zoom=clampf(zoom*mult,1.,8.)
	_clamp_center();queue_redraw()

func pan(dir:Vector2)->void:
	center+=dir*.12/zoom;_clamp_center();queue_redraw()

func cycle_filter()->void:
	filter=posmod(filter+1,FILTERS.size());queue_redraw()

func _clamp_center()->void:
	var margin:=Vector2.ONE*.5/zoom
	center=center.clamp(margin,Vector2.ONE-margin)

static func _height(level, x:float,z:float)->float:
	if level==null: return 0.
	if z<HighMountain.Z1 and is_instance_valid(level.high) and not level.high.heights.is_empty():
		return level.high.ground_y(x,z)
	if is_instance_valid(level.terrain) and not level.terrain.heights.is_empty() and x>=Terrain.X0 and x<=Terrain.X1 and z>=Terrain.Z0 and z<=Terrain.Z1:
		return level.terrain.ground_y(x,z)
	return 0.

static func _relief(level)->Image:
	var instance: int=level.get_instance_id() if level else -1
	if _base!=null and instance==_world_id:return _base
	_world_id=instance
	var heights:=PackedFloat32Array();heights.resize(GRID.x*GRID.y)
	for y in GRID.y:
		for x in GRID.x:
			var p:=BOUNDS.position+Vector2(float(x)/(GRID.x-1),float(y)/(GRID.y-1))*BOUNDS.size
			heights[y*GRID.x+x]=_height(level,p.x,p.y)
	_base=Image.create_empty(GRID.x,GRID.y,false,Image.FORMAT_RGB8)
	for y in GRID.y:
		for x in GRID.x:
			var h:=heights[y*GRID.x+x]
			var dx:=heights[y*GRID.x+mini(x+1,GRID.x-1)]-heights[y*GRID.x+maxi(0,x-1)]
			var dz:=heights[mini(y+1,GRID.y-1)*GRID.x+x]-heights[maxi(0,y-1)*GRID.x+x]
			var slope:=Vector2(dx,dz).length()
			var snow:=Color("#b2c5cc").lerp(Color("#78928d"),1.-smoothstep(0.,55.,h))
			snow=snow.lerp(Color("#49565a"),smoothstep(2.,22.5,slope))
			var shade:=clampf((dx+dz)*.036,-.33,.18)
			snow=snow.darkened(maxf(0.,shade)).lightened(maxf(0.,-shade))
			if absf(fposmod(h,10.)-5.)<.6:snow=snow.darkened(.22)
			var point:=BOUNDS.position+Vector2(float(x)/(GRID.x-1),float(y)/(GRID.y-1))*BOUNDS.size
			if (HIGH_LAKE.lake_r(point)<1.0 and h<HIGH_LAKE.LAKE_Y) or (FARM.BOX.has_point(point) and h<FARM.LAKE and Geometry2D.is_point_in_polygon(point,PackedVector2Array(FARM.SHORE))): snow=Color("#4d9aa8").lerp(Color("#a3d0d1"),smoothstep(3.,0.,absf(h-HIGH_LAKE.LAKE_Y)))
			_base.set_pixel(x,y,snow)
	return _base

func refresh(level, snapshot:Dictionary, player_at:Vector3, slot:int)->void:
	_slot=slot;entries=snapshot.get("entries",[]).duplicate(true)
	at=Vector2(player_at.x,player_at.z)
	has_position=BOUNDS.has_point(at) and player_at.is_finite() and player_at.y>=-100. and at.distance_to(Vector2(HIGH_LAKE.HOME.x,HIGH_LAKE.HOME.z))>24.
	features.clear()
	var regions:Array=[]
	for e:Dictionary in entries:
		if not e.has("at"):continue
		var p:Vector3=e.at
		var r:=clampf(float(e.get("radius",20.))+40.,50.,105.)
		regions.append([Vector2(p.x,p.z),r])
		features.append({"id":e.id,"title":e.title,"kind":e.kind,"pos":Vector2(p.x,p.z),"category":"dock" if e.kind=="dock" else ("shop" if e.id in ["two_spoons","granny_ram","gomez_stop","casey_tavern","brassworks"] else ("town" if e.kind=="town" or e.kind=="camp" else "landmark"))})
	# Only checkpoints in a charted region and no checkpoint from an underground/hidden interior.
	if level:
		for fire in level.campfires:
			if not is_instance_valid(fire):continue
			var p:Vector3=fire.checkpoint_position()
			var v:=Vector2(p.x,p.z)
			var site:=String(fire.get_meta("checkpoint_site",""))
			var active:=Game.has_seat_checkpoint(slot) and p.distance_to(Game.checkpoint_for(slot))<2.
			if site.contains("home") or v.distance_to(Vector2(HIGH_LAKE.HOME.x,HIGH_LAKE.HOME.z))<24.:continue
			if not site.is_empty() and not snapshot.get("visited",{}).has(site) and not active:continue
			if p.y<-100. or not BOUNDS.has_point(v) or not _revealed(v,regions):continue
			if absf(p.y-_height(level,p.x,p.z))>12.:continue
			var label:="My checkpoint" if active else "Checkpoint"
			features.append({"id":"checkpoint %s"%v,"title":label,"kind":"checkpoint","category":"checkpoint","pos":v})
	# This is the seat's current local survey bubble, not another player's location
	# and not a global discovery grant. Do not reveal undiscovered landmark names.
	# Connect only the public routes actually shared by discovered landmarks.
	# Unknown side routes and secret paths remain inkless.
	_ink_corridor(HighMountain.TRAIL,regions)
	_ink_corridor(Valley.public_trail(),regions)
	if has_position:regions.append([at,35.])
	var sample_start:=Time.get_ticks_msec()
	var source:=_relief(level)
	sampled_ms=Time.get_ticks_msec()-sample_start
	var fog_start:=Time.get_ticks_msec()
	var coarse_relief:=source.duplicate() as Image
	coarse_relief.resize(26,56,Image.INTERPOLATE_BILINEAR)
	coarse_relief.resize(GRID.x,GRID.y,Image.INTERPOLATE_BILINEAR)
	var masked:=Image.create_empty(GRID.x,GRID.y,false,Image.FORMAT_RGB8)
	# Stamp only each region's bounding rectangle, rather than checking all
	# landmarks at every pixel. Full discovery remains inexpensive on five seats.
	var ink_map:=PackedFloat32Array();ink_map.resize(GRID.x*GRID.y)
	var spacing:=BOUNDS.size/Vector2(GRID-Vector2i.ONE)
	for region in regions:
		var middle:Vector2=region[0]
		var radius:float=region[1]
		var low:Vector2=(middle-Vector2.ONE*radius-BOUNDS.position)/spacing
		var high:Vector2=(middle+Vector2.ONE*radius-BOUNDS.position)/spacing
		for y in range(clampi(floori(low.y),0,GRID.y-1),clampi(ceili(high.y),0,GRID.y-1)+1):
			for x in range(clampi(floori(low.x),0,GRID.x-1),clampi(ceili(high.x),0,GRID.x-1)+1):
				var p:=BOUNDS.position+Vector2(x,y)*spacing
				var idx:=y*GRID.x+x
				ink_map[idx]=maxf(ink_map[idx],1.-smoothstep(radius*.65,radius,middle.distance_to(p)))
	for y in GRID.y:
		for x in GRID.x:
			var ink:float=ink_map[y*GRID.x+x]
			# A heavily generalized silhouette keeps the continuous mountain legible
			# in the fog without drawing its unknown structures or landmarks.
			var coarse:=coarse_relief.get_pixel(x,y)
			var fog:=DARK.lerp(coarse,.14).lightened(.012 if (x+y)%8==0 else 0.)
			masked.set_pixel(x,y,fog.lerp(source.get_pixel(x,y),ink))
	_regions=regions
	survey=ImageTexture.create_from_image(masked)
	fog_ms=Time.get_ticks_msec()-fog_start
	reset_view()

func _ink_corridor(points:Array,regions:Array)->void:
	if points.size()<2:return
	var samples:=PackedVector2Array()
	for i in range(points.size()-1):
		var a:=Vector2(points[i].x,points[i].y);var b:=Vector2(points[i+1].x,points[i+1].y)
		var n:=maxi(1,ceili(a.distance_to(b)/24.))
		for j in n:samples.append(a.lerp(b,float(j)/n))
	samples.append(Vector2(points[-1].x,points[-1].y))
	var first:=samples.size();var last:=-1;var matched:=0
	for e:Dictionary in entries:
		if not e.has("at"):continue
		var p:Vector3=e.at;var near:=Vector2(p.x,p.z);var d:=75.;var nearest:=-1
		for i in samples.size():
			var ds:=near.distance_to(samples[i])
			if ds<d:d=ds;nearest=i
		if nearest>=0:
			first=mini(first,nearest);last=maxi(last,nearest);matched+=1
	if matched<2:return
	for i in range(first,last+1):regions.append([samples[i],34.])

static func _revealed(p:Vector2,regions:Array)->bool:
	for region in regions:
		if p.distance_to(region[0])<region[1]:return true
	return false

func _project(p:Vector2)->Vector2:
	return _map_rect.get_center()+(uv(p)-center)*_map_rect.size*zoom

func _shown(e:Dictionary)->bool:
	return filter==0 or e.category==["","town","shop","checkpoint","dock"][filter]

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),DARK)
	if size.x<60. or size.y<60.:return
	var ratio:=BOUNDS.size.x/BOUNDS.size.y
	var extent:=Vector2(minf(size.x-8.,(size.y-8.)*ratio),minf((size.x-8.)/ratio,size.y-8.))
	# Preserve scale and north-up aspect; when zoomed the map may spill into the
	# landscape panel, clipped by this control rather than being stretched.
	_map_rect=Rect2((size-extent)*.5,extent)
	if survey:
		var rect:=Rect2(_map_rect.get_center()-center*extent*zoom,extent*zoom)
		draw_texture_rect(survey,rect,false)
	_draw_public_route(HighMountain.TRAIL)
	_draw_public_route(Valley.public_trail())
	draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color("#53666b"),false,1.)
	var font:=ThemeDB.fallback_font
	draw_string(font,Vector2(12,24),"N ↑   MOUNTAIN SURVEY",HORIZONTAL_ALIGNMENT_LEFT,-1,16,JADE)
	draw_string(font,Vector2(12,45),("Arrows: Pan • A: Done" if has_focus() else "%0.1f×   %s"%[zoom,FILTERS[filter]]),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#b2c1c9"))
	_labels.clear()
	if size.x>780.:
		var legend:=[ [JADE,"Charted landmark"],[Color("#75b9ff"),"Dolphin dock"],[HONEY,"Checkpoint"],[Color("#d3b07b"),"Surveyed road"] ]
		for index in legend.size():
			var row:Array=legend[index]
			# Draw a compact legend in the unused left margin; it remains legible when panning.
			var p:=Vector2(15,78+index*22)
			draw_rect(Rect2(p-Vector2(5,12),Vector2(157,20)),Color("#101820"))
			draw_circle(p,4.,row[0]);draw_string(font,p+Vector2(10,4),row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#c2ccd3"))
	var matching:=0
	for e:Dictionary in features:
		if not _shown(e):continue
		matching+=1
		var p:=_project(e.pos)
		if not Rect2(Vector2(5,54),size-Vector2(10,63)).has_point(p):continue
		var color:Color=HONEY if e.category=="checkpoint" else (Color("#75b9ff") if e.category=="dock" else JADE)
		draw_circle(p,6.,DARK)
		if e.category=="checkpoint":draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),color)
		elif e.category=="dock":draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(5,3),p+Vector2(-5,3)]),color)
		else:draw_circle(p,3.6,color)
		var label:String=e.title
		var fontsize:=14 if zoom>=2. else 12
		var width:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize).x
		var labelrect:=Rect2(p+Vector2(8,-9),Vector2(width+8,fontsize+5))
		if labelrect.end.x>size.x-5:labelrect.position.x=p.x-width-16.
		var free:=true
		for prev in _labels:
			if prev.intersects(labelrect):free=false;break
		if not free and e.id!=_selected:continue
		_labels.append(labelrect)
		draw_rect(labelrect,Color("#111921"))
		draw_string(font,labelrect.position+Vector2(4,fontsize),label,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,color)
	if has_position:
		var p:=_project(at)
		if Rect2(Vector2.ZERO,size).has_point(p):
			draw_circle(p,8,Color("#11151b"));draw_circle(p,5.,HONEY)
			draw_arc(p,12,0,TAU,32,HONEY,2.,true)
			draw_string(font,p+Vector2(-14,-15),"P%d"%_slot,HORIZONTAL_ALIGNMENT_LEFT,-1,17,HONEY)
	if matching==0:draw_string(font,Vector2(12,64),"Nothing charted in this category",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#91a2aa"))
	var meters:=1000.*extent.x/BOUNDS.size.x*zoom
	var span:=100. if meters<1000. else 50.
	var bar:=span*extent.x/BOUNDS.size.x*zoom
	var begin:=Vector2(13,size.y-19)
	draw_line(begin,begin+Vector2(bar,0),HONEY,2.)
	draw_line(begin-Vector2(0,3),begin+Vector2(0,3),HONEY,2.)
	draw_line(begin+Vector2(bar,-3),begin+Vector2(bar,3),HONEY,2.)
	draw_string(font,begin-Vector2(0,5),"%dm"%int(span),HORIZONTAL_ALIGNMENT_LEFT,-1,12,HONEY)
	if has_focus():draw_rect(Rect2(Vector2(2,2),size-Vector2(4,4)),HONEY,false,2.)

func _draw_public_route(points:Array)->void:
	for i in range(points.size()-1):
		var a:=Vector2(points[i].x,points[i].y)
		var b:=Vector2(points[i+1].x,points[i+1].y)
		var n:=maxi(1,ceili(a.distance_to(b)/7.))
		for j in n:
			var p:=a.lerp(b,float(j)/n);var q:=a.lerp(b,float(j+1)/n)
			if not _revealed(p,_regions) or not _revealed(q,_regions):continue
			draw_line(_project(p),_project(q),Color("#d3b07b"),1.7,true)

func _gui_input(e:InputEvent)->void:
	if e.is_action_pressed("ui_accept"): exit_pan.emit();accept_event();return
	for pair in [["ui_left",Vector2.LEFT],["ui_right",Vector2.RIGHT],["ui_up",Vector2.UP],["ui_down",Vector2.DOWN]]:
		if e.is_action_pressed(pair[0]):pan(pair[1]);accept_event();return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP and e.pressed:zoom_by(1.35)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN and e.pressed:zoom_by(1./1.35)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			_drag=e.pressed;_drag_start=e.position
			if e.pressed:grab_focus()
		accept_event()
	elif e is InputEventMouseMotion and _drag and _map_rect.size.x>0.:
		center-=e.relative/(_map_rect.size*zoom);_clamp_center();queue_redraw();accept_event()
	elif e is InputEventScreenTouch:
		_drag=e.pressed;_last_touch=e.position;accept_event()
	elif e is InputEventScreenDrag and _drag and _map_rect.size.x>0.:
		center-=e.relative/(_map_rect.size*zoom);_clamp_center();queue_redraw();accept_event()
