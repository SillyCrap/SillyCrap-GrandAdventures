extends Node
## Deliberate opt-in, local only. The test state lives on this Main instance,
## never in Game, the map, a campaign checkpoint, or the save file.

const ENABLE_ARG := "--dev-cheats"
const ROSTER_CODE := "ROSTERALL"
const GATE_CODE := "BEELANTIS"
const TAROT_CODE := "TAROTALL"
const TAROT_TEST_CODE := "TAROTTEST"
const BEAST_TEST_CODE := "BEASTTEST"
const NIU_SITE_CODE := "NIUSITE"
const WONDERLAND_KEYS_CODE := "WONDERKEYS"
const WONDERLAND_VISIT_CODE := "WONDERLAND"
const NIU_SITE_SCRIPT := "res://scripts/dev_niu_hu_site_preview.gd"
const NIU_ID := "niu_hu_crushing_chasm"
const ARENA := preload("res://scripts/dev_encounter_arena.gd")
const SESSION_NAME := "DevelopmentSession"
const MENU_OPT_IN := &"dev_cheats_opted_in"

var main
var force_roster := false
var tarot_preview_seats := {}
var tarot_test_seats := {}
var beast_test_seats := {}
var wonderland_key_seats := {}
var wonderland_visit:Node
var practice_visits := {}
var bee_visit:Node
var niu_gate:Node3D


static func enabled() -> bool:
	return OS.get_cmdline_user_args().has(ENABLE_ARG) or OS.get_environment("GRAND_ADVENTURES_DEV_CHEATS") == "1"


static func can_opt_in(owner, slot: int) -> bool:
	return _is_local_offline(owner,slot) and not owner.players.is_empty() and owner.players[0].slot == slot


static func opt_in(owner, slot: int) -> bool:
	if not can_opt_in(owner,slot):
		return false
	owner.set_meta(MENU_OPT_IN,true)
	return true


static func available(owner, slot: int) -> bool:
	return (enabled() or owner.get_meta(MENU_OPT_IN,false)) and _is_local_offline(owner,slot)


static func _is_local_offline(owner, slot: int) -> bool:
	if owner.guest or (owner.net and owner.net.mode != NetCoop.Mode.OFF):
		return false
	var seat = owner.player(slot)
	return seat != null and not seat.remote and not seat.leaving


## A temporary catalogue, separate from Characters.ALL (the earned roster).
## Only actual authored playable definitions, not NPCs or future reward art.
static func authored_roster()->Array:
	var entries:Array=Characters.STARTERS.duplicate()
	entries.append(Characters.SLUG)
	return entries


static func roster_override(owner,slot:int)->bool:
	if not is_instance_valid(owner) or not available(owner,slot):return false
	var session=owner.get_node_or_null(SESSION_NAME)
	return session!=null and session.force_roster


static func roster_entries(owner,slot:int)->Array:
	return authored_roster() if roster_override(owner,slot) else Characters.ALL.duplicate()


## Main and the local menu use exactly the same authority. Global campaign
## catalogue, ring clock, save flags and network puppet lookup stay intact.
static func selection_def(owner,slot:int,n:String)->Dictionary:
	var ordinary:=Characters.named(n)
	if not ordinary.is_empty():return ordinary
	if not roster_override(owner,slot):return {}
	for d:Dictionary in authored_roster():
		if d.name==n:return d
	return {}


## Keep the explicit story-availability argument for locked-policy callers.
static func can_select(owner, slot: int, character_name: String, story_available := true) -> bool:
	if story_available and not Characters.named(character_name).is_empty():return true
	if not roster_override(owner,slot):return false
	for d:Dictionary in authored_roster():
		if d.name==character_name:return true
	return false


## Preview is tied to the local seat and is never written to campaign saves.
static func tarot_preview(owner, slot: int) -> bool:
	if not available(owner,slot): return false
	var session = owner.get_node_or_null(SESSION_NAME)
	return session != null and session.tarot_preview_seats.get(slot,null)==owner.player(slot)


## A seat-owned ephemeral key set, never written to Game or network.
static func wonderland_keys(owner, slot: int) -> bool:
	if not is_instance_valid(owner) or not available(owner,slot):return false
	var session = owner.get_node_or_null(SESSION_NAME)
	return session != null and session.wonderland_key_seats.get(slot,null)==owner.player(slot)


static func run_code(owner, slot: int, raw: String) -> String:
	if not available(owner, slot):
		return "Developer codes require opt-in and offline play."
	var code := raw.strip_edges().to_upper()
	if code not in [ROSTER_CODE, GATE_CODE, TAROT_CODE, TAROT_TEST_CODE, BEAST_TEST_CODE, NIU_SITE_CODE, WONDERLAND_KEYS_CODE, WONDERLAND_VISIT_CODE]:
		return "Unknown code. Try ROSTERALL, BEELANTIS, TAROTALL, TAROTTEST, BEASTTEST, NIUSITE, WONDERKEYS or WONDERLAND."
	var session = owner.get_node_or_null(SESSION_NAME)
	if session == null:
		session = (load("res://scripts/dev_cheats.gd") as Script).new()
		session.name = SESSION_NAME
		session.main = owner
		owner.add_child(session)
	if code == ROSTER_CODE:
		session.force_roster = true
		return "Roster override is on. All %d authored playable characters, including Super Slug, are available for offline testing." % authored_roster().size()
	if code == TAROT_CODE:
		if tarot_preview(owner,slot):
			session.tarot_preview_seats.erase(slot)
			return "Tarot preview off. Only your obtained cards are visible."
		session.tarot_preview_seats[slot] = owner.player(slot)
		return "Tarot preview on for this player. No keys awarded or saved."
	if code == WONDERLAND_VISIT_CODE:return session._visit_wonderland(slot)
	if code == WONDERLAND_KEYS_CODE:
		if wonderland_keys(owner,slot):
			session.wonderland_key_seats.erase(slot)
			return "Wonderland test keys off. Earned keys kept."
		session.wonderland_key_seats[slot] = owner.player(slot)
		return "All five Wonderland test keys ready for this seat. Temporary only; turn off before saving or joining LAN."
	if code == NIU_SITE_CODE:return session._toggle_niu_site(slot)
	if code in [TAROT_TEST_CODE,BEAST_TEST_CODE]:
		var mode: String="tarot" if code==TAROT_TEST_CODE else "beast"
		return session._toggle_test(slot,mode)
	return session.open_gate(slot)


func open_gate(slot:int) -> String:
	if is_visiting(slot):return return_to_adventure(slot)
	if is_instance_valid(bee_visit) and bee_visit.active():return "Another local seat is testing Bee-lantis."
	if practice_active(main,slot) or is_instance_valid(niu_gate) or (is_instance_valid(wonderland_visit) and wonderland_visit.active()):
		return "Return from the other test first."
	if not is_instance_valid(bee_visit):
		bee_visit=load("res://scripts/story/beelantis_test_visit.gd").new()
		bee_visit.name="BeeLantisTestVisit";add_child(bee_visit)
	return bee_visit.begin(main,self,slot)


## A test-only playable body must not cross into LAN or persistent saves.
## If its normal campaign unlock is later genuinely earned, this becomes
## false without mutating the ring clock or any other progression.
func has_test_roster_bodies()->bool:
	if not is_instance_valid(main):return false
	for pl in main.players:
		if not is_instance_valid(pl.pet):continue
		if Characters.named(pl.pet.char_name).is_empty():
			for d:Dictionary in authored_roster():
				if d.name==pl.pet.char_name:return true
	return false


func has_visitors() -> bool:
	if has_test_roster_bodies():return true
	_prune_practice()
	_prune_niu_gate()
	_prune_wonderland_keys()
	return (is_instance_valid(bee_visit) and bee_visit.active()) or not practice_visits.is_empty() or is_instance_valid(niu_gate) or not wonderland_key_seats.is_empty() or (is_instance_valid(wonderland_visit) and wonderland_visit.active()) or (is_inside_tree() and not get_tree().get_nodes_in_group("wonderland_test_door_lease").is_empty())


func _visit_wonderland(slot:int)->String:
	if is_instance_valid(wonderland_visit) and wonderland_visit.active():
		if wonderland_visit.slot!=slot:return "Another local player is already testing Wonderland."
		wonderland_visit.return_now()
		return ""
	if is_visiting(slot) or practice_active(main,slot) or is_instance_valid(niu_gate):return "Return from the other test first."
	if not is_instance_valid(wonderland_visit):
		wonderland_visit=load("res://scripts/story/wonderland_test_visit.gd").new()
		wonderland_visit.name="WonderlandVisit";add_child(wonderland_visit)
	return wonderland_visit.enter(main,self,slot)


func is_visiting(slot: int) -> bool:
	return is_instance_valid(bee_visit) and bee_visit.active() and bee_visit.slot==slot


func go_to_gate(slot: int) -> String:
	return open_gate(slot)


func return_to_adventure(slot: int) -> String:
	if not available(main,slot) or not is_visiting(slot):return "This seat is not visiting Bee-lantis."
	return bee_visit.return_now()


## Explicit local-seat test access. TAROTALL is art-only; test modes do not
## modify earned cards or reveal a normal campaign unlock.
static func test_enabled(owner, slot: int, mode: String) -> bool:
	if not available(owner,slot):return false
	var session=owner.get_node_or_null(SESSION_NAME)
	if session==null:return false
	var flags: Dictionary=session.tarot_test_seats if mode=="tarot" else session.beast_test_seats if mode=="beast" else {}
	return flags.get(slot,null)==owner.player(slot)

static func can_activate(owner, slot: int, mode: String, identifier: Variant) -> bool:
	var session=owner.get_node_or_null(SESSION_NAME)
	return test_enabled(owner,slot,mode) and ARENA.available(mode,identifier) and not practice_active(owner,slot) and (session==null or not is_instance_valid(session.niu_gate))

static func practice_active(owner, slot: int) -> bool:
	var session=owner.get_node_or_null(SESSION_NAME) if is_instance_valid(owner) else null
	if session==null:return false
	session._prune_practice()
	return session.practice_visits.has(slot)

static func beast_catalog() -> Array[Dictionary]:return ARENA.beast_catalog()

static func activate_test(owner, slot: int, mode: String, identifier: Variant) -> String:
	if not can_activate(owner,slot,mode,identifier):return "Test not enabled or source/encounter unavailable."
	var session=owner.get_node_or_null(SESSION_NAME)
	return session._enter_practice(slot,mode,identifier)

static func return_test(owner, slot: int) -> String:
	var session=owner.get_node_or_null(SESSION_NAME)
	if not available(owner,slot) or session==null:return "No local test session."
	return session._return_practice(slot)

## Repeat the same real test without losing the original adventure anchor,
## test mode selection or another local seat's running encounter.
static func restart_test(owner, slot: int) -> String:
	if not practice_active(owner,slot) or not available(owner,slot):return "No active local test to restart."
	var session=owner.get_node_or_null(SESSION_NAME)
	var record: Dictionary=session.practice_visits[slot]
	if not test_enabled(owner,slot,record.mode):return "Test no longer enabled."
	if not record.pet.can_return_to_checkpoint():return "Wait until you are on foot to restart."
	var mode: String=record.mode
	var identifier: Variant=record.identifier
	var style:String=record.get("style","")
	session._return_practice(slot)
	return session._enter_practice(slot,mode,identifier,style)

static func demo_capture(owner, slot: int) -> String:
	var session=owner.get_node_or_null(SESSION_NAME)
	if not practice_active(owner,slot) or not available(owner,slot) or session==null:return "No active local beast test."
	var record: Dictionary=session.practice_visits.get(slot,{})
	var arena=record.get("arena")
	if is_instance_valid(arena) and arena.capture_demo():return "Development capture demonstrated; no creature awarded or saved."
	return "Practice capture becomes available after a verified test defeat."

func _toggle_test(slot: int, mode: String) -> String:
	var flags: Dictionary=tarot_test_seats if mode=="tarot" else beast_test_seats
	if flags.get(slot,null)==main.player(slot):
		if practice_visits.has(slot) and practice_visits[slot].mode==mode:
			_return_practice(slot)
		flags.erase(slot)
		return "%s testing off."%mode.capitalize()
	flags[slot]=main.player(slot)
	return "%s testing on for P%d. Use the cheat-only Activate button in Inventory."%[mode.capitalize(),slot]

func _enter_practice(slot: int, mode: String, identifier: Variant, style := "") -> String:
	if is_visiting(slot):return "Return from the test gate first."
	if not style.is_empty() and (style!="niu_site" or mode!="beast" or str(identifier)!=NIU_ID):return "Unknown private rehearsal style."
	var seat=main.player(slot)
	if seat==null or not is_instance_valid(seat.pet) or not seat.pet.can_return_to_checkpoint():return "Wait until you are on foot to enter a practice encounter."
	if main.get("in_cutscene")==true:return "Finish the story scene before entering a practice encounter."
	var game=main.get_node("/root/Game")
	if game.tarot_progression.active_encounter_card(slot)>0:return "Finish the adventure's active Tarot encounter first."
	var opening=main.get_node_or_null("OpeningStoryAmbush")
	if is_instance_valid(opening) and opening.has_method("can_body_check") and opening.can_body_check(seat.pet):return "Finish the opening ambush before entering a practice encounter."
	var snow=main.get_node_or_null("SnowEnemyEncounters")
	if is_instance_valid(snow):
		for group in snow.zones.values():
			if group.active and group.occupants.has(slot):return "Finish or leave the active snow encounter first."
	var arena=ARENA.new()
	add_child(arena)
	if not arena.setup(main,slot,mode,identifier,seat.pet):
		arena.queue_free();return "Could not prepare the real test asset. No progression changed."
	practice_visits[slot]={"seat":seat,"pet":seat.pet,"position":seat.pet.global_position,"facing":seat.pet.facing,"arena":arena,"mode":mode,"identifier":identifier,"style":style}
	if style=="niu_site":load(NIU_SITE_SCRIPT).dress_chamber(arena,self,main,slot)
	seat.pet.set_meta("dev_encounter_practice",true)
	_move(seat,arena.global_position+Vector3(0,.35,9),Vector3.FORWARD)
	return ""

func _return_practice(slot: int) -> String:
	if not practice_visits.has(slot):return "No active encounter test."
	var record: Dictionary=practice_visits[slot];practice_visits.erase(slot)
	var seat=main.player(slot)
	if is_instance_valid(record.pet):
		if seat!=null and seat==record.seat and seat.pet==record.pet:_move(seat,record.position,record.facing)
		elif is_instance_valid(record.arena) and record.pet.global_position.distance_to(record.arena.global_position)<25.0:
			record.pet.global_position=record.position;record.pet.velocity=Vector3.ZERO
	if is_instance_valid(record.pet) and record.pet.has_meta("dev_encounter_practice"):record.pet.remove_meta("dev_encounter_practice")
	if is_instance_valid(record.arena):
		record.arena.queue_free()
		if record.arena.get_parent()==self:remove_child(record.arena)
	return ""

func _prune_practice() -> void:
	for key in practice_visits.keys():
		var slot:=int(key);var record: Dictionary=practice_visits[slot];var seat=main.player(slot)
		if seat==null or seat!=record.seat or seat.leaving or not is_instance_valid(record.pet) or seat.pet!=record.pet or not available(main,slot) or not is_instance_valid(record.arena):
			_return_practice(slot)
		elif record.get("style","")=="niu_site" and main.players.size()!=1:
			_return_practice(slot)
		elif record.pet.global_position.distance_to(record.arena.global_position)>22.0:
			# Complete the normal return instead of leaking private test position.
			_return_practice(slot)

## A temporary source-site rehearsal is opt-in, near the exact surveyed
## shoulder, with a single offline seat. No saved entrance or combat outside.
func _toggle_niu_site(slot:int)->String:
	_prune_niu_gate()
	if is_instance_valid(niu_gate):
		if slot!=niu_gate.slot:return "Only the current rehearsal owner can close it."
		_clear_niu_gate()
		return "Niu Hu rehearsal entrance removed."
	var plan=load(NIU_SITE_SCRIPT)
	if not plan._valid_pet(main,slot) or not available(main,slot) or has_visitors():return "Use NIUSITE with one offline player on foot, outside story/other practice."
	var seat=main.player(slot)
	if not plan.near_site(seat.pet):return "Go to the surveyed shoulder west of original Lantern Town (X −26, Z −12). Stand 3.3–4.8 m east of it, then enter NIUSITE."
	var level=main.get("level");var chart=main.get("exploration_map")
	var fit:Dictionary=plan.inspect_gate(level,chart)
	if fit.is_empty():return "Niu Hu rehearsal blocked: resident original floor, doorway or return is not clear."
	var gate:Node3D=plan.new()
	if not gate.setup_entrance(self,main,slot,fit):gate.free();return "Niu Hu rehearsal could not fit the verified entrance."
	niu_gate=gate
	add_child(gate)
	return "Development rift ready. Resume play; approach its front and press B. No campaign progression."

func _clear_niu_gate()->void:
	if not is_instance_valid(niu_gate):niu_gate=null;return
	var gate=niu_gate;niu_gate=null
	if gate.get_parent()==self:remove_child(gate)
	gate.queue_free()

func _prune_niu_gate()->void:
	if not is_instance_valid(niu_gate):niu_gate=null;return
	if not niu_gate.entitled() or niu_gate.pet.global_position.distance_to(niu_gate.global_position)>7.:_clear_niu_gate()

func _dev_niu_rift_traverse(gate:Node3D)->void:
	if not is_instance_valid(gate):return
	if not gate.entitled() or not gate.in_front():gate.pending=false;return
	var slot:int=gate.slot
	if gate.pet.menu_input_blocked or (main.has_method("menu_for") and main.menu_for(slot)!=null):gate.pending=false;return
	if gate.mode=="exit":
		_return_practice(slot)
		return
	if gate!=niu_gate:gate.pending=false;return
	var flags_were:bool=beast_test_seats.has(slot)
	var old=beast_test_seats.get(slot)
	beast_test_seats[slot]=main.player(slot)
	var message:=_enter_practice(slot,"beast",NIU_ID,"niu_site")
	if message.is_empty():_clear_niu_gate()
	else:
		if flags_were:beast_test_seats[slot]=old
		else:beast_test_seats.erase(slot)
		gate.pending=false
		if main.has_method("_flash"):main._flash(message)

func _prune_wonderland_keys() -> void:
	for slot in wonderland_key_seats.keys():
		if not is_instance_valid(main) or not wonderland_keys(main,int(slot)):wonderland_key_seats.erase(slot)


func _process(_dt: float) -> void:
	if is_instance_valid(main):
		_prune_practice()
		_prune_niu_gate()
		_prune_wonderland_keys()

## P1 owns the shared dev opt-in. This is a single deliberate action, and
## clears all transient cheats across seats without changing legitimate data.
static func disable_all(owner, slot: int) -> String:
	if not can_opt_in(owner,slot):return "Only local Player 1 can disable all cheats."
	var session=owner.get_node_or_null(SESSION_NAME)
	if session!=null:
		var blocked:String=session._disable_all()
		if not blocked.is_empty():return blocked
	if owner.has_meta(MENU_OPT_IN):owner.remove_meta(MENU_OPT_IN)
	# Every open local inventory refreshes immediately, not after a seat
	# moves a card or closes and reopens the menu.
	if owner.has_method("menu_for"):
		for seat in owner.players:
			var menu=owner.menu_for(seat.slot)
			if is_instance_valid(menu) and menu.has_method("_refresh_tarot"):menu._refresh_tarot()
			if is_instance_valid(menu) and menu.has_method("_refresh_wonderland_keys"):menu._refresh_wonderland_keys()
	return "All cheats disabled. Earned items and adventure progress kept."

func _disable_all() -> String:
	if has_test_roster_bodies():return "Switch back to an earned character before disabling roster cheats."
	if is_instance_valid(bee_visit) and bee_visit.active():
		var blocked:String=bee_visit.return_now()
		if not blocked.is_empty():return blocked
	if is_instance_valid(wonderland_visit):wonderland_visit.return_now()
	_clear_niu_gate()
	for slot in practice_visits.keys():_return_practice(int(slot))
	tarot_preview_seats.clear(); tarot_test_seats.clear(); beast_test_seats.clear(); wonderland_key_seats.clear(); force_roster=false
	return ""


func _move(seat, at: Vector3, facing: Vector3, ensure_lowland:=true) -> void:
	if is_instance_valid(main) and is_instance_valid(main.world_stream_host) and is_instance_valid(main.world_stream_host.cold_mine_qa) and not main.world_stream_host.cold_mine_qa.direct_ready(at):
		main._flash("Preparing original Jade Mine native rail destination. Retry once ready.");return
	if is_instance_valid(main) and is_instance_valid(main.world_stream_host) and is_instance_valid(main.world_stream_host.cold_highlake_qa) and not main.world_stream_host.cold_highlake_qa.direct_ready(at):
		main._flash("Preparing original High Lake native destination. Retry once ready.");return
	if is_instance_valid(main) and is_instance_valid(main.level) and is_instance_valid(main.level.valley) and is_instance_valid(main.level.valley.cold_bog_qa) and not main.level.valley.cold_bog_qa.direct_ready(at):
		main._flash("Preparing original lowland floor. Retry this destination once ready.")
		return
	if is_instance_valid(main) and is_instance_valid(main.level) and is_instance_valid(main.level.valley) and is_instance_valid(main.level.valley.cold_jade_qa) and not main.level.valley.cold_jade_qa.direct_ready(at):
		main._flash("Preparing original Jade floor and story cast. Retry this destination once ready.")
		return
	if is_instance_valid(main) and is_instance_valid(main.world_stream_host) and is_instance_valid(main.world_stream_host.cold_fixed_high_qa) and not main.world_stream_host.cold_fixed_high_qa.direct_ready(at):
		main._flash("Preparing original mountain destination. Retry once ready.");return
	var pet: Pet = seat.pet
	pet.velocity = Vector3.ZERO
	pet._unassisted_drop_start = INF
	pet._pit_recovery.reset()
	pet._cancel_walter_flight()
	pet.glide = 0.0
	pet.snow_ram_kind=""; pet.charging=0.0;pet.butt=0.0
	if pet.scooting:pet._scoot(false)
	if ensure_lowland and is_instance_valid(main) and is_instance_valid(main.level):main.level.ensure_home_lowland_arrival(at)
	pet.global_position = at
	pet.facing = facing
	seat.cam.follow(pet)
	seat.cam.snap()

