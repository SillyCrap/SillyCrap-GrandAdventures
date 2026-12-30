extends Node3D
## Scenic adult rat dispatched only after an actual Jinx drop reports settled
## debris. Uses original worker model and authored run/crouch clips, supported
## paths and the drop's owned-debris collection API. Heavy intact objects
## deliberately need a proper towing/hoist job, not a magical rat pickup.
signal piece_collected(piece: Node3D)
signal cleanup_finished()
const MODEL := "res://assets/models/folk/rat.glb"
const GROUND_MASK := 1
const MAX_HAND_CARRY := 40.0
const SPEED := 2.1
const PICKUP_REACH := .85
const PICKUP_TIME := .85
const MAX_WORK_TIME := 24.0
var drop: WeakRef
var _pieces: Array = []
var _route := PackedVector3Array()
var _waypoint := 0
var _selected: WeakRef
var _model: Node3D
var _anim: AnimationPlayer
var _working := 0.0
var _age := 0.0
var _leave_at := Vector3.ZERO
var _leaving := false
var collected := 0
var role := "adult_rat_cleanup" # scenic, not a named/canonical new NPC

## The actual drop still owns every object. Exclude heavy intact anchors
## from hand pickup; future towing can use the same cleanup event.
static func light_pieces(nodes: Array) -> Array:
 var out: Array = []
 for n in nodes:
  if is_instance_valid(n) and n is RigidBody3D and n.mass <= MAX_HAND_CARRY:
   out.append(n)
 return out

static func _foot(space: PhysicsDirectSpaceState3D, at: Vector3) -> Vector3:
 var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.3,at-Vector3.UP*1.3,GROUND_MASK))
 if h.is_empty() or h.normal.y<.78 or not h.collider is StaticBody3D or h.collider is AnimatableBody3D:return Vector3.INF
 return h.position

static func _free(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
 var shape:=CylinderShape3D.new()
 shape.height=.85;shape.radius=.27
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=shape;q.collision_mask=GROUND_MASK
 q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.50)
 return space.intersect_shape(q,1).is_empty()

## The rat enters from behind the affected character, outside the drop
## footprint, along a verified supported approach. Nothing teleports onto
## roofs/bridges or through walls if a valid walk path is unavailable.
static func supported_route(space: PhysicsDirectSpaceState3D, from_at: Vector3, to_at: Vector3) -> PackedVector3Array:
 var route:=PackedVector3Array()
 var steps:=maxi(1,ceili(Vector2(to_at.x-from_at.x,to_at.z-from_at.z).length()/.36))
 if steps>70:return route
 var prior:=Vector3.INF
 for i in steps+1:
  var flat:=from_at.lerp(to_at,float(i)/float(steps))
  if prior.is_finite():flat.y=prior.y
  var p:=_foot(space,flat)
  if not p.is_finite() or not _free(space,p) or (prior.is_finite() and absf(p.y-prior.y)>.33):
   return PackedVector3Array()
  route.append(p);prior=p
 return route

func _ground() -> PhysicsDirectSpaceState3D:
 return get_world_3d().direct_space_state

func _play(key: String) -> void:
 if not is_instance_valid(_anim) or not _anim.has_animation(key):return
 if _anim.current_animation!=key or not _anim.is_playing():
  var clip:=_anim.get_animation(key)
  if key in ["walk","run","idle"]:clip.loop_mode=Animation.LOOP_LINEAR
  _anim.play(key,.12)

## Called after the genuine cleanup-ready signal, not directly by a timer.
## The director supplies the target facing snapshot at the moment of the
## incident. Fail closed when no source model or supported approach exists.
func begin(owner_drop: Node3D, at: Vector3, facing: Vector3, nodes: Array) -> bool:
 if not is_inside_tree() or not is_instance_valid(owner_drop) or not owner_drop.has_method("collect") or not at.is_finite() or not facing.is_finite():
  return false
 _pieces=light_pieces(nodes)
 if _pieces.is_empty() or not ResourceLoader.exists(MODEL):return false
 var forward:=facing.slide(Vector3.UP).normalized()
 if forward.length_squared()<.5:forward=Vector3.BACK
 var side:=Vector3.UP.cross(forward).normalized()
 var first:Node3D=_pieces[0]
 var goal:=first.global_position-forward*.58
 goal.y=at.y
 var route:=PackedVector3Array()
 for back in [5.0,6.5,7.5]:
  for skew in [-1.1,1.1,2.0,-2.0]:
   var start:Vector3=at-forward*float(back)+side*float(skew)
   route=supported_route(_ground(),start,goal)
   if not route.is_empty():break
  if not route.is_empty():break
 if route.is_empty():return false
 _model=(load(MODEL) as PackedScene).instantiate() as Node3D
 if not is_instance_valid(_model):return false
 add_child(_model)
 for item in _model.find_children("*","AnimationPlayer",true,false):
  if item.has_animation("walk") and item.has_animation("crouch"):
   _anim=item;break
 if not is_instance_valid(_anim):
  _model.queue_free();return false
 drop=weakref(owner_drop)
 global_position=route[0]
 _leave_at=route[0]
 _route=route
 _waypoint=1
 _selected=weakref(first)
 _play("walk")
 return true

func _select_next() -> bool:
 _pieces=_pieces.filter(func(p):return is_instance_valid(p) and not p.is_queued_for_deletion())
 if _pieces.is_empty():
  _leaving=true
  _route=supported_route(_ground(),global_position,_leave_at)
  _waypoint=1
  if _route.is_empty():queue_free();return false
  _play("walk")
  return true
 var nearest:Node3D=null
 var best:=INF
 for p in _pieces:
  var cost:=global_position.distance_squared_to(p.global_position)
  if cost<best:best=cost;nearest=p
 var delta:Vector3=(nearest.global_position-global_position).slide(Vector3.UP)
 var goal:=nearest.global_position-delta.normalized()*.58
 goal.y=global_position.y
 _route=supported_route(_ground(),global_position,goal)
 if _route.is_empty():
  # A new obstacle or debris off the board means stop, not walk through it.
  queue_free();return false
 _waypoint=1
 _selected=weakref(nearest)
 _play("walk")
 return true

func _physics_process(dt:float) -> void:
 if drop==null:return
 _age+=dt
 if _age>MAX_WORK_TIME:queue_free();return
 # The original drop may free after its final piece is collected; only the
 # scenic actual worker's return walk should remain.
 if not _leaving and not is_instance_valid(drop.get_ref()):
  queue_free();return
 if _waypoint<_route.size():
  var next:=_route[_waypoint]
  var dir:=next-global_position
  if dir.length()>.025:
   var flat:=dir.slide(Vector3.UP)
   if flat.length_squared()>.0001:rotation.y=lerp_angle(rotation.y,atan2(flat.x,flat.z),minf(1.,dt*8.))
   var at:=global_position.move_toward(next,SPEED*dt)
   var support:=_foot(_ground(),at)
   if not support.is_finite() or not _free(_ground(),support):queue_free();return
   global_position=support
   return
  _waypoint+=1
  return
 if _leaving:
  cleanup_finished.emit()
  queue_free();return
 var piece = _selected.get_ref() if _selected!=null else null
 if not is_instance_valid(piece) or piece.is_queued_for_deletion():
  _working=0.0
  _select_next()
  return
 if global_position.distance_to(piece.global_position)>PICKUP_REACH:
  _working=0.0
  _select_next()
  return
 if _working<=0.0:
  var face:Vector3=(piece.global_position-global_position).slide(Vector3.UP)
  if face.length_squared()>.001:rotation.y=atan2(face.x,face.z)
  _play("crouch")
 _working+=dt
 if _working<PICKUP_TIME:return
 var source=drop.get_ref()
 if is_instance_valid(source) and source.collect(piece):
  collected+=1
  piece_collected.emit(piece)
  _pieces.erase(piece)
 else:
  _pieces.erase(piece)
 _working=0.0
 _select_next()

func network_row()->Array:
 if not is_instance_valid(_anim):return []
 var clip:String=_anim.current_animation
 if clip.is_empty():clip="walk"
 return ["rat",global_position,0,"light",[rotation.y,clip,_anim.current_animation_position,false,[]]]
