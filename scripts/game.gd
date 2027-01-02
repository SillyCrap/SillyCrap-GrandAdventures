extends Node
## Shared state and controls. Player 1 is Stiffles, player 2 is Larry.
## Keyboard: P1 = WASD move, Q/E turn the camera, Space jump, F action, Tab swap;
##           P2 = arrows move, [ ] turn the camera, Period jump, Slash action.
## Pads: the first controller is P1. Any other controller joins by pressing A and gets the next free player
## (up to 5); [bind_pad] moves that player's actions to it. Hold Back / Select (Esc, Backspace) to leave.

# Each supported seat gets a different standing position at the same campfire.
# Keep these in sync with the ground and headroom checks for route campfires.
const CHECKPOINT_PADS := [Vector3(1.50,0.50,.45), Vector3(-1.50,0.50,.45),
	Vector3(-1.50,0.50,1.98), Vector3(0.0,0.50,1.98), Vector3(1.50,0.50,1.98)]
const CHECKPOINT_DEFAULT := Vector3(2,1,0)

const ACTIONS := ["left", "right", "up", "down", "jump", "action", "signature", "interact", "sprint", "swap", "start", "leave", "look_left", "look_right", "look_up", "look_down", "jui", "combat_strike", "combat_guard"]

var two_player := true
# Numbered player wallets; legacy totals remain for campaign counters only.
const TAROT_DECK := preload("res://assets/ui/tarot/deck.gd")
var _tarot_by_seat: Dictionary = {}
var wardrobe:=preload("res://scripts/cosmetic_wardrobe.gd").new()
## Quest/boss callers must be host-authoritative; this module is not a UI action.
var tarot_progression := preload("res://scripts/tarot_chain.gd").new()
var snow_encounters := preload("res://scripts/snow_encounter_state.gd").new()
var rare_gold := preload("res://scripts/rare_gold_state.gd").new()
## Local opening chapter; presentation/dedicated ambush producer is separate.
var opening_chapter := preload("res://scripts/opening_chapter_state.gd").new()
var mansion_entry := preload("res://scripts/story/mansion_entry_state.gd").new()
var jui_conversions := preload("res://scripts/jui_conversion_state.gd").new()
var marty_disturbance := preload("res://scripts/story/marty_disturbance_state.gd").new()
var _gold_by_seat: Dictionary = {}
var _honey_by_seat: Dictionary = {}
var _finite_pot_receipts: Dictionary = {}
var _finite_required_ids: Array = []

func finite_pot_ids() -> Array:
	if not _finite_required_ids.is_empty():return _finite_required_ids
	var path:="res://scripts/finite_honey_sites.gd"
	if not ResourceLoader.exists(path):return []
	var catalogue=load(path)
	_finite_required_ids=catalogue.required_ids()
	return _finite_required_ids

func record_finite_pot(id: String) -> bool:
	var main=get_tree().root.get_node_or_null("Main")
	if main and main.get("guest")==true:return false
	if _finite_pot_receipts.has(id) or not finite_pot_ids().has(id):return false
	_finite_pot_receipts[id]=true
	return true

func all_finite_pots_collected() -> bool:
	var ids:=finite_pot_ids()
	if ids.is_empty():return false
	for id in ids:
		if not _finite_pot_receipts.has(id):return false
	return true

func finite_pot_receipts_to_save() -> Array:
	return _finite_pot_receipts.keys()

func restore_finite_pot_receipts(items: Variant) -> void:
	_finite_pot_receipts.clear()
	if not items is Array:return
	for id in items:
		if id is String and finite_pot_ids().has(id):_finite_pot_receipts[id]=true

var honey: int:
	get: return _wallet_total(_honey_by_seat)
	set(value): _honey_by_seat = {1: maxi(0,value)}
signal wallet_changed(slot: int)

var honey_total := 0
var checkpoint := CHECKPOINT_DEFAULT
var _seat_checkpoints: Dictionary[int, Vector3] = {}
var _checkpoint_site_pads: Dictionary[Vector3i, PackedVector3Array] = {}
var won := false

signal honey_changed(count: int, total: int)
signal checkpoint_changed(pos: Vector3)
signal seat_checkpoint_changed(slot: int, pos: Vector3)
signal gold_changed(count: int)
var gold: int:
	get: return _wallet_total(_gold_by_seat)
	set(value): _gold_by_seat = {1: maxi(0,value)}



func _ready() -> void:
	setup_input()


## Independent bind: LB / H (P1) / KP9 (P2) / mobile Jui button. Local
## input never impersonates a remote seat. Guest input has its own reliable
## host-owned request in NetCoop.
func _process(_dt: float) -> void:
	for slot in range(1,CHECKPOINT_PADS.size()+1):
		if not Input.is_action_just_pressed("p%d_jui"%slot):continue
		var main=get_tree().root.get_node_or_null("Main")
		if not is_instance_valid(main) or main.guest:return
		var pl=main.player(slot)
		if pl==null or pl.remote or pl.leaving:continue
		if is_instance_valid(pl.pet.dungeon_campaign) and pl.pet.dungeon_campaign.consumes_independent_edge(pl.pet):continue
		load("res://scripts/jui_conversion_runtime.gd").request(main,self,slot,"","use")


## Native dungeon controller owns verified pickup dispatch. No general
## game-level award_part wrapper remains; Doc delivery operates on carried tools.


func reset() -> void:
	_finite_pot_receipts.clear()
	honey = 0
	honey_total = 0
	gold = 0
	_tarot_by_seat.clear()
	wardrobe.reset()
	tarot_progression.reset()
	snow_encounters.reset()
	rare_gold.reset()
	opening_chapter.reset()
	mansion_entry.reset()
	jui_conversions.reset()
	marty_disturbance.reset()
	checkpoint = CHECKPOINT_DEFAULT
	_seat_checkpoints.clear()
	_checkpoint_site_pads.clear()
	won = false


## Encounter director contract. Partial retreat never calls cleared.
func snow_zone_ready(zone_id: String) -> bool:
	return snow_encounters.ready(zone_id)

func snow_zone_cleared(zone_id: String) -> void:
	snow_encounters.cleared(zone_id)

func snow_observe_travel(main, dt: float) -> void:
	snow_encounters.observe(main,self,dt)


func _wallet_total(wallet: Dictionary) -> int:
	var total := 0
	for value in wallet.values(): total += int(value)
	return total

func gold_for(slot: int) -> int:
	return int(_gold_by_seat.get(slot,0))

func honey_for(slot: int) -> int:
	return int(_honey_by_seat.get(slot,0))

## Award only from authoritative quest completion. The cheat/album never calls this.
func tarot_for(slot: int) -> Array:
	return (_tarot_by_seat.get(slot,[]) as Array).duplicate()

func _valid_tarot(id: int) -> bool:
	for card in TAROT_DECK.CARDS:
		if card.id == id: return true
	return false

func award_tarot(slot: int, id: int) -> bool:
	if slot < 1 or slot > CHECKPOINT_PADS.size() or not _valid_tarot(id): return false
	var cards := tarot_for(slot)
	if id in cards: return false
	cards.append(id)
	cards.sort()
	_tarot_by_seat[slot] = cards
	return true

## Only a failed first mansion battle can drop an owned card.
func drop_mansion_tarot(slot:int)->bool:
	if slot<1 or slot>CHECKPOINT_PADS.size():return false
	var cards:=tarot_for(slot)
	if 1 not in cards:return false
	cards.erase(1)
	_tarot_by_seat[slot]=cards
	return true

func tarot_save() -> Dictionary:
	var result := {}
	for slot in range(1,CHECKPOINT_PADS.size()+1):
		result[str(slot)] = tarot_for(slot)
	return result

func restore_tarot(data: Variant) -> void:
	_tarot_by_seat.clear()
	if not data is Dictionary: return
	for slot in range(1,CHECKPOINT_PADS.size()+1):
		var cards: Variant = data.get(str(slot),[])
		if cards is Array:
			for id in cards:
				if (id is int or id is float) and is_finite(float(id)) and float(id)==float(int(id)):
					award_tarot(slot,int(id))

func wallet_owner(p: Node) -> int:
	if not is_instance_valid(p) or p.get("controlled") != true or p.get("puppet") == true:
		return 0
	return input_slot(str(p.get("prefix")))

func add_gold(n := 1, slot := 1) -> void:
	if slot < 1 or slot > CHECKPOINT_PADS.size(): return
	_gold_by_seat[slot] = maxi(0,gold_for(slot)+n)
	gold_changed.emit(gold)
	wallet_changed.emit(slot)

func add_honey(slot := 1, n := 1) -> void:
	if slot < 1 or slot > CHECKPOINT_PADS.size(): return
	_honey_by_seat[slot] = maxi(0,honey_for(slot)+n)
	honey_changed.emit(honey,honey_total)
	wallet_changed.emit(slot)

func spend_gold(cost: int, slot: int) -> bool:
	if slot < 1 or slot > CHECKPOINT_PADS.size() or cost <= 0 or gold_for(slot)<cost: return false
	add_gold(-cost,slot)
	return true

func spend_honey(cost: int, slot: int) -> bool:
	if slot < 1 or slot > CHECKPOINT_PADS.size() or cost <= 0 or honey_for(slot)<cost: return false
	add_honey(slot,-cost)
	return true

func wallet_save(credit: Dictionary = {}) -> Dictionary:
	var result := {}
	for slot in range(1,CHECKPOINT_PADS.size()+1):
		result[str(slot)] = {"gold":gold_for(slot),"honey":honey_for(slot)+int(credit.get(slot,0))}
		var jui_row:Dictionary=jui_conversions.row(slot)
		if jui_row!=jui_conversions.empty_row():result[str(slot)]["jui"]=jui_row
		var marty_row:Dictionary=marty_disturbance.row(slot)
		if marty_row!=marty_disturbance.empty_row():result[str(slot)]["marty_disturbance"]=marty_row
	return result

func restore_wallets(data: Variant, legacy_gold: int = 0, legacy_honey: int = 0) -> void:
	_gold_by_seat.clear()
	_honey_by_seat.clear()
	jui_conversions.reset_personal()
	marty_disturbance.reset()
	if data is Dictionary:
		for slot in range(1,CHECKPOINT_PADS.size()+1):
			var row: Variant = data.get(str(slot),{})
			if row is Dictionary:
				_gold_by_seat[slot] = _safe_wallet_count(row.get("gold",0))
				_honey_by_seat[slot] = _safe_wallet_count(row.get("honey",0))
				jui_conversions.restore_row(slot,row.get("jui"))
				marty_disturbance.restore_row(slot,row.get("marty_disturbance"))
	else:
		_gold_by_seat[1] = maxi(0,legacy_gold)
		_honey_by_seat[1] = maxi(0,legacy_honey)
	for slot in range(1,CHECKPOINT_PADS.size()+1): wallet_changed.emit(slot)
	gold_changed.emit(gold)
	honey_changed.emit(honey,honey_total)

func _safe_wallet_count(value: Variant) -> int:
	if (value is int or value is float) and is_finite(float(value)):
		return maxi(0,int(value))
	return 0


## Checkpoints follow numbered seats, not the currently selected characters.
func checkpoint_for(slot: int) -> Vector3:
	return checkpoint if slot <= 1 else _seat_checkpoints.get(slot, checkpoint)


func has_seat_checkpoint(slot: int) -> bool:
	return slot==1 or _seat_checkpoints.has(slot)


func checkpoint_spawn_for(slot: int) -> Vector3:
	var center := checkpoint_for(slot)
	var pad := clampi(slot,1,CHECKPOINT_PADS.size())-1
	# Decimeter key survives save/load float serialization and restored terrain.
	var key := Vector3i((center*10.0).round())
	if _checkpoint_site_pads.has(key):
		return _checkpoint_site_pads[key][pad]
	return center + CHECKPOINT_PADS[pad]


func register_checkpoint_pads(center: Vector3, world_pads: PackedVector3Array) -> void:
	if not center.is_finite() or world_pads.size()!=CHECKPOINT_PADS.size():
		return
	for pad in world_pads:
		if not pad.is_finite() or pad.distance_to(center)>10.0:
			return
	_checkpoint_site_pads[Vector3i((center*10.0).round())] = world_pads.duplicate()


## A fire that's been moved (upper_route_checkpoints.gd, MOVED): whoever saved at the old
## spot comes back at the new one, however far that is. Never in place of a fire that's there.
func register_moved_checkpoint(was: Vector3, now: Vector3) -> bool:
	var key := Vector3i((now*10.0).round())
	if not was.is_finite() or not now.is_finite() or not _checkpoint_site_pads.has(key):
		return false
	var pads: PackedVector3Array = _checkpoint_site_pads[key]
	for up in range(-3,4):                                          # (it stood on the ground there, give or take a hand's breadth)
		var old := Vector3i((was*10.0).round()) + Vector3i(0,up,0)
		if not _checkpoint_site_pads.has(old):
			_checkpoint_site_pads[old] = pads.duplicate()
	return true


## Only these authored formerly advertised checkpoints have moved because
## their old floor/pad fit no longer exists. Keep their serialized
## decimeter center keys without permitting arbitrary long-range aliases.
const RESTORED_CHECKPOINT_CENTERS := {
	"monastery": [Vector3(-73.5, 148.515, -758.9), 25.0],
	"brassworks": [Vector3(-168.152, 173.355, -891.292), 7.0],
	"cliffworks": [Vector3(-194.067, 160.323, -777.808), 7.0],
	"snowy_ridge_outpost": [Vector3(-142.236, 91.086, -533.694), 1.0],
}

func register_restored_checkpoint_alias(site: String, verified_center: Vector3) -> bool:
	if not RESTORED_CHECKPOINT_CENTERS.has(site) or not verified_center.is_finite():
		return false
	var old: Array = RESTORED_CHECKPOINT_CENTERS[site]
	var previous: Vector3 = old[0]
	if (previous-verified_center).slide(Vector3.UP).length() > float(old[1]):
		return false
	# A current site must already have passed its normal five-pad
	# registration, which bounds every finite pad to its physical center.
	var key:=Vector3i((verified_center*10.).round())
	if not _checkpoint_site_pads.has(key):
		return false
	var pads: PackedVector3Array = _checkpoint_site_pads[key]
	var legacy_key := Vector3i((previous*10.).round())
	if _checkpoint_site_pads.has(legacy_key) and _checkpoint_site_pads[legacy_key] != pads:
		return false
	_checkpoint_site_pads[legacy_key] = pads.duplicate()
	return true


## Nearby same-grade venues deliberately share one public checkpoint.
## Old serialized centers remain valid for every local player.
const SHARED_CHECKPOINT_CENTERS := {
	"casey_tavern": [Vector3(-7.332,.515,7.967), "lantern_town", 14.0],
	"granny_ram": [Vector3(-3.46,2.915,-34.64), "plaza_steps", 11.0],
}

func register_shared_checkpoint_alias(retired: String, retained: String, verified_center: Vector3) -> bool:
	if not SHARED_CHECKPOINT_CENTERS.has(retired) or not verified_center.is_finite():
		return false
	var old: Array=SHARED_CHECKPOINT_CENTERS[retired]
	var previous: Vector3=old[0]
	if retained != old[1] or absf(previous.y-verified_center.y)>.6:
		return false
	if (previous-verified_center).slide(Vector3.UP).length()>float(old[2]):
		return false
	var key := Vector3i((verified_center*10.).round())
	if not _checkpoint_site_pads.has(key):
		return false
	var pads: PackedVector3Array=_checkpoint_site_pads[key]
	var legacy_key:=Vector3i((previous*10.).round())
	if _checkpoint_site_pads.has(legacy_key) and _checkpoint_site_pads[legacy_key]!=pads:
		return false
	_checkpoint_site_pads[legacy_key]=pads.duplicate()
	return true


func seed_checkpoint_for(slot: int) -> void:
	if slot > 1 and slot <= CHECKPOINT_PADS.size() and not _seat_checkpoints.has(slot):
		_seat_checkpoints[slot] = checkpoint


func input_slot(prefix: String) -> int:
	return clampi(prefix.trim_prefix("p").trim_suffix("_").to_int(),1,CHECKPOINT_PADS.size())


func set_checkpoint(pos: Vector3, slot := 1) -> bool:
	if slot < 1 or slot > CHECKPOINT_PADS.size() or not pos.is_finite():
		return false
	var main=get_tree().root.get_node_or_null("Main")
	if is_instance_valid(main) and main.has_method("dungeon_has_visit") and main.dungeon_has_visit(slot):return false
	# Even when the first passed fire matches P1's, freeze the seat's own copy.
	seed_checkpoint_for(slot)
	if checkpoint_for(slot).is_equal_approx(pos):
		return false
	if slot == 1:
		checkpoint = pos
		checkpoint_changed.emit(pos)
	else:
		_seat_checkpoints[slot] = pos
	seat_checkpoint_changed.emit(slot,pos)
	return true


## JSON keeps P1 in the old checkpoint field to load older saves unchanged.
func secondary_checkpoints_to_save() -> Dictionary:
	var saved := {}
	for slot: int in _seat_checkpoints:
		var position: Vector3 = _seat_checkpoints[slot]
		saved[str(slot)] = [position.x,position.y,position.z]
	return saved


func restore_checkpoints(primary: Variant, secondary: Variant) -> void:
	_seat_checkpoints.clear()
	var host := _parse_checkpoint(primary)
	if host.is_finite():
		checkpoint = preload("res://scripts/world/goat_shrine_checkpoint_migration.gd").migrate_checkpoint(preload("res://scripts/chick_camp_landform.gd").migrate_checkpoint(host))
	if not secondary is Dictionary:
		return
	for slot in range(2,CHECKPOINT_PADS.size()+1):
		var local := _parse_checkpoint(secondary.get(str(slot)))
		if local.is_finite():
			_seat_checkpoints[slot] = preload("res://scripts/world/goat_shrine_checkpoint_migration.gd").migrate_checkpoint(preload("res://scripts/chick_camp_landform.gd").migrate_checkpoint(local))


func _parse_checkpoint(value: Variant) -> Vector3:
	if not value is Array or value.size() != 3:
		return Vector3.INF
	for coordinate in value:
		if not (coordinate is float or coordinate is int):
			return Vector3.INF
	return Vector3(float(value[0]),float(value[1]),float(value[2]))

const FIGHT_PREFS := preload("res://scripts/combat/preferences.gd")

func _fight_keys(slot:int) -> void:
	var prefix := "p%d_combat_"%slot
	var swap_keys := FIGHT_PREFS.read(slot,"keys")==1
	_key(prefix+("guard" if swap_keys else "strike"),KEY_Z if slot==1 else KEY_BACKSLASH)
	_key(prefix+("strike" if swap_keys else "guard"),KEY_X if slot==1 else KEY_APOSTROPHE)

func _fight_pad(slot:int,device:int) -> void:
	var prefix := "p%d_combat_"%slot
	var swap_pad := FIGHT_PREFS.read(slot,"pad")==1
	_axis(prefix+("guard" if swap_pad else "strike"),device,JOY_AXIS_TRIGGER_LEFT,1.)
	_btn(prefix+("strike" if swap_pad else "guard"),device,JOY_BUTTON_RIGHT_STICK)

func swap_fight_controls(slot:int,kind:String) -> void:
	if slot<1 or slot>5 or kind not in ["pad","keys"] or (kind=="keys" and slot>2):return
	var device := -1
	for name_ in ["strike","guard"]:
		var action := "p%d_combat_%s"%[slot,name_]
		Input.action_release(action)
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				device = event.device
				if kind=="pad":InputMap.action_erase_event(action,event)
			elif event is InputEventKey and kind=="keys":
				InputMap.action_erase_event(action,event)
	FIGHT_PREFS.cycle(slot,kind)
	if kind=="keys":_fight_keys(slot)
	elif device>=0:_fight_pad(slot,device)

func setup_input() -> void:
	for p in range(1, 6):
		for a in ACTIONS:
			var n := "p%d_%s" % [p, a]
			if not InputMap.has_action(n):
				InputMap.add_action(n, 0.35)
	_key("p1_left", KEY_A); _key("p1_right", KEY_D); _key("p1_up", KEY_W); _key("p1_down", KEY_S)
	_key("p1_jump", KEY_SPACE); _key("p1_action", KEY_F)                  # E belongs exclusively to camera look
	_key("p1_swap", KEY_TAB); _key("p1_start", KEY_ENTER)
	_key("p1_signature", KEY_C); _key("p2_signature", KEY_KP_7)
	_fight_keys(1)
	_fight_keys(2)
	_key("p1_jui", KEY_H); _key("p2_jui", KEY_KP_9)
	_key("p1_interact", KEY_G)                                       # talk, buy, pay (not the same as a head-butt)
	_key("p1_sprint", KEY_SHIFT); _key("p2_sprint", KEY_KP_3); _key("p2_sprint", KEY_SEMICOLON)   # hold to run
	_key("p2_interact", KEY_COMMA); _key("p2_interact", KEY_KP_2)
	_key("p2_left", KEY_LEFT); _key("p2_right", KEY_RIGHT); _key("p2_up", KEY_UP); _key("p2_down", KEY_DOWN)
	_key("p2_jump", KEY_PERIOD); _key("p2_jump", KEY_KP_0); _key("p2_action", KEY_SLASH); _key("p2_action", KEY_KP_1)
	_key("p1_leave", KEY_ESCAPE); _key("p2_leave", KEY_BACKSPACE)
	_key("p1_look_left", KEY_Q); _key("p1_look_right", KEY_E); _key("p1_look_up", KEY_R); _key("p1_look_down", KEY_V)
	_key("p2_look_left", KEY_BRACKETLEFT); _key("p2_look_right", KEY_BRACKETRIGHT)
	_key("p2_look_left", KEY_KP_4); _key("p2_look_right", KEY_KP_6); _key("p2_look_up", KEY_KP_8); _key("p2_look_down", KEY_KP_5)
	# Main assigns the first real controller to P1 on adventure start.
	bind_pad(1, -1)
	# menus with a controller: Godot's menu actions only had the keyboard for "press" and "back"
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_cancel", JOY_BUTTON_BACK]]:
		var has := false
		for e in InputMap.action_get_events(pair[0]):
			if e is InputEventJoypadButton and e.button_index == pair[1]:
				has = true
		if not has:
			var jb := InputEventJoypadButton.new(); jb.device = -1; jb.button_index = pair[1]
			InputMap.action_add_event(pair[0], jb)


## Player [slot]'s controller is now pad [device] (its old pad, if any, is let go).
func bind_pad(slot: int, device: int, preserve_keyboard := false) -> void:
	var p := "p%d_" % slot
	var held_keys: Array[StringName] = []
	for a in ACTIONS:
		# Erasing a joy mapping clears the whole action in Godot. A still
		# physically held key on the same seat must survive native hotplug.
		if preserve_keyboard and Input.is_action_pressed(p+a):
			for e in InputMap.action_get_events(p+a):
				if e is InputEventKey and _held_pad_keyboard_key(e):
					held_keys.append(StringName(p+a));break
		# Clear stale joy input for this seat only.
		Input.action_release(p+a)
		for e in InputMap.action_get_events(p + a):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(p + a, e)
	if device < 0:
		for action in held_keys:Input.action_press(action)
		return
	_axis(p + "left", device, JOY_AXIS_LEFT_X, -1.0); _axis(p + "right", device, JOY_AXIS_LEFT_X, 1.0)
	_axis(p + "up", device, JOY_AXIS_LEFT_Y, -1.0); _axis(p + "down", device, JOY_AXIS_LEFT_Y, 1.0)
	_btn(p + "left", device, JOY_BUTTON_DPAD_LEFT); _btn(p + "right", device, JOY_BUTTON_DPAD_RIGHT)
	_btn(p + "up", device, JOY_BUTTON_DPAD_UP); _btn(p + "down", device, JOY_BUTTON_DPAD_DOWN)
	_btn(p + "jump", device, JOY_BUTTON_A)
	_btn(p + "action", device, JOY_BUTTON_X)                          # X: your move (head-butt, charge, glide, scoot)
	_btn(p + "signature", device, JOY_BUTTON_RIGHT_SHOULDER)           # RB: character signature
	_fight_pad(slot,device)
	_btn(p + "jui", device, JOY_BUTTON_LEFT_SHOULDER)                 # LB: equipped converted Jui Jui
	_btn(p + "interact", device, JOY_BUTTON_B)                       # B: talk, buy, pay
	_axis(p + "sprint", device, JOY_AXIS_TRIGGER_RIGHT, 1.0)          # hold RT (or click the left stick) to run
	_btn(p + "sprint", device, JOY_BUTTON_LEFT_STICK)
	_btn(p + "swap", device, JOY_BUTTON_Y); _btn(p + "start", device, JOY_BUTTON_START)
	_btn(p + "leave", device, JOY_BUTTON_BACK)
	_axis(p + "look_left", device, JOY_AXIS_RIGHT_X, -1.0); _axis(p + "look_right", device, JOY_AXIS_RIGHT_X, 1.0)
	_axis(p + "look_up", device, JOY_AXIS_RIGHT_Y, -1.0); _axis(p + "look_down", device, JOY_AXIS_RIGHT_Y, 1.0)
	for action in held_keys:Input.action_press(action)


func _held_pad_keyboard_key(event:InputEventKey)->bool:
	if event.physical_keycode!=0:return Input.is_physical_key_pressed(event.physical_keycode)
	return event.keycode!=0 and Input.is_key_pressed(event.keycode)


func _key(action: String, key: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)


func _btn(action: String, device: int, b: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = b
	InputMap.action_add_event(action, e)


func _axis(action: String, device: int, axis: JoyAxis, dir: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = dir
	InputMap.action_add_event(action, e)


