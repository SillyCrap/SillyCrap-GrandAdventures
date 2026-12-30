extends Node3D
## Genuine cleanup haul for a heavy intact Jinx object, never magically
## pocketed. Reuse the proven adult rat rig/palm contact from dock crew,
## and tow the actual native rigid body by a capped horizontal force at
## the authored anchor ring. Abort on unsupported route/obstacle.
const CREW=preload("res://scripts/world/dock_rat_crew.gd")
const WALK=preload("res://scripts/world/jinx_cleanup_worker.gd")
const ROPE_ART="res://scripts/dock_harbor_art.gd"
const SPEED:=.75
const FIRST_APPROACH_SPEED:=1.75
const ROPE_SLACK:=1.15
const STOP_DISTANCE:=2.05
const MAX_WAIT:=26.0
const MIN_HEAVY:=40.0
signal hauling_finished(distance:float)
var _drop:WeakRef
var _ring:=Vector3.ZERO
var _hand
var _path:=PackedVector3Array()
var _way:=0
var _back:=Vector3.ZERO
var _start_body:=Vector3.ZERO
var _phase:=0.0
var _age:=0.0
var _towing:=false
var _rope:MeshInstance3D
var _rope_l:MeshInstance3D
var _rope_r:MeshInstance3D
var _max_travel:=0.0

func _body()->RigidBody3D:
 return _drop.get_ref() as RigidBody3D if _drop!=null else null

func _make_line(mat:Material)->MeshInstance3D:
 var m:=MeshInstance3D.new()
 var tube:=CylinderMesh.new();tube.top_radius=.018;tube.bottom_radius=.018;tube.height=1.0;tube.radial_segments=9;tube.rings=1;tube.material=mat
 m.mesh=tube
 add_child(m)
 m.top_level=true
 m.hide()
 return m

func _draw_line(mesh:MeshInstance3D,a:Vector3,b:Vector3)->void:
 var d:=b-a
 if d.length()<.01:mesh.hide();return
 var basis:=Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(1.,d.length(),1.))
 mesh.global_transform=Transform3D(basis,(a+b)*.5)
 mesh.show()

## Begin only for the actual settled owned heavy object, with its certified
## authored ring position. Body collision/weight stay untouched. A clean,
## supported route must connect from behind incident to the approach point.
func begin(body:RigidBody3D,at:Vector3,facing:Vector3,ring_local:Vector3)->bool:
 if not is_inside_tree() or not is_instance_valid(body) or body.mass<MIN_HEAVY or not body.has_method("collect") or not ring_local.is_finite() or not at.is_finite() or not facing.is_finite():
  return false
 if not "_cleanup_announced" in body or not body._cleanup_announced:return false
 var f:=facing.slide(Vector3.UP).normalized()
 if f.length_squared()<.5:f=Vector3.BACK
 var side:=Vector3.UP.cross(f).normalized()
 var ring_at:=body.to_global(ring_local)
 var goal:=ring_at-f*.95;goal.y=at.y
 var space:=get_world_3d().direct_space_state
 for back in [5.5,6.5,7.5]:
  for skew in [-.3,.3,-1.2,1.2]:
   var enter:Vector3=at-f*float(back)+side*float(skew)
   _path=WALK.supported_route(space,enter,goal)
   if not _path.is_empty():break
  if not _path.is_empty():break
 if _path.is_empty():return false
 _hand=CREW.DockHand.new()
 _hand.job=2 # only authentic rig, no dock rope pile or signal
 if not _hand.mount():_hand.free();return false
 add_child(_hand)
 if not _hand._prepare_grips() or not _hand.anim.has_animation("walk"):_hand.queue_free();return false
 _hand.anim.play("walk")
 _hand.anim.advance(0.0)
 var mat:Material=load(ROPE_ART).laid_rope_finish()
 _rope=_make_line(mat);_rope_l=_make_line(mat);_rope_r=_make_line(mat)
 _ring=ring_local
 _drop=weakref(body)
 _back=_path[0]
 _start_body=body.global_position
 global_position=_path[0]
 _way=1
 return true

func _pose(dt:float,face:Vector3,tow:bool)->void:
 var f:=face.slide(Vector3.UP)
 if f.length_squared()>.0001:rotation.y=lerp_angle(rotation.y,atan2(f.x,f.z),minf(1.,8.0*dt))
 var length:float=_hand.anim.get_animation("walk").length
 _phase=fposmod(_phase+dt*(-.54 if tow else .85),maxf(.01,length))
 _hand.rig.reset_bone_poses()
 _hand.anim.seek(_phase,true)
 _hand.rig.force_update_all_bone_transforms()
 if tow:
  for s in ["L","R"]:
   var sign_:float=-1.0 if s=="L" else 1.0
   var shoulder:Vector3=_hand.rig.get_bone_global_pose(_hand._arm_name("upperarm",s)).origin
   var reach:=shoulder+Vector3(sign_*.065,-.135,.13)
   _hand._solve_arm(s,reach,Vector3(sign_,-.15,.06))

func _walk(dt:float,speed:float,tow:bool)->bool:
 if _way>=_path.size():return true
 var next:=_path[_way]
 var dir:=next-global_position
 if dir.length()<=.045:
  _way+=1
  return _way>=_path.size()
 var at:=global_position.move_toward(next,speed*dt)
 var space:=get_world_3d().direct_space_state
 # Recheck the small next segment; do not slide through a new obstruction.
 var fresh:=WALK.supported_route(space,global_position,at)
 if fresh.is_empty():queue_free();return false
 global_position=fresh[-1]
 _pose(dt,-dir if tow else dir,tow)
 return false

func _physics_process(dt:float)->void:
 var body:=_body()
 if not is_instance_valid(body):queue_free();return
 _age+=dt
 if _age>MAX_WAIT:queue_free();return
 if not _towing:
  if _walk(dt,FIRST_APPROACH_SPEED,false):
   _path.reverse();_way=1;_towing=true
   _pose(dt,body.global_position-global_position,true)
  return
 var ring_at:=body.to_global(_ring)
 var left:Vector3=_hand.to_global(_hand.grip("L"))
 var right:Vector3=_hand.to_global(_hand.grip("R"))
 var palm:Vector3=(left+right)*.5
 var toward:Vector3=(palm-ring_at).slide(Vector3.UP)
 var distance:=toward.length()
 var force_dir:=toward.normalized() if distance>.01 else Vector3.ZERO
 # Bounded rat path. Stop pulling if the actual object is above a gap or
 # caught behind terrain. The native mass/friction/rotation stay active.
 var space:=get_world_3d().direct_space_state
 var actual_floor:=WALK._foot(space,Vector3(body.global_position.x,global_position.y,body.global_position.z))
 var ahead_floor:=WALK._foot(space,Vector3(body.global_position.x,global_position.y,body.global_position.z)+force_dir*.55)
 if not actual_floor.is_finite() or not ahead_floor.is_finite() or absf(actual_floor.y-ahead_floor.y)>.33:
  queue_free();return
 if distance>ROPE_SLACK:
  var weight:=body.mass*float(ProjectSettings.get_setting("physics/3d/default_gravity",9.8))
  var velocity:=body.linear_velocity.slide(Vector3.UP)
  var strength:=minf(weight*1.12,(distance-ROPE_SLACK)*weight*2.8)
  # Impulse applied at real ring in world-space offset. Viscous resistance
  # on excess horizontal speed, no transform assignment or weight removal.
  var damping:=velocity*body.mass*4.2
  body.apply_force(force_dir*strength-damping,ring_at-body.global_position)
 if distance<2.05:
  _walk(dt,SPEED,true)
 else:
  _pose(dt,body.global_position-global_position,true)
 left=_hand.to_global(_hand.grip("L"));right=_hand.to_global(_hand.grip("R"))
 palm=(left+right)*.5
 var knot:=palm+(ring_at-palm).normalized()*.12
 _draw_line(_rope_l,left,knot);_draw_line(_rope_r,right,knot);_draw_line(_rope,knot,ring_at)
 _max_travel=maxf(_max_travel,body.global_position.slide(Vector3.UP).distance_to(_start_body.slide(Vector3.UP)))
 if _way>=_path.size() and ring_at.slide(Vector3.UP).distance_to(_back.slide(Vector3.UP))<=STOP_DISTANCE and body.global_position.slide(Vector3.UP).distance_to(_back.slide(Vector3.UP))<=STOP_DISTANCE+.65 and _max_travel>=2.5:
  if body.collect(body):
   hauling_finished.emit(_max_travel)
   queue_free()

func network_row()->Array:
 if not is_instance_valid(_hand):return []
 var ropes:Array=[]
 for n in [_rope,_rope_l,_rope_r]:
  if is_instance_valid(n):ropes.append([n.visible,n.global_transform])
 return ["rat",global_position,0,"tow",[rotation.y,"walk",_phase,_towing,ropes]]
