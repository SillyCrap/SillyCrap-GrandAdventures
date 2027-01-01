extends RefCounted
## The existing CharacterBody scene transform can be one physics sync ahead
## of PhysicsServer's body transform after a remote seat joins. Never release
## that authenticated seat or publish a welcome while the native body is
## still at its previous position. This helper has no network authority.
const INVALID:=-1
const WAIT:=0
const READY:=1
const MAX_PHYSICS_FRAMES:=12
const MAX_WAIT_MS:=5000
static func state(body:CharacterBody3D,at:Vector3,started_frame:int,started_ms:int)->int:
 if not is_instance_valid(body) or not body.is_inside_tree() or body.is_queued_for_deletion() or not at.is_finite():return INVALID
 if not body.global_position.is_equal_approx(at):return INVALID
 if Engine.get_physics_frames()-started_frame>=MAX_PHYSICS_FRAMES or Time.get_ticks_msec()-started_ms>=MAX_WAIT_MS:return INVALID
 var actual:Variant=PhysicsServer3D.body_get_state(body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM)
 if actual is Transform3D and actual.origin.is_equal_approx(at) and actual.is_equal_approx(body.global_transform):return READY
 return WAIT
