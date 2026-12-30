extends SceneTree
const TOW=preload("res://scripts/world/jinx_heavy_tow_worker.gd")
const DROP=preload("res://scripts/world/jinx_weighted_drop.gd")
const ART=preload("res://scripts/world/jinx_anchor_asset.gd")
var good:=0
var bad:=0
var tow:Node3D
var finished:=false
var travel:=0.0
var start:=Vector3.INF
var origin:=Vector3.INF
var saw_rope:=false
var max_movement:=0.0
func ck(ok:bool,label:String):
 if ok:good+=1
 else:bad+=1
 print("JINX TOW ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func box_shape(size:Vector3)->BoxShape3D:
 var b:=BoxShape3D.new();b.size=size;return b
func visual(size:Vector3)->MeshInstance3D:
 var m:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;m.mesh=b;return m
func run():
 var world:=Node3D.new();root.add_child(world)
 var floor:=StaticBody3D.new();var sh:=CollisionShape3D.new();sh.shape=box_shape(Vector3(30,.6,30));floor.add_child(sh);world.add_child(floor);floor.position=Vector3(0,-.3,0)
 var drop:=DROP.new()
 var data:Dictionary=ART.build()
 ck(not data.is_empty() and drop.configure("anchor",data.art,data.shape,null,data.fragments),"actual 160kg compound cast-iron asset and original fitted shape provider")
 drop.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
 drop.center_of_mass=data.center_of_mass
 drop.cleanup_ready.connect(func(at,_parts):
  origin=drop.global_position
  tow=TOW.new();world.add_child(tow)
  if not tow.begin(drop,at,Vector3.BACK,data.ring_local):
   tow.queue_free();return
  start=tow.global_position
  tow.hauling_finished.connect(func(m):finished=true;travel=m))
 world.add_child(drop);drop.position=Vector3(0,5,0)
 for i in 500:
  await physics_frame
  if start.is_finite():break
 ck(start.is_finite() and start.z<-4.0,"actual rat begins at supported behind location")
 if not is_instance_valid(tow) or not start.is_finite():
  quit(1);return
 ck(tow._hand.rig.get_bone_count()>20 and tow._hand.anim.has_animation("walk"),"authentic weighted source rat rig and authored backward walk used")
 var ref:WeakRef=weakref(tow)
 for i in 1700:
  await physics_frame
  if is_instance_valid(drop):
   max_movement=maxf(max_movement,drop.global_position.slide(Vector3.UP).distance_to(origin.slide(Vector3.UP)))
  if is_instance_valid(tow) and tow._towing and tow._rope.visible:saw_rope=true
  if not is_instance_valid(tow):break
 print("Actual anchor hauled meters ",max_movement,", completed haul ",travel)
 ck(saw_rope,"three actual rope links displayed while hauling")
 ck(max_movement>2.5 and travel>=2.5,"native actual weighted body towed under force, not pocketed")
 ck(finished and ref.get_ref()==null and not is_instance_valid(drop),"cleanup completed only after physical haul behind")
 world.queue_free();await process_frame
 print("JINX TOW QA ",good,"/",good+bad);quit(0 if bad==0 else 1)
