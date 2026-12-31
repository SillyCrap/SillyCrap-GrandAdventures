extends Control
## A compact printed concept card pinned to its exact map marker. It
## swings from the pin; on selection change the old paper tears and drops.
signal dismissed
signal larry_finished
# The title/loading doll's original felt cutout parts, not a new hand.
const STIFFLES_HOOF:=preload("res://assets/ui/loading_stiffles/stiffles_legs_front.webp")
const LARRY_HEAD:=preload("res://assets/ui/title_larry/larry_head.webp")
const LARRY_HOOF:=preload("res://assets/ui/title_larry/larry_legs_front.webp")
const LARRY_SCARF:=preload("res://assets/ui/title_larry/larry_scarf.webp")
const THREAD_EVERY:=5
const PAPER:=Color("#f4e7c9")
const INK:=Color("#463725")
const HONEY:=Color("#f9c66c")
var _image:Texture2D
var _entry:Dictionary={}
var _show_t:=1.0
var _pin:=Vector2.INF
var _pin_visible:=false
var _anim:Tween
var _fall:Tween
var _old_image:Texture2D
var _old_entry:Dictionary={}
var _old_pin:=Vector2.ZERO
var _fall_t:=1.0
var _departures:=0
var _old_delayed:=false
var _old_hanging:=false
var _thread_t:=0.
var _swipe_t:=1.
var _swipe:Tween
var _larry_t:=1.
var _larry:Tween

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	resized.connect(queue_redraw)

func show_entry(entry:Dictionary,_animate:bool,pin:Vector2=Vector2.INF)->void:
	if not _entry.is_empty() and _entry.get("id")==entry.get("id"):
		set_pin(pin)
		return
	if _image and _pin_visible:
		_old_entry=_entry.duplicate(true)
		_old_image=_image
		_old_pin=_pin
		_begin_departure(false)
	_entry=entry.duplicate(true)
	_pin=pin
	_pin_visible=pin.is_finite()
	var plate:Dictionary=entry.get("plate",{})
	_image=load(String(plate.image)) as Texture2D if plate.has("image") else null
	if _anim:_anim.kill()
	_show_t=0.
	_anim=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_anim.tween_method(_reveal,0.,1.,.62)
	queue_redraw()

func set_pin(pos:Vector2,shown:=true)->void:
	_pin=pos
	_pin_visible=shown and pos.is_finite()
	queue_redraw()

func tear_off()->void:
	if _image and _pin_visible:
		_old_image=_image
		_old_entry=_entry.duplicate(true)
		_old_pin=_pin
		if _anim:_anim.kill()
		if _fall:_fall.kill()
		_image=null
		_entry.clear()
		_pin_visible=false
		_begin_departure(true)
	else:
		clear_plate()
		dismissed.emit()

func _begin_departure(notify:bool)->void:
	if _fall:_fall.kill()
	if _swipe:_swipe.kill()
	_departures+=1
	_old_delayed=posmod(_departures,THREAD_EVERY)==0
	_old_hanging=false
	_thread_t=0.
	_fall_t=0.
	_swipe_t=0.
	_swipe=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_swipe.tween_method(_advance_swipe,0.,1.,.28)
	_fall=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	# Make the print react as his hoof reaches it; most tear immediately.
	_fall.tween_interval(.075)
	if _old_delayed:
		_fall.tween_callback(_start_thread)
		_fall.tween_method(_advance_thread,0.,1.,1.)
		_fall.tween_callback(_release_thread)
	_fall.tween_method(_drop,0.,1.,.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fall.tween_callback(_finish_departure.bind(notify))

func _advance_swipe(t:float)->void:
	_swipe_t=t
	queue_redraw()

func _start_thread()->void:
	_old_hanging=true
	_thread_t=0.
	queue_redraw()

func _advance_thread(t:float)->void:
	_thread_t=t
	queue_redraw()

func _release_thread()->void:
	_old_hanging=false
	queue_redraw()

func _finish_departure(notify:bool)->void:
	_forget_old()
	if notify:dismissed.emit()

func play_larry()->void:
	if _larry:_larry.kill()
	_larry_t=0.
	_larry=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_larry.tween_method(_advance_larry,0.,1.,.48)
	_larry.tween_callback(_finish_larry)

func larry_active()->bool:
	return _larry_t<1.

func _advance_larry(t:float)->void:
	_larry_t=t
	queue_redraw()

func _finish_larry()->void:
	_larry_t=1.
	queue_redraw()
	larry_finished.emit()

func clear_plate()->void:
	if _swipe:_swipe.kill()
	if _larry:_larry.kill()
	_larry_t=1.
	_swipe_t=1.
	if _anim:_anim.kill()
	if _fall:_fall.kill()
	_image=null
	_entry.clear()
	_forget_old()
	_pin_visible=false
	queue_redraw()

func _forget_old()->void:
	_old_image=null
	_old_entry.clear()
	_fall_t=1.
	_old_hanging=false
	_old_delayed=false
	_swipe_t=1.
	queue_redraw()

func _reveal(v:float)->void:
	_show_t=v
	queue_redraw()

func _drop(v:float)->void:
	_fall_t=v
	queue_redraw()

func _draw()->void:
	if size.x<100. or size.y<82.:return
	if _old_image:_draw_card(_old_image,_old_entry,_old_pin,1.,_fall_t,true)
	if _image and _pin_visible:_draw_card(_image,_entry,_pin,_show_t,0.,false)
	if _old_image and _swipe_t<1.:_draw_swipe()
	if larry_active():_draw_larry()

func _card_layout(image:Texture2D,pin:Vector2)->Rect2:
	var width:=clampf(minf(size.x*.40,size.y*.57),116.,276.)
	var edge:=maxf(5.,width*.033)
	var inner:=width-edge*2.
	var art_h:=minf(inner*image.get_height()/float(image.get_width()),size.y*.48)
	var footer:=maxf(25.,width*.15)
	var height:=art_h+footer+edge
	var offset:=Vector2(-width*.5,9.)
	if pin.y+height+12.>size.y-6.:offset.y=-height-12.
	offset.x=clampf(offset.x,6.-pin.x,size.x-width-6.-pin.x)
	return Rect2(offset,Vector2(width,height))

func _draw_swipe()->void:
	var layout:=_card_layout(_old_image,_old_pin)
	var rect:=Rect2(layout.position+_old_pin,layout.size)
	var t:=smoothstep(0.,1.,_swipe_t)
	var w:=clampf(rect.size.x*.42,57.,115.)
	var extent:=Vector2(w,w*STIFFLES_HOOF.get_height()/float(STIFFLES_HOOF.get_width()))
	var start:=Vector2(rect.end.x+w*.40,rect.position.y+rect.size.y*.30)
	var end:=Vector2(rect.position.x-w*.40,rect.position.y+rect.size.y*.50)
	var alpha:=smoothstep(0.,.10,_swipe_t)*(1.-smoothstep(.74,1.,_swipe_t))
	draw_set_transform(start.lerp(end,t),.30-.58*t,Vector2.ONE)
	draw_texture_rect(STIFFLES_HOOF,Rect2(-extent*.5,extent),false,Color(1.,1.,1.,alpha))
	draw_set_transform(Vector2.ZERO)

func _draw_larry()->void:
	var envelope:=smoothstep(0.,.24,_larry_t)*(1.-smoothstep(.73,1.,_larry_t))
	var s:=clampf(size.y/530.,.58,1.)
	var at:=Vector2((-122.+155.*envelope)*s,size.y*.62)
	# He leans in from the table's side; the map and pins shake together
	# in their parent, leaving this character visually at the table edge.
	var parent:=get_parent_control()
	if parent:at-=parent.position
	var shake:=sin(TAU*_larry_t*3.)*.055*envelope
	draw_set_transform(at,shake,Vector2.ONE*s)
	draw_texture_rect(LARRY_SCARF,Rect2(Vector2(-123.,9.),Vector2(111.,52.)),false)
	draw_texture_rect(LARRY_HOOF,Rect2(Vector2(27.,-4.),Vector2(99.,99.)),false)
	draw_texture_rect(LARRY_HEAD,Rect2(Vector2(-52.,-83.),Vector2(132.,101.)),false)
	draw_set_transform(Vector2.ZERO)

func _draw_card(image:Texture2D,entry:Dictionary,pin:Vector2,reveal:float,fall:float,torn:bool)->void:
	var layout:=_card_layout(image,pin)
	var width:=layout.size.x
	var height:=layout.size.y
	var offset:=layout.position
	var edge:=maxf(5.,width*.033)
	var inner:=width-edge*2.
	var art_h:=height-maxf(25.,width*.15)-edge
	# The card is rotated about the actual projected pin, not its center.
	# Decaying overshoot looks like a print dangling from a pushpin.
	var swing:=sin(reveal*TAU*1.6)*.17*pow(1.-reveal,1.6)
	var scale_factor:=.68+.32*smoothstep(0.,.64,reveal)
	var alpha:=smoothstep(0.,.30,reveal)
	var pivot:=pin
	if torn:
		pivot+=Vector2(28.*fall,160.*fall+size.y*.5*fall*fall)
		swing=.09+fall*.42
		if _old_delayed and (_old_hanging or _thread_t>0.):
			# Let the corner catch and the print swing into its hanging
			# posture instead of jumping to a different paper position.
			var corner_offset:=Vector2(0. if pin.x+width+12.<size.x else -width,16.)
			offset=offset.lerp(corner_offset,smoothstep(0.,.16,_thread_t))
			swing=.15+sin(_thread_t*TAU*1.3)*.19*(1.-_thread_t*.65)+fall*.42
		alpha=1.-smoothstep(.65,1.,fall)
		scale_factor=1.
	draw_set_transform(pivot,swing,Vector2.ONE*scale_factor)
	var body:=Rect2(offset,Vector2(width,height))
	draw_rect(Rect2(offset+Vector2(4.,6.),body.size),Color(0.,0.,0.,alpha*.42))
	if torn:
		var jagged:=PackedVector2Array([offset,offset+Vector2(width*.13,4.),offset+Vector2(width*.24,-2.),offset+Vector2(width*.37,6.),offset+Vector2(width*.48,0.),offset+Vector2(width*.6,5.),offset+Vector2(width*.72,-1.),offset+Vector2(width*.85,4.),offset+Vector2(width,0.),offset+body.size,offset+Vector2(0.,height)])
		draw_colored_polygon(jagged,Color(PAPER,alpha))
	else:
		draw_rect(body,Color(PAPER,alpha))
	var art:=Rect2(offset+Vector2(edge,edge),Vector2(inner,art_h))
	# Keep the exact concept aspect ratio; dark matte letterboxes only if
	# the screen is extremely short. No source artwork is altered.
	draw_rect(art,Color(INK,alpha))
	var ratio:=image.get_width()/float(image.get_height())
	var w:=minf(art.size.x,art.size.y*ratio)
	var h:=w/ratio
	draw_texture_rect(image,Rect2(art.get_center()-Vector2(w,h)*.5,Vector2(w,h)),false,Color(1.,1.,1.,alpha))
	var font:=ThemeDB.fallback_font
	var fs:=clampi(roundi(width*.065),11,17)
	draw_string(font,Vector2(offset.x+edge,art.end.y+float(fs)+4.),String(entry.get("title","")),HORIZONTAL_ALIGNMENT_LEFT,width-edge*2.,fs,Color(INK,alpha))
	if torn and _old_hanging:
		var corner:=offset+Vector2(4. if pin.x+width+12.<size.x else width-4.,4.)
		draw_line(Vector2.ZERO,corner,Color(INK,alpha*.86),1.2,true)
		draw_circle(Vector2.ZERO,3.,Color(HONEY,alpha))
	if not torn:
		var hook:=Vector2(clampf(0.,body.position.x+11.,body.end.x-11.),body.position.y if offset.y>0. else body.end.y)
		draw_line(Vector2.ZERO,hook,Color(INK,alpha*.85),1.5,true)
		draw_circle(Vector2.ZERO,6.0,Color(INK,alpha))
		draw_circle(Vector2(-.5,-1.),4.5,Color(HONEY,alpha))
		draw_circle(Vector2(-1.5,-2.),1.3,Color(1.,.97,.87,alpha))
	draw_set_transform(Vector2.ZERO)
