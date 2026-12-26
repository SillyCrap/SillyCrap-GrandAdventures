extends Control
## Seat-local centered fare confirmation. Focus is logical, never the
## root viewport's shared native GUI focus (another split may have a menu).
signal chosen(accept:bool)
var panel:PanelContainer
var balance:Label
var status:Label
var yes:Button
var no:Button
var amount:=6
var selection:=false # safe default: no charge on a reflex confirmation
var waiting:=false
var _last_size:=Vector2.ZERO

func _skin(fill:Color,edge:Color,width:=2)->StyleBoxFlat:
 var s:=StyleBoxFlat.new()
 s.bg_color=fill;s.border_color=edge
 s.set_border_width_all(width);s.set_corner_radius_all(10)
 s.content_margin_left=12.;s.content_margin_right=12.;s.content_margin_top=9.;s.content_margin_bottom=9.
 return s

func _label(text_:String,size_:int,color:Color)->Label:
 var l:=Label.new();l.text=text_;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 l.add_theme_font_size_override("font_size",size_)
 l.add_theme_color_override("font_color",color)
 return l

func setup(parent:Control,seat:int,cost:int,wallet:int,controller:bool)->Control:
 name="FerryFareP%d"%seat
 amount=cost
 mouse_filter=Control.MOUSE_FILTER_STOP
 process_mode=Node.PROCESS_MODE_ALWAYS
 parent.add_child(self);set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var dim:=ColorRect.new();dim.color=Color(.025,.04,.055,.56)
 dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(dim);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel=PanelContainer.new()
 panel.name="FareCard"
 panel.mouse_filter=Control.MOUSE_FILTER_STOP
 var shell:=_skin(Color("#172530"),Color("#cba565"),2)
 shell.set_corner_radius_all(14)
 shell.content_margin_left=22.;shell.content_margin_right=22.;shell.content_margin_top=16.;shell.content_margin_bottom=18.
 shell.shadow_color=Color(0,0,0,.55);shell.shadow_size=12
 panel.add_theme_stylebox_override("panel",shell)
 add_child(panel)
 var content:=VBoxContainer.new();content.add_theme_constant_override("separation",9)
 panel.add_child(content)
 var title:=_label("PASSENGER FERRY",18,Color("#e7c583"));content.add_child(title)
 var headline:=_label("Pay %d gold to ride?"%amount,26,Color("#fff5d7"));content.add_child(headline)
 balance=_label("",18,Color("#d6e5eb"));content.add_child(balance)
 status=_label("",15,Color("#b6c9d4"));content.add_child(status)
 var buttons:=HBoxContainer.new();buttons.add_theme_constant_override("separation",12)
 content.add_child(buttons)
 yes=Button.new();yes.text="Accept · %dg"%amount;yes.name="AcceptFare"
 no=Button.new();no.text="Decline";no.name="DeclineFare"
 buttons.add_child(yes);buttons.add_child(no)
 for b in [yes,no]:
  b.focus_mode=Control.FOCUS_NONE;b.custom_minimum_size=Vector2(175.,52.)
  b.add_theme_font_size_override("font_size",20)
  b.add_theme_color_override("font_color",Color("#fff3da"))
  b.add_theme_color_override("font_hover_color",Color.WHITE)
  b.add_theme_stylebox_override("hover",_skin(Color("#39505b"),Color("#e7c583"),2))
  b.add_theme_stylebox_override("pressed",_skin(Color("#4c6571"),Color("#fff0b2"),2))
 yes.pressed.connect(func():if not waiting:chosen.emit(true))
 no.pressed.connect(func():if not waiting:chosen.emit(false))
 var hint_text:="←/→   •   A Confirm   •   B Decline" if controller else ("A/D   •   Space Confirm   •   G Decline" if seat==1 else "←/→   •   Period Confirm   •   Comma Decline")
 if DisplayServer.is_touchscreen_available() and not controller:hint_text="Tap Accept or Decline"
 var hint:=_label(hint_text,14,Color("#becbd2"));content.add_child(hint)
 set_wallet(wallet);set_selected(false)
 resized.connect(_fit)
 _fit.call_deferred()
 return self

func set_wallet(value:int)->void:
 if not is_instance_valid(balance):return
 balance.text="Your gold: %d"%maxi(0,value)
 balance.add_theme_color_override("font_color",Color("#ffd98f") if value>=amount else Color("#ffb0a0"))
 if not waiting:status.text="Charged only when the ferry departs." if value>=amount else "Not enough gold for this trip."

func set_selected(accept:bool)->void:
 selection=accept
 if not is_instance_valid(yes):return
 for b in [yes,no]:
  var selected:bool=(b==yes)==accept
  b.add_theme_stylebox_override("normal",_skin(Color("#405363") if selected else Color("#243745"),Color("#f6cf78") if selected else Color("#50616b"),3 if selected else 1))
  b.add_theme_color_override("font_color",Color("#ffe2a0") if selected else Color("#e2e8eb"))

func set_waiting()->void:
 waiting=true
 status.text="Waiting for ferry confirmation…"
 yes.disabled=true;no.disabled=true

func _fit()->void:
 if not is_instance_valid(panel):return
 var wanted:Vector2=panel.get_combined_minimum_size().max(Vector2(410.,200.))
 var factor:=minf(1.0,minf(maxf(1.,size.x-16.)/wanted.x,maxf(1.,size.y-16.)/wanted.y))
 panel.size=wanted;panel.scale=Vector2.ONE*factor
 panel.position=(size-wanted*factor)*.5
