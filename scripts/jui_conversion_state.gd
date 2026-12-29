extends RefCounted
## Seat-owned persistent plain berries, dungeon-earned conversion components,
## and crafted consumables. Wild power pickups never call the minting methods.
const COST := 10
const KINDS := ["honey", "gloves", "giant"]
const LABELS := {"honey":"Honey Rush","gloves":"Boxing Gloves","giant":"Giant Mode"}
const MAX_SEATS := 5
const MAX_COUNT := 99999
const TOOLS := preload("res://scripts/dungeons/dungeon_tool_catalog.gd")
var _recipes:Dictionary={}

## Production initializes from the approved source constant, not a packet,
## save or caller at Doc. Native tests may construct an explicit fixture map.
func _init(approved:Dictionary=TOOLS.APPROVED_RECIPES)->void:
	for tool:String in TOOLS.TOOLS:
		var kind:Variant=approved.get(tool)
		if kind is String and kind in KINDS and not kind in _recipes.values():_recipes[tool]=kind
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
	return {"berries":0,"parts":{},"converted":{},"equipped":"","tools":{},"doc_quest":false}

func row(slot: int) -> Dictionary:
	return _by_seat.get(slot,empty_row()).duplicate(true)

## Explicit authenticated workshop acceptance, durable and personal. A
## recovered tool from a pre-quest save remains eligible for delivery.
func accept_doc_quest(slot:int)->bool:
	if not valid_slot(slot):return false
	var r:=row(slot)
	if r.doc_quest:return false
	r.doc_quest=true
	_by_seat[slot]=r
	return true

func berries(slot: int) -> int:
	return int(row(slot).berries)

func store_berry(slot: int) -> bool:
	if not valid_slot(slot):return false
	var r := row(slot)
	if r.berries >= MAX_COUNT:return false
	r.berries += 1
	_by_seat[slot] = r
	return true

## Authority-only native receipt producer. Controller has authenticated the
## actor, approved mounted scene, active visit, native interaction and receipt.
func collect_dungeon_tool(slot:int,dungeon_id:String,receipt:String)->bool:
	if not valid_slot(slot):return false
	var tool:=TOOLS.tool_for(dungeon_id,receipt)
	var r:=row(slot)
	if tool.is_empty() or r.tools.has(tool):return false
	r.tools[tool]="carried"
	_by_seat[slot]=r
	return true

## Delivery and conversion unlock are separate. A legitimate unassigned tool
## is permanently recorded at Doc even while recipes remain unapproved.
func deliver_tool(slot:int,tool:String)->bool:
	if not valid_slot(slot) or not TOOLS.TOOLS.has(tool):return false
	var r:=row(slot)
	if r.tools.get(tool)!="carried":return false
	r.tools[tool]="delivered"
	_rebuild_parts(r)
	_by_seat[slot]=r
	return true

func _rebuild_parts(r:Dictionary)->void:
	for tool:String in _recipes:
		if r.tools.get(tool)=="delivered":
			var kind:String=_recipes[tool]
			if not r.parts.has(kind):r.parts[kind]=TOOLS.dungeon_for(tool)

## Legacy compatibility only, no gameplay producer calls this. Never create
## a real tool's recipe here; approved recipes are earned via delivery.
func award_part(slot: int, dungeon_id: String, kind: String) -> bool:
	if not valid_slot(slot) or not valid_source(dungeon_id) or kind not in KINDS:return false
	for tool:String in TOOLS.TOOLS:
		if TOOLS.dungeon_for(tool)==dungeon_id:return false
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
	r.doc_quest = data.get("doc_quest") is bool and data.doc_quest
	var parts: Variant = data.get("parts")
	var charges: Variant = data.get("converted")
	var recovered:Variant=data.get("tools")
	if recovered is Dictionary:
		for tool:String in TOOLS.TOOLS:
			var status:Variant=recovered.get(tool)
			if status is String and status in ["carried","delivered"]:r.tools[tool]=status
	_rebuild_parts(r)
	for kind in KINDS:
		if not parts is Dictionary:break
		var id: Variant = parts.get(kind)
		if not id is String or not valid_source(id):continue
		# Preserve old legacy entries, but a canonical dungeon source can only
		# be restored by its actual delivered tool and approved mapping.
		var canonical:=false
		for tool:String in TOOLS.TOOLS:
			if TOOLS.dungeon_for(tool)==id:canonical=true;break
		if canonical and r.parts.get(kind)!=id:continue
		if not canonical and (r.parts.has(kind) or id in r.parts.values()):continue
		r.parts[kind]=id
		if charges is Dictionary:
			var count := _count(charges.get(kind))
			if count > 0:r.converted[kind] = count
	var equipped: Variant = data.get("equipped")
	if equipped is String and equipped in KINDS and int(r.converted.get(equipped,0))>0:r.equipped = equipped
	if r != empty_row():_by_seat[slot] = r

static func valid_wire(data: Variant) -> bool:
	# Normalize with exactly the same bounded rules as persistence; require
	# equality, rather than silently accepting malicious or malformed fields.
	if not data is Dictionary or data.size()!=6 or not data.get("doc_quest") is bool:return false
	if not data.get("berries") is int:return false
	if not data.get("parts") is Dictionary or not data.get("converted") is Dictionary or not data.get("equipped") is String or not data.get("tools") is Dictionary:return false
	for v in data.converted.values():
		if not v is int:return false
	var verifier = load("res://scripts/jui_conversion_state.gd").new()
	verifier.restore_row(1,data)
	return verifier.row(1)==data
