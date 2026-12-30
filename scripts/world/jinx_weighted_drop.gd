extends RigidBody3D
## A real physics drop. The encounter director must provide certified art,
## collision shapes, actual material-fracture pieces and the affected actor.
## This does not spawn objects, apply an artificial hit or award progression.
signal material_impact(kind: String, speed: float, mass_kg: float, energy: float, at: Vector3, broke: bool)
signal actual_target_contact(target: Node3D, speed: float, mass_kg: float)
signal cleanup_ready(at: Vector3, pieces: Array)

const PROFILES := {
 "piano":{"material":"wood","mass":120.0,"break_energy":1600.0,"bounce":.06,"friction":.72},
 "anchor":{"material":"metal","mass":160.0,"break_energy":INF,"bounce":.12,"friction":.72},
 "crate":{"material":"wood","mass":24.0,"break_energy":300.0,"bounce":.10,"friction":.76},
 "pot":{"material":"clay","mass":6.0,"break_energy":50.0,"bounce":.05,"friction":.68}
}
const WORLD_MASK := 1
const MIN_IMPACT := 1.5
const MIN_SETTLE_TIME := .7
const MAX_SETTLE_TIME := 4.0
const MAX_PIECES := 24
var kind := ""
var profile: Dictionary = {}
var pieces: Array[RigidBody3D] = []
var _visual: Node3D
var _collision: CollisionShape3D
var _target: WeakRef
var _fragment_specs: Array = []
var _incoming := 0.0
var _queued_impact := false
var _impact := false
var _cleanup_announced := false
var _since := 0.0
var _impact_at := Vector3.ZERO

## Pre-fractured branded/approved material assets are mandatory for kinds
## that break. The framework never substitutes cubes for missing runtime art.
## Specs are {"mesh":Mesh,"shape":Shape3D,"pose":Transform3D,"fraction":float}
## using actual source piece geometry/materials and a normalized mass budget.
func configure(kind_: String, art: Node3D, shape: Shape3D, target: Node3D, fragments: Array = []) -> bool:
 if not kind.is_empty() or not PROFILES.has(kind_) or not is_instance_valid(art) or art.get_parent()!=null or shape==null:
  return false
 var data: Dictionary = PROFILES[kind_]
 if is_finite(float(data.break_energy)):
  if fragments.size()<2 or fragments.size()>MAX_PIECES:return false
  var total:=0.0
  for f in fragments:
   if not f is Dictionary or not (f.get("mesh") is Mesh) or not (f.get("shape") is Shape3D) or not (f.get("pose") is Transform3D):
    return false
   var frac:=float(f.get("fraction",0.0))
   if not is_finite(frac) or frac<=0.0 or frac*float(data.mass)<.05 or not (f.pose as Transform3D).is_finite():return false
   total+=frac
  if absf(total-1.0)>.001:return false
 elif not fragments.is_empty():
  return false # intact metal object, not ceramic-style breakage
 kind=kind_
 profile=data.duplicate()
 mass=float(data.mass)
 var mat:=PhysicsMaterial.new()
 mat.bounce=float(data.bounce)
 mat.friction=float(data.friction)
 physics_material_override=mat
 continuous_cd=true
 contact_monitor=true
 max_contacts_reported=8
 collision_layer=0
 collision_mask=WORLD_MASK
 _visual=art
 add_child(_visual)
 _collision=CollisionShape3D.new()
 _collision.shape=shape
 add_child(_collision)
 if is_instance_valid(target):_target=weakref(target)
 _fragment_specs=fragments.duplicate(true)
 return true

## Read real solver contacts, not overlap distance to the hero. Track incoming
## incoming flight speed through CCD so restitution does not erase the
## actual collision's energy estimate. Defer mutation out of physics state.
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
 if kind.is_empty() or _impact or _queued_impact:
  return
 var speed := maxf(_incoming, state.linear_velocity.length())
 _incoming=speed # CCD can slow the solver one step before contact reporting; retain actual peak incoming flight speed.
 if speed<MIN_IMPACT or state.get_contact_count()<1:
  return
 var target = _target.get_ref() if _target!=null else null
 var chosen:=0
 for i in state.get_contact_count():
  if is_instance_valid(target) and state.get_contact_collider_object(i)==target:
   chosen=i
   break
 var collider = state.get_contact_collider_object(chosen)
 var target_hit: bool = is_instance_valid(target) and collider==target
 var point := state.get_contact_local_position(chosen) # Godot reports global contact coordinates.
 _queued_impact=true
 _resolve_impact.call_deferred(speed, point, target_hit)

func _resolve_impact(speed: float, at: Vector3, target_hit: bool) -> void:
 if _impact or not is_inside_tree():return
 _impact=true
 _impact_at=at
 var energy := .5*mass*speed*speed
 var breaks: bool = energy>=float(profile.break_energy)
 if breaks:_fracture()
 if target_hit and _target!=null and is_instance_valid(_target.get_ref()):
  actual_target_contact.emit(_target.get_ref(),speed,mass)
 material_impact.emit(kind,speed,mass,energy,at,breaks)

func _fracture() -> void:
 var parent:=get_parent()
 var origin:=global_transform
 var carry:=linear_velocity*.20
 _visual.hide()
 freeze=true
 _collision.set_deferred("disabled",true)
 collision_mask=0
 for item in _fragment_specs:
  var part:=RigidBody3D.new()
  part.name="JinxDebris"
  part.mass=mass*float(item.fraction)
  part.collision_layer=0
  part.collision_mask=WORLD_MASK
  part.continuous_cd=true
  part.physics_material_override=physics_material_override
  var mi:=MeshInstance3D.new()
  mi.mesh=item.mesh
  part.add_child(mi)
  var cs:=CollisionShape3D.new()
  cs.shape=item.shape
  part.add_child(cs)
  parent.add_child(part)
  part.global_transform=origin*item.pose
  var outward:Vector3=(part.global_position-global_position).slide(Vector3.UP)
  if outward.length_squared()<.001:outward=Vector3.RIGHT
  # Bounded energy transfer, not an unrelated blast. The source physical
  # mass and material profile remain on every native fragment.
  part.linear_velocity=carry+outward.normalized()*minf(2.5,_incoming*.22)+Vector3.UP*minf(1.7,_incoming*.10)
  part.angular_velocity=Vector3(outward.z,.65,-outward.x)*1.1
  pieces.append(part)

## No vanishing while a dish is crashing down: inform the future authentic
## adult-rat cleanup director after debris settles or a bounded wait.
func _physics_process(delta: float) -> void:
 if not _impact or _cleanup_announced:return
 _since+=delta
 if _since<MIN_SETTLE_TIME:return
 var settled:=true
 if pieces.is_empty():
  settled=linear_velocity.length()<.45 and angular_velocity.length()<.65
 else:
  for p in pieces:
   if is_instance_valid(p) and (p.linear_velocity.length()>.45 or p.angular_velocity.length()>.65):
    settled=false;break
 if settled or _since>=MAX_SETTLE_TIME:
  _cleanup_announced=true
  cleanup_ready.emit(_impact_at,pieces.duplicate() if not pieces.is_empty() else [self])

## Cleanup accepts only owned objects from this drop. The eventual rat worker
## may collect individual pieces; no unrelated scenery is ever deleted.
func collect(node: Node) -> bool:
 if not _cleanup_announced or not is_instance_valid(node):return false
 if node==self and pieces.is_empty():
  queue_free()
  return true
 if not node is RigidBody3D or not pieces.has(node):return false
 pieces.erase(node)
 node.queue_free()
 if pieces.is_empty():queue_free()
 return true

func _exit_tree() -> void:
 for p in pieces:
  if is_instance_valid(p) and not p.is_queued_for_deletion():p.queue_free()
 pieces.clear()
