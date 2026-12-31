extends Control
## A compact printed concept card pinned to its exact map marker. It
## swings from the pin; on selection change the old paper tears and drops.
signal dismissed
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
		if _fall:_fall.kill()
		_fall_t=0.
		_fall=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fall.tween_method(_drop,0.,1.,.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_fall.tween_callback(_forget_old)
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
		_fall_t=0.
		_fall=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fall.tween_method(_drop,0.,1.,.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_fall.tween_callback(func():_forget_old();dismissed.emit())
	else:
		clear_plate()
		dismissed.emit()

func clear_plate()->void:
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

func _draw_card(image:Texture2D,entry:Dictionary,pin:Vector2,reveal:float,fall:float,torn:bool)->void:
	var width:=clampf(minf(size.x*.40,size.y*.57),116.,276.)
	var edge:=maxf(5.,width*.033)
	var inner:=width-edge*2.
	var art_h:=minf(inner*image.get_height()/float(image.get_width()),size.y*.48)
	var footer:=maxf(25.,width*.15)
	var height:=art_h+footer+edge
	var offset:=Vector2(-width*.5,9.)
	if pin.y+height+12.>size.y-6.:offset.y=-height-12.
	offset.x=clampf(offset.x,6.-pin.x,size.x-width-6.-pin.x)
	# The card is rotated about the actual projected pin, not its center.
	# Decaying overshoot looks like a print dangling from a pushpin.
	var swing:=sin(reveal*TAU*1.6)*.17*pow(1.-reveal,1.6)
	var scale_factor:=.68+.32*smoothstep(0.,.64,reveal)
	var alpha:=smoothstep(0.,.30,reveal)
	var pivot:=pin
	if torn:
		pivot+=Vector2(28.*fall,160.*fall+size.y*.5*fall*fall)
		swing=.09+fall*.42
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
	if not torn:
		var hook:=Vector2(clampf(0.,body.position.x+11.,body.end.x-11.),body.position.y if offset.y>0. else body.end.y)
		draw_line(Vector2.ZERO,hook,Color(INK,alpha*.85),1.5,true)
		draw_circle(Vector2.ZERO,6.0,Color(INK,alpha))
		draw_circle(Vector2(-.5,-1.),4.5,Color(HONEY,alpha))
		draw_circle(Vector2(-1.5,-2.),1.3,Color(1.,.97,.87,alpha))
	draw_set_transform(Vector2.ZERO)
