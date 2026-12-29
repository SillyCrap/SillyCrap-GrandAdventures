extends RefCounted
## Distinct, permanent seat-owned investigation ledger. Not Tarot, an ordinary
## timed gold job, the dungeon tool ledger, or a capture entitlement.
const MARTY_ID := "marty_mcfly_temporal_drifter"
const TRACE_ID := "niu_hu_crushing_chasm"
const STAGE_UNACCEPTED := 0
const STAGE_ACCEPTED := 1
const STAGE_TRACED := 2
const STAGE_REPORTED := 3
const QUEST_ID := "marty_dimensional_disturbance"
## Keep the field objective pending until native actual Main return and
## continuous walking are re-certified; acceptance/journal still work.
const TRACE_SITE_ACTIVE := false
const GUIDE_LINES := [
	"Something is tearing at our world. Five creatures are slipping through from other dimensions.",
	"Help me work out the disturbances so we can repair them. Press Interact to take the case.",
	"Doc wants technology from the dungeons; I need evidence from the beasts. Medusa handles Tarot."
]
## Owner workbook display names/sites. These are reported disturbances,
## not instructions to place a live actor at unreviewed coordinates.
const REPORTED_SITES := [
	["Huli Jing","Monk"],
	["Niuhu","original Lantern Town spawn"],
	["Yang Yanguai","Belton's Iron"],
	["Fengxi","Three Lantern City"],
	["Xianhe","Bridge"]
]
var _rows:Dictionary={}

## Same authentic guide's rotating spoken lines; selected from its closest
## actual visitor's host-authoritative stage, never a network request.
static func dialogue_for(stage:int,index:int)->String:
	var lines:Array
	match stage:
		STAGE_ACCEPTED:
			lines=["Start near the old Lantern Town spawn. Look for Niuhu's jade and violet residue.","The residue is evidence; we're trying to repair the disturbance, not fight the normal townsfolk."] if TRACE_SITE_ACTIVE else ["The first disturbance points to the original Lantern Town spawn. I need to find a safe approach.","We're studying the disturbances, not fighting the normal townsfolk."]
		STAGE_TRACED:lines=["You found something! Press Interact to tell me what you saw.","Doc can examine technology. We need to work out how to stabilize the disturbances."]
		STAGE_REPORTED:lines=["That residue confirms Niuhu's disturbance. We still have to stabilize it.","There are signs at Monk, Belton's Iron, Three Lantern City and the Bridge too."]
		_:lines=GUIDE_LINES
	return String(lines[posmod(index,lines.size())])

static func valid_slot(slot:int)->bool:
	return slot>=1 and slot<=5

static func empty_row()->Dictionary:
	return {"stage":STAGE_UNACCEPTED}

static func valid_wire(value:Variant)->bool:
	return value is Dictionary and value.size()==1 and value.has("stage") and value.stage is int and value.stage>=STAGE_UNACCEPTED and value.stage<=STAGE_REPORTED

func row(slot:int)->Dictionary:
	if not valid_slot(slot):return empty_row()
	return {"stage":int(_rows.get(slot,STAGE_UNACCEPTED))}

func reset()->void:
	_rows.clear()

func restore_row(slot:int,value:Variant)->void:
	if not valid_slot(slot):return
	_rows.erase(slot)
	# JSON numbers arrive as floats; accept only a finite integral stage.
	if not value is Dictionary or value.size()!=1 or not value.has("stage"):return
	var stage:Variant=value.stage
	if not (stage is int or stage is float) or not is_finite(float(stage)) or float(stage)!=floorf(float(stage)) or stage<STAGE_UNACCEPTED or stage>STAGE_REPORTED:return
	if stage>STAGE_UNACCEPTED:_rows[slot]=int(stage)

## Called only from the host's authentic physical Marty/trace interaction
## runtime after its identity, same-floor, distance, LOS and fresh-input gates.
func accept(slot:int)->bool:
	return _advance(slot,STAGE_UNACCEPTED,STAGE_ACCEPTED)

func investigate_niu_trace(slot:int)->bool:
	return _advance(slot,STAGE_ACCEPTED,STAGE_TRACED)

func report_to_marty(slot:int)->bool:
	return _advance(slot,STAGE_TRACED,STAGE_REPORTED)

func _advance(slot:int,before:int,after:int)->bool:
	if not valid_slot(slot) or int(row(slot).stage)!=before:return false
	_rows[slot]=after
	return true

static func journal_rows(value:Variant)->Array:
	if not valid_wire(value) or value.stage==STAGE_UNACCEPTED:return []
	var detail:String
	match int(value.stage):
		STAGE_ACCEPTED:
			detail="Find Niuhu's dimensional residue on the west shoulder near the original Lantern Town spawn. Press Interact to investigate." if TRACE_SITE_ACTIVE else "Marty has asked you to investigate. Niuhu's reported disturbance is near the original Lantern Town spawn; the field approach is not ready yet."
		STAGE_TRACED:
			detail="Niuhu's residue confirmed. Return to Marty at Rider–Waite Mansion and press Interact to report it."
		_:
			detail="Residue reported to Marty. The disturbance is not repaired: creature stabilization remains ahead."
	return [
		{"id":QUEST_ID,"title":"Marty: Repair the disturbances","detail":detail,"status":"Active"},
		{"id":"marty_known_disturbances","title":"Known disturbances","detail":"Huli Jing — Monk; Niuhu — original Lantern Town spawn; Yang Yanguai — Belton's Iron; Fengxi — Three Lantern City; Xianhe — Bridge. No beast has been captured yet.","status":"Active"}
	]
