extends Control
## The plate appears above the existing chart and draws a short leader back to its pin.
## It never switches pages or replaces the map. Only discovered art is loaded.
const GOLD:=Color("#ebc77b")
const TEXT:=Color("#f8f4e6")
const IVORY:=Color("#dce2e4")
const DARK:=Color("#111b28")
var _image:Texture2D
var _entry:Dictionary={}
var _show_t:float=1.0
var _pin:=Vector2.ZERO
var _anim:Tween


func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	resized.connect(queue_redraw)


func show_entry(entry:Dictionary,animate:bool,pin:Vector2=Vector2.ZERO)->void:
	_entry=entry.duplicate(true)
	_pin=pin
	var plate:Dictionary=entry.get("plate",{})
	_image=load(String(plate.image)) as Texture2D if plate.has("image") else null
	if _anim: _anim.kill()
	_show_t=0.0 if animate else 1.0
	if animate:
		_anim=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_anim.tween_method(_reveal,0.0,1.0,.53).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		queue_redraw()


func set_pin(pos:Vector2)->void:
	_pin=pos
	queue_redraw()


func clear_plate()->void:
	if _anim: _anim.kill()
	_image=null
	_entry.clear()
	queue_redraw()


func _reveal(v:float)->void:
	_show_t=v
	queue_redraw()


func _edge(r:Rect2,k:float)->PackedVector2Array:
	var a:=r.position
	var b:=r.end
	return PackedVector2Array([a+Vector2(k,0),Vector2(b.x-k,a.y),Vector2(b.x,a.y+k),Vector2(b.x,b.y-k),b-Vector2(k,0),Vector2(a.x+k,b.y),Vector2(a.x,b.y-k),a+Vector2(0,k)])


func _draw()->void:
	if size.x<112.0 or size.y<85.0 or not _image: return
	var u:=clampf(minf(size.x/780.,size.y/438.),.52,1.25)
	var pad:=maxf(14.,18.*u)
	var card_w:=maxf(size.x*.52,minf(size.x*.72,332.))
	var native:=_image.get_size()
	var art_h:=minf(card_w*native.y/native.x,size.y*.62)
	var data_h:=maxf(54.,62.*u)
	var h:=art_h+data_h
	var at:=_pin.clamp(Vector2(10,10),size-Vector2(10,10))
	# Place opposite the pin. Leave it visible even in a narrow split view.
	var open_right:=at.x < size.x*.53
	var x:=size.x-card_w-pad if open_right else pad
	var y:=clampf(at.y-h*.48,pad,maxf(pad,size.y-h-pad))
	if h>size.y-pad*2.:
		art_h=maxf(26.,size.y-data_h-pad*2.)
		h=art_h+data_h
		y=pad
	var pos:=Vector2(x,y)
	pos+=((at-pos).limit_length(24.))*(1.-_show_t)
	var body:=Rect2(pos,Vector2(card_w,h))
	var art:=Rect2(pos,Vector2(card_w,art_h))
	var opacity:=smoothstep(0.,.76,_show_t)
	var trim:=maxf(6.,11.*u)
	# Leave the pin vertically before turning toward the plate so the
	# connector does not strike through the location name.
	var run_y:=clampf(at.y+30.*u if at.y<size.y-52.*u else at.y-30.*u,body.position.y+22.*u,body.end.y-20.*u)
	var hook:=Vector2(body.position.x if open_right else body.end.x,run_y)
	var dir:=1.0 if open_right else -1.0
	var elbow:=hook-Vector2(dir*22.*u,0.)
	var turn:=Vector2(at.x,run_y)
	var leave:=at+(turn-at).limit_length(10.*u)
	var leader:=PackedVector2Array([leave,turn,elbow,hook])
	draw_polyline(leader,Color(DARK,.9*opacity),4.2*u,true)
	draw_polyline(leader,Color(GOLD,.89*opacity),1.15*u,true)
	draw_arc(at,10.*u,0.,TAU,30,Color(GOLD,opacity),1.55*u,true)
	draw_circle(at,2.2*u,Color(GOLD,opacity),true,-1.,true)
	var shade:=body
	shade.position+=Vector2(5.,7.)*u
	draw_colored_polygon(_edge(shade,trim),Color(0.,0.,0.,.60*opacity))
	var shell:=_edge(body,trim)
	draw_colored_polygon(shell,Color(DARK,.98*opacity))
	# An inset, clipped image silhouette rather than another full-page panel.
	var face:=_edge(art.grow(-2.),trim-2.)
	var aspect:=Vector2.ONE
	if art.size.x/art.size.y > native.x/native.y:
		aspect.y=art.size.y* native.x / (art.size.x*native.y)
	else:
		aspect.x=art.size.x*native.y / (art.size.y*native.x)
	var uv:=PackedVector2Array()
	for p in face:
		var a:Vector2=(p-art.position)/art.size
		uv.append((a-Vector2.ONE*.5)*aspect+Vector2.ONE*.5)
	draw_polygon(face,PackedColorArray([Color(1.,1.,1.,opacity)]),uv,_image)
	draw_line(Vector2(pos.x+2.,art.end.y),Vector2(body.end.x-2.,art.end.y),Color(GOLD,.75*opacity),1.,true)
	shell.append(shell[0])
	draw_polyline(shell,Color(GOLD,.88*opacity),1.15*u,true)
	var font:Font=ThemeDB.fallback_font
	var meta:Dictionary=_entry.get("plate",{})
	var xpad:=14.*u
	var large:=maxi(17,roundi(27.*u))
	var small:=maxi(9,roundi(11.*u))
	draw_string(font,Vector2(pos.x+xpad,art.end.y+18.*u),String(meta.get("region","")),HORIZONTAL_ALIGNMENT_LEFT,card_w-xpad*2.,small,Color(GOLD,opacity))
	draw_string(font,Vector2(pos.x+xpad,art.end.y+41.*u),String(_entry.get("title","")),HORIZONTAL_ALIGNMENT_LEFT,card_w-xpad*2.,large,Color(TEXT,opacity))
	if card_w>=300.:
		draw_string(font,Vector2(pos.x+xpad,art.end.y+55.*u),String(meta.get("note","")),HORIZONTAL_ALIGNMENT_LEFT,card_w-xpad*2.,small,Color(IVORY,opacity))
