extends RefCounted
## Decorative in-game travel journal. No input, camera access, map information or progression.
const HAND := preload("res://assets/ui/roster_cards/Caveat_700Bold.ttf")
const HOLO := preload("res://shaders/pause_fieldbook.gdshader")
const HERO_OUTLINE := preload("res://shaders/pause_hero_outline.gdshader")
static var _textures:Dictionary={}

static func backdrop()->ColorRect:
 var overlay:=ColorRect.new()
 overlay.name="FieldbookProjection"
 overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var material:=ShaderMaterial.new()
 material.shader=HOLO
 overlay.material=material
 overlay.color=Color.WHITE
 return overlay

static func _texture(key:String,svg:String)->Texture2D:
 if _textures.has(key):return _textures[key]
 var im:=Image.new()
 im.load_svg_from_string(svg,1.0)
 var texture:=ImageTexture.create_from_image(im)
 _textures[key]=texture
 return texture

## Transparent frost deposited on the real carved frame. Nine-patch corners
## retain the dendritic shape on tall/narrow/split-screen pages. The center
## remains dark and untouched for readable text and controls.
static func _frame_frost()->Image:
 var xml:='<svg xmlns="http://www.w3.org/2000/svg" width="224" height="224" viewBox="0 0 224 224"><defs><radialGradient id="rim"><stop stop-color="#d9f5ff" stop-opacity=".50"/><stop offset=".45" stop-color="#a4e0f1" stop-opacity=".18"/><stop offset="1" stop-color="#80d6eb" stop-opacity="0"/></radialGradient><linearGradient id="rime" x2="0" y2="1"><stop stop-color="#eefbff" stop-opacity=".68"/><stop offset=".55" stop-color="#b0e5f7" stop-opacity=".28"/><stop offset="1" stop-color="#9ed8ef" stop-opacity="0"/></linearGradient></defs>'
 # Broken snow caps, not a featureless white border. The joinery beneath
 # remains warm gold, green jade and textured timber.
 xml+='<path d="M7 7 Q12 4 19 6 L32 6 Q38 10 45 6 L62 7 74 5 89 8 106 6 120 7 134 5 145 8 163 6 179 7 190 5 206 6 214 9 L215 14 207 12 193 16 178 11 164 12 149 10 134 13 119 11 105 13 91 10 79 12 63 11 47 15 32 12 19 15 9 14Z" fill="url(#rime)"/>'
 xml+='<path d="M48 9 L76 8 100 10 M126 8 L152 9 181 8" fill="none" stroke="#f1fbff" stroke-opacity=".56" stroke-width=".8"/>'
 var transforms:Array[String]=["translate(0 0)","translate(224 0) scale(-1 1)","translate(0 224) scale(1 -1)","translate(224 224) scale(-1 -1)"]
 for transform in transforms:
  xml+='<g transform="%s"><ellipse cx="11" cy="13" rx="43" ry="38" fill="url(#rim)"/>'%transform
  # Five crystalline growths in opposing directions, with needle branches.
  for stem in [[Vector2(12,8),Vector2(42,28)],[Vector2(7,17),Vector2(27,43)],[Vector2(22,7),Vector2(39,17)],[Vector2(8,29),Vector2(18,47)],[Vector2(27,14),Vector2(39,33)]]:
   var a:Vector2=stem[0]
   var b:Vector2=stem[1]
   var v:Vector2=(b-a).normalized()
   var n:=Vector2(-v.y,v.x)
   var path:="M%.2f %.2fL%.2f %.2f"%[a.x,a.y,b.x,b.y]
   for j in range(1,4):
    var at:=a.lerp(b,float(j)*.23)
    var length_:float=lerpf(8.0,3.0,float(j-1)/2.0)
    for side in [-1.0,1.0]:
     var tip:Vector2=at-v*length_*.42+n*float(side)*length_
     path+="M%.2f %.2fL%.2f %.2f"%[at.x,at.y,tip.x,tip.y]
   xml+='<path d="%s" fill="none" stroke="#8cd2ec" stroke-opacity=".29" stroke-width="2.2" stroke-linecap="round"/><path d="%s" fill="none" stroke="#edfaff" stroke-opacity=".75" stroke-width=".67" stroke-linecap="round"/>'%[path,path]
  # Individual facets sparkle without covering the jade clasp.
  xml+='<g fill="#e4f7ff" fill-opacity=".65"><path d="M31 8l1.4 2-1.4 2-1.4-2zM10 27l1 2-1 2-1-2zM40 15l1.2 1.5-1.2 1.5-1.2-1.5z"/><circle cx="22" cy="22" r=".8"/><circle cx="16" cy="37" r=".7"/></g></g>'
 xml+='</svg>'
 var im:=Image.new()
 im.load_svg_from_string(xml,1.0)
 return im

## Location materials are decorative, shared only as immutable cached
## textures. Every menu owns its own stylebox/material and controller focus.
enum Finish { FROST, HONEY, JADE, VIOLET }

static func finish_for_marker(site: String) -> int:
 match site:
  "honey_bog","bee_cave","grand_bee_latis","golden_chasm": return Finish.HONEY
  "jade_mine","cliffworks","honeyvein_lower","ash_adit": return Finish.JADE
  "haunted_mansion": return Finish.VIOLET
 return Finish.FROST

static func _region_rime(finish: int)->Image:
 if finish==Finish.FROST: return _frame_frost()
 var glow:="ffd980" if finish==Finish.HONEY else ("8ff3bd" if finish==Finish.JADE else "d4a7ff")
 var xml:='<svg xmlns="http://www.w3.org/2000/svg" width="224" height="224" viewBox="0 0 224 224"><defs><radialGradient id="rim"><stop stop-color="#%s" stop-opacity=".47"/><stop offset=".50" stop-color="#%s" stop-opacity=".18"/><stop offset="1" stop-color="#%s" stop-opacity="0"/></radialGradient></defs>'%[glow,glow,glow]
 var corners:Array[String]=["translate(0 0)","translate(224 0) scale(-1 1)","translate(0 224) scale(1 -1)","translate(224 224) scale(-1 -1)"]
 for corner in corners:
  xml+='<g transform="%s"><ellipse cx="12" cy="13" rx="43" ry="38" fill="url(#rim)"/>'%corner
  match finish:
   Finish.HONEY:
    xml+='<path d="M5 9 Q13 5 22 8 T43 9 L41 14 Q34 10 32 16 L31 24 Q29 30 26 24 L26 18 Q23 16 21 20 L19 30 Q17 34 15 29 L15 18 Q10 17 5 19Z" fill="#dba145" fill-opacity=".74" stroke="#ffe4a5" stroke-opacity=".63" stroke-width=".85"/><path d="M16 10l6-2 6 2v6l-6 3-6-3zM32 13l6-2 6 2v5l-6 3-6-3z" fill="none" stroke="#ffdf83" stroke-width=".9" stroke-opacity=".77"/><path d="M11 31Q7 37 11 40Q15 37 11 31ZM39 25Q36 30 39 32Q42 30 39 25Z" fill="#ffc45e" stroke="#ffedba" stroke-width=".55"/>'
   Finish.JADE:
    xml+='<g stroke="#a3ffcd" stroke-width=".8" stroke-opacity=".78"><path d="M9 8l12 4 2 15-10-4zM25 5l11 12-4 12-9-13zM7 29l7-7 7 14-6 9zM40 12l5 8-7 10-5-7z" fill="#369e76" fill-opacity=".71"/><path d="M9 8l6 13 8 6M25 5l5 13 2 11M14 22l-1 14 2 9M40 12l-2 9v9" fill="none"/><path d="M28 34l4-4 4 4-4 5zM42 35l2-3 2 3-2 3z" fill="#d4ffe0"/></g>'
   Finish.VIOLET:
    xml+='<g stroke="#d7b9ff" stroke-width=".8" stroke-opacity=".76"><path d="M7 10l15-5 1 16-12 7zM24 9l11 3 6 13-14-5zM9 31l11-4 4 14-13 5zM36 30l8-5 1 13-8 3z" fill="#745a9f" fill-opacity=".60"/><path d="M7 10l8 3 8 8M24 9l7 7 10 9M9 31l7 4 8 6" fill="none"/></g><path d="M5 13l11-3 10 10 10-4 10 11M11 37l8-5 11 6 8-7" fill="none" stroke="#dab6ff" stroke-opacity=".83" stroke-width=".8"/><path d="M27 29l1.5-3 1.5 3-1.5 3zM33 43l1-2 1 2-1 2z" fill="#f3dbff"/>'
  xml+='</g>'
 # Fine warm/cool sheen, not a new color slab behind the controls.
 xml+='<path d="M53 6h118M7 53v113M216 53v113M53 211h118" fill="none" stroke="#%s" stroke-opacity=".47" stroke-width="1.2"/>'%glow
 xml+='</svg>'
 var im:=Image.new()
 im.load_svg_from_string(xml,1.0)
 return im

## Nine-patch edges keep the joinery sharp at every layout scale. Depth is
## drawn into the material, rather than adding a second rendered scene.
static func book(finish: int=Finish.FROST)->StyleBoxTexture:
 finish=clampi(finish,Finish.FROST,Finish.VIOLET)
 var key:="carved_walnut_region_v5_"+str(finish)
 if not _textures.has(key):
  var xml:='<svg xmlns="http://www.w3.org/2000/svg" width="224" height="224" viewBox="0 0 224 224"><defs><linearGradient id="wood" x1="0" y1="0" x2=".82" y2="1"><stop stop-color="#8d6242"/><stop offset=".18" stop-color="#56392b"/><stop offset=".55" stop-color="#2b201b"/><stop offset=".8" stop-color="#674331"/><stop offset="1" stop-color="#2f231d"/></linearGradient><linearGradient id="paper" x2=".2" y2="1"><stop stop-color="#28383d"/><stop offset=".42" stop-color="#19262b"/><stop offset="1" stop-color="#101a1d"/></linearGradient><linearGradient id="gold" x1="0" y1="0" x2=".8" y2="1"><stop stop-color="#ffe0a3"/><stop offset=".31" stop-color="#9c6736"/><stop offset=".55" stop-color="#d9b87b"/><stop offset=".8" stop-color="#513920"/><stop offset="1" stop-color="#d6a660"/></linearGradient><linearGradient id="jade" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#99cfaf"/><stop offset=".28" stop-color="#387c65"/><stop offset=".61" stop-color="#163a36"/><stop offset="1" stop-color="#70ab87"/></linearGradient><pattern id="grain" width="32" height="16" patternUnits="userSpaceOnUse"><path d="M-3 2q9 3 17 0t20 2M-2 6q8 4 18 0t18-1M-1 11q9-4 18 0t16-2M0 15q9 1 18-1t16 2" fill="none" stroke="#e4ac6d" stroke-width=".65" stroke-opacity=".22"/></pattern><pattern id="papergrain" width="19" height="17" patternUnits="userSpaceOnUse"><path d="M2 4l4 1m8 8 3 1m-6-5 2-1" stroke="#9aab97" stroke-opacity=".09" stroke-width=".65"/></pattern></defs><rect x="6" y="10" width="212" height="210" rx="23" fill="#080e10" fill-opacity=".27"/><rect x="5" y="8" width="214" height="210" rx="21" fill="#070c0f" fill-opacity=".46"/><rect x="4" y="5" width="215" height="213" rx="19" fill="#080c0e" stroke="#0f1516" stroke-width="3"/><rect x="3" y="2" width="215" height="212" rx="19" fill="url(#wood)" stroke="#c09762" stroke-width="1.7"/><rect x="5" y="4" width="211" height="208" rx="17" fill="url(#grain)"/><rect x="7" y="6" width="207" height="204" rx="16" fill="none" stroke="#f0c995" stroke-opacity=".56" stroke-width="1.5"/><rect x="11" y="10" width="199" height="196" rx="13" fill="none" stroke="#211512" stroke-width="3.5"/><rect x="14" y="13" width="193" height="190" rx="11" fill="none" stroke="url(#gold)" stroke-width="2.4"/><rect x="18" y="17" width="185" height="182" rx="9" fill="none" stroke="#201813" stroke-width="2.5"/><rect x="22" y="21" width="177" height="174" rx="8" fill="none" stroke="#987654" stroke-width="1.3"/><rect x="26" y="25" width="169" height="166" rx="8" fill="#081214" stroke="url(#gold)" stroke-width="2"/><rect x="29" y="28" width="163" height="160" rx="7" fill="url(#paper)" stroke="#42756d" stroke-width="1.2"/><rect x="30" y="29" width="161" height="158" rx="5" fill="url(#papergrain)"/><path d="M31 39v-9h9m150 9v-9h-9m9 146v9h-9m-150-9v9h9" fill="none" stroke="#7dbeaa" stroke-opacity=".75" stroke-width="1.1"/><g fill="none" stroke="#2a1916" stroke-width="3"><path d="M7 51V7h44M170 7h44v44M214 164v44h-44M51 208H7v-44"/></g><g fill="url(#jade)" stroke="url(#gold)" stroke-width="1.7"><path d="M5 38V10q0-5 5-5h28l12 12-13 12-9-1-1 8-12 13z"/><path d="M183 5h28q5 0 5 5v28l-10 11-12-13-1-8-9 1-13-12z"/><path d="M216 177v28q0 5-5 5h-28l-12-12 13-12 9 1 1-8 12-13z"/><path d="M38 210H10q-5 0-5-5v-28l10-11 12 13 1 8 9-1 13 12z"/></g><g fill="url(#gold)" stroke="#304e40" stroke-width="1"><path d="M16 8l9 9-9 9-9-9zM205 8l9 9-9 9-9-9zM205 189l9 9-9 9-9-9zM16 189l9 9-9 9-9-9z"/></g><g fill="#193d33" stroke="#d6bc7b" stroke-width=".8"><path d="M16 12l5 5-5 5-5-5zM205 12l5 5-5 5-5-5zM205 194l5 5-5 5-5-5zM16 194l5 5-5 5-5-5z"/></g><path d="M53 6h115M6 53v109M215 53v109M53 211h115" stroke="#e4b87a" stroke-opacity=".55" stroke-width="1.25"/><path d="M54 20h111M20 54v106M201 54v106M54 196h111" stroke="#779c7a" stroke-opacity=".65" stroke-width="1.2"/></svg>'
  var im:=Image.new()
  im.load_svg_from_string(xml,1.0)
  # The fine-grain variation comes from the game's own timber texture, using
  # one knot-free portion of a plank, preserving carved/metal edge shapes.
  var tex:=load("res://assets/textures/painted/timber.png") as Texture2D
  if tex:
   var grain:=tex.get_image()
   if grain.is_compressed():grain.decompress()
   for y in 224:
    for x in 224:
     var edge:=mini(mini(x,223-x),mini(y,223-y))
     if edge<7 or edge>25:continue
     var c:=im.get_pixel(x,y)
     if c.a<.95 or c.r<c.g*1.13 or c.g<c.b*1.08:continue
     var along:int=x if y<28 or y>186 else y
     var sample:=grain.get_pixel(clampi(int(grain.get_width()*(.016+.070*float(edge%19)/19.)),0,grain.get_width()-1),clampi(int(grain.get_height()*(.16+.08*float(along%61)/61.)),0,grain.get_height()-1))
     var fleck:=clampf((sample.get_luminance()-.37)*.5,-.15,.13)
     im.set_pixel(x,y,Color(clampf(c.r+fleck,0,1),clampf(c.g+fleck*.72,0,1),clampf(c.b+fleck*.49,0,1),c.a))
  var frost:=_region_rime(finish)
  if not frost.is_empty():im.blend_rect(frost,Rect2i(Vector2i.ZERO,frost.get_size()),Vector2i.ZERO)
  _textures[key]=ImageTexture.create_from_image(im)
 var skin:=StyleBoxTexture.new()
 skin.texture=_textures[key]
 for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
  skin.set_texture_margin(side,55.)
  skin.set_content_margin(side,35. if side in [SIDE_LEFT,SIDE_RIGHT] else (44. if side==SIDE_BOTTOM else 32.))
 return skin

## A tiny non-interactive decoration on the actual card frame. It is a
## Node2D (not a container child/control), so scroll, native focus, hit
## testing and per-seat layout remain untouched even during the card turn.
class FrameLife extends Node2D:
 var panel:PanelContainer
 var focus_provider:Callable
 var finish_provider:Callable
 var age:=0.0
 var _clock:=0.0
 var focus_energy:=0.0
 var _last_focus:=0
 var _hovered:=false
 var _bias:=0.0
 func _ready()->void:
  z_index=1
  _bias=float(get_instance_id()%31)/31.0
  panel.resized.connect(queue_redraw)
  panel.visibility_changed.connect(_sync_processing)
  _sync_processing()
 func _sync_processing()->void:
  set_process(is_instance_valid(panel) and panel.is_visible_in_tree())
  if is_processing():queue_redraw()
 func _process(dt:float)->void:
  age=fmod(age+dt,120.0)
  var focus=focus_provider.call() if focus_provider.is_valid() else panel.get_viewport().gui_get_focus_owner()
  var id:=0
  if is_instance_valid(focus) and focus is Control and panel.is_ancestor_of(focus) and focus.is_visible_in_tree():
   id=focus.get_instance_id()
  if id!=_last_focus:
   if id!=0:focus_energy=maxf(focus_energy,.55)
   _last_focus=id
  var hover:=Rect2(Vector2.ZERO,panel.size).has_point(panel.get_local_mouse_position())
  if hover and not _hovered:focus_energy=maxf(focus_energy,.38)
  _hovered=hover
  # No pulse in the actual selection border or text. This briefly wakes the
  # frame, never the controls; selection contrast stays constant.
  focus_energy=move_toward(focus_energy,0.0,dt*1.9)
  _clock+=dt
  if _clock>=1.0/24.0:
   _clock=0.0
   queue_redraw()
 func _glint(at:Vector2,axis:Vector2,length_:float,tint:Color,energy:float)->void:
  for i in range(-6,6):
   var a:=float(i)/6.0
   var b:=float(i+1)/6.0
   var weight:=pow(1.0-absf((a+b)*.5),2.0)
   draw_line(at+axis*a*length_,at+axis*b*length_,Color(tint,energy*weight),1.45,true)
  draw_line(at-axis*2.8,at+axis*2.8,Color("#fff3d7",energy*.68),.8,true)
 func _draw()->void:
  if not is_instance_valid(panel):return
  var w:=panel.size.x
  var h:=panel.size.y
  if w<115.0 or h<115.0:return
  var finish:=int(finish_provider.call()) if finish_provider.is_valid() else 0
  var tint:=Color("#bcefff")
  match finish:
   1:tint=Color("#ffe2a2")
   2:tint=Color("#a0ffcb")
   3:tint=Color("#dfb7ff")
  # No moving text or layout. A thin traveling sheen lives only on the
  # carved rails; after passing, the original timber and jade stay visible.
  var breath:=.5+.5*sin(age*.72+_bias*TAU)
  var energy:=.22+.10*breath+.23*focus_energy
  var travel:=fposmod(age/6.4+_bias,1.0)
  var across:=lerpf(52.0,w-52.0,travel)
  var return_x:=lerpf(w-52.0,52.0,fposmod(age/8.1+_bias+.41,1.0))
  var side_y:=lerpf(52.0,h-52.0,fposmod(age/7.4+_bias+.18,1.0))
  # Taper in/out at each end rather than flashing a wrapping highlight.
  var fade := sin(travel*PI)
  _glint(Vector2(across,8.0),Vector2.RIGHT,18.0,tint,energy*fade)
  _glint(Vector2(return_x,h-12.0),Vector2.RIGHT,14.0,tint,energy*.72)
  _glint(Vector2(w-9.0,side_y),Vector2.DOWN,16.0,tint,energy*.55)
  for corner in [Vector2(16,13),Vector2(w-19,13),Vector2(16,h-31),Vector2(w-19,h-31)]:
   var gleam:=.09+.13*breath+.11*focus_energy
   draw_line(corner-Vector2(1.8,0),corner+Vector2(1.8,0),Color(tint,gleam),.7,true)
   draw_line(corner-Vector2(0,1.8),corner+Vector2(0,1.8),Color(tint,gleam),.7,true)


static func _finish_for_skin(skin:StyleBox)->int:
 var textured:=skin as StyleBoxTexture
 if textured:
  for finish in [Finish.FROST,Finish.HONEY,Finish.JADE,Finish.VIOLET]:
   if _textures.get("carved_walnut_region_v5_"+str(finish))==textured.texture:
    return finish
 return Finish.FROST


static func decorate(panel:PanelContainer,focus_provider:Callable=Callable())->void:
 if panel.has_node("FrameLife"):return
 var life:=FrameLife.new()
 life.name="FrameLife"
 life.panel=panel
 life.focus_provider=focus_provider
 life.finish_provider=func():return _finish_for_skin(panel.get_theme_stylebox("panel"))
 panel.add_child(life)


## Illustrated journal binding: fine raised ribs and gold thread in a real
## narrow Control, hidden in compact single-page layouts.
class Spine extends Control:
 func _ready()->void:
  mouse_filter=Control.MOUSE_FILTER_IGNORE
  custom_minimum_size=Vector2(17,0)
  resized.connect(queue_redraw)
 func _draw()->void:
  var h:=size.y
  for k in 17:
   var light:=sin(float(k)/16.*PI)*.16
   draw_rect(Rect2(k,0,1,h),Color(.04+light,.045+light*.7,.045+light*.45,.8))
  draw_line(Vector2(5,2),Vector2(5,h-2),Color("#795c40"),1.,true)
  draw_line(Vector2(12,2),Vector2(12,h-2),Color("#433429"),1.,true)
  for y in range(13,int(h)-9,27):
   draw_line(Vector2(6,y-3),Vector2(11,y+3),Color("#c9a36a"),1.5,true)
   draw_circle(Vector2(5.5,y-3),1.5,Color("#192725"))
   draw_circle(Vector2(11.5,y+3),1.5,Color("#192725"))

static func spine()->Control:
 return Spine.new()

static func portrait_halo()->ColorRect:
 var overlay:=backdrop()
 overlay.name="HeroProjection"
 (overlay.material as ShaderMaterial).set_shader_parameter("hero_mode",true)
 return overlay

static func portrait_outline(tex:Texture2D)->TextureRect:
 var overlay:=TextureRect.new()
 overlay.name="LiveHeroOutline"
 overlay.texture=tex
 overlay.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 overlay.stretch_mode=TextureRect.STRETCH_SCALE
 overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var material:=ShaderMaterial.new()
 material.shader=HERO_OUTLINE
 overlay.material=material
 return overlay

static func plaque(accent:Color,state:String,pad:=14.,radius:=9)->StyleBoxTexture:
 var color:=accent.to_html(false)
 var key:="frost_v1"+color+state+str(radius)
 var top:=accent.darkened(.68).to_html(false) if state in ["hover","pressed","primary"] else "354952"
 var bottom:=accent.darkened(.88).to_html(false) if state in ["hover","pressed","primary"] else "15242b"
 var edge:=accent.to_html(false) if state in ["hover","pressed","focus","primary"] else accent.darkened(.44).to_html(false)
 if state=="disabled":
  top="242c2d";bottom="192022";edge="454b4a"
 var xml:String
 if state=="focus":
  xml='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><rect x="2" y="2" width="60" height="60" rx="%d" fill="none" stroke="#%s" stroke-width="3"/><rect x="5" y="5" width="54" height="54" rx="%d" fill="none" stroke="#e5f5ce" stroke-opacity=".55"/></svg>'%[radius,edge,maxi(2,radius-3)]
 else:
  xml='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><defs><linearGradient id="fill" x2="0" y2="1"><stop stop-color="#%s"/><stop offset=".11" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs><rect x="2" y="5" width="60" height="58" rx="%d" fill="#071012" fill-opacity=".85"/><rect x="1" y="1" width="62" height="59" rx="%d" fill="url(#fill)" stroke="#%s" stroke-width="1.5"/><path d="M13 3h38" stroke="#d8f5ff" stroke-opacity=".48"/><path d="M8 4l5 1 5-1m28 0 5 1 5-1" fill="none" stroke="#a6e4f8" stroke-opacity=".32" stroke-width=".8"/><path d="M9 57h46" stroke="#0c1717" stroke-opacity=".8"/><path d="M5 22v20m54-20v20" stroke="#%s" stroke-opacity=".5" stroke-width="1.5"/><path d="M3 8l4 4-4 4m58-8-4 4 4 4" fill="none" stroke="#%s" stroke-opacity=".75"/></svg>'%[top,top,bottom,radius,radius,edge,color,color]
 var skin:=StyleBoxTexture.new()
 skin.texture=_texture(key,xml)
 for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
  skin.set_texture_margin(side,16.)
  skin.set_content_margin(side,pad if side in [SIDE_LEFT,SIDE_RIGHT] else pad*.54)
 return skin

static func game_theme(theme:Theme)->void:
 var accent:=Color("#5A9CFF")
 for s in ["normal","hover","pressed","focus","disabled"]:
  theme.set_stylebox(s,"Button",plaque(accent,s))
 theme.set_stylebox("panel","PanelContainer",book())

static func heading(label:Label,size:int=42)->void:
 label.add_theme_font_override("font",HAND)
 label.add_theme_font_size_override("font_size",size)
 label.add_theme_color_override("font_color",Color("#f6d397"))
 label.add_theme_constant_override("outline_size",0)
