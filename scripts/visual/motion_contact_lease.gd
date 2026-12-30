extends RefCounted
## Reusable presentation-only contact target. Physics owns admission; a
## SkeletonModifier can read the point/normal from the same body's transform
## without issuing a space query or advancing simulation per viewport.
const MAX_UNSAMPLED_TRAVEL:=.55
var _owner:WeakRef
var _id:=0
var _local_point:=Vector3.ZERO
var _local_normal:=Vector3.UP
var _world_sample:=Vector3.ZERO
var _sample_basis:=Basis.IDENTITY
var moving:=false

## A moving surface is admitted only if the real controlled body is grounded
## on that exact native collision object. Another moving cart/actor passing
## under a hoof is not a lease. Rigidbody props are never support targets.
static func grounded_surface(body:CharacterBody3D,hit:Dictionary)->bool:
	if hit.is_empty() or not is_instance_valid(hit.get("collider")) or not hit.collider is StaticBody3D:return false
	if not hit.collider is AnimatableBody3D:return true
	if not is_instance_valid(body) or not body.is_on_floor():return false
	for i in body.get_slide_collision_count():
		var c:=body.get_slide_collision(i)
		if c.get_collider()==hit.collider and c.get_normal().dot(body.up_direction)>=cos(body.floor_max_angle):return true
	return false

func matches(owner:Node3D)->bool:
	return is_instance_valid(owner) and _id==owner.get_instance_id() and _owner!=null and _owner.get_ref()==owner

## Caller supplies an actual authenticated physics hit. For grounded targets,
## call grounded_surface first; a future hand brace must supply its own
## verified contact. Snapshot in owner space, not a stale world point.
func capture(hit:Dictionary)->bool:
	if hit.is_empty() or not hit.get("position") is Vector3 or not hit.get("normal") is Vector3:
		clear();return false
	var n=hit.get("collider")
	if not is_instance_valid(n) or not n is StaticBody3D or not n.is_inside_tree():
		clear();return false
	var pos:Vector3=hit.position
	var normal:Vector3=hit.normal
	var tx:Transform3D=n.global_transform
	if not pos.is_finite() or not normal.is_finite() or normal.length_squared()<.5 or not tx.is_finite() or absf(tx.basis.determinant())<.00001:
		clear();return false
	_owner=weakref(n);_id=n.get_instance_id()
	_local_point=tx.affine_inverse()*pos
	_local_normal=(tx.basis.transposed()*normal).normalized()
	_world_sample=pos;_sample_basis=tx.basis.orthonormalized()
	moving=n is AnimatableBody3D
	return true

func read()->Dictionary:
	if _owner==null:return {}
	var n=_owner.get_ref()
	if not matches(n) or not n.is_inside_tree() or n.is_queued_for_deletion():return {}
	var tx:Transform3D=n.global_transform
	if not tx.is_finite() or absf(tx.basis.determinant())<.00001:return {}
	var point:=tx*_local_point
	# The inverse transpose is essential for a rotated/scaled support plane.
	var normal:Vector3=(tx.basis.inverse().transposed()*_local_normal).normalized()
	if not point.is_finite() or not normal.is_finite() or point.distance_to(_world_sample)>MAX_UNSAMPLED_TRAVEL:return {}
	if tx.basis.orthonormalized().get_rotation_quaternion().angle_to(_sample_basis.get_rotation_quaternion())>.65:return {}
	return {"point":point,"normal":normal,"plane":Plane(normal,point),"delta":point-_world_sample}

func clear()->void:
	_owner=null;_id=0;moving=false
