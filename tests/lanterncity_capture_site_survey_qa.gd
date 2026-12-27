extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
var SURVEY
var good:=0
var bad:=0
var space:PhysicsDirectSpaceState3D
const BOUNDS=Rect2(40,-460,140,205)
var level
var city
var high
var chart
func _initialize():
 create_timer(440.).timeout.connect(quit.bind(2))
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
 chart=load("res://scripts/exploration_map.gd").new();chart.register_landmarks(level)
 for node in level.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(level,["three_lantern_city"])
 var box=SURVEY.measure_model()
 print("CONTRACT ",SURVEY.source_contract()," VALID ",SURVEY.valid_level(level,chart)," MODEL ",box," R ",SURVEY.radius_for(box))
 print("FIRE ",SURVEY.inspect_public_approach(level,chart))
 var vis=SURVEY.visual_sources(level)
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
 # Deliberate exact scope: the current conservative graph cannot
 # certify a continuous connector. Do not invent a teleport or respawn.
 var graph:=build_graph(vis)
 var goal:=graph.get_closest_point(nominee.at)
 var highway:Vector3=SURVEY.PLAN.EAST_GATE[0]
 var gate_id:=graph.get_closest_point(highway)
 var unresolved:=true
 var public_path:=PackedVector3Array()
 var starting_pad:=Vector3.INF
 var best_distance:=INF
 for pad:Vector3 in ret.pads:
  var from:=pad-Vector3.UP
  var start:=graph.get_closest_point(from)
  var distance:=graph.get_point_position(start).distance_to(from)
  if distance>1.5:continue
  if not graph.get_point_path(start,goal).is_empty():unresolved=false
  var path:=graph.get_point_path(start,gate_id)
  if path.size()>2 and path[-1].distance_to(highway)<1.1 and distance<best_distance:
   best_distance=distance;starting_pad=pad;public_path=path
 check(unresolved,"scoped conservative native graph does NOT certify public city-to-shoulder connection")
 check(public_path.size()>2 and starting_pad.is_finite() and best_distance<1.1,"actual city public pad connects to original East Gate street")
 print("FENGXI PUBLIC PATH ",public_path.size()," start pad ",starting_pad," graph start offset ",best_distance)
 # Separate local clear terrain start surveyed in the same physical
 # pocket group; not an existing checkpoint or a playable teleport.
 var review:Dictionary=SURVEY.inspect_pocket(level,chart,Vector2(93,-294),box,vis)
 check(review.placement_ready,"nearby native clear survey point, not a new checkpoint")
 var local_start:=graph.get_closest_point(review.get("at",Vector3.INF))
 var local_path:=graph.get_point_path(local_start,goal)
 check(local_path.size()>2 and local_path[0].distance_to(review.at)<1.1 and local_path[-1].distance_to(nominee.at)<1.1,"local terrain-only approach within separated southern shoulder")
 print("FENGXI LOCAL PATH ",local_path.size()," from ",local_path[0] if not local_path.is_empty() else Vector3.INF," to ",local_path[-1] if not local_path.is_empty() else Vector3.INF)
 if public_path.size()>2 and local_path.size()>2:
  for who in ["stiffles","larry"]:
   var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=starting_pad;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for i in 30:await physics_frame
   var ok=await walk(pet,public_path)
   check(ok,who+" walks from existing city public pad to original East Gate")
   if ok:
    var back:=public_path.duplicate();back.reverse()
    check(await walk(pet,back),who+" walks back toward city public pad")
   pet.queue_free();await process_frame
   pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=local_path[0]+Vector3.UP;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for i in 30:await physics_frame
   ok=await walk(pet,local_path)
   check(ok,who+" walks on native southern shoulder from independent terrain start")
   if ok:
    var back:=local_path.duplicate();back.reverse()
    check(await walk(pet,back),who+" walks back across native southern shoulder")
   pet.queue_free();await process_frame
 vis.clear();graph.clear();graph=null
 check(get_nodes_in_group("dimension_capture").is_empty() and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture or portal instantiated")
 finish()

func build_graph(vis:Dictionary)->AStar3D:
 var graph:=AStar3D.new();var points={}
 var step:=.75
 var capsule:=CapsuleShape3D.new();capsule.radius=.48;capsule.height=1.78
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=capsule;probe.collision_mask=1|8|(1<<22)
 var buckets:Dictionary={}
 for row in vis.rows:
  var a:AABB=row[0]
  var lo:=Vector2i(floori(a.position.x/4.),floori(a.position.z/4.));var hi:=Vector2i(floori(a.end.x/4.),floori(a.end.z/4.))
  for x in range(lo.x,hi.x+1):
   for z in range(lo.y,hi.y+1):
    var key:=Vector2i(x,z)
    if not buckets.has(key):buckets[key]=[]
    buckets[key].append(row)
 var cache={}
 for ix in range(60,222):
  for iz in range(-603,-344):
   var uv:=Vector2(ix*step,iz*step)
   var h:Dictionary=SURVEY.floor_at(level,uv)
   if h.is_empty() or h.normal.y<.70 or absf(h.position.y-high.land_face_y(uv.x,uv.y))>.7:continue
   probe.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.03)
   if not space.intersect_shape(probe,1).is_empty():continue
   var box:=AABB(h.position+Vector3(-.45,.12,-.45),Vector3(.9,1.75,.9))
   var rows=[]
   var lo:=Vector2i(floori(box.position.x/4.),floori(box.position.z/4.));var hi:=Vector2i(floori(box.end.x/4.),floori(box.end.z/4.))
   for x in range(lo.x,hi.x+1):
    for z in range(lo.y,hi.y+1):rows.append_array(buckets.get(Vector2i(x,z),[]))
   if SURVEY.MONK.visually_blocked(rows,box,cache):continue
   var id:=graph.get_available_point_id();graph.add_point(id,h.position);points[Vector2i(ix,iz)]=id
   if SURVEY.PLAN.nearest(uv).x>2.0 and SURVEY.MONK.highway_distance(high,uv)>2.:graph.set_point_weight_scale(id,1.4)
 for key:Vector2i in points:
  var a:int=points[key]
  for off:Vector2i in [Vector2i(1,0),Vector2i(0,1)]:
   var o:=key+off
   if not points.has(o):continue
   var b:int=points[o]
   if absf(graph.get_point_position(a).y-graph.get_point_position(b).y)>.43:continue
   graph.connect_points(a,b)
 cache.clear();buckets.clear();points.clear()
 print("FENGXI SITE graph ",graph.get_point_count())
 return graph

func walk(pet,path:PackedVector3Array)->bool:
 var i:=0;var stalled:=0;var best:=INF
 for tick in 20000:
  if i>=path.size():pet.forced={"move":Vector3.ZERO};return true
  var gap:Vector3=path[i]-pet.global_position
  var horizontal:=Vector2(gap.x,gap.z).length()
  if horizontal<.38:
   if absf(gap.y)>.9:print("FENGXI SITE wrong height ",pet.global_position," expected ",path[i]);return false
   i+=1;stalled=0;best=INF;continue
  if horizontal<best-.02:best=horizontal;stalled=0
  else:stalled+=1
  if stalled>100:print("FENGXI SITE stuck ",pet.global_position," target ",path[i]);return false
  pet.forced={"move":Vector3(gap.x,0,gap.z).normalized()*.65}
  await physics_frame
 return false

func finish():
 print("FENGXI SITE SUMMARY ",good,"/",good+bad)
 level.queue_free()
 for i in 10:await process_frame
 level=null;high=null;city=null;chart=null;space=null
 for i in 5:await physics_frame
 for i in 10:await process_frame
 quit(1 if bad else 0)
