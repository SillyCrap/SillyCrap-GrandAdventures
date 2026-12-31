extends RefCounted
## Read-only authority bridge. No reward, inventory, encounter or door mutation.
const MARTY = preload("res://scripts/story/marty_disturbance_state.gd")
const SEATS = preload("res://scripts/quest_carrier_seats.gd")

# Canonical door IDs from Claude's owner-reviewed Wonderland handoff.
const DOOR_IDS := ["red", "chess", "gate", "cage", "mouth"]
# Owner delegated this mapping. Huli/Yang are exact existing model/encounter
# identifiers, but their durable receipt is not yet admitted by Marty.
const BEAST_FOR_DOOR := {
	"red": "phantom_blizzard_fox",
	"chess": MARTY.FENGXI_ID,
	"gate": MARTY.TRACE_ID,
	"cage": MARTY.XIANHE_ID,
	"mouth": "thunderhorn_bellwraith"
}
const KEY_LABEL := {"red":"Red Key","chess":"Looking-Glass Key","gate":"Lightning Key","cage":"Cage Key","mouth":"Throat Key"}

static func required_beast(door_id: String) -> String:
	if door_id not in DOOR_IDS:
		return ""
	var id: Variant = BEAST_FOR_DOOR.get(door_id, "")
	if not id is String or id.is_empty() or not MARTY.valid_stabilized_ids([id]):
		return ""
	# One beast cannot accidentally furnish proof for multiple doors.
	if BEAST_FOR_DOOR.values().count(id) != 1:
		return ""
	return id

## Only the actual live host Main/registered current Pet may read the seat's
## authoritative proof. Guest projections are UI only and may not open doors.
## Returned list is detached; inspection cannot mutate the wallet.
static func _owner_slot(main: Node, pet: Node) -> int:
	if not is_instance_valid(main) or not main.is_inside_tree() or main.get_script() == null or main.get_script().resource_path != "res://scripts/main.gd":
		return 0
	if main.get_tree().root.get_node_or_null("Main") != main or main.guest or not main.is_playing() or main.in_cutscene:
		return 0
	if not is_instance_valid(pet) or not pet is Pet or not pet.is_inside_tree() or pet.is_queued_for_deletion() or pet.get_tree() != main.get_tree():
		return 0
	var slot: int = SEATS.owner(main, pet)
	if not MARTY.valid_slot(slot) or pet.prefix != "p%d_" % slot:
		return 0
	var owner = main.player(slot)
	if owner == null or owner.pet != pet or owner.leaving:
		return 0
	var game = main.get_tree().root.get_node_or_null("Game")
	if not is_instance_valid(game) or game.get_script() == null or game.get_script().resource_path != "res://scripts/game.gd" or game.wallet_owner(pet) != slot:
		return 0
	return slot

static func owner_receipts(main: Node, pet: Node) -> Array:
	var slot := _owner_slot(main, pet)
	if slot == 0: return []
	var game = main.get_tree().root.get_node("Game")
	var row: Dictionary = game.marty_disturbance.row(slot)
	return row.stabilized_ids.duplicate() if MARTY.valid_wire(row) else []

## A display-only projection from a validated personal Marty row. No input
## into live authority, no extra saved keys, one distinct key per receipt.
static func inventory_rows(row: Variant, testing := false) -> Array[Dictionary]:
	var ready := MARTY.valid_wire(row)
	var ids: Array = row.stabilized_ids if ready else []
	var result: Array[Dictionary] = []
	for door in DOOR_IDS:
		var id := required_beast(door)
		var earned := ready and not id.is_empty() and id in ids
		result.append({"door":door,"label":KEY_LABEL[door],"earned":earned,"test":testing and not earned,"ready":ready})
	return result

## Only permanent receipt proof may ever be used for a future character
## award. Test keys are intentionally excluded.
static func earned_door_proof(main: Node, pet: Node, door_id: String) -> bool:
	var id := required_beast(door_id)
	return not id.is_empty() and id in owner_receipts(main, pet)

## Door admission supports the explicitly opted-in offline test seat too.
## A guest snapshot or a different player's test keys is never authority.
static func has_door_proof(main: Node, pet: Node, door_id: String) -> bool:
	if door_id not in DOOR_IDS: return false
	if earned_door_proof(main, pet, door_id): return true
	var slot := _owner_slot(main, pet)
	return slot > 0 and load("res://scripts/dev_cheats.gd").wonderland_keys(main, slot)
