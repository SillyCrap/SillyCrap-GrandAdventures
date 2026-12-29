extends RefCounted
## Distinct, permanent seat-owned investigation ledger. Not Tarot, an ordinary
## timed gold job, dungeon tool ledger, playable unlock or reward.
## Permanent personal stabilization IDs may be restored; live receipt is
## issued only by a verified actual native actor when campaign gate is valid.
const MARTY_ID := "marty_mcfly_temporal_drifter"
const TRACE_ID := "niu_hu_crushing_chasm"
const FENGXI_ID := "tusker_boar_demon_fengxi"
const XIANHE_ID := "shadow_wing_crane_xianhe"
const STAGE_UNACCEPTED := 0
const STAGE_ACCEPTED := 1
const STAGE_TRACED := 2
const STAGE_REPORTED := 3
const QUEST_ID := "marty_dimensional_disturbance"
## Keep the field objective pending until native actual Main return and
## continuous walking are re-certified; acceptance/journal still work.
const TRACE_SITE_ACTIVE := true
const GUIDE_LINES := [
	"Something is tearing at our world. Five creatures are slipping through from other dimensions.",
	"Take this Jade Chrono Talisman. Use it near the strange tears you find.",
	"Doc wants technology from the dungeons; I need evidence from the beasts. Medusa handles Tarot."
]
## Owner workbook display names/sites. These are reported disturbances,
## not instructions to place a live actor at unreviewed coordinates.
const REPORTED_SITES := [
	["Huli Jing","Monk"],
	["Niu Hu","original Lantern Town spawn"],
	["Yang Yanguai","Belton's Iron"],
	["Fengxi","Three Lantern City"],
	["Xianhe","Bridge"]
]
const DEVICE_ID:="jade_chrono_talisman"
const DEVICE_MODEL:="res://assets/models/dimension_capture/device/equipped/jade_chrono_talisman_equipped.gltf"
var _rows:Dictionary={}
var _devices:Dictionary={}
var _stabilized:Dictionary={}
var _fengxi_stabilized:Dictionary={}
var _xianhe_stabilized:Dictionary={}
const FENGXI_ACTOR_SCRIPT="res://scripts/story/fengxi_native_tusk_contact_review.gd"
const NIU_ACTOR_SCRIPT="res://scripts/story/niu_native_battle_review.gd"
const XIANHE_LIVE_ACTOR_SCRIPT="res://scripts/story/xianhe_native_live_flight_actor.gd"
const XIANHE_DETACHED_ACTOR_SCRIPT="res://scripts/story/xianhe_native_bridge_flight_review.gd"

## Same authentic guide's rotating spoken lines; selected from its closest
## actual visitor's host-authoritative stage, never a network request.
static func dialogue_for(stage:int,index:int,stabilized:Array=[])->String:
	if XIANHE_ID in stabilized:
		var repaired=[stabilized_summary(stabilized),"Keep the Jade Chrono Talisman. We still need to investigate the remaining disturbances."]
		return String(repaired[posmod(index,repaired.size())])
	if TRACE_ID in stabilized and FENGXI_ID in stabilized:
		var repaired_both=["Niu Hu and Fengxi’s disturbances are stabilized. Three more disturbances remain.","Keep the Jade Chrono Talisman. We still need to investigate the other three tears."]
		return String(repaired_both[posmod(index,repaired_both.size())])
	if FENGXI_ID in stabilized:
		var repaired_fengxi=["Fengxi’s disturbance is stabilized. Four more disturbances remain.","Keep the Jade Chrono Talisman. We still need to investigate the other four tears."]
		return String(repaired_fengxi[posmod(index,repaired_fengxi.size())])
	if TRACE_ID in stabilized:
		var repaired=["Niu Hu’s disturbance is stabilized. Four more disturbances remain.","Keep the Jade Chrono Talisman. We still need to investigate the other four tears."]
		return String(repaired[posmod(index,repaired.size())])
	var lines:Array
	match stage:
		STAGE_ACCEPTED:
			lines=["Start near the old Lantern Town spawn. Look for Niu Hu's jade and violet residue.","The residue is evidence; we're trying to repair the disturbance, not fight the normal townsfolk."] if TRACE_SITE_ACTIVE else ["The first disturbance points to the original Lantern Town spawn. I need to find a safe approach.","We're studying the disturbances, not fighting the normal townsfolk."]
		STAGE_TRACED:lines=["You found something! Press Interact to tell me what you saw.","Doc can examine technology. We need to work out how to stabilize the disturbances."]
		STAGE_REPORTED:lines=["That residue confirms Niu Hu's disturbance. We still have to stabilize it.","There are signs at Monk, Belton's Iron, Three Lantern City and the Bridge too."]
		_:lines=GUIDE_LINES
	return String(lines[posmod(index,lines.size())])

static func valid_slot(slot:int)->bool:
	return slot>=1 and slot<=5

static func empty_row()->Dictionary:
	return {"stage":STAGE_UNACCEPTED,"has_talisman":false,"stabilized_ids":[]}

## Protocol13 strict private row: exactly the three independently bound
## canonical native receipt IDs, ordered Niu Hu, Fengxi, Xianhe, no repeats.
static func valid_stabilized_ids(value:Variant)->bool:
	if not value is Array or value.size()>3:return false
	var order=[TRACE_ID,FENGXI_ID,XIANHE_ID]
	var previous=-1
	for id in value:
		if not id is String:return false
		var index=order.find(id)
		if index<=previous:return false
		previous=index
	return true

static func valid_wire(value:Variant)->bool:
	return value is Dictionary and value.size()==3 and value.has("stage") and value.stage is int and value.stage>=STAGE_UNACCEPTED and value.stage<=STAGE_REPORTED and value.has("has_talisman") and value.has_talisman is bool and value.has("stabilized_ids") and valid_stabilized_ids(value.stabilized_ids) and (value.stage>STAGE_UNACCEPTED or not value.has_talisman) and (value.stabilized_ids.is_empty() or (value.stage>STAGE_UNACCEPTED and value.has_talisman))

func row(slot:int)->Dictionary:
	if not valid_slot(slot):return empty_row()
	var ids:Array=[]
	if _stabilized.get(slot,false):ids.append(TRACE_ID)
	if _fengxi_stabilized.get(slot,false):ids.append(FENGXI_ID)
	if _xianhe_stabilized.get(slot,false):ids.append(XIANHE_ID)
	return {"stage":int(_rows.get(slot,STAGE_UNACCEPTED)),"has_talisman":bool(_devices.get(slot,false)),"stabilized_ids":ids}

func has_stabilized_niu(slot:int)->bool:return valid_slot(slot) and bool(_stabilized.get(slot,false))
func has_stabilized_fengxi(slot:int)->bool:return valid_slot(slot) and bool(_fengxi_stabilized.get(slot,false))
func has_stabilized_xianhe(slot:int)->bool:return valid_slot(slot) and bool(_xianhe_stabilized.get(slot,false))

func reset()->void:
	_rows.clear();_devices.clear();_stabilized.clear();_fengxi_stabilized.clear();_xianhe_stabilized.clear()

func restore_row(slot:int,value:Variant)->void:
	if not valid_slot(slot):return
	_rows.erase(slot);_devices.erase(slot);_stabilized.erase(slot);_fengxi_stabilized.erase(slot);_xianhe_stabilized.erase(slot)
	# JSON numbers arrive as floats; retain backward compatible old
	# one/two key saves. Unknown keys are not authoritative receipts.
	if not value is Dictionary or value.size() not in [1,2,3] or not value.has("stage"):return
	if value.size()>=2 and (not value.has("has_talisman") or not value.has_talisman is bool):return
	if value.size()==3 and not value.has("stabilized_ids"):return
	var stage:Variant=value.stage
	if not (stage is int or stage is float) or not is_finite(float(stage)) or float(stage)!=floorf(float(stage)) or stage<STAGE_UNACCEPTED or stage>STAGE_REPORTED:return
	if stage==STAGE_UNACCEPTED and value.get("has_talisman",false):return
	if stage>STAGE_UNACCEPTED:
		_rows[slot]=int(stage)
		# Legacy acceptance remains progress, but missing device must
		# still be issued only by authentic physical Marty.
		if value.get("has_talisman",false):
			_devices[slot]=true
			var saved_ids:Variant=value.get("stabilized_ids",[])
			# A malformed/foreign/duplicate beast list NEVER creates
			# ownership; preserve independently valid acceptance/device.
			if valid_stabilized_ids(saved_ids):
				if TRACE_ID in saved_ids:_stabilized[slot]=true
				if FENGXI_ID in saved_ids:_fengxi_stabilized[slot]=true
				if XIANHE_ID in saved_ids:_xianhe_stabilized[slot]=true

## No ID/seat supplied by a caller or client. The exact actual verified
## native source actor consumes the single opaque completed-marker token.
func _record_actor_receipt(game:Node,actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_script()==null or actor.get_script().resource_path!=NIU_ACTOR_SCRIPT or not is_instance_valid(owner) or not is_instance_valid(token) or not is_instance_valid(lease):return false
	if not is_instance_valid(game) or game.get_script()==null or game.get_script().resource_path!="res://scripts/game.gd" or game.marty_disturbance!=self:return false
	var live_game=actor.get_tree().root.get_node_or_null("Game")
	if game==live_game:
		var site=load("res://scripts/story/niu_mirror_lantern_site.gd")
		if site==null or not site.CAMPAIGN_MOUNT_READY or not actor.is_campaign_receipt_authorized(owner,lease):return false
	elif not OS.is_debug_build() or game.is_inside_tree() or actor.campaign_authorized:return false
	var slot:int=actor.owner_slot
	if not valid_slot(slot) or has_stabilized_niu(slot) or row(slot).stage==STAGE_UNACCEPTED or not row(slot).has_talisman:return false
	var receipt:String=actor.consume_verified_niu_receipt(owner,lease,token)
	if receipt!=TRACE_ID:return false
	_stabilized[slot]=true
	return true

## Public campaign grant remains unavailable until actual production
## realm/roster and multiplayer/stream gates are approved. Even exact
## debug review completion alone cannot mutate the live Game ledger.
func record_verified_niu(actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	var site=load("res://scripts/story/niu_mirror_lantern_site.gd")
	if site==null or not site.CAMPAIGN_MOUNT_READY or not is_instance_valid(actor) or not actor.is_inside_tree():return false
	var game=actor.get_tree().root.get_node_or_null("Game")
	if not is_instance_valid(game) or game.marty_disturbance!=self:return false
	return _record_actor_receipt(game,actor,owner,lease,token)

## Explicit isolated review fixture only. A detached copy of the actual
## Game script's wallet methods can serialize/restore the real verified
## source receipt without touching the live autoload or campaign save.
func record_verified_niu_disposable_fixture(game:Node,actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	if not OS.is_debug_build() or not is_instance_valid(game) or game.is_inside_tree() or game.get_script()==null or game.get_script().resource_path!="res://scripts/game.gd" or game.marty_disturbance!=self:return false
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_tree().root.get_node_or_null("Game")==game:return false
	return _record_actor_receipt(game,actor,owner,lease,token)

## Separate Fengxi canonical receipt, no caller-provided ID or seat.
## Actual source actor consumes a single opaque exact final-marker token
## bound to this same actual Game device/wallet and native current owner.
func _record_fengxi_actor_receipt(game:Node,actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_script()==null or actor.get_script().resource_path!=FENGXI_ACTOR_SCRIPT or not is_instance_valid(owner) or not is_instance_valid(token) or not is_instance_valid(lease):return false
	if not is_instance_valid(game) or game.get_script()==null or game.get_script().resource_path!="res://scripts/game.gd" or game.marty_disturbance!=self:return false
	var live_game=actor.get_tree().root.get_node_or_null("Game")
	if game==live_game:
		var site=load("res://scripts/story/fengxi_tabletop_mirror_review.gd")
		if site==null or not site.CAMPAIGN_MOUNT_READY or not actor.is_fengxi_campaign_receipt_authorized(owner,lease):return false
	elif not OS.is_debug_build() or game.is_inside_tree() or actor.campaign_authorized:return false
	var slot:int=actor.owner_slot
	if not valid_slot(slot) or has_stabilized_fengxi(slot) or row(slot).stage==STAGE_UNACCEPTED or not row(slot).has_talisman:return false
	if actor.consume_verified_fengxi_receipt(owner,lease,token,game)!=FENGXI_ID:return false
	_fengxi_stabilized[slot]=true
	return true

# Actual live Game remains impossible until independently verified public
# production mount gate, genuine campaign actor and exact owner token.
func record_verified_fengxi(actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	var site=load("res://scripts/story/fengxi_tabletop_mirror_review.gd")
	if site==null or not site.CAMPAIGN_MOUNT_READY or not is_instance_valid(actor) or not actor.is_inside_tree():return false
	var game=actor.get_tree().root.get_node_or_null("Game")
	if not is_instance_valid(game) or game.marty_disturbance!=self:return false
	return _record_fengxi_actor_receipt(game,actor,owner,lease,token)
func record_verified_fengxi_disposable_fixture(game:Node,actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	if not OS.is_debug_build() or not is_instance_valid(game) or game.is_inside_tree() or game.get_script()==null or game.get_script().resource_path!="res://scripts/game.gd" or game.marty_disturbance!=self:return false
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_tree().root.get_node_or_null("Game")==game:return false
	return _record_fengxi_actor_receipt(game,actor,owner,lease,token)

## Separate Xianhe canonical native final-marker receipt. No caller-provided
## ID or slot. Current actual Main explicit review may never mint live Game.
func _record_xianhe_actor_receipt(game:Node,actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_script()==null or not is_instance_valid(owner) or not is_instance_valid(token) or not is_instance_valid(lease):return false
	if not is_instance_valid(game) or game.get_script()==null or game.get_script().resource_path!="res://scripts/game.gd" or game.marty_disturbance!=self:return false
	var actor_path:String=actor.get_script().resource_path
	var live_game=actor.get_tree().root.get_node_or_null("Game")
	if game==live_game:
		var site=load("res://scripts/story/xianhe_bridge_counterpart_review.gd")
		if actor_path!=XIANHE_LIVE_ACTOR_SCRIPT or site==null or not site.CAMPAIGN_MOUNT_READY or not actor.is_xianhe_campaign_receipt_authorized(owner,lease):return false
	elif actor_path!=XIANHE_DETACHED_ACTOR_SCRIPT or not OS.is_debug_build() or game.is_inside_tree() or actor.get_tree().root.get_node_or_null("Main")!=null:return false
	var slot:int=actor.owner_slot
	if not valid_slot(slot) or has_stabilized_xianhe(slot) or row(slot).stage==STAGE_UNACCEPTED or not row(slot).has_talisman:return false
	if actor.consume_verified_xianhe_receipt(owner,lease,token,game)!=XIANHE_ID:return false
	_xianhe_stabilized[slot]=true
	return true

func record_verified_xianhe(actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	var site=load("res://scripts/story/xianhe_bridge_counterpart_review.gd")
	if site==null or not site.CAMPAIGN_MOUNT_READY or not is_instance_valid(actor) or not actor.is_inside_tree():return false
	var game=actor.get_tree().root.get_node_or_null("Game")
	if not is_instance_valid(game) or game.marty_disturbance!=self:return false
	return _record_xianhe_actor_receipt(game,actor,owner,lease,token)

func record_verified_xianhe_disposable_fixture(game:Node,actor:Node,owner:Node,lease:RefCounted,token:RefCounted)->bool:
	if not OS.is_debug_build() or not is_instance_valid(game) or game.is_inside_tree() or game.get_script()==null or game.get_script().resource_path!="res://scripts/game.gd" or game.marty_disturbance!=self:return false
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_tree().root.get_node_or_null("Game")==game:return false
	return _record_xianhe_actor_receipt(game,actor,owner,lease,token)

static func stabilized_summary(ids:Array)->String:
	if XIANHE_ID in ids:
		if not valid_stabilized_ids(ids):return "No beast has been stabilized yet."
		var names:Array[String]=[]
		if TRACE_ID in ids:names.append("Niu Hu")
		if FENGXI_ID in ids:names.append("Fengxi")
		names.append("Xianhe")
		var title=names[0] if names.size()==1 else " and ".join(names) if names.size()==2 else "%s, %s and %s"%[names[0],names[1],names[2]]
		var remaining=["Zero","One","Two","Three","Four","Five"][5-names.size()]
		return "%s stabilized. %s disturbances remain."%[title,remaining]
	if TRACE_ID in ids and FENGXI_ID in ids:return "Niu Hu and Fengxi stabilized. Three disturbances remain."
	if TRACE_ID in ids:return "Niu Hu stabilized. Four disturbances remain."
	if FENGXI_ID in ids:return "Fengxi stabilized. Four disturbances remain."
	return "No beast has been stabilized yet."

## Called only from the host's authentic physical Marty/trace interaction
## runtime after its identity, same-floor, distance, LOS and fresh-input gates.
func accept(slot:int)->bool:
	if not _advance(slot,STAGE_UNACCEPTED,STAGE_ACCEPTED):return false
	_devices[slot]=true
	return true

## Only called by the host's real Marty interaction to reconcile an
## already-accepted pre-device save. Permanent, one per seat, never spent.
func give_talisman_at_marty(slot:int)->bool:
	if not valid_slot(slot) or row(slot).stage==STAGE_UNACCEPTED or row(slot).has_talisman:return false
	_devices[slot]=true
	return true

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
			detail="Find a small dimensional tear around old Lantern Town. Try the Jade Chrono Talisman from your inventory. You can investigate the residue, but reporting it is not required for eventual device use." if TRACE_SITE_ACTIVE else "Marty has asked you to investigate disturbances near old Lantern Town."
		STAGE_TRACED:
			detail="Niu Hu's residue confirmed. Return to Marty at Rider–Waite Mansion and press Interact to report it."
		_:
			detail="Residue reported to Marty. The disturbance is not repaired: creature stabilization remains ahead."
	if not value.has_talisman:detail="Return to Marty for your Jade Chrono Talisman. "+detail
	var sites="Huli Jing — Monk; Niu Hu — original Lantern Town spawn; Yang Yanguai — Belton's Iron; Fengxi — Three Lantern City; Xianhe — Bridge."
	if XIANHE_ID in value.stabilized_ids:
		detail=stabilized_summary(value.stabilized_ids)+" Keep the Jade Chrono Talisman."
		sites+=" "+stabilized_summary(value.stabilized_ids)
	elif TRACE_ID in value.stabilized_ids and FENGXI_ID in value.stabilized_ids:
		detail="Niu Hu and Fengxi’s disturbances are stabilized. Three disturbances remain; keep the Jade Chrono Talisman."
		sites+=" Niu Hu and Fengxi stabilized. The other three are unresolved."
	elif TRACE_ID in value.stabilized_ids:
		detail="Niu Hu’s disturbance is stabilized. Four disturbances remain; keep the Jade Chrono Talisman."
		sites+=" Niu Hu stabilized. The other four are unresolved."
	elif FENGXI_ID in value.stabilized_ids:
		detail="Fengxi’s disturbance is stabilized. Four disturbances remain; keep the Jade Chrono Talisman."
		sites+=" Fengxi stabilized. The other four are unresolved."
	else:sites+=" No beast has been stabilized yet."
	return [
		{"id":QUEST_ID,"title":"Marty: Repair the disturbances","detail":detail,"status":"Active"},
		{"id":"marty_known_disturbances","title":"Known disturbances","detail":sites,"status":"Active"}
	]
