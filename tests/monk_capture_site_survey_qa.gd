extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const REG=preload("res://scripts/world/alternate_dimension_location_registry.gd")
const BOUNDS=Rect2(-120,-510,145,120)
const FOREST=preload("res://scripts/world/monk_land.gd")
var level
var city
var high
var grove
var space:PhysicsDirectSpaceState3D
var chart
var survey
var good:=0
var bad:=0
func _initialize()->void:
 create_timer(380.).timeout.connect(quit.bind(2))
 run.call_deferred()
func check(ok:bool,label:String)->bool:
 good+=int(ok);bad+=int(not ok);print("MONK SITE ","PASS " if ok else "FAIL ",label);return ok
func run():
 survey=load("res://scripts/world/monk_capture_site_survey.gd")
 check(survey.source_contract(),"separate owner workbook capture alias, no Tarot entitlement")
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
 var forest:Node3D=load("res://scripts/world/monk_place.gd").new();high.add_child(forest);forest.build(null,true,high)      # (the monks' ground, halls and trees, as they are now)
 grove=REG.resolve_owner(level,"monk_forest")
 print("GROVE ",grove," made=",grove.made.size())
 var saddle:Node3D=load("res://scripts/world/saddle_place.gd").new();high.add_child(saddle);saddle.build(null,true,high)      # (Lantern Pass and Wind-Bell, as they are now)
 chart=load("res://scripts/exploration_map.gd").new();chart.register_landmarks(level)
 for node in level.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(level,["monk_forest"])
 for f in level.campfires:print("FIRE ",f.name," ",f.seat_pads)

 var model:AABB=survey.measure_model()
 check(model.size.x>1.6 and model.size.y>1.8 and model.size.z>1.4 and survey.radius_for(model)>1.5,"actual detached fox model "+str(model))
 var fake:=Node3D.new()
 check(not survey.inspect_pocket(fake,chart,Vector2(0,-460),model,{}).placement_ready,"unmounted fake owner fails closed");fake.free()
 check(survey.valid_level(level,chart),"actual native resident Monk forest and baked high floor")
 var game=root.get_node("Game")
 var wallet=game.wallet_save();var cards=game.tarot_save();var before=[]
 for slot in range(1,6):before.append(game.checkpoint_for(slot))
 var ret:Dictionary=survey.inspect_public_approach(level,chart)
 check(ret.approach_ready and not ret.return_ready and not ret.portal_ready,"five exact registered original MonkForestFire pads, approach only")
 if not ret.approach_ready:finish();return
 var vis:Dictionary=survey.visual_sources(level)
 check(vis.ok and vis.pine_count>60 and vis.rest_counts.get("bamboo",0)>40 and vis.built_count>60 and vis.baked_count>100,"native tree/prop inventory: "+str([vis.get("pine_count"),vis.get("rest_counts"),vis.get("built_count"),vis.get("baked_count")]))
 if not vis.ok:finish();return
 var nominate:Dictionary=survey.inspect_prepared(level,chart)
 print("MONK SITE NOMINATED ",nominate)
 check(nominate.placement_ready and not nominate.capture_ready and not nominate.portal_ready and not nominate.alias_confirmed and nominate.public_approach.approach_ready,"exact nominated source clearance approach only")
 check(not nominate.get("in_authored_grove",true),"fringe outside intact planted grove (not an in-grove clearing)")
 check(not survey.inspect_pocket(level,chart,Vector2(-23,-423),model,vis).placement_ready,"the clearing protected")
 check(not survey.inspect_pocket(level,chart,Vector2(-54,-453),model,vis).placement_ready,"the hall's court protected")
 check(not survey.inspect_pocket(level,chart,Vector2(-40,-459),model,vis).placement_ready,"authored monk loop protected")
 check(not survey.inspect_pocket(level,chart,Vector2(-72,-486),model,vis).placement_ready,"the monks' cells protected")
 check(not survey.inspect_pocket(level,chart,Vector2(-78.4,-429.2),model,vis).placement_ready,"existing public approach not a placement")
 check(not survey.inspect_pocket(level,chart,Vector2(6,-485),AABB(),vis).placement_ready,"missing source model fails closed")
 check(not survey.inspect_pocket(level,chart,Vector2(6,-485),model,{}).placement_ready,"missing visual clearance fails closed")
 check(not survey.inspect_pocket(level,chart,Vector2(6,-485),model,{"ok":true}).placement_ready,"fake empty visual rows fail closed")
 check(not survey.inspect_pocket(level,chart,Vector2(-100,-454),model,vis).placement_ready,"the bath path excluded")
 check(not survey.inspect_pocket(level,chart,Vector2(-35,-440),model,vis).placement_ready,"nowhere on the monks' own ground")
 # And a tree's a tree: the same box, stood on one.
 var pine=vis.rows.filter(func(row):return row[0].size.y>4.).front();var spot:=AABB(nominate.at+Vector3(-1.,.3,-1.),Vector3(2.,2.5,2.));var box:=AABB(pine[1].origin+Vector3(-1.,.3,-1.),spot.size)
 check(survey.visually_blocked(vis.rows,box) and not survey.visually_blocked(vis.rows,spot),"a spot with a tree on it is excluded by source triangle clearance")
 check(game.wallet_save()==wallet and game.tarot_save()==cards,"survey grants no wallet/Tarot progress")
 var after=[]
 for slot in range(1,6):after.append(game.checkpoint_for(slot))
 check(before==after,"no survey checkpoint mutation")
 if not nominate.placement_ready:finish();return
 if "--scan-grid" in OS.get_cmdline_user_args():
  # Measured 1m sample grid, not a proof against every sub-metre point.
  var tested:=0;var fit:=0;var blocked:=0
  var face_cache={}
  for x in range(-92,-2):
   for z in range(-488,-402):
    var q:=Vector2(x,z)
    if monk_way(q)<8.+survey.radius_for(model):continue
    var row:Dictionary=survey.inspect_geometry(level,chart,q,model)
    if not row.get("geometry_ready",false):continue
    tested+=1
    if survey.visually_blocked(vis.rows,row.visual_box,face_cache):blocked+=1
    else:fit+=1
  face_cache.clear()
  print("MONK GRID native geometry candidates ",tested," visual blocked ",blocked," clear ",fit)
  check(tested>0 and blocked==tested and fit==0,"1m inner-grove sample: all geometry candidates overlap actual vegetation")
 var graph:=build_graph(vis)
 var from:Vector3=ret.pads[0]-Vector3.UP
 var start:=graph.get_closest_point(from)
 var highway_end:=graph.get_closest_point(Vector3(-55.,67.,-405.))
 var highway_path:=graph.get_point_path(start,highway_end)
 check(highway_path.size()>2 and highway_path[0].distance_to(from)<1.1 and highway_path[-1].distance_to(Vector3(-55.,67.,-405.))<1.1,"native route from original public approach onto old highway")
 # The two routes use real authored existing surfaces. The complete link
 # from the public highway to the forest has NOT been certified.
 var trail:Vector3=FOREST.THROUGH_BAMBOO[3] # where the bamboo path is nearest to it
 var loop_start:=graph.get_closest_point(trail)
 var goal:=graph.get_closest_point(nominate.at)
 var path:=graph.get_point_path(loop_start,goal)
 var full_path:=graph.get_point_path(start,goal)
 print("MONK SITE FOREST ROUTE ",path.size()," from ",path[0] if not path.is_empty() else Vector3.INF," goal ",path[-1] if not path.is_empty() else Vector3.INF," public full graph ",full_path.size())
 check(path.size()>2 and path[-1].distance_to(nominate.at)<1.1 and path[0].distance_to(trail)<1.1,"native route from actual forest loop to exact nominated fringe")
 if highway_path.size()>2 and path.size()>2:
  for who in ["stiffles","larry"]:
   var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=ret.pads[0];pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for i in 30:await physics_frame
   var ok=await walk(pet,highway_path)
   check(ok,who+" actual Pet reaches old highway from public approach")
   if ok:
    var back:=highway_path.duplicate();back.reverse()
    check(await walk(pet,back),who+" actual Pet walks back to public approach")
   pet.queue_free();await process_frame
   # Deliberate independent QA start on actual forest trail, not a
   # gameplay checkpoint or teleport between the two routes.
   pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=path[0]+Vector3.UP;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for i in 30:await physics_frame
   ok=await walk(pet,path)
   check(ok,who+" actual Pet reaches fringe from authored forest loop")
   if ok:
    var back:=path.duplicate();back.reverse()
    check(await walk(pet,back),who+" actual Pet walks back to authored forest loop")
   pet.queue_free();await process_frame
 vis.clear();graph.clear()
 check(get_nodes_in_group("dimension_capture").is_empty() and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture or portal instantiated")
 finish()

## How far the nearest of the monks' ways is.
func monk_way(p:Vector2)->float:
 var out:=INF
 for line in [FOREST.ROAD,FOREST.ROAD_ON,FOREST.STAIRS,FOREST.STAIRS_2,FOREST.UP_EAST,FOREST.GALLERY,FOREST.THROUGH_BAMBOO,FOREST.TO_YARD,FOREST.FROM_CITY,FOREST.FROM_PARK,FOREST.HALL_WAY,FOREST.UPPER_WAY,FOREST.BELL_WAY,FOREST.QUIET_WAY]:out=minf(out,FOREST.beside(line,p).x)
 return out

func build_graph(vis:Dictionary)->AStar3D:
 var graph:=AStar3D.new();var points={}
 var step:=.75
 var capsule:=CapsuleShape3D.new();capsule.radius=.48;capsule.height=1.78
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=capsule;probe.collision_mask=1|8|(1<<22)
 # As wide as a hero is, square to the world as they are, and clear of what
 # they step over. Where that touches something you'd rather not go.
 var body:=BoxShape3D.new();body.size=Vector3(1.15,1.55,1.15)
 var tight:=PhysicsShapeQueryParameters3D.new();tight.shape=body;tight.collision_mask=1|8
 # Native route search also avoids vegetation triangles at low player
 # height. Use spatial buckets so these development-only checks don't
 # scan the whole grove per graph vertex.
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
 for ix in range(-127,15):
  for iz in range(-662,-528):
   var uv:=Vector2(ix*step,iz*step)
   var h:Dictionary=survey.floor_at(level,uv,high.land_face_y(uv.x,uv.y)-1.9)      # (the road goes under the monks' gate)
   if h.is_empty() or h.normal.y<.70 or absf(h.position.y-high.land_face_y(uv.x,uv.y))>.7:continue
   probe.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.03)
   if not space.intersect_shape(probe,1).is_empty():continue
   var box:=AABB(h.position+Vector3(-.45,.12,-.45),Vector3(.9,1.75,.9))
   var rows=[]
   var lo:=Vector2i(floori(box.position.x/4.),floori(box.position.z/4.));var hi:=Vector2i(floori(box.end.x/4.),floori(box.end.z/4.))
   for x in range(lo.x,hi.x+1):
    for z in range(lo.y,hi.y+1):rows.append_array(buckets.get(Vector2i(x,z),[]))
   if survey.visually_blocked(rows,box,cache):continue
   var id:=graph.get_available_point_id();graph.add_point(id,h.position);points[Vector2i(ix,iz)]=id
   # Favor existing public paths and forest trails rather than shortcuts.
   if monk_way(uv)>2.0 and survey.highway_distance(high,uv)>2.:graph.set_point_weight_scale(id,1.6)
   tight.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.08)
   if not space.intersect_shape(tight,1).is_empty():graph.set_point_weight_scale(id,6.)
 for key:Vector2i in points:
  var a:int=points[key]
  for off:Vector2i in [Vector2i(1,0),Vector2i(0,1)]:
   var o:=key+off
   if not points.has(o):continue
   var b:int=points[o]
   if absf(graph.get_point_position(a).y-graph.get_point_position(b).y)>.43:continue
   graph.connect_points(a,b)
 print("MONK SITE graph ",graph.get_point_count())
 return graph

func walk(pet,path:PackedVector3Array)->bool:
 var i:=0;var stalled:=0;var best:=INF
 for tick in 14000:
  if i>=path.size():pet.forced={"move":Vector3.ZERO};return true
  var gap:Vector3=path[i]-pet.global_position
  var horizontal:=Vector2(gap.x,gap.z).length()
  if horizontal<.38:
   if absf(gap.y)>.9:print("MONK SITE wrong height ",pet.global_position," expected ",path[i]);return false
   i+=1;stalled=0;best=INF;continue
  if horizontal<best-.02:best=horizontal;stalled=0
  else:stalled+=1
  if stalled>100:print("MONK SITE stuck ",pet.global_position," target ",path[i]);return false
  pet.forced={"move":Vector3(gap.x,0,gap.z).normalized()*.65}
  await physics_frame
 return false
func finish()->void:
 print("MONK SITE SUMMARY ",good,"/",good+bad)
 level.queue_free()
 for i in 5:await process_frame
 chart=null;city=null;grove=null;high=null;level=null;space=null
 for i in 3:await process_frame
 quit(1 if bad else 0)
