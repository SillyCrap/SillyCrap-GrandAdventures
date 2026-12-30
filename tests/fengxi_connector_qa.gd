extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
var SURVEY
var good:=0
var bad:=0
var space:PhysicsDirectSpaceState3D
## The way there on foot: out at the East Gate and round the foot of the wall. If the city's changed and it won't do any more: `-- find` looks for another and prints it.
## (fengxi_actual_local_campaign_qa.gd walks it as well.)
const ROUTE_XZ := [
 Vector2(85.75,-349.25),Vector2(86.5,-349.25),Vector2(87.25,-349.25),Vector2(88.0,-349.25),Vector2(88.75,-349.25),Vector2(89.5,-349.25),Vector2(90.25,-349.25),Vector2(91.0,-349.25),Vector2(91.75,-349.25),Vector2(92.5,-349.25),
 Vector2(93.25,-349.25),Vector2(94.0,-349.25),Vector2(94.75,-349.25),Vector2(95.5,-349.25),Vector2(96.25,-348.5),Vector2(97.0,-347.75),Vector2(97.75,-347.75),Vector2(98.5,-347.75),Vector2(99.25,-347.75),Vector2(100.0,-347.75),
 Vector2(100.75,-347.75),Vector2(101.5,-347.75),Vector2(102.25,-348.5),Vector2(103.0,-349.25),Vector2(103.75,-350.0),Vector2(104.5,-350.0),Vector2(105.25,-350.0),Vector2(106.0,-350.75),Vector2(106.75,-351.5),Vector2(107.5,-352.25),
 Vector2(108.25,-353.0),Vector2(109.0,-353.75),Vector2(109.75,-354.5),Vector2(110.5,-355.25),Vector2(111.25,-356.0),Vector2(112.0,-356.75),Vector2(112.75,-357.5),Vector2(113.5,-357.5),Vector2(114.25,-357.5),Vector2(115.0,-357.5),
 Vector2(115.75,-357.5),Vector2(116.5,-357.5),Vector2(117.25,-358.25),Vector2(118.0,-359.0),Vector2(118.75,-359.75),Vector2(119.5,-360.5),Vector2(120.25,-361.25),Vector2(121.0,-362.0),Vector2(121.75,-362.75),Vector2(122.5,-362.75),
 Vector2(123.25,-362.75),Vector2(124.0,-363.5),Vector2(124.75,-363.5),Vector2(125.5,-364.25),Vector2(126.25,-364.25),Vector2(126.25,-365.0),Vector2(126.25,-365.75),Vector2(126.25,-366.5),Vector2(127.0,-367.25),Vector2(127.75,-368.0)]
const STEP:=.32                     # what's lower than that you step over: a slope, the edge of a paving stone
const STRIDE:=.75
const LOOK_IN:=Rect2(82,-374,66,46)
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
 city=load("res://scripts/world/city_place.gd").new().prepare(high,{});high.add_child(city)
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
 check(grove.ok and grove.pine_count>1300 and grove.rest_counts.bamboo>100 and grove.rest_counts.rocks_b>55,"actual Monk source keeps its plants and rocks "+str([grove.get("pine_count"),grove.get("rest_counts")]))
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
 check(vis.ok and vis.baked_count>1000 and vis.city_mesh_count>250 and vis.city_land_count>10,"native baked prop inventory, city mesh and the city's own trees and rocks replay "+str([vis.get("baked_count"),vis.get("city_mesh_count"),vis.get("city_land_count")]))
 if not vis.ok:finish();return
 var nominee:Dictionary=SURVEY.inspect_prepared(level,chart)
 print("FENGXI SITE NOMINATED ",nominee)
 check(nominee.placement_ready and not nominee.portal_ready and not nominee.capture_ready and not nominee.return_ready and nominee.public_approach.approach_ready,"native review pocket, no portal/capture/return admission")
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
 # The route is found on the real physical world (every vertex and edge
 # checked for floor, slope and clearance), so it survives the city being changed.
 var pad:Vector3=ret.pads[2]
 var path:=PackedVector3Array()
 if ROUTE_XZ.is_empty() or "find" in OS.get_cmdline_user_args():
  path=find_way(pad-Vector3.UP,alternate.at,vis)
  print("ROUTE ",Array(path).map(func(q):return Vector2(q.x,q.z)))
 else:
  for p:Vector2 in ROUTE_XZ:
   var h:Dictionary=under_the_roofs(level,p)
   if h.is_empty() or h.normal.y<cos(deg_to_rad(50.)) or not vertex_ok(h.position,vis):print("NATIVE VERTEX BLOCKED ",p);path.clear();break
   path.append(h.position)
 var clear:bool=path.size()>2
 for p:Vector3 in path:
  if absf(p.y-high.land_face_y(p.x,p.z))>1.1:clear=false;print("NATIVE VERTEX OFF THE GROUND ",p);break
 check(clear,"a native route from the city pad to the pocket, standable and clear at every vertex")
 var blocked_edges:=0;var meters:=0.
 for i in path.size()-1:
  meters+=path[i].distance_to(path[i+1])
  if not edge_ok(path[i],path[i+1],vis):blocked_edges+=1;print("EDGE BLOCKED ",path[i]," -> ",path[i+1])
 check(blocked_edges==0 and clear,"all native route edge quarters source geometry/clearance")
 check(path.size()>2 and path[0].distance_to(pad-Vector3.UP)<1.1 and path[-1].distance_to(alternate.at)<1.1,"route reconnects original third public pad to actual eastern pocket")
 print("FENGXI EAST METERS ",meters," points ",path.size()," edge quarter checks ",(path.size()-1)*3)
 if clear and blocked_edges==0:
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

## The floor you walk on there, also in a gate's passage: the ray starts 2.1 m above the ground, not above the roof.
static func under_the_roofs(world,p:Vector2)->Dictionary:return load("res://scripts/world/lanterncity_capture_site_survey.gd").floor_at(world,p,world.high.land_face_y(p.x,p.y)-1.9)

## A* over the real floor. [from] and [to] are where feet stand.
func find_way(from:Vector3,to:Vector3,vis:Dictionary)->PackedVector3Array:
 var cell:=func(p:Vector3)->Vector2i:return Vector2i(roundi((p.x-LOOK_IN.position.x)/STRIDE),roundi((p.z-LOOK_IN.position.y)/STRIDE))
 var start:Vector2i=cell.call(from);var goal:Vector2i=cell.call(to);var floors:={};var cost:={start:0.};var came:={};var open:=[[0.,start]];var done:={}
 var stand:=func(c:Vector2i)->Vector3:
  if not floors.has(c):
   var h:Dictionary=under_the_roofs(level,LOOK_IN.position+Vector2(c)*STRIDE)
   floors[c]=h.position if not h.is_empty() and h.normal.y>=cos(deg_to_rad(46.)) and vertex_ok(h.position,vis) else Vector3.INF
  return floors[c]
 while not open.is_empty():
  var best:=0
  for i in open.size():
   if open[i][0]<open[best][0]:best=i
  var at:Vector2i=open[best][1];open.remove_at(best)
  if done.has(at):continue
  done[at]=true
  if at==goal:
   var out:=PackedVector3Array()
   while true:
    out.append(floors[at])
    if at==start:break
    at=came[at]
   out.reverse();return out
  for dx in [-1,0,1]:
   for dz in [-1,0,1]:
    var next:=at+Vector2i(dx,dz)
    if next==at or done.has(next) or not LOOK_IN.has_point(LOOK_IN.position+Vector2(next)*STRIDE):continue
    var a:Vector3=stand.call(at);var b:Vector3=stand.call(next)
    if a==Vector3.INF or b==Vector3.INF or absf(a.y-b.y)>.62:continue
    var far:float=cost[at]+a.distance_to(b)
    if far>=cost.get(next,INF) or not edge_ok(a,b,vis):continue
    cost[next]=far;came[next]=at;open.append([far+Vector2(next-goal).length()*STRIDE,next])
 print("NO WAY from ",from," to ",to,": looked at ",done.size()," places, start ",floors.get(start)," goal ",floors.get(goal))
 for z in ceili(LOOK_IN.size.y/STRIDE):                                                # (a map of it: . been there, # nothing to stand on)
  var line:=""
  for x in ceili(LOOK_IN.size.x/STRIDE):line+="." if done.has(Vector2i(x,z)) else "#" if floors.has(Vector2i(x,z)) else " "
  print("MAP %6.1f %s"%[LOOK_IN.position.y+z*STRIDE,line])
 return PackedVector3Array()

var edge_cache={}
func vertex_ok(standing:Vector3,vis:Dictionary)->bool:
 var shape:=CapsuleShape3D.new();shape.radius=.52;shape.height=1.65
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=shape;probe.collision_mask=1|8|(1<<22)
 probe.transform=Transform3D(Basis.IDENTITY,standing+Vector3.UP*1.12)
 if not space.intersect_shape(probe,1).is_empty():return false
 var envelope:=AABB(standing+Vector3(-.55,STEP,-.55),Vector3(1.1,1.85-STEP,1.1))
 return not SURVEY.MONK.visually_blocked(vis.rows,envelope,edge_cache)

func edge_ok(a:Vector3,b:Vector3,vis:Dictionary)->bool:
 var shape:=CapsuleShape3D.new();shape.radius=.52;shape.height=1.65
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=shape;probe.collision_mask=1|8|(1<<22)
 for f:float in [.25,.5,.75]:
  var p:=a.lerp(b,f)
  var h:Dictionary=SURVEY.floor_at(level,Vector2(p.x,p.z),p.y-1.9)
  if h.is_empty() or h.normal.y<cos(deg_to_rad(50.)) or absf(h.position.y-p.y)>.45:return false
  probe.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.12)
  if not space.intersect_shape(probe,1).is_empty():return false
  var envelope:=AABB(h.position+Vector3(-.55,STEP,-.55),Vector3(1.1,1.85-STEP,1.1))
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
