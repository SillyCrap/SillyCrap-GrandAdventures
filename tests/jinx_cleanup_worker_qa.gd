extends SceneTree
const WORKER=preload("res://scripts/world/jinx_cleanup_worker.gd")
const DROP=preload("res://scripts/world/jinx_weighted_drop.gd")
var good:=0
var bad:=0
var worker:Node3D
var collected:=0
var returned:=false
var had_walk:=false
var had_crouch:=false
var start_at:=Vector3.INF
func ck(ok:bool,label:String)->void:
 if ok:good+=1
 else:bad+=1
 print("JINX CLEANUP ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func mesh_box(size:Vector3)->BoxMesh:
 var mesh:=BoxMesh.new();mesh.size=size;return mesh
func shape_box(size:Vector3)->BoxShape3D:
 var shape:=BoxShape3D.new();shape.size=size;return shape
func art_box(size:Vector3)->Node3D:
 var n:=MeshInstance3D.new();n.mesh=mesh_box(size);return n
func board(parent:Node3D,at:Vector3,size:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();b.collision_layer=1
 var sh:=CollisionShape3D.new();sh.shape=shape_box(size);b.add_child(sh)
 parent.add_child(b);b.position=at;return b
func specs()->Array:
 var arr: Array=[]
 for x in [-.25,.25]:
  for z in [-.25,.25]:
   var size:=Vector3(.49,.4,.49)
   arr.append({"mesh":mesh_box(size),"shape":shape_box(size),"pose":Transform3D(Basis.IDENTITY,Vector3(x,0,z)),"fraction":.25})
 return arr
func run():
 var world:=Node3D.new();root.add_child(world)
 board(world,Vector3(0,-.3,0),Vector3(24,.6,24))
 var drop:=DROP.new()
 ck(drop.configure("crate",art_box(Vector3(1.,.4,1.)),shape_box(Vector3(1.,.4,1.)),null,specs()),"review crate fracture geometry configured in actual drop body")
 drop.cleanup_ready.connect(func(at,parts):
  worker=WORKER.new()
  world.add_child(worker)
  if not worker.begin(drop,at,Vector3.BACK,parts):
   worker.queue_free();return
  start_at=worker.global_position
  worker.piece_collected.connect(func(_p):collected+=1)
  worker.cleanup_finished.connect(func():returned=true))
 world.add_child(drop);drop.position=Vector3(0,5,0)
 for i in 480:
  await physics_frame
  if is_instance_valid(worker) and is_instance_valid(worker._anim):
   had_walk=had_walk or worker._anim.current_animation=="walk"
   had_crouch=had_crouch or worker._anim.current_animation=="crouch"
  if is_instance_valid(worker) and start_at.is_finite():break
 ck(start_at.is_finite() and start_at.z<-3.5 and absf(start_at.y)<.02,"rat spawns behind incident on real supported ground")
 if not is_instance_valid(worker) or not start_at.is_finite():
  quit(1);return
 var rig=worker._model.find_children("*","Skeleton3D",true,false)
 ck(not rig.is_empty() and rig[0].get_bone_count()>=26 and worker._anim.has_animation("walk") and worker._anim.has_animation("crouch"),"authentic original adult rat skin and authored walk/crouch loaded")
 var ref:WeakRef=weakref(worker)
 for i in 1500:
  await physics_frame
  if is_instance_valid(worker) and is_instance_valid(worker._anim):
   had_walk=had_walk or worker._anim.current_animation=="walk"
   had_crouch=had_crouch or worker._anim.current_animation=="crouch"
  if not is_instance_valid(worker):break
 ck(had_walk and had_crouch,"actual authored walk and crouch during cleanup")
 ck(collected==4,"rat walks to and collects each of the four actual physical owned fragments")
 ck(returned and ref.get_ref()==null and not is_instance_valid(drop),"worker returns behind and safely leaves, drop coordinator gone")
 var space:=world.get_world_3d().direct_space_state
 ck(WORKER.supported_route(space,Vector3(0,0,0),Vector3(14,0,0)).is_empty(),"cliff edge does not admit a cleanup route")
 var heavy:=RigidBody3D.new();heavy.mass=160.0;world.add_child(heavy)
 ck(WORKER.light_pieces([heavy]).is_empty(),"intact heavy anchor not magically pocketed by rat")
 world.queue_free();await process_frame
 print("JINX CLEANUP QA ",good,"/",good+bad)
 quit(0 if bad==0 else 1)
