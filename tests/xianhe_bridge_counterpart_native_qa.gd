extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const LAND=preload("res://scripts/high_lake_landform.gd")
const REG=preload("res://scripts/world/alternate_dimension_location_registry.gd")
var scope:Node3D
var high
var scene
var good=0
var bad=0
var space:PhysicsDirectSpaceState3D
var live_before={}
var pet
func _initialize():create_timer(540.).timeout.connect(quit.bind(2));call_deferred("run")
func check(ok:bool,label:String):good+=int(ok);bad+=int(not ok);print("XIANHE ORIGINAL BRIDGE MIRROR ",("PASS " if ok else "FAIL "),label)
func run():
 seed(42)
 scope=Node3D.new();scope.name="XianheProvisionalBridgeNativeScope";root.add_child(scope);current_scene=scope
 high=load("res://scripts/high_mountain.gd").new();high.name="OriginalHighLakeSourceProvider";scope.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 live_before=root.get_node("Game").wallet_save()
 var source=load("res://scripts/story/xianhe_bridge_counterpart_review.gd") as Script
 if source==null or not source.can_instantiate():check(false,"actual original mirror source parses");await finish();return
 scene=source.new();scope.add_child(scene)
 var built:bool=scene.build_review(high)
 check(built and not scene.CAMPAIGN_MOUNT_READY and root.get_node_or_null("Main")==null,"actual copied original source with no live Main, candidate only")
 if not built:await finish();return
 await frames(12);space=scope.get_world_3d().direct_space_state
 print("XIANHE ORIGINAL COPIED SOURCE cells ",scene.source_cell_count," scatter ",scene.source_scatter_count," deck bodies ",scene.deck_bodies.size()," support bodies ",scene.support_bodies.size()," inverted bridge original meshes ",scene.copied_echo_count," reverse water original meshes ",scene.water_count)
 check(scene.source_cell_count>=15 and scene.source_scatter_count>=100 and scene.ground.get_child_count()==scene.source_cell_count,"actual original baked collision triangle cells and authored scatter, no fake terrain")
 check(scene.crossing.get_meta("stone_span_m")==40. and scene.crossing.get_meta("open_water_arches")==3 and scene.crossing.get_meta("walkway_width")==4.74 and scene.crossing.get_meta("horizontal_bend_m")==7.0,"actual original curved stone crossing geometry, authentic span/three arches/walkway")
 check(scene.shops.get_meta("priced_counter_count")==12 and scene.shops.find_children("*","MeshInstance3D",true,false).size()>12 and scene.rail.get_meta("open_trestle_braced_bays")>0 and scene.rail.shuttle==null,"original market/rail geometry preserved but no playable transport/merchant or quest")
 check(scene.water_count>=3 and scene.decorative_echo.find_children("*","CollisionObject3D",true,false).is_empty() and scene.copied_echo_count>=3,"real copied water with reversed dimensional flow and actual inverted original bridge mesh-only echo")
 var before:Vector3=scene.decorative_echo.position;await frames(40)
 check(scene.decorative_echo.position.distance_to(before)>.01,"actual dynamic source echo levitates, no false body")
 var layers=true
 for n in scene.find_children("*","GeometryInstance3D",true,false):layers=layers and n.layers==scene.REVIEW_RENDER
 for n in scene.find_children("*","Light3D",true,false):layers=layers and n.light_cull_mask==scene.REVIEW_RENDER
 check(layers,"all copied source visual geometry and lights exclusively review renderer layer")
 check(scene.find_children("*","Campfire",true,false).is_empty() and REG.site_for("bridge").get("return_fire")=="" and REG.site_for("bridge").get("checkpoint_site")=="","no checkpoint, registered return, public site enrollment or ordinary world")
 var original_source=PhysicsRayQueryParameters3D.create(scene.SOURCE_ORIGIN+Vector3.UP*2.,scene.SOURCE_ORIGIN-Vector3.UP*5.,1)
 check(space.intersect_ray(original_source).is_empty(),"authentic counterpart rebased; original ordinary real-world coordinates physically empty in this detached world")
 var valid=0;var total=0
 for z in range(-827,-806):
  var center:Vector3=scene.deck_at(float(z))
  for dx:float in [-1.5,-.75,0.,.75,1.5]:
   total+=1
   var f:Dictionary=scene.native_deck_floor(center+Vector3.RIGHT*dx)
   if not f.is_empty():valid+=1
 print("XIANHE ACTUAL NATIVE DECK CORE ",valid,"/",total)
 check(valid==total,"actual 20m source native bridge combat corridor dry floor from genuine stone deck")
 var boundary_count=0
 for z:float in [-826.,-820.,-814.,-808.]:
  var at:Vector3=scene.deck_at(z)+Vector3.UP*2.0
  for side:float in [-1.,1.]:
   var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at+Vector3.RIGHT*side*4.,1))
   if not hit.is_empty() and hit.collider==scene.arena_boundary:boundary_count+=1
 for z:float in [-829.,-805.]:
  var at:Vector3=scene.deck_at(z)+Vector3.UP*2.
  var direct=Vector3.FORWARD if z<-817. else Vector3.BACK
  var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at-direct*1.1,at+direct*1.1,1))
  if not hit.is_empty() and hit.collider==scene.arena_boundary:boundary_count+=1
 print("XIANHE NATIVE MATCHED MEMBRANE ",boundary_count,"/10 shapes ",scene.membrane_count)
 check(boundary_count==10 and scene.membrane_count==scene.arena_boundary.find_children("*","CollisionShape3D",true,false).size(),"actual visible dimension membrane physically contains bridge's side and end review bounds")
 for mark in scene.entry_pads:
  var f:Dictionary=scene.native_deck_floor(mark.global_position)
  check(not f.is_empty(),"native candidate review pad actual deck floor "+str(mark.global_position))
 for who in ["stiffles","larry"]:
  pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;scope.add_child(pet)
  var f:Dictionary=scene.native_deck_floor(scene.entry_pads[0].global_position)
  if f.is_empty():check(false,who+" no initial review support");await finish();return
  pet.global_position=f.position+Vector3.UP*.12;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO};await frames(18)
  check(pet.is_on_floor(),who+" genuine original controllable Pet on actual copied stone")
  var fits=true
  var excluded:Array[RID]=[pet.get_rid()]
  for mark in scene.entry_pads:
   var hit:Dictionary=scene.native_deck_floor(mark.global_position,excluded)
   if hit.is_empty():fits=false;continue
   var q=PhysicsShapeQueryParameters3D.new();q.shape=pet.col.shape;q.collision_mask=pet.collision_mask;q.exclude=[pet.get_rid()];q.transform=Transform3D(Basis.IDENTITY,hit.position+pet.col.position+Vector3.UP*.05)
   if not space.intersect_shape(q,1).is_empty():fits=false
  check(fits,who+" all five actual native review pads fit real current native body")
  var route:Array=[]
  for z in range(-827,-806,2):route.append(scene.deck_at(float(z)))
  check(await walk(pet,route),who+" continuous real mapped walk through original 20m bridge reserve")
  route.reverse();check(await walk(pet,route),who+" continuous real mapped native return inside copied bridge")
  pet.queue_free();pet=null;await frames(5)
 # Genuine original crane *rest* bounds only, not flight/combat proof.
 var actor=load("res://assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/rig/shadow_wing_crane_xianhe_motion.gltf").instantiate()
 var box:AABB=load("res://scripts/world/niu_hu_site_survey.gd")._bounds(actor,Transform3D.IDENTITY)
 actor.free()
 var clear=0;var all=0
 for mark in scene.flight_points:
  for y:float in [1.2,1.75,2.3]:
   var q=PhysicsShapeQueryParameters3D.new();var b=BoxShape3D.new();b.size=box.size+Vector3(.25,.15,.25);q.shape=b;q.collision_mask=1;q.transform=Transform3D(Basis.IDENTITY,mark.global_position+Vector3.UP*y+box.get_center());all+=1
   if space.intersect_shape(q,1).is_empty():clear+=1
 print("XIANHE ACTUAL NATIVE FLIGHT REST ENVELOPE ",clear,"/",all," original ",box)
 check(clear==all,"original crane rest-envelope native clearance through candidate flight corridor; dynamic source flight remains separate")
 check(root.get_node("Game").wallet_save()==live_before and root.get_node_or_null("Main")==null,"actual live wallet, checkpoints and campaign unchanged")
 await finish()

func frames(n:int):
 for i in n:await physics_frame
func walk(p,route:Array)->bool:
 var excluded:Array[RID]=[p.get_rid()]
 for a:Vector3 in route:
  var f:Dictionary=scene.native_deck_floor(a,excluded)
  if f.is_empty():return false
  var reached=false
  for i in 480:
   var d=(f.position-p.global_position).slide(Vector3.UP)
   if d.length()<.25 and p.is_on_floor() and absf(f.position.y-p.global_position.y)<.18:
    reached=true;break
   if p.fainted or p.death_active or p.global_position.y<-.5:return false
   p.forced={"move":d.normalized()*clampf(d.length()*.64,.16,.68)}
   await physics_frame
  if not reached:print("XIANHE BRIDGE NATIVE WALK STALL ",p.who," ",p.global_position," -> ",f.position);return false
 p.forced={"move":Vector3.ZERO};return true
func finish():
 print("XIANHE ORIGINAL BRIDGE MIRROR SUMMARY ",good,"/",good+bad)
 if is_instance_valid(scope):scope.queue_free()
 scope=null;scene=null;high=null;space=null;pet=null
 _finish_exit.call_deferred(int(bad>0))
func _finish_exit(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(status)
