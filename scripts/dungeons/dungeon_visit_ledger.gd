extends RefCounted
## Inert host-side transit bookkeeping, not an authorization mechanism.
## The real PortalController checks the authored site and actual world
## before calling it. No public reward/recipe/completion grant exists.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const MAX_SEATS:=5
const POSITION_TOLERANCE:=.50
const HEIGHT_TOLERANCE:=1.0
var _pending: Dictionary={}
var _active: Dictionary={}
var _discovered: Dictionary={}
var _next_token:=0

static func _valid_slot(slot:int)->bool:
	return slot>=1 and slot<=MAX_SEATS

static func _valid_pad(pad:Dictionary)->bool:
	if not pad.has("floor") or not pad.has("yaw"):return false
	return pad.floor is Vector3 and pad.floor.is_finite() and (pad.yaw is float or pad.yaw is int) and is_finite(float(pad.yaw))

static func _copy_pad(pad:Dictionary)->Dictionary:
	return {"floor":pad.floor,"yaw":float(pad.yaw)}

func _token()->int:
	_next_token+=1
	return _next_token

func enter_prepare(slot:int,dungeon:String,site:String,actor_id:int,entry:Dictionary,return_pad:Dictionary,checkpoint:Vector3)->Dictionary:
	if not _valid_slot(slot) or not CATALOG.has_id(dungeon) or site.is_empty() or actor_id<=0 or not checkpoint.is_finite():return {}
	if _pending.has(slot) or _active.has(slot) or not _valid_pad(entry) or not _valid_pad(return_pad):return {}
	if entry.floor.distance_to(return_pad.floor)<1.:return {}
	var row:Dictionary={"token":_token(),"direction":"enter","dungeon":dungeon,"site":site,"actor_id":actor_id,"target":_copy_pad(entry),"return_pad":_copy_pad(return_pad),"surface_checkpoint":checkpoint}
	_pending[slot]=row
	return row.duplicate(true)

func exit_prepare(slot:int,dungeon:String,site:String,actor_id:int,validated_return:Dictionary,checkpoint:Vector3)->Dictionary:
	if not _valid_slot(slot) or actor_id<=0 or not checkpoint.is_finite() or _pending.has(slot) or not _active.has(slot):return {}
	if not _valid_pad(validated_return):return {}
	var current:Dictionary=_active[slot]
	if current.dungeon!=dungeon or current.site!=site or not checkpoint.is_equal_approx(current.surface_checkpoint):return {}
	# A blocked/displaced pad must be re-surveyed, not replaced with a
	# caller-supplied position. Future recovery uses the existing checkpoint.
	if validated_return.floor.distance_to(current.return_pad.floor)>.12:return {}
	var row:Dictionary=current.duplicate(true)
	row.token=_token();row.direction="exit";row.actor_id=actor_id;row.target=_copy_pad(validated_return)
	_pending[slot]=row
	return row.duplicate(true)

func commit_arrival(slot:int,token:int,actor_id:int,actual_position:Vector3,actual_checkpoint:Vector3)->bool:
	if not _valid_slot(slot) or not _pending.has(slot) or not actual_position.is_finite() or not actual_checkpoint.is_finite():return false
	var row:Dictionary=_pending[slot]
	if int(row.token)!=token or int(row.actor_id)!=actor_id or not actual_checkpoint.is_equal_approx(row.surface_checkpoint):return false
	var offset:Vector3=actual_position-row.target.floor
	if Vector2(offset.x,offset.z).length()>POSITION_TOLERANCE or absf(offset.y)>HEIGHT_TOLERANCE:return false
	_pending.erase(slot)
	if row.direction=="enter":
		_active[slot]={"dungeon":row.dungeon,"site":row.site,"visit_token":int(row.token),"return_pad":row.return_pad.duplicate(true),"surface_checkpoint":row.surface_checkpoint}
		var seen:Array=_discovered.get(slot,[])
		if not seen.has(row.dungeon):seen.append(row.dungeon)
		_discovered[slot]=seen
	else:_active.erase(slot)
	return true

func cancel_pending(slot:int,token:int)->bool:
	if not _pending.has(slot) or int(_pending[slot].token)!=token:return false
	_pending.erase(slot)
	return true

func active_visit(slot:int)->Dictionary:
	return (_active.get(slot,{}) as Dictionary).duplicate(true)

func pending_visit(slot:int)->Dictionary:
	return (_pending.get(slot,{}) as Dictionary).duplicate(true)

func discovered_ids(slot:int)->Array:
	return (_discovered.get(slot,[]) as Array).duplicate()

## Only for the real save/recovery dispatcher: while traveling/visiting,
## the ordinary overworld checkpoint is the prior authoritative seat one.
## Do not pass the pending/interior location into ordinary save positions.
func surface_checkpoint(slot:int)->Vector3:
	if _active.has(slot):return _active[slot].surface_checkpoint
	if _pending.has(slot):return _pending[slot].surface_checkpoint
	return Vector3.INF

## Clear a dead/disconnected/reset session only after the caller's actual
## standard checkpoint return succeeds. This can never grant a part.
func clear_after_native_recovery(slot:int,recovered_checkpoint:Vector3)->bool:
	if not recovered_checkpoint.is_finite():return false
	var expected:=surface_checkpoint(slot)
	if not expected.is_finite() or not expected.is_equal_approx(recovered_checkpoint):return false
	_pending.erase(slot);_active.erase(slot)
	return true
