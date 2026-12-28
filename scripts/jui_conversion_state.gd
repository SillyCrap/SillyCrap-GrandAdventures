extends RefCounted
## Seat-owned persistent plain berries, dungeon-earned conversion components,
## and crafted consumables. Wild power pickups never call the minting methods.
const COST := 10
const KINDS := ["honey", "gloves", "giant"]
const LABELS := {"honey":"Honey Rush","gloves":"Boxing Gloves","giant":"Giant Mode"}
const MAX_SEATS := 5
const MAX_COUNT := 99999
var _by_seat: Dictionary = {}

func reset() -> void:
	_by_seat.clear()

static func valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= MAX_SEATS

static func valid_source(id: String) -> bool:
	if id.is_empty() or id.length() > 64:return false
	for ch in id:
		if not ch in "abcdefghijklmnopqrstuvwxyz0123456789_":return false
	return true

static func _count(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)):return 0
	if float(value) < 0.0 or float(value) > MAX_COUNT or float(value) != floorf(float(value)):return 0
	return int(value)

static func empty_row() -> Dictionary:
	return {"berries":0,"parts":{},"converted":{},"equipped":""}

func row(slot: int) -> Dictionary:
	return _by_seat.get(slot,empty_row()).duplicate(true)

func berries(slot: int) -> int:
	return int(row(slot).berries)

func store_berry(slot: int) -> bool:
	if not valid_slot(slot):return false
	var r := row(slot)
	if r.berries >= MAX_COUNT:return false
	r.berries += 1
	_by_seat[slot] = r
	return true

## Authority-only producer contract. An actual dungeon controller must invoke
## Game's guarded wrapper after verified completion and physical part recovery.
## No dungeon producer exists yet and no UI/network request reaches this method.
## Components are permanent conversion unlocks, not the consumable charge.
func award_part(slot: int, dungeon_id: String, kind: String) -> bool:
	if not valid_slot(slot) or not valid_source(dungeon_id) or kind not in KINDS:return false
	var r := row(slot)
	if r.parts.has(kind) or dungeon_id in r.parts.values():return false
	r.parts[kind] = dungeon_id
	_by_seat[slot] = r
	return true

func convert(slot: int, kind: String) -> bool:
	if not valid_slot(slot) or kind not in KINDS:return false
	var r := row(slot)
	if not r.parts.has(kind) or r.berries < COST or int(r.converted.get(kind,0)) >= MAX_COUNT:return false
	r.berries -= COST
	r.converted[kind] = int(r.converted.get(kind,0)) + 1
	_by_seat[slot] = r
	return true

func equip(slot: int, kind: String) -> bool:
	if not valid_slot(slot) or kind not in KINDS:return false
	var r := row(slot)
	if not r.parts.has(kind) or int(r.converted.get(kind,0)) <= 0:return false
	r.equipped = "" if r.equipped == kind else kind
	_by_seat[slot] = r
	return true

func spend_equipped(slot: int) -> String:
	if not valid_slot(slot):return ""
	var r := row(slot)
	var kind: String = r.equipped
	if kind not in KINDS or not r.parts.has(kind) or int(r.converted.get(kind,0)) <= 0:return ""
	var left: int = int(r.converted[kind])-1
	if left > 0:r.converted[kind] = left
	else:
		r.converted.erase(kind)
		r.equipped = ""
	_by_seat[slot] = r
	return kind

## Old saves have no Jui row. Unknown keys, malformed counts, nonexistent
## part references and an equipped item with no charge are never restored.
func restore_row(slot: int, data: Variant) -> void:
	if not valid_slot(slot):return
	_by_seat.erase(slot)
	if not data is Dictionary:return
	var r := empty_row()
	r.berries = _count(data.get("berries"))
	var parts: Variant = data.get("parts")
	var charges: Variant = data.get("converted")
	for kind in KINDS:
		if not parts is Dictionary:break
		var id: Variant = parts.get(kind)
		if not id is String or not valid_source(id) or id in r.parts.values():continue
		r.parts[kind] = id
		if charges is Dictionary:
			var count := _count(charges.get(kind))
			if count > 0:r.converted[kind] = count
	var equipped: Variant = data.get("equipped")
	if equipped is String and equipped in KINDS and int(r.converted.get(equipped,0))>0:r.equipped = equipped
	if r != empty_row():_by_seat[slot] = r

static func valid_wire(data: Variant) -> bool:
	# Normalize with exactly the same bounded rules as persistence; require
	# equality, rather than silently accepting malicious or malformed fields.
	if not data is Dictionary or data.size()!=4:return false
	if not data.get("berries") is int:return false
	if not data.get("parts") is Dictionary or not data.get("converted") is Dictionary or not data.get("equipped") is String:return false
	for v in data.converted.values():
		if not v is int:return false
	var verifier = load("res://scripts/jui_conversion_state.gd").new()
	verifier.restore_row(1,data)
	return verifier.row(1)==data
