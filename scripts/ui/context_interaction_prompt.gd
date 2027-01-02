extends Control
## One compact, seat-local gameplay cue. Uses the existing InputMap and
## physical touch mapping; no gameplay action or binding is redefined here.
const OFFERS:=preload("res://scripts/ui/context_interaction_offers.gd")
const ROUTE:=preload("res://scripts/opening_chapter_route.gd")
var main
var seat
var panel:PanelContainer
var chip:Label
var description:Label
var current:Dictionary={}
var combat_context:Script
var _combat_poll_frame:=-100
var _combat_actor_id:=0
var _combat_active:=false
var _spar_touch:=false
var move_guide:Script

func setup(main_,seat_):
	main=main_;seat=seat_;name="ContextInteraction"
	combat_context=load("res://scripts/combat/strike_context.gd")
	move_guide=load("res://scripts/roster_moves.gd")
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=PanelContainer.new();panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var box:=StyleBoxFlat.new();box.bg_color=Color(.06,.13,.17,.94);box.border_color=Color(.91,.73,.37,.9)
	box.set_border_width_all(2);box.set_corner_radius_all(9)
	box.content_margin_left=10;box.content_margin_right=12;box.content_margin_top=5;box.content_margin_bottom=5
	panel.add_theme_stylebox_override("panel",box);add_child(panel)
	var row:=HBoxContainer.new();row.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_theme_constant_override("separation",9);panel.add_child(row)
	chip=Label.new();chip.mouse_filter=Control.MOUSE_FILTER_IGNORE;chip.add_theme_color_override("font_color",Color("#ffdc90"));chip.add_theme_font_size_override("font_size",18);row.add_child(chip)
	description=Label.new();description.mouse_filter=Control.MOUSE_FILTER_IGNORE;description.add_theme_color_override("font_color",Color("#fff3d7"));description.add_theme_font_size_override("font_size",18);description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;row.add_child(description)
	resized.connect(_place);panel.hide()
	return self

func _place()->void:
	if not is_instance_valid(panel):return
	# At full and split resolutions keep above the existing bottom banner,
	# away from wallet (bottom-left) and pause/virtual controls (right).
	var full:=size.x>=700.
	var font_size:=18 if full else 14
	chip.add_theme_font_size_override("font_size",font_size);description.add_theme_font_size_override("font_size",font_size)
	description.custom_minimum_size.x=0
	var natural:=description.get_theme_font("font").get_string_size(description.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	description.custom_minimum_size.x=minf(natural,maxf(50.,size.x*.71-90.))
	panel.reset_size()
	panel.position=Vector2(maxf(4.,(size.x-panel.size.x)*.5),maxf(4.,size.y-panel.size.y-maxf(46.,size.y*(.28 if seat.slot==5 else .105))))

func _allowed()->bool:
	return is_instance_valid(main) and main.is_playing() and not main.in_cutscene and not get_tree().paused and seat!=null and not seat.remote and not seat.leaving and main.player(seat.slot)==seat and main.menu_for(seat.slot)==null and is_instance_valid(seat.pet) and seat.pet.visible and ((main.guest and seat.pet.puppet and not seat.pet.frozen and not seat.pet.death_active and not seat.pet.fainted) or (seat.pet.controlled and seat.pet.can_return_to_checkpoint())) and not seat.pet.menu_input_blocked and not seat.pet.dozing and not (main.has_method("ferry_input_blocked") and main.ferry_input_blocked(seat.slot))

func _touch_active()->bool:
	return seat!=null and seat.slot==1 and is_instance_valid(main) and is_instance_valid(main.get("touch")) and main.touch.active and main.touch.shown

static func binding_label(slot:int,device:int,action:String,touch_enabled:=false,joy_name:="")->String:
	if action.is_empty():return "AUTO"
	if touch_enabled:return "Tap"
	var key:="p%d_%s"%[slot,action]
	if not InputMap.has_action(key):return ""
	var keyboard:=""
	for event in InputMap.action_get_events(key):
		if event is InputEventJoypadButton and device>=0 and (event.device==device or event.device==-1):
			var n:=joy_name.to_lower()
			var ps:bool="playstation" in n or "dualshock" in n or "dualsense" in n or "ps4" in n or "ps5" in n
			var nin:bool="nintendo" in n or "switch" in n or "joy-con" in n
			match event.button_index:
				JOY_BUTTON_A:return "Cross" if ps else "B" if nin else "A"
				JOY_BUTTON_B:return "Circle" if ps else "A" if nin else "B"
				JOY_BUTTON_X:return "Square" if ps else "Y" if nin else "X"
				JOY_BUTTON_Y:return "Triangle" if ps else "X" if nin else "Y"
				JOY_BUTTON_LEFT_SHOULDER:return "L1" if ps else "L" if nin else "LB"
				JOY_BUTTON_RIGHT_STICK:return "R3"
				JOY_BUTTON_RIGHT_SHOULDER:return "R1" if ps else "R" if nin else "RB"
				JOY_BUTTON_BACK:return ("Create" if "dualsense" in n or "ps5" in n else "Share") if ps else "Minus" if nin else "Back"
				JOY_BUTTON_START:return "Options" if ps else "Plus" if nin else "Start"
				_:return event.as_text().get_slice("(",0).strip_edges()
		elif event is InputEventJoypadMotion and device>=0 and (event.device==device or event.device==-1) and event.axis_value>0. and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			var n:=joy_name.to_lower()
			var ps:bool="playstation" in n or "dualshock" in n or "dualsense" in n or "ps4" in n or "ps5" in n
			var nin:bool="nintendo" in n or "switch" in n or "joy-con" in n
			if event.axis==JOY_AXIS_TRIGGER_LEFT:return "L2" if ps else "ZL" if nin else "LT"
			return "R2" if ps else "ZR" if nin else "RT"
		elif event is InputEventKey and keyboard.is_empty():
			var k:Key=event.keycode if event.keycode!=0 else event.physical_keycode
			if event.keycode==0 and DisplayServer.get_name()!="headless":
				var translated:Key=DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
				if translated!=0:k=translated
			keyboard=OS.get_keycode_string(k)
	return keyboard

## Shared read-only label for inventory and ability hints. While a menu
## temporarily hides gameplay touch controls, show the button that actually
## returns on resume rather than a nonexistent mobile keyboard key.
static func seat_uses_touch(main,seat,during_menu:=false)->bool:
	if seat==null or seat.slot!=1 or not is_instance_valid(main):return false
	var touch=main.get("touch")
	var touch_wanted:bool=(DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")) and Input.get_connected_joypads().is_empty()
	return is_instance_valid(touch) and ((touch.active and touch.shown) or (during_menu and (touch_wanted or main.get("force_touch")==true)))


static func seat_binding_label(main,seat,action:String,during_menu:=false)->String:
	if seat==null:return ""
	var device:int=seat.device if "device" in seat else -1
	if seat_uses_touch(main,seat,during_menu):
		var button:="pause" if action=="start" else action
		if main.touch.buttons.has(button):return "Tap "+str(main.touch.buttons[button][2])
		# These conditional virtual controls appear in their real context.
		if during_menu and action=="jui":return "Tap Jui"
		if during_menu and action=="combat_strike":return "Tap Strike"
		if during_menu and action=="combat_guard":return "Tap Guard"
		return "" # no physical leave button or nonexistent keyboard on touch
	return binding_label(seat.slot,device,action,false,Input.get_joy_name(device) if device>=0 else "")

func _automatic_hint()->Dictionary:
	# The opening Mayor conversation is not a B interaction. Its canonical
	# certified story waits for both actors and automatically claims P1.
	if main.guest or seat.slot!=1:return {}
	var game=main.get_node_or_null("/root/Game")
	if not is_instance_valid(game):return {}
	var chapter=game.opening_chapter
	if chapter.stage()!="meet_mayor" or not chapter.world_certified(main):return {}
	var cast=main.get_node_or_null("OpeningStoryCast")
	if not is_instance_valid(cast) or not is_instance_valid(cast._mayor()) or not ROUTE.near(seat.pet.global_position,ROUTE.MAYOR_ANCHOR,5.,3.):return {}
	return {"action":"","verb":"Meeting the Mayor" if cast.ready_for_scene("meet_mayor") else "Wait for the Queen to join you"}

# Combat admission is automatically observed, never toggled with a chord.
# Poll once per six physics frames to avoid scanning enemies on every render.
func _combat_available()->bool:
	var actor=seat.pet
	var id:int=actor.get_instance_id()
	var frame:=Engine.get_physics_frames()
	if id!=_combat_actor_id or frame-_combat_poll_frame>=6:
		_combat_actor_id=id;_combat_poll_frame=frame
		_combat_active=combat_context!=null and (combat_context.guest_hint(actor) if main.guest else combat_context.admitted(actor))
		_spar_touch=false
		if _touch_active() and not _combat_active:
			if not main.guest:_spar_touch=combat_context.sparring(actor)
			else:
				for peer in main.all_pets():
					if peer!=actor and is_instance_valid(peer) and peer.puppet and peer.visible and peer.global_position.distance_to(actor.global_position)<4.5:
						_spar_touch=true
						break
	return _combat_active

func fight_touch() -> bool:
	return (_combat_active or _spar_touch) and _allowed()

func _combat_button(action:String)->String:
	if _touch_active():
		if action=="combat_guard":return "Guard"
		if action=="combat_strike":return "Strike" # the context panel is the real touch target
		if main.touch.buttons.has(action):return str(main.touch.buttons[action][2])
		return ""
	var joy_name:=Input.get_joy_name(seat.device) if seat.device>=0 else ""
	return binding_label(seat.slot,seat.device,action,false,joy_name)

func _combat_hint()->Dictionary:
	if not _combat_available():return {}
	var p=seat.pet
	var strike:=_combat_button("combat_strike")
	var dodge:="Move" if _touch_active() else _combat_button("signature")
	var guard:=_combat_button("combat_guard")
	if strike.is_empty() or dodge.is_empty():return {"verb":"Active fight","action":"","label":"COMBAT"}
	var move:String=""
	if p.who=="super_slug":
		move="Shell-bank rebound"
	elif move_guide.HERO_ATTACK.has(p.who):
		move=str(move_guide.HERO_ATTACK[p.who][0]).replace("_"," ").capitalize()
	else:
		return {"verb":"Active fight","action":"","label":"COMBAT"}
	# Show the independently mapped button while mode is active. The
	# native action gates still decide whether it can start or buffer.
	# Holding the displayed strike cannot repeat an attack.
	var ready:bool=(main.guest or (p.moves.allowed(p) and p.is_on_floor())) and p.power.is_empty()
	var label:="Tap Strike" if _touch_active() else strike
	var verb:="%s · %s"%[label,move]
	if not ready:verb="%s · Recover for %s"%[label,move]
	elif p.reply_cue():verb="OPEN!   %s · Counter"%label if main.guest or p.moves.slip_ready(p.power_t) else "PARRY!   %s · Counter"%label
	elif p.assist_cue():verb="OPEN!   %s · Assist"%label
	elif p.moves.assisting:verb="Assist · "+move
	elif p.moves.answering:verb="Counter · "+move
	elif p.moves.defense.braced(p.power_t):verb="Guard · "+("Blocked" if p.moves.defense.caught>=0. else "Brace")
	elif p.moves.footwork:verb="%s · %s   /   Circle"%[label,move]
	elif not _touch_active() and size.x>=600.:verb+="   /   %s Guard   /   Move + %s Dodge"%[guard,dodge]
	elif _touch_active():verb+="   /   Hold Guard to circle"
	else:verb+="   /   %s Guard"%guard
	return {"verb":verb,"action":"combat_strike" if ready and _touch_active() else "","label":"COMBAT"}

func _combat_blocks(offer:Dictionary)->bool:
	# Use the same real combat context as the host move system, not camera
	# aim or a nearby passive animal. Explicit sparring exit remains real.
	return offer.get("verb","")!="Leave sparring bout" and combat_context!=null and combat_context.admitted(seat.pet)

func _process(_dt:float)->void:
	if not _allowed():
		current={};panel.hide();_combat_actor_id=0;_combat_active=false;_spar_touch=false;return
	var offer:Dictionary={} if main.guest else OFFERS.choose(seat.pet)
	# Ordinary offers remain suppressed by real combat, but the combat
	# mode itself is visible automatically. Preserve explicit sparring exit.
	if offer.get("verb","")!="Leave sparring bout":
		var combat:=_combat_hint()
		if not combat.is_empty():offer=combat
	if offer.is_empty():offer=_automatic_hint()
	if offer.is_empty() or (not offer.has("label") and _combat_blocks(offer)):current={};panel.hide();return
	var action:=str(offer.action)
	var joy_name:=Input.get_joy_name(seat.device) if seat.device>=0 else ""
	var label:String=offer.get("label",binding_label(seat.slot,seat.device,action,_touch_active(),joy_name))
	if _touch_active() and action!="combat_strike" and not action.is_empty() and main.touch.buttons.has(action):
		label=str(main.touch.buttons[action][2])+" · Tap"
	if label.is_empty():current={};panel.hide();return
	if current.get("verb","")!=offer.verb or current.get("action","")!=action or chip.text!=label:
		var flash:bool=offer.verb.begins_with("PARRY!") or offer.verb.begins_with("OPEN!")
		chip.add_theme_color_override("font_color",Color("#74ffe3") if flash else Color("#ffdc90"))
		description.add_theme_color_override("font_color",Color("#98ffee") if flash else Color("#fff3d7"))
		chip.text=label;description.text=offer.verb
		current={"verb":offer.verb,"action":action}
		_place();_place.call_deferred()
	panel.show()

## TouchControls owns physical touch input, exactly as for existing A/B/X/Y.
## The popup never creates an alternate input, direct purchase or scene claim.
func touch_action_at(pos:Vector2)->String:
	if current.get("action","").is_empty() or not _touch_active() or not _allowed() or not panel.visible or not panel.get_global_rect().has_point(pos):return ""
	if current.get("action","")=="combat_strike":
		# Same physical InputMap action as LT / Z; no fabricated chord,
		# target, damage, or context entry. Verify live authority on tap.
		var p=seat.pet
		if main.guest:return "combat_strike" if combat_context.guest_hint(p) and p.power.is_empty() else ""
		return "combat_strike" if combat_context.admitted(p) and p.moves.allowed(p) and p.is_on_floor() and p.power.is_empty() else ""
	var offered:=OFFERS.choose(seat.pet)
	if offered.is_empty() or _combat_blocks(offered) or offered.get("action","")!=current.get("action","") or offered.get("verb","")!=current.get("verb",""):return ""
	return str(current.get("action",""))
