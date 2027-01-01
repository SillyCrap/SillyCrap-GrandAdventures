extends SceneTree
## Isolated engine-native PackedScene pilot. Never touches game runtime or production assets.
const VERIFY=preload("res://tools/land/baked_cell_pack.gd")
var verifier=VERIFY.new()
var original:Node3D
var checks:=0
var failures:=0
var scripted:=0
var rigid:=0
var mesh_count:=0
var shape_count:=0
var building_count:=0
var door_count:=0
var loose_count:=0
var panes_count:=0
const BODY=preload("res://scripts/buildings/building_body.gd")
const DOOR=preload("res://scripts/buildings/swing_door.gd")
func _initialize():
 run.call_deferred()
func owner_tree(n:Node,p:Node):
 n.owner=p
 if n.get_script()==BODY:n.prepare_native_scene_storage()
 for c in n.get_children():owner_tree(c,p)
func check(ok:bool,label:String):
 checks+=1
 if not ok:
  failures+=1
  print("FAIL ",label)
func compare(a:Node,b:Node,path:String):
 check(a.get_class()==b.get_class() and a.name==b.name and a.get_child_count()==b.get_child_count(),path+" hierarchy")
 if a is Node3D:
  check(a.transform==b.transform,path+" transform")
 if a is GeometryInstance3D:
  check(a.custom_aabb==b.custom_aabb and a.visibility_range_begin==b.visibility_range_begin and a.visibility_range_end==b.visibility_range_end and a.cast_shadow==b.cast_shadow and a.layers==b.layers,path+" render settings")
 if a is MeshInstance3D:
  mesh_count+=1
  check(verifier._stored_equal(a.mesh,b.mesh),path+" actual mesh")
  check(verifier._stored_equal(a.material_override,b.material_override),path+" material override")
 if a is CollisionObject3D:
  check(a.collision_layer==b.collision_layer and a.collision_mask==b.collision_mask,path+" collision layers")
 if a is CollisionShape3D:
  shape_count+=1
  check(a.disabled==b.disabled and verifier._stored_equal(a.shape,b.shape),path+" exact native collision shape")
 if a.get_script()!=null:
  scripted+=1
  check(a.get_script()==b.get_script(),path+" script identity")
  if a.get_script()==BODY:
   building_count+=1
   loose_count+=a.loose.size();panes_count+=a.panes.size()
   check(verifier._stored_equal(a.loose,b.loose),path+" breakable records")
   check(verifier._stored_equal(a.springs,b.springs),path+" spring records")
   check(a.packed_pane_paths==b.packed_pane_paths,path+" native pane paths")
   check(a.packed_near_path==b.packed_near_path,path+" near mesh native path")
   check(a.packed_hides_path==b.packed_hides_path,path+" occluder native path")
  if a.get_script()==DOOR:
   door_count+=1
   check(a.size==b.size and a.rest==b.rest and a.angle==b.angle,path+" door leaf authored parameters")
   for child in b.get_children():
    if child is Area3D:
     check(child.body_entered.is_connected(b._came) and child.body_exited.is_connected(b._went),path+" native persistent signals")
 if a is RigidBody3D:rigid+=1
 for key in a.get_meta_list():
  if a.get_meta(key) is Callable or a.get_meta(key) is Node:continue
  check(b.has_meta(key) and verifier._stored_equal(a.get_meta(key),b.get_meta(key)),path+" metadata "+str(key))
 for i in mini(a.get_child_count(),b.get_child_count()):
  compare(a.get_child(i),b.get_child(i),path+"/"+str(i))
func run():
 await process_frame
 var fine=load("res://scripts/visual/how_fine.gd")
 var mobile:bool="--wall-mobile" in OS.get_cmdline_user_args()
 fine.lite=mobile;fine.handheld=1 if mobile else 0
 load("res://scripts/mats.gd").set_handheld_materials(mobile)
 var land=load("res://scripts/world/jade_land.gd")
 var lower=load("res://scripts/world/lower_slopes.gd")
 land.old=func(x:float,z:float)->float:return lower.ground_y(x,z)
 var plan=land.land()
 if plan==null:quit(2);return
 var town=load("res://scripts/world/jade_town.gd")
 var container=Node3D.new()
 var made:Dictionary={}
 var t:=Time.get_ticks_usec()
 town._wall(container,land.ground_y,made)
 var generate_ms=(Time.get_ticks_usec()-t)/1000.0
 original=made.Walls
 print("WALL GENERATE_MS ",generate_ms," children ",original.get_child_count()," total ",original.find_children("*","",true,false).size())
 for child in original.get_children():owner_tree(child,original)
 var scene=PackedScene.new()
 if scene.pack(original)!=OK:quit(2);return
 scene.set_meta("qa_wall_profile",load("res://scripts/world/native_bound_owner_review.gd").profile())
 scene.set_meta("qa_wall_height",load("res://scripts/buildings/assembly_bake.gd")._digest([plan.g.w,plan.g.d,plan.g.from,plan.g.step,plan.g.h]))
 var p="user://jade_wall_native_pilot-mobile.scn" if mobile else "user://jade_wall_native_pilot.scn"
 if ResourceSaver.save(scene,p,ResourceSaver.FLAG_COMPRESS)!=OK:quit(3);return
 var bytes=FileAccess.open(p,FileAccess.READ).get_length()
 var load_samples:Array[float]=[]
 var instantiate_samples:Array[float]=[]
 var attach_samples:Array[float]=[]
 for i in 5:
  t=Time.get_ticks_usec()
  var loaded=ResourceLoader.load(p,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  load_samples.append((Time.get_ticks_usec()-t)/1000.0)
  if loaded==null:quit(4);return
  t=Time.get_ticks_usec()
  var built=loaded.instantiate()
  instantiate_samples.append((Time.get_ticks_usec()-t)/1000.0)
  if i==0:compare(original,built,"Wall")
  t=Time.get_ticks_usec()
  root.add_child(built)
  attach_samples.append((Time.get_ticks_usec()-t)/1000.0)
  await physics_frame
  if i==0:
   var break_candidate:Node
   var door_candidate:Node
   for n in built.find_children("*","",true,false):
    if n.get_script()==BODY:
     check(n.panes.size()==n.packed_pane_paths.size(),"runtime restored pane collider references")
     check(n.packed_near_path.is_empty() if n.near==null else n.get_path_to(n.near)==n.packed_near_path,"runtime resolved native near mesh")
     check(n.packed_hides_path.is_empty() if n.hides==null else n.get_path_to(n.hides)==n.packed_hides_path,"runtime resolved native occluder")
     for id in n.panes:check(n.get_path_to(n.panes[id])==n.packed_pane_paths[id],"pane path points to exact collider")
     if not n.loose.is_empty():
      check(n.is_in_group("breakable_building"),"runtime breakable registered")
      for q in n.loose:
       if q.kind in ["wood","glass","clay"] and n.near!=null and break_candidate==null:break_candidate=n;break
    if n.get_script()==DOOR:
     check(n.is_in_group("swing_door"),"runtime swing door registered")
     if door_candidate==null:door_candidate=n
   check(break_candidate!=null,"actual wall contains breakable witness")
   check(door_candidate!=null,"actual wall contains door witness")
   if break_candidate!=null:
    for q in break_candidate.loose:
     if q.kind in ["wood","glass","clay"]:
      break_candidate.shatter(q)
      check(break_candidate.broken==1 and break_candidate.state[q.id]==1.0,"actual packed wall break action")
      print("PACKED WALL SHATTER witness=",q.kind," broken=",break_candidate.broken)
      break
   if door_candidate!=null:
    var hero:=CharacterBody3D.new()
    var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.5,1.,.5);c.shape=shape;hero.add_child(c)
    hero.position=door_candidate.to_global(Vector3(door_candidate.size.x*.5,0.,1.0))
    root.add_child(hero)
    for tick in 5:await physics_frame
    check(door_candidate._by.has(hero),"native door overlap signal actually enrolls a body")
    print("PACKED WALL DOOR overlap=",door_candidate._by.has(hero))
    hero.queue_free()
  built.queue_free()
  await process_frame
 # Actual Godot threaded ResourceLoader. No blocking get before status ready.
 var request_start:=Time.get_ticks_usec()
 var result:=ResourceLoader.load_threaded_request(p,"PackedScene",true,ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 check(result==OK,"native threaded packed resource requested")
 var ticks:=0
 var longest:=0.
 var end_ms:=Time.get_ticks_msec()+15000
 while ResourceLoader.load_threaded_get_status(p)==ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec()<end_ms:
  var frame_t:=Time.get_ticks_usec()
  await process_frame
  longest=maxf(longest,(Time.get_ticks_usec()-frame_t)/1000.)
  ticks+=1
 var status=ResourceLoader.load_threaded_get_status(p)
 var background_ready_ms:float=(Time.get_ticks_usec()-request_start)/1000.
 check(status==ResourceLoader.THREAD_LOAD_LOADED,"native background decode actually ready")
 if status==ResourceLoader.THREAD_LOAD_LOADED:
  var acquired_at:=Time.get_ticks_usec()
  var packed:=ResourceLoader.load_threaded_get(p) as PackedScene
  var acquired_ms=(Time.get_ticks_usec()-acquired_at)/1000.
  check(packed!=null,"native loaded PackedScene fetched after ready")
  if packed!=null:
   # Exercise the exact town construction entry point with a native
   # preloaded resource, rather than only calling PackedScene.instantiate.
   var stage:=Node3D.new()
   var mounted:Dictionary={}
   town._wall(stage,land.ground_y,mounted,packed)
   var loaded_tree:Node3D=mounted.Walls
   check(loaded_tree!=null and loaded_tree.get_child_count()==original.get_child_count(),"thread-loaded native hierarchy")
   compare(original,loaded_tree,"Thread-loaded Town Wall")
   stage.free()
  print("WALL BACKGROUND read_wall_ms=",background_ready_ms," ticks=",ticks," max_frame_ms=",longest," ready_get_ms=",acquired_ms)
 print("WALL PACK bytes=",bytes," load_ms=",load_samples," inst_ms=",instantiate_samples," attach_ms=",attach_samples)
 print("WALL STATIC NATIVE ",checks-failures,"/",checks," meshes=",mesh_count," collision_shapes=",shape_count," scripted_nodes=",scripted," rigid=",rigid," bodies=",building_count," doors=",door_count," loose=",loose_count," panes=",panes_count)
 container.free()
 quit(0 if failures==0 else 1)
