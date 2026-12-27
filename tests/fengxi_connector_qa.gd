extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
var SURVEY
var good:=0
var bad:=0
var space:PhysicsDirectSpaceState3D
const ROUTE_XZ := [
 Vector2(85.5,-336.75),
 Vector2(86.25,-336.75),
 Vector2(87,-336),
 Vector2(87.75,-336),
 Vector2(88.5,-336),
 Vector2(89.25,-336),
 Vector2(90,-336),
 Vector2(90.75,-336),
 Vector2(91.5,-336),
 Vector2(92.25,-336),
 Vector2(93,-336),
 Vector2(93.75,-336),
 Vector2(94.5,-336),
 Vector2(95.25,-336),
 Vector2(96,-336),
 Vector2(96.75,-336),
 Vector2(97.5,-335.25),
 Vector2(98.25,-335.25),
 Vector2(99,-335.25),
 Vector2(99.75,-335.25),
 Vector2(100.5,-335.25),
 Vector2(101.25,-335.25),
 Vector2(102,-335.25),
 Vector2(102.75,-336),
 Vector2(103.5,-336.75),
 Vector2(103.5,-337.5),
 Vector2(104.25,-338.25),
 Vector2(105,-339),
 Vector2(105,-339.75),
 Vector2(105,-340.5),
 Vector2(105.75,-341.25),
 Vector2(106.5,-342),
 Vector2(107.25,-342.75),
 Vector2(108,-343.5),
 Vector2(108,-344.25),
 Vector2(108,-345),
 Vector2(108,-345.75),
 Vector2(108,-346.5),
 Vector2(108,-347.25),
 Vector2(108,-348),
 Vector2(108,-348.75),
 Vector2(108,-349.5),
 Vector2(108,-350.25),
 Vector2(108,-351),
 Vector2(108,-351.75),
 Vector2(108,-352.5),
 Vector2(108,-353.25),
 Vector2(108,-354),
 Vector2(108,-354.75),
 Vector2(108,-355.5),
 Vector2(108,-356.25),
 Vector2(108,-357),
 Vector2(108,-357.75),
 Vector2(108,-358.5),
 Vector2(108,-359.25),
 Vector2(108,-360),
 Vector2(108,-360.75),
 Vector2(107.25,-361.5),
 Vector2(106.5,-362.25),
 Vector2(106.5,-363),
 Vector2(106.5,-363.75),
 Vector2(106.5,-364.5),
 Vector2(106.5,-365.25),
 Vector2(106.5,-366),
 Vector2(106.5,-366.75),
 Vector2(107.25,-367.5),
 Vector2(108,-368.25),
 Vector2(108.75,-369),
 Vector2(109.5,-369.75),
 Vector2(110.25,-370.5),
 Vector2(111,-371.25),
 Vector2(111.75,-372),
 Vector2(111.75,-372.75),
 Vector2(111.75,-373.5),
 Vector2(112.5,-374.25),
 Vector2(113.25,-375),
 Vector2(114,-375.75),
 Vector2(114.75,-375.75),
 Vector2(115.5,-375.75),
 Vector2(116.25,-376.5),
 Vector2(117,-377.25),
 Vector2(117.75,-378),
 Vector2(118.5,-378),
 Vector2(119.25,-377.25),
 Vector2(119.25,-376.5),
 Vector2(119.25,-375.75),
 Vector2(120,-375),
 Vector2(120.75,-374.25),
 Vector2(121.5,-373.5),
 Vector2(122.25,-372.75),
 Vector2(123,-372),
 Vector2(123,-371.25),
 Vector2(123.75,-370.5),
 Vector2(124.5,-369.75),
 Vector2(125.25,-369.75),
 Vector2(126,-369.75),
 Vector2(126.75,-369.75),
 Vector2(127.5,-369),
 Vector2(128.25,-368.25),
]
const BOUNDS=Rect2(-20,-480,235,242)
var level
var city
var high
var chart
func _initialize():
 create_timer(1800.).timeout.connect(quit.bind(2))
 run.call_deferred()
func check(ok:bool,label:String)->bool:
 good+=int(ok);bad+=int(not ok);print("FENGXI SITE ","PASS " if ok else "FAIL ",label);return ok
func run():
 SURVEY=load("res://scripts/world/lanterncity_capture_site_survey.gd")
 seed(42)
 level=load("res://scripts/level.gd").new();root.add_child(level)
 high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";level.high=high;level.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 var land=Node3D.new();land.name="Land";high.add_child(land);var body=StaticBody3D.new();body.name="Ground";land.add_child(body);body.add_to_group("land")
 var it=high.rock.land();var count=0
 for q in high.rock.cells:
  var a:AABB=q[0].get_aabb()
  if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(BOUNDS):continue
  SKIN.show(land,body,q,it.skin(),SKIN.CELL*high.rock.step);count+=1
 var things=DRESS.make_things(it,land)
 for k in DRESS.chosen(it):
  if k.get("near",false) or not high.rock.strewn.has(k.name):continue
  var paint=DRESS.material(it,k)
  for q in high.rock.strewn[k.name]:
   if not q[2].any(func(row):return BOUNDS.grow(12).has_point(Vector2(row[0].origin.x,row[0].origin.z))):continue
   DRESS.put_batch(it,land,things,k,q,paint)
 print("MOUNT ",count," cells ",things.list.size()," scatter")
 city=load("res://scripts/snow_city.gd").new().build(high);high.add_child(city)
 high._cairns()
 load("res://scripts/visual/strata.gd").mountain(high)
 load("res://scripts/pirate_cat_docks.gd").install(level,high)
 var boss=load("res://scripts/npc.gd").new()
 level.add_child(load("res://scripts/chick_camp.gd").new().build(high,boss));boss.free()
 chart=load("res://scripts/exploration_map.gd").new();chart.register_landmarks(level)
 for node in level.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(level,["three_lantern_city","pirate_docks","chick_camp"])
 var box=SURVEY.measure_model()
 print("CONTRACT ",SURVEY.source_contract()," VALID ",SURVEY.valid_level(level,chart)," MODEL ",box," R ",SURVEY.radius_for(box))
 print("FIRE ",SURVEY.inspect_public_approach(level,chart))
 var vis=SURVEY.visual_sources(level)
 var grove:Dictionary=SURVEY.MONK.visual_sources(level)
 check(grove.ok and grove.pine_count==1383 and grove.rest_counts.bamboo==129 and grove.rest_counts.rocks_b==72,"updated actual Monk source retained 1715 authored plants and rocks")
 if grove.ok:vis.rows.append_array(grove.rows.slice(0,grove.rows.size()-grove.baked_count))
 for prop in high.find_children("*","MeshInstance3D",true,false):
  if city.is_ancestor_of(prop) or land.is_ancestor_of(prop) or not prop.is_visible_in_tree() or prop.mesh==null:continue
  SURVEY.MONK._visual_add(vis.rows,prop.global_transform,prop.mesh)
 for branch in level.get_children():
  if branch==high:continue
  for prop in branch.find_children("*","MeshInstance3D",true,false):
   if prop.is_visible_in_tree() and prop.mesh!=null:SURVEY.MONK._visual_add(vis.rows,prop.global_transform,prop.mesh)
 grove.clear()
 print("VIS ",vis.get("baked_count")," ",vis.get("city_mesh_count"))
 check(SURVEY.source_contract(),"owner direct Fengxi mapping, separate Tarot 19 and lower Lantern Town")
 check(box.size.x>.9 and box.size.y>1.3 and box.size.z>1.9 and SURVEY.radius_for(box)>1.7,"actual detached authentic native model "+str(box))
 check(SURVEY.valid_level(level,chart),"actual resident Three Lantern City owner and authored high floor")
 var fake:=Node3D.new()
 check(not SURVEY.inspect_pocket(fake,chart,Vector2(87,-293),box,vis).placement_ready,"fake/unmounted owner fails closed");fake.free()
 var game=root.get_node("Game")
 var wallet=game.wallet_save();var cards=game.tarot_save();var before=[]
 for slot in range(1,6):before.append(game.checkpoint_for(slot))
 var ret:Dictionary=SURVEY.inspect_public_approach(level,chart)
 check(ret.approach_ready and not ret.return_ready and not ret.portal_ready,"five original native city public pads, no new return authority")
 if not ret.approach_ready:finish();return
 check(vis.ok and vis.baked_count>1000 and vis.city_mesh_count>2000 and vis.courtyard_count>10,"native baked prop inventory, city mesh and exact courtyard pine source replay "+str([vis.get("baked_count"),vis.get("city_mesh_count"),vis.get("courtyard_count")]))
 if not vis.ok:finish();return
 var nominee:Dictionary=SURVEY.inspect_prepared(level,chart)
 print("FENGXI SITE NOMINATED ",nominee)
 check(nominee.placement_ready and not nominee.portal_ready and not nominee.capture_ready and not nominee.return_ready and nominee.public_approach.approach_ready,"native southern review pocket, no portal/capture/return admission")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(87,-339),box,vis).placement_ready,"existing public fire and plaza protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(121,-335),box,vis).placement_ready,"east gate market street protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(150,-335),box,vis).placement_ready,"native highway and freight dogleg protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(163,-335),box,vis).placement_ready,"pirate freight access protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(-23,-423),box,vis).placement_ready,"Monk sanctuary outside separate city shoulder")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(58,-441),box,vis).placement_ready,"real Cheeks training-camp approach protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(87,-293),AABB(),vis).placement_ready,"missing authentic model fails closed")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(87,-293),box,{}).placement_ready,"missing visual source fails closed")
 var empty_coverage:Dictionary=vis.duplicate();empty_coverage.resident={}
 check(not SURVEY.inspect_pocket(level,chart,SURVEY.PREPARED_POINT,box,empty_coverage).placement_ready,"cold/nonresident actual baked scatter fails closed")
 empty_coverage.clear()
 check(game.wallet_save()==wallet and game.tarot_save()==cards,"survey grants no wallet or Tarot progress")
 var after=[]
 for slot in range(1,6):after.append(game.checkpoint_for(slot))
 check(before==after,"survey does not mutate checkpoints")
 if not nominee.placement_ready:finish();return
 # Preserve the prior independent southern pocket only as diagnostic.
 # The real connected eastern alternative has its own explicit helper.
 var alternate:Dictionary=SURVEY.inspect_eastern_review(level,chart)
 print("FENGXI ALTERNATE ",alternate)
 check(alternate.placement_ready and alternate.public_approach.approach_ready and not alternate.return_ready and not alternate.portal_ready and not alternate.capture_ready,"genuine eastern outer-city envelope; no admission")
 if not alternate.placement_ready:finish();return
 # Exact native graph path sampled in development, not new geometry,
 # handholding or gameplay routing. Recompute every floor and verify
 # every vertex/edge against the current production physical world.
 var path:=PackedVector3Array()
 var clear:=true
 for p:Vector2 in ROUTE_XZ:
  var h:Dictionary=SURVEY.floor_at(level,p)
  if h.is_empty() or h.normal.y<cos(deg_to_rad(50.)) or absf(h.position.y-high.land_face_y(p.x,p.y))>1.1:
   clear=false;print("NATIVE VERTEX FLOOR BLOCKED ",p);break
  if not vertex_ok(h.position,vis):clear=false;print("NATIVE VERTEX CLEARANCE BLOCKED ",p);break
  path.append(h.position)
 check(clear and path.size()==ROUTE_XZ.size(),"all exact native discovered route vertices standable and clear")
 var blocked_edges:=0;var meters:=0.
 for i in path.size()-1:
  meters+=path[i].distance_to(path[i+1])
  if not edge_ok(path[i],path[i+1],vis):blocked_edges+=1;print("EDGE BLOCKED ",path[i]," -> ",path[i+1])
 check(blocked_edges==0 and path.size()==ROUTE_XZ.size(),"all exact native route edge quarters source geometry/clearance")
 var pad:Vector3=ret.pads[2]
 check(path.size()>2 and path[0].distance_to(pad-Vector3.UP)<1.1 and path[-1].distance_to(alternate.at)<1.1,"route reconnects original third public pad to actual eastern pocket")
 print("FENGXI EAST METERS ",meters," points ",path.size()," edge quarter checks ",(path.size()-1)*3)
 if clear and blocked_edges==0 and path.size()==ROUTE_XZ.size():
  for who in ["stiffles","larry"]:
   var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=pad;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   print("PET ",who," BOX ",pet.col.shape.size," height ",pet.body_h)
   var resets:Array[int]=[0];pet.respawned.connect(func():resets[0]+=1)
   for i in 30:await physics_frame
   var ok=await walk(pet,path)
   check(ok and Vector2(pet.global_position.x,pet.global_position.z).distance_to(Vector2(alternate.at.x,alternate.at.z))<.8,who+" walks continuously from existing city pad to alternative")
   if ok:
    var back:=path.duplicate();back.reverse()
    check(await walk(pet,back) and Vector2(pet.global_position.x,pet.global_position.z).distance_to(Vector2(pad.x,pad.z))<.8,who+" continuously walks back to existing city pad")
   check(resets[0]==0,who+" no respawn")
   pet.queue_free();await process_frame
 check(game.wallet_save()==wallet and game.tarot_save()==cards,"actual walking grants no wallet or Tarot progress")
 edge_cache.clear();vis.clear()
 check(get_nodes_in_group("dimension_capture").is_empty() and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture or portal instantiated")
 finish()

var edge_cache={}
func vertex_ok(standing:Vector3,vis:Dictionary)->bool:
 var shape:=CapsuleShape3D.new();shape.radius=.52;shape.height=1.65
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=shape;probe.collision_mask=1|8|(1<<22)
 probe.transform=Transform3D(Basis.IDENTITY,standing+Vector3.UP*1.12)
 if not space.intersect_shape(probe,1).is_empty():return false
 var envelope:=AABB(standing+Vector3(-.55,.15,-.55),Vector3(1.1,1.7,1.1))
 return not SURVEY.MONK.visually_blocked(vis.rows,envelope,edge_cache)

func edge_ok(a:Vector3,b:Vector3,vis:Dictionary)->bool:
 var shape:=CapsuleShape3D.new();shape.radius=.52;shape.height=1.65
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=shape;probe.collision_mask=1|8|(1<<22)
 for f:float in [.25,.5,.75]:
  var p:=a.lerp(b,f)
  var h:Dictionary=SURVEY.floor_at(level,Vector2(p.x,p.z),p.y)
  if h.is_empty() or h.normal.y<cos(deg_to_rad(50.)) or absf(h.position.y-p.y)>.45:return false
  probe.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.12)
  if not space.intersect_shape(probe,1).is_empty():return false
  var envelope:=AABB(h.position+Vector3(-.55,.15,-.55),Vector3(1.1,1.7,1.1))
  if SURVEY.MONK.visually_blocked(vis.rows,envelope,edge_cache):return false
 return true

func walk(pet,path:PackedVector3Array)->bool:
 var i:=0;var stalled:=0;var best:=INF
 for tick in 20000:
  if i>=path.size():pet.forced={"move":Vector3.ZERO};return true
  var gap:Vector3=path[i]-pet.global_position
  var horizontal:=Vector2(gap.x,gap.z).length()
  if horizontal<.38:
   if absf(gap.y)>.9:
    # A native box on a real slope rests at the highest support under
    # its footprint; center ray height alone can differ while downhill.
    # Accept only actual grounded, normal-walkable native support.
    if not actual_slope_support(pet,path[i]):
     print("FENGXI SITE wrong height ",pet.global_position," expected ",path[i]," grounded ",pet.is_on_floor()," normal ",pet.get_floor_normal())
     return false
   i+=1;stalled=0;best=INF;continue
  if horizontal<best-.02:best=horizontal;stalled=0
  else:stalled+=1
  if stalled>100:print("FENGXI SITE stuck ",pet.global_position," target ",path[i]);return false
  pet.forced={"move":Vector3(gap.x,0,gap.z).normalized()*.65}
  await physics_frame
 return false

func actual_slope_support(pet,target:Vector3)->bool:
 if not pet.is_on_floor() or pet.get_floor_normal().y<cos(deg_to_rad(50.)) or absf(pet.global_position.y-target.y)>1.45:return false
 var p:Vector3=pet.global_position
 var half:float=pet.col.shape.size.x*.5
 var top:float=-INF
 var center:float=-INF
 var ok:=false
 for offset:Vector2 in [Vector2.ZERO,Vector2(-half,-half),Vector2(half,-half),Vector2(-half,half),Vector2(half,half),Vector2(half,0),Vector2(-half,0),Vector2(0,half),Vector2(0,-half)]:
  var q:=p+Vector3(offset.x,0,offset.y)
  var h:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.18,q-Vector3.UP*1.7,1,[pet.get_rid()]))
  if h.is_empty() or not level.is_ancestor_of(h.collider):continue
  top=maxf(top,h.position.y)
  if offset==Vector2.ZERO:center=h.position.y
  if h.normal.y>=cos(deg_to_rad(50.)):ok=true
 var fits:=ok and is_finite(center) and is_finite(top) and absf(p.y-top)<.38 and absf(p.y-center)<1.1
 if not fits:print("SLOPE SUPPORT FAIL top ",top," center ",center," position ",p," target ",target)
 return fits

func finish():
 print("FENGXI SITE SUMMARY ",good,"/",good+bad)
 level.queue_free()
 for i in 10:await process_frame
 level=null;high=null;city=null;chart=null;space=null
 for i in 5:await physics_frame
 for i in 10:await process_frame
 quit(1 if bad else 0)
