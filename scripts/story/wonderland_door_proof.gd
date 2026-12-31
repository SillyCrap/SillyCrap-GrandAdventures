extends RefCounted
## Read-only authority bridge. No reward, inventory, encounter or door mutation.
const MARTY = preload("res://scripts/story/marty_disturbance_state.gd")
const SEATS = preload("res://scripts/quest_carrier_seats.gd")

# Canonical door IDs from Claude's owner-reviewed Wonderland handoff.
const DOOR_IDS := ["red", "chess", "gate", "cage", "mouth"]
# No mapping has been approved. Add only owner-confirmed canonical Marty IDs
# here once their receipt exists in MARTY.valid_stabilized_ids.
const BEAST_FOR_DOOR: Dictionary = {}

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
static func owner_receipts(main: Node, pet: Node) -> Array:
	if not is_instance_valid(main) or not main.is_inside_tree() or main.get_script() == null or main.get_script().resource_path != "res://scripts/main.gd":
		return []
	if main.get_tree().root.get_node_or_null("Main") != main or main.guest or not main.is_playing() or main.in_cutscene:
		return []
	if not is_instance_valid(pet) or not pet is Pet or not pet.is_inside_tree() or pet.is_queued_for_deletion() or pet.get_tree() != main.get_tree():
		return []
	var slot: int = SEATS.owner(main, pet)
	if not MARTY.valid_slot(slot) or pet.prefix != "p%d_" % slot:
		return []
	var owner = main.player(slot)
	if owner == null or owner.pet != pet or owner.leaving:
		return []
	var game = main.get_tree().root.get_node_or_null("Game")
	if not is_instance_valid(game) or game.get_script() == null or game.get_script().resource_path != "res://scripts/game.gd" or game.wallet_owner(pet) != slot:
		return []
	var row: Dictionary = game.marty_disturbance.row(slot)
	if not MARTY.valid_wire(row):
		return []
	return row.stabilized_ids.duplicate()

## Public future door admission check. False on an unmapped door, unsupported
## beast, guest, absent/unowned actor or missing personal verified receipt.
## Physical door proximity, input, room puzzle and roster gates are separate.
static func has_door_proof(main: Node, pet: Node, door_id: String) -> bool:
	var id := required_beast(door_id)
	return not id.is_empty() and id in owner_receipts(main, pet)
