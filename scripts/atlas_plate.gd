extends Control
## An illustration plate takes the atlas panel, not either player's gameplay camera.
## The input is already filtered to found sites. No art is loaded by the ink view.
const DARK := Color("#121923")
const SHADE := Color("#0b1119")
const GOLD := Color("#d7ba79")
const TEXT := Color("#f3eee5")
const MUTED := Color("#bac2c6")
var _image:Texture2D
var _entry:Dictionary = {}
var _show_t:float = 1.0
var _anim:Tween


func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	resized.connect(queue_redraw)


func show_entry(entry:Dictionary, animate:bool) -> void:
	_entry=entry.duplicate(true)
	var plate:Dictionary=entry.get("plate",{})
	_image=load(String(plate.image)) as Texture2D if plate.has("image") else null
	if _anim:
		_anim.kill()
	if not animate:
		_show_t=1.0
		queue_redraw()
		return
	_show_t=0.0
	_anim=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_anim.tween_method(_reveal,0.0,1.0,.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func clear_plate() -> void:
	if _anim: _anim.kill()
	_image=null
	_entry.clear()
	queue_redraw()


func _reveal(v:float) -> void:
	_show_t=v
	queue_redraw()


func _draw() -> void:
	if size.x<112.0 or size.y<82.0 or not _image:
		return
	var u:=clampf(minf(size.x/790.,size.y/440.),.52,1.35)
	var pad:=20.*u
	draw_rect(Rect2(Vector2.ZERO,size),DARK)
	var hero:=Rect2(Vector2(1.,1.),size-Vector2(2.,69.*u+1.))
	draw_rect(hero,SHADE)
	var native:=_image.get_size()
	var scale_to:=minf(hero.size.x/native.x,hero.size.y/native.y)
	var framed:=native*scale_to
	var fit:=Rect2(hero.get_center()-framed*.5,framed)
	var opacity:=smoothstep(0.,.82,_show_t)
	draw_texture_rect(_image,fit,false,Color(1.,1.,1.,opacity))
	# Hairline framing and a large, calm typographic signature; no postcard border.
	draw_line(Vector2(0,hero.end.y),Vector2(size.x,hero.end.y),Color(GOLD,.72),1.)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#536172"),false,1.)
	var font:Font=ThemeDB.fallback_font
	var meta:Dictionary=_entry.get("plate",{})
	var title:=String(_entry.get("title",""))
	var region:=String(meta.get("region",""))
	var small:=maxi(10,roundi(12*u))
	var large:=maxi(17,roundi(28*u))
	var width:=size.x-pad*2.
	if width<310.0:
		small=maxi(9,roundi(10.5*u))
		large=mini(large,20)
	var intro_alpha:=smoothstep(.16,.88,_show_t)
	var title_alpha:=smoothstep(.22,.98,_show_t)
	draw_string(font,Vector2(pad,hero.end.y+17*u),region,HORIZONTAL_ALIGNMENT_LEFT,width,small,Color(GOLD,intro_alpha))
	draw_string(font,Vector2(pad,hero.end.y+43*u),title,HORIZONTAL_ALIGNMENT_LEFT,width,large,Color(TEXT,title_alpha))
	if size.x>=335.0:
		var note:=String(meta.get("note",""))
		draw_string(font,Vector2(pad,hero.end.y+60*u),note,HORIZONTAL_ALIGNMENT_LEFT,width,small,Color(MUTED,title_alpha))
