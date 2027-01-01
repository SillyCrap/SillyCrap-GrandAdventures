extends SceneTree
## Actual original non-proxy Jade town houses authored into one native scene pack.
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
 if a is Label3D:
  check(a.text==b.text and a.font_size==b.font_size and a.outline_size==b.outline_size and a.pixel_size==b.pixel_size and a.modulate==b.modulate and a.outline_modulate==b.outline_modulate,path+" label appearance")
 if a is Light3D:
  check(a.light_color==b.light_color and a.light_energy==b.light_energy and a.shadow_enabled==b.shadow_enabled and a.light_cull_mask==b.light_cull_mask,path+" light settings")
 if a is OmniLight3D:
  check(a.omni_range==b.omni_range and a.omni_attenuation==b.omni_attenuation,path+" point light range")
 if a is OccluderInstance3D:
  check(verifier._stored_equal(a.occluder,b.occluder),path+" exact occluder")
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

const TARGETS:Array[String]=["GoldenHall","PeachPagoda","TravellersGuild","TownHall","NoodleShop","Bakery","GateHouse","BootShop"]
func run():
 await process_frame
 var fine=load("res://scripts/visual/how_fine.gd")
 var mobile:bool="--house-mobile" in OS.get_cmdline_user_args()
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
 var packs:Dictionary={}
 for h in town.HOUSES:
  if h[0] in town.STREAM_HOUSES:continue
  if not "--all-native-houses" in OS.get_cmdline_user_args() and not h[0] in TARGETS:continue
  var t:=Time.get_ticks_usec()
  town._house(container,land.ground_y,{},made,h)
  var house:Node3D=made[h[0]]
  var unknown:=false
  for n in [house]+house.find_children("*","Node",true,false):
   if n.get_script()!=null and n.get_script()!=BODY and n.get_script()!=DOOR:
    print("HOUSE UNSUPPORTED SCRIPT ",h[0]," ",n.get_script().resource_path);unknown=true
  if unknown:continue
  print("HOUSE ORIGINAL ",h[0]," ms=",(Time.get_ticks_usec()-t)/1000.," nodes=",house.find_children("*","",true,false).size())
  for child in house.get_children():owner_tree(child,house)
  var scene:=PackedScene.new()
  if scene.pack(house)!=OK:quit(3);return
  packs[h[0]]=scene
 if packs.is_empty():quit(3);return
 var resource:=Resource.new()
 resource.set_meta("qa_houses",packs)
 resource.set_meta("qa_wall_profile",load("res://scripts/world/native_bound_owner_review.gd").profile())
 resource.set_meta("qa_wall_height",load("res://scripts/buildings/assembly_bake.gd")._digest([plan.g.w,plan.g.d,plan.g.from,plan.g.step,plan.g.h]))
 var path:="user://jade_houses_native_pilot-mobile.res" if mobile else "user://jade_houses_native_pilot.res"
 if ResourceSaver.save(resource,path,ResourceSaver.FLAG_COMPRESS)!=OK:quit(3);return
 var t:=Time.get_ticks_usec()
 if ResourceLoader.load_threaded_request(path,"Resource",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:quit(4);return
 var long:=0.
 while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
  var before:=Time.get_ticks_usec();await process_frame;long=maxf(long,(Time.get_ticks_usec()-before)/1000.)
 if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_LOADED:quit(4);return
 var loaded:Resource=ResourceLoader.load_threaded_get(path);var entries:Dictionary=loaded.get_meta("qa_houses",{})
 check(entries.keys()==packs.keys(),"exact packed identifiers")
 print("HOUSE BUNDLE ready_ms=",(Time.get_ticks_usec()-t)/1000.," max_background_frame_ms=",long," bytes=",FileAccess.open(path,FileAccess.READ).get_length())
 for id in entries:
  var before:=Time.get_ticks_usec()
  var house:Node3D=entries[id].instantiate()
  var inst:float=(Time.get_ticks_usec()-before)/1000.
  compare(made[id],house,id)
  before=Time.get_ticks_usec()
  root.add_child(house)
  var attach:float=(Time.get_ticks_usec()-before)/1000.
  await physics_frame
  for n in house.find_children("*","",true,false):
   if n.get_script()==BODY:
    check(n.panes.size()==n.packed_pane_paths.size(),id+" actual restored pane references")
    if not n.loose.is_empty():check(n.is_in_group("breakable_building"),id+" actual registered breakable")
   elif n.get_script()==DOOR:check(n.is_in_group("swing_door"),id+" actual registered swing door")
  print("HOUSE NATIVE ",id," instantiate_ms=",inst," attach_ms=",attach)
  house.queue_free();await process_frame
 print("HOUSE BUNDLE RESULT ",checks-failures,"/",checks," houses=",entries.keys()," meshes=",mesh_count," shapes=",shape_count," bodies=",building_count," doors=",door_count)
 container.free();quit(0 if failures==0 else 1)
