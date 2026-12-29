extends RefCounted
## Independent review state machine. No Game wallet, campaign state, device
## grant, render lease, enemy damage call or network RPC. The future native
## actor owns this object; it must verify current owner/realm and actual
## physical contact before invoking its evidence methods. These methods are
## not authenticated wire handlers. Even FINISHED_REVIEW is NOT a grant.
const MOTIONS=preload("res://scripts/story/niu_capture_motion_contract.gd")
enum Phase{DORMANT,READY,ATTACK,RECOIL,YIELDING,YIELDED,STABILIZING,FINISHED_REVIEW,ABORTED}
var phase:Phase=Phase.DORMANT
var _owner:Node
var _lease:RefCounted
var _authority:Callable
var _motion:String=""
var _motion_generation:int=0
var _cursor:int=0
var _contact_open:bool=false
var _outgoing_contact_used:bool=false
var _last_ram_epoch:int=-1
var _remaining:int=0
var _stabilizer_touched:bool=false

## Native motion readiness alone is NOT an encounter certification. The
## current real source fails this gate, until actual new motions are supplied.
func arm_native_review(owner:Node, lease:RefCounted, authority:Callable, hit_goal:int, model:Node3D, manifest:Dictionary)->bool:
	if not MOTIONS.inspect(model,manifest).ready:return false
	return _begin_review_sequence(owner,lease,authority,hit_goal)

## Internal deterministic sequence fixture seam, never wired to UI/RPC or
## Main. Native review path always checks authentic motion readiness first.
func _begin_review_sequence(owner:Node,lease:RefCounted,authority:Callable,hit_goal:int)->bool:
	if not OS.is_debug_build():return false
	return _begin_native_sequence(owner,lease,authority,hit_goal)

## Production actor verifies its exact live runtime and owner identity
## before arming. This sequence has no wallet/award or RPC authority.
func arm_native_campaign(owner:Node,lease:RefCounted,authority:Callable,hit_goal:int,model:Node3D,manifest:Dictionary)->bool:
	if not MOTIONS.inspect(model,manifest).ready:return false
	return _begin_native_sequence(owner,lease,authority,hit_goal)

func _begin_native_sequence(owner:Node,lease:RefCounted,authority:Callable,hit_goal:int)->bool:
	if phase!=Phase.DORMANT or not is_instance_valid(owner) or not is_instance_valid(lease) or not authority.is_valid() or hit_goal<=0:return false
	if not authority.call(owner,lease):return false
	_owner=owner;_lease=lease;_authority=authority;_remaining=hit_goal;phase=Phase.READY
	return true

func _permits(owner:Node,lease:RefCounted)->bool:
	return phase!=Phase.DORMANT and phase!=Phase.ABORTED and phase!=Phase.FINISHED_REVIEW and is_instance_valid(owner) and owner==_owner and is_instance_valid(lease) and lease==_lease and _authority.is_valid() and _authority.call(owner,lease)

func _begin_motion(role:String)->int:
	_motion=role;_motion_generation+=1;_cursor=0;_contact_open=false;_outgoing_contact_used=false
	return _motion_generation

func begin_attack(owner:Node,lease:RefCounted)->int:
	if not _permits(owner,lease) or phase!=Phase.READY:return 0
	phase=Phase.ATTACK;return _begin_motion("attack")

## Called by host-native animation event adapter only; actual source timeline
## audit and playback must control the event emission, not player requests.
## Generation invalidates late markers from interrupted/replaced motions.
func accept_marker(owner:Node,lease:RefCounted,motion_generation:int,name:String,stabilizer_presence_verified:bool=false)->bool:
	if not _permits(owner,lease) or motion_generation!=_motion_generation or not MOTIONS.EVENTS.has(_motion):return false
	var order:Array=MOTIONS.EVENTS[_motion]
	if _cursor>=order.size() or name!=order[_cursor]:return false
	# A lost owner/device/physical proximity cannot finish stabilization.
	if _motion=="stabilize" and not stabilizer_presence_verified:
		_stabilizer_touched=false;phase=Phase.YIELDED;_begin_motion("");return false
	_cursor+=1
	match name:
		"contact_on":_contact_open=true
		"contact_off":_contact_open=false
		"recover","settle":phase=Phase.READY;_begin_motion("")
		"yield_hold":phase=Phase.YIELDED;_begin_motion("")
		"device_contact":_stabilizer_touched=true
		"seal_complete":
			if not _stabilizer_touched:return false
			_stabilizer_touched=false;phase=Phase.FINISHED_REVIEW;_begin_motion("")
	return true

## One outgoing verified body contact per active authored contact window.
## The native actor must make the actual hit call only after this returns true.
func accept_beast_contact(owner:Node,lease:RefCounted,generation:int,native_contact_verified:bool)->bool:
	if not _permits(owner,lease) or phase!=Phase.ATTACK or generation!=_motion_generation or not _contact_open or _outgoing_contact_used or not native_contact_verified:return false
	_outgoing_contact_used=true;return true

## Candidate damage accounting is explicit input, not a fixed balance.
## The future physics adapter must validate actual deliberate ram state,
## facing, overlap/sweep, distance and LOS, and supply its genuine epoch.
## An accepted contact can interrupt the current authored attack. No
## passive proximity or guest-provided epoch can itself be authoritative.
func accept_player_contact(owner:Node,lease:RefCounted,ram_epoch:int,native_contact_verified:bool)->int:
	if not _permits(owner,lease) or not phase in [Phase.READY,Phase.ATTACK] or ram_epoch<0 or ram_epoch<=_last_ram_epoch or not native_contact_verified:return 0
	_last_ram_epoch=ram_epoch;_remaining-=1
	if _remaining==0:
		phase=Phase.YIELDING;return _begin_motion("yield")
	phase=Phase.RECOIL;return _begin_motion("recoil")

## Only a deliberate use of an already owned device after an actual yielded
## motion could begin stabilization. Proximity/device evidence must remain
## true at both subsequent authored stabilization markers. No persistence.
func request_stabilize(owner:Node,lease:RefCounted,device_owned:bool,native_contact_verified:bool)->int:
	if not _permits(owner,lease) or phase!=Phase.YIELDED or not device_owned or not native_contact_verified:return 0
	_stabilizer_touched=false;phase=Phase.STABILIZING;return _begin_motion("stabilize")

func abort(owner:Node,lease:RefCounted)->bool:
	if owner!=_owner or lease!=_lease or phase in [Phase.DORMANT,Phase.ABORTED,Phase.FINISHED_REVIEW]:return false
	phase=Phase.ABORTED;_begin_motion("");_stabilizer_touched=false;_owner=null;_lease=null;_authority=Callable()
	return true

func snapshot()->Dictionary:
	return {"phase":int(phase),"remaining_review_contacts":_remaining,"motion":_motion,"generation":_motion_generation,"contact_open":_contact_open,"complete_review":phase==Phase.FINISHED_REVIEW,"awarded":false}
