extends GridContainer
## Static, model-derived portrait cards. Only the selected character gets a live viewport.
const INK := Color("#192626")
const JADE := Color("#416b61")
const GOLD := Color("#ddb16c")
const HAND := preload("res://assets/ui/roster_cards/Caveat_700Bold.ttf")
var cards: Array[Button] = []
var names: Array[String] = []
var labels: Array[Label] = []
var ornaments: Array[CardOrnament] = []
var arts: Array[TextureRect] = []
var titles: Array[Label] = []
var window_limit:=0
var window_selected:=-1
var window_count:=-1
signal chosen(index: int)

class CardOrnament extends Control:
 var selected:=false
 func _ready()->void:
  mouse_filter=Control.MOUSE_FILTER_IGNORE
  resized.connect(queue_redraw)
 func _draw()->void:
  var brass:=Color("#dcb36f") if selected else Color("#927449")
  var wood:=Color("#564335")
  draw_rect(Rect2(Vector2(5,5),size-Vector2(10,10)),wood,false,1.0)
  for f in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
   var at:=Vector2(7 if f.x>0 else size.x-7,7 if f.y>0 else size.y-7)
   draw_line(at,at+Vector2(12*f.x,0),brass,1.3,true)
   draw_line(at,at+Vector2(0,12*f.y),brass,1.3,true)
   var d:=at+Vector2(3*f.x,3*f.y)
   draw_colored_polygon(PackedVector2Array([d+Vector2(0,-2.5),d+Vector2(2.5,0),d+Vector2(0,2.5),d+Vector2(-2.5,0)]),brass)
  draw_line(Vector2(12,size.y-39),Vector2(size.x-12,size.y-39),Color(brass,.45),1.0,true)


func box(bg:Color, outline:Color, width:=2)->StyleBoxFlat:
 var b:=StyleBoxFlat.new()
 b.bg_color=bg
 b.border_color=outline
 b.set_border_width_all(width)
 b.set_corner_radius_all(7)
 b.shadow_color=Color("#111a19")
 b.shadow_size=3
 return b

func refresh(roster:Array, selected:int, states:Array)->void:
 var order:Array[String]=[]
 for d:Dictionary in roster:order.append(d.name)
 if order!=names:
  for c in get_children():remove_child(c); c.queue_free()
  cards.clear();labels.clear();ornaments.clear();arts.clear();titles.clear();names=order
  window_count=-1
  columns=6 if roster.size()<=12 else 7
  add_theme_constant_override("h_separation",6)
  add_theme_constant_override("v_separation",6)
  for i in roster.size():
   var d:Dictionary=roster[i]
   var b:=Button.new()
   b.name="Card%d"%i
   b.custom_minimum_size=Vector2(112,132)
   b.focus_mode=Control.FOCUS_NONE
   b.pressed.connect(func():chosen.emit(i))
   b.add_theme_stylebox_override("hover",box(Color("#344e48"),GOLD))
   b.add_theme_stylebox_override("pressed",box(Color("#293b31"),GOLD,3))
   add_child(b)
   cards.append(b)
   var carved:=CardOrnament.new()
   carved.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
   b.add_child(carved)
   ornaments.append(carved)
   var col:=VBoxContainer.new()
   col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,5)
   col.mouse_filter=Control.MOUSE_FILTER_IGNORE
   col.add_theme_constant_override("separation",1)
   b.add_child(col)
   var art:=TextureRect.new()
   var path:="res://assets/ui/roster_cards/%s.png"%d.model
   if ResourceLoader.exists(path):
    art.texture=load(path)
   art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   art.custom_minimum_size=Vector2(94,80)
   art.mouse_filter=Control.MOUSE_FILTER_IGNORE
   col.add_child(art)
   arts.append(art)
   if d.model=="super_slug" and art.texture==null:
    var mystery:=Label.new()
    mystery.text="?"
    mystery.add_theme_font_override("font",HAND)
    mystery.add_theme_font_size_override("font_size",62)
    mystery.add_theme_color_override("font_color",GOLD)
    mystery.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    mystery.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    mystery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mystery.mouse_filter=Control.MOUSE_FILTER_IGNORE
    art.add_child(mystery)
   var title:=Label.new()
   title.text=d.name
   title.add_theme_font_override("font",HAND)
   title.add_theme_font_size_override("font_size",22 if str(d.name).length()<11 else 18)
   title.add_theme_color_override("font_color",Color("#ffe5b3"))
   title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   title.clip_text=true
   title.mouse_filter=Control.MOUSE_FILTER_IGNORE
   col.add_child(title)
   titles.append(title)
   var label:=Label.new()
   label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   label.add_theme_font_size_override("font_size",12)
   label.clip_text=true
   label.mouse_filter=Control.MOUSE_FILTER_IGNORE
   col.add_child(label)
   labels.append(label)
 for i in cards.size():
  var state:String=states[i]
  labels[i].text=state if not state.is_empty() else "READY"
  labels[i].add_theme_color_override("font_color",Color("#ffd28b") if state.begins_with("P") or state=="YOU" else Color("#8edbc0"))
  var on:=i==selected
  ornaments[i].selected=on
  ornaments[i].queue_redraw()
  cards[i].add_theme_stylebox_override("normal",box(Color("#374c3e") if on else INK,GOLD if on else JADE,3 if on else 1))
  cards[i].tooltip_text=names[i]+(" • "+state if not state.is_empty() else "")
 set_window(window_limit,selected)

## Compact seats use a contiguous window around the highlighted card.
## The actual roster indices, focus, callback ownership and unlocks are unchanged.
func set_window(limit:int,selected:int)->void:
 var count:=cards.size()
 if count==window_count and selected==window_selected and limit==window_limit:return
 window_limit=limit
 window_selected=selected
 window_count=count
 if count==0:return
 var shown:=count if limit<=0 else mini(limit,count)
 columns=6 if limit<=0 and count<=12 else (7 if limit<=0 else shown)
 var first:=clampi(selected-int(shown/2.0),0,count-shown)
 for i in count:
  cards[i].visible=limit<=0 or (i>=first and i<first+shown)
  cards[i].custom_minimum_size=Vector2(112,132) if limit<=0 else Vector2(92 if limit==3 else 101,104)
  arts[i].custom_minimum_size=Vector2(94,80) if limit<=0 else Vector2(76,53)
  var size:=22 if names[i].length()<11 else 18
  if limit>0: size=20 if names[i].length()<10 else 16
  titles[i].add_theme_font_size_override("font_size",size)
