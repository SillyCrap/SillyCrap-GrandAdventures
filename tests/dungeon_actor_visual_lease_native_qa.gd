extends SceneTree
## Actual native Pet bodies and Camera3D for every production room bit.
## Stress real creation/free of actor-owned GeometryInstance3D and exact
## per-seat view restoration; no mock game wallet/puzzle or source gate.
var actors:Array=[]
var cameras:Array[Camera3D]=[]
var runtime
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
 passed+=int(ok);failed+=int(not ok);print("DUNGEON NATIVE VISUAL LEASE ","PASS " if ok else "FAIL ",label);return ok
func original(p:Node3D)->Dictionary:
 var row:Dictionary={}
 for g:GeometryInstance3D in p.find_children("*","GeometryInstance3D",true,false):row[g.get_instance_id()]=g.layers
 return row
func exact_masks(row:Dictionary)->bool:
 for id:int in row:
  if not is_instance_id_valid(id):continue
  var g=instance_from_id(id)
  if not is_instance_valid(g) or g.layers!=int(row[id]):return false
 return true
func all_inside(p:Node3D,mask:int)->bool:
 for g:GeometryInstance3D in p.find_children("*","GeometryInstance3D",true,false):
  if g.layers!=mask:return false
 return true
func temporary(p:Node3D,name_:String,mask:int)->MeshInstance3D:
 var g:=MeshInstance3D.new();g.name=name_;g.mesh=SphereMesh.new();g.layers=mask;p.add_child(g);return g
func run()->void:
 var pet=load("res://scripts/pet.gd")
 for i in 2:
  var p=pet.new();p.setup("stiffles" if i==0 else "larry","p%d_"%(i+1));p.controlled=true;root.add_child(p);p.global_position=Vector3(i*10.,10.,0.);p.set_physics_process(false);actors.append(p)
  var cam:=Camera3D.new();root.add_child(cam);cam.cull_mask=524287 if i==0 else 262147;cameras.append(cam)
 runtime=load("res://scripts/dungeons/dungeon_campaign_runtime.gd").new()
 var published:Dictionary=load("res://scripts/dungeons/dungeon_surface_owner.gd").ROOM_MASKS
 var ids:Array[String]=["hall_of_mirrors","mountain_of_knives","cauldron_of_reincarnation","weaver_maidens_loom"]
 var masks:Dictionary={ids[0]:1<<8,ids[1]:1<<7,ids[2]:1<<6,ids[3]:1<<5}
 # First three are actual currently published local room masks. Bit5 is
 # the separately gated Weaver review candidate; this unit scope creates
 # no source site even while exercising that exact future mask.
 check(published.get(ids[0])==masks[ids[0]] and published.get(ids[1])==masks[ids[1]] and published.get(ids[2])==masks[ids[2]] and (not published.has(ids[3]) or published.get(ids[3])==masks[ids[3]]),"all three original published masks and reserved Weaver review mask distinct")
 var p1:Node3D=actors[0];var p2:Node3D=actors[1];var cam1:Camera3D=cameras[0];var cam2:Camera3D=cameras[1]
 var original_cam1:=cam1.cull_mask;var original_cam2:=cam2.cull_mask
 var first={"pet":p1,"cam":{"cam":cam1}};var second={"pet":p2,"cam":{"cam":cam2}}
 for i in ids.size():
  var native_id:String=ids[i];var mask:int=masks[native_id];var other_mask:int=masks[ids[(i+1)%ids.size()]]
  var o1:=original(p1);var o2:=original(p2)
  runtime._apply_visual_layers(1,first,mask);runtime._apply_visual_layers(2,second,other_mask)
  check(cam1.cull_mask==mask and cam2.cull_mask==other_mask and all_inside(p1,mask) and all_inside(p2,other_mask),native_id+" both actual native actors and cameras correctly isolated")
  var persistent:=temporary(p1,"PersistentNativeDynamicMesh",5);var persistent_id:=persistent.get_instance_id();o1[persistent_id]=5
  var reparented:=temporary(p1,"ReparentedLiveNativeMesh",17);var reparented_id:=reparented.get_instance_id();o1[reparented_id]=17
  runtime._apply_visual_layers(1,first,mask);reparented.reparent(root)
  var bounded:=true
  for epoch in 120:
   var transient:=temporary(p1,"EphemeralNativeMesh_%d"%epoch,3)
   runtime._apply_visual_layers(1,first,mask);bounded=bounded and transient.layers==mask
   transient.queue_free();await process_frame
   runtime._apply_visual_layers(1,first,mask)
   bounded=bounded and runtime._actor_masks[1].geometry.size()<=o1.size()+1
  check(bounded,native_id+" 120 actual native freed dynamic geometry objects pruned without unbounded stale object keys")
  check(runtime._actor_masks[1].geometry.has(persistent_id) and runtime._actor_masks[1].geometry.has(reparented_id) and persistent.layers==mask and reparented.layers==mask,native_id+" original masks of actual live dynamic and reparented geometry retained")
  runtime._release_visual_layers(1)
  check(cam1.cull_mask==original_cam1 and not p1.has_meta("dungeon_visual_lease") and exact_masks(o1) and persistent.layers==5 and reparented.layers==17,native_id+" exact original actual camera and live actor geometry masks restored")
  check(cam2.cull_mask==other_mask and p2.has_meta("dungeon_visual_lease") and all_inside(p2,other_mask),native_id+" other actual local actor private view unchanged during return")
  runtime._release_visual_layers(1);runtime._release_visual_layers(2)
  check(cam2.cull_mask==original_cam2 and not p2.has_meta("dungeon_visual_lease") and exact_masks(o2) and runtime._actor_masks.is_empty() and runtime._camera_masks.is_empty(),native_id+" idempotent cleanup and other actual seat exact ordinary masks")
  persistent.queue_free();reparented.queue_free();await process_frame;await process_frame
 print("DUNGEON NATIVE VISUAL LEASE SUMMARY ",passed,"/",passed+failed)
 runtime.free();runtime=null
 for p in actors:p.queue_free()
 for c in cameras:c.queue_free()
 actors.clear();cameras.clear();await process_frame;await process_frame;quit(int(failed>0))
