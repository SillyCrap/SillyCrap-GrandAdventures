extends Node
## Deliberate opt-in, local only. The test state lives on this Main instance,
## never in Game, the map, a campaign checkpoint, or the save file.

const ENABLE_ARG := "--dev-cheats"
const ROSTER_CODE := "ROSTERALL"
const GATE_CODE := "BEELANTIS"
const TAROT_CODE := "TAROTALL"
const ORIGIN := Vector3(1300, 470, -1300)
const OVERLOOK_PATH := "res://scenes/grand_bee_latis_overlook.tscn"
const SESSION_NAME := "DevelopmentSession"
const MENU_OPT_IN := &"dev_cheats_opted_in"

var main
var force_roster := false
var tarot_preview_seats := {}
var overlook: Node3D
var visits := {}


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


## Shared character picker policy: pass the campaign unlock check as story_available
## when unlocks are introduced. At present all definitions in Characters are playable.
static func can_select(owner, slot: int, character_name: String, story_available := true) -> bool:
	if Characters.named(character_name).is_empty():
		return false
	if story_available:
		return true
	var session = owner.get_node_or_null(SESSION_NAME)
	return session != null and session.force_roster and available(owner, slot)


## Preview is tied to the local seat and is never written to campaign saves.
static func tarot_preview(owner, slot: int) -> bool:
	if not available(owner,slot): return false
	var session = owner.get_node_or_null(SESSION_NAME)
	return session != null and session.tarot_preview_seats.get(slot,null)==owner.player(slot)


static func run_code(owner, slot: int, raw: String) -> String:
	if not available(owner, slot):
		return "Developer codes require opt-in and offline play."
	var code := raw.strip_edges().to_upper()
	if code not in [ROSTER_CODE, GATE_CODE, TAROT_CODE]:
		return "Unknown code. Try ROSTERALL, BEELANTIS or TAROTALL."
	var session = owner.get_node_or_null(SESSION_NAME)
	if session == null:
		session = (load("res://scripts/dev_cheats.gd") as Script).new()
		session.name = SESSION_NAME
		session.main = owner
		owner.add_child(session)
	if code == ROSTER_CODE:
		session.force_roster = true
		return "Roster override is on. All %d are already selectable in this build." % Characters.ALL.size()
	if code == TAROT_CODE:
		if tarot_preview(owner,slot):
			session.tarot_preview_seats.erase(slot)
			return "Tarot preview off. Only your obtained cards are visible."
		session.tarot_preview_seats[slot] = owner.player(slot)
		return "Tarot preview on for this player. No keys awarded or saved."
	return session.open_gate()


func open_gate() -> String:
	if not is_instance_valid(overlook):
		overlook = (load(OVERLOOK_PATH) as PackedScene).instantiate() as Node3D
		overlook.set("dev_gate_apron", true)
		overlook.position = ORIGIN
		add_child(overlook)
		overlook.call("open_development_gate")
	return "Gate open in the test overlook. Use Visit Test Gate to inspect it."


func has_visitors() -> bool:
	_prune_visits()
	return not visits.is_empty()


func is_visiting(slot: int) -> bool:
	_prune_visits()
	return visits.has(slot)


func go_to_gate(slot: int) -> String:
	if not available(main, slot) or not is_instance_valid(overlook):
		return "Enter BEELANTIS in an offline developer session first."
	var seat = main.player(slot)
	var pet: Pet = seat.pet
	if not pet.can_return_to_checkpoint():
		return "Wait until you're on foot to visit the gate."
	if is_visiting(slot):
		return "This seat is already at the test gate."
	visits[slot] = [seat, pet.global_position, pet.facing]
	var pad := Vector3(float(slot - 3) * 1.12, .24, 3.85)
	_move(seat, ORIGIN + pad, Vector3.FORWARD)
	return ""


func return_to_adventure(slot: int) -> String:
	if not available(main, slot) or not is_visiting(slot):
		return "This seat is not visiting the test gate."
	var seat = main.player(slot)
	var pet: Pet = seat.pet
	if not pet.can_return_to_checkpoint():
		return "Wait until you're on foot to return."
	var record: Array = visits[slot]
	visits.erase(slot)
	_move(seat, record[1], record[2])
	return ""


func _prune_visits() -> void:
	for slot: int in visits.keys():
		var seat = main.player(slot)
		if seat == null or seat != visits[slot][0] or seat.leaving or not is_instance_valid(seat.pet) \
				or seat.pet.global_position.distance_squared_to(ORIGIN) > 80.0 * 80.0:
			visits.erase(slot)


func _move(seat, at: Vector3, facing: Vector3) -> void:
	var pet: Pet = seat.pet
	pet.velocity = Vector3.ZERO
	pet._unassisted_drop_start = INF
	pet._pit_recovery.reset()
	pet._cancel_walter_flight()
	pet.glide = 0.0
	pet.global_position = at
	pet.facing = facing
	seat.cam.follow(pet)
	seat.cam.snap()

