extends RefCounted
## Experimental, opt-in visual arm reach. A character-specific controller
## must explicitly permit the brace; attacks, held props, specials, KO and
## other authored motions can never be overridden implicitly.
const CONTACT:=preload("res://scripts/visual/motion_contact_lease.gd")
var _lease=CONTACT.new()
var _chain:=Vector3i(-1,-1,-1)
var _pad:=Vector3.ZERO
var _rest_pole:=Vector3.ZERO
var _limit:=PI*.65
var _weight:=0.0
var _clearance:=.006
var _last_offset:=Vector3.ZERO
var _has_live_target:=false
var _query:PhysicsRayQueryParameters3D

func bind(sk:Skeleton3D,chain:Vector3i,pad_in_wrist:Vector3,flex_limit:float)->bool:
	clear()
	_chain=Vector3i(-1,-1,-1)
	if mini(chain.x,mini(chain.y,chain.z))<0 or maxi(chain.x,maxi(chain.y,chain.z))>=sk.get_bone_count():return false
	if sk.get_bone_parent(chain.y)!=chain.x or sk.get_bone_parent(chain.z)!=chain.y:return false
	var hip:=sk.get_bone_global_rest(chain.x)
	var elbow:=sk.get_bone_global_rest(chain.y)
	var wrist:=sk.get_bone_global_rest(chain.z)
	var span:=wrist.origin-hip.origin
	if span.length_squared()<.0001 or not pad_in_wrist.is_finite() or not is_finite(flex_limit):return false
	var pole:Vector3=(elbow.origin-hip.origin).slide(span.normalized())
	if pole.length_squared()<.00000001:return false
	_rest_pole=hip.basis.inverse()*pole
	_chain=chain
	_pad=pad_in_wrist
	_limit=clampf(flex_limit,.35,2.6)
	return true

## A rig adapter may update the wrist-local marker from measured weighted skin.
func set_pad(pad:Vector3)->void:
	if pad.is_finite():_pad=pad

func clear()->void:
	_lease.clear()
	_has_live_target=false
	_weight=0.0
	_last_offset=Vector3.ZERO

func _release(dt:float)->bool:
	# Contact has ended. Ease only the last bounded rig-local offset back
	# to the authored pose; never drag the hand after a stale collider.
	_lease.clear()
	_has_live_target=false
	_weight=move_toward(_weight,0.0,dt*7.0)
	if _weight<=0.0:_last_offset=Vector3.ZERO
	return false

## Fixed physics tick only, after moving the character. The approach ray
## must hit a visible, vertical static obstacle, never another actor, a
## passing dynamic prop, floor or ceiling. Caller supplies explicit
## eligibility and direction, body motion remains untouched.
func sample(body:CharacterBody3D,sk:Skeleton3D,direction:Vector3,dt:float,permit:bool,required_collider:int=0)->bool:
	if not permit or _chain.x<0 or not body.is_on_floor():
		clear();return false
	if direction.length_squared()<.01:return _release(dt)
	var fwd:=direction.slide(body.up_direction).normalized()
	if fwd.length_squared()<.5:return _release(dt)
	var wrist:=sk.get_bone_global_pose(_chain.z)
	var world_pad:=sk.global_transform*(wrist*_pad)
	var scale:=maxf(.01,sk.global_basis.z.length())
	if _query==null:_query=PhysicsRayQueryParameters3D.new()
	_query.exclude=[body.get_rid()]
	_query.collision_mask=body.collision_mask
	_query.from=world_pad-fwd*.075*scale
	_query.to=world_pad+fwd*.14*scale
	var hit:=body.get_world_3d().direct_space_state.intersect_ray(_query)
	if hit.is_empty() or not hit.collider is StaticBody3D or hit.collider is AnimatableBody3D:return _release(dt)
	if required_collider!=0 and hit.collider.get_instance_id()!=required_collider:return _release(dt)
	var normal:Vector3=hit.normal
	if absf(normal.dot(body.up_direction))>.35 or normal.dot(-fwd)<.6:return _release(dt)
	# A probe starts slightly behind the animated paw. It must not admit
	# the opposite face of a thin wall on a directional reversal.
	var shoulder_world:=sk.to_global(sk.get_bone_global_pose(_chain.x).origin)
	if normal.dot(shoulder_world-hit.position)<=.003*scale or (hit.position-body.global_position).dot(fwd)<=0.0:return _release(dt)
	var local_target:=sk.to_local(hit.position+normal*_clearance*scale)-wrist.basis*_pad
	if not _within_reach(sk,local_target):return _release(dt)
	if not _lease.capture(hit):return _release(dt)
	_has_live_target=true
	_last_offset=local_target-wrist.origin
	_weight=move_toward(_weight,1.0,dt*9.0)
	return true

func _within_reach(sk:Skeleton3D,point:Vector3)->bool:
	var a:=sk.get_bone_global_pose(_chain.x).origin
	var b:=sk.get_bone_global_pose(_chain.y).origin
	var c:=sk.get_bone_global_pose(_chain.z).origin
	var short:=a.distance_to(b)
	var long:=b.distance_to(c)
	var d:=point.distance_to(a)
	return short>.01 and long>.01 and d<=short+long-.0001 and d>=absf(short-long)+.001

## Read only the authenticated contact, current source pose and configured
## rig. No ray/physics access in the modifier, no root/body change. Keep
## wrist basis so the authored fingers and any intentional gesture stay.
func pose(sk:Skeleton3D)->bool:
	if _chain.x<0 or _weight<=0.0:return false
	var live:Dictionary=_lease.read()
	if live.is_empty() and _has_live_target:return false
	var hip:=sk.get_bone_global_pose(_chain.x)
	var elbow:=sk.get_bone_global_pose(_chain.y)
	var wrist:=sk.get_bone_global_pose(_chain.z)
	var a:=elbow.origin-hip.origin
	var b:=wrist.origin-elbow.origin
	var scale:=maxf(.01,sk.global_basis.z.length())
	var local_target:=wrist.origin+_last_offset
	if not live.is_empty():local_target=sk.to_local(live.point+live.normal*_clearance*scale)-wrist.basis*_pad
	var target:=wrist.origin.lerp(local_target,_weight)
	if not _within_reach(sk,target):return false
	var span:=target-hip.origin
	if span.length_squared()<.0001:return false
	var axis:=span.normalized()
	var pole:=a.slide((a+b).normalized()).slide(axis)
	if pole.length_squared()<.00000001:
		pole=(hip.basis*_rest_pole).slide(axis)
		if pole.length_squared()<.00000001:return false
	var al:=a.length()
	var bl:=b.length()
	var limit:=maxf(_limit,a.angle_to(b))
	var min_span:=sqrt(maxf(0.0,al*al+bl*bl+2.0*al*bl*cos(limit)))
	var d:=clampf(span.length(),maxf(absf(al-bl)+.001,min_span),al+bl-.0001)
	var along:=(d*d+al*al-bl*bl)/(2.0*d)
	var first:=axis*along+pole.normalized()*sqrt(maxf(0.0,al*al-along*along))
	hip.basis=Basis(Quaternion(a.normalized(),first.normalized()))*hip.basis
	elbow.basis=Basis(Quaternion(b.normalized(),(axis*d-first).normalized()))*elbow.basis
	elbow.origin=hip.origin+first
	wrist.origin=hip.origin+axis*d
	sk.set_bone_global_pose(_chain.x,hip)
	sk.set_bone_global_pose(_chain.y,elbow)
	sk.set_bone_global_pose(_chain.z,wrist)
	return true
