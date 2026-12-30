extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const REG=preload("res://scripts/world/alternate_dimension_location_registry.gd")
const BOUNDS=Rect2(-125,-525,285,230)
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
 create_timer(1500.).timeout.connect(quit.bind(2))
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
 high._cairns()
 load("res://scripts/visual/strata.gd").mountain(high)
 var stop=load("res://scripts/trail_markets.gd").new();level.add_child(stop)
 stop._porch("GomezWarmingStop",stop.PASS,0.,"green");stop._roast_house();stop.art.flush("SledAndRoaster")
 var boss=load("res://scripts/npc.gd").new()
 level.add_child(load("res://scripts/chick_camp.gd").new().build(high,boss));boss.free()

 chart=load("res://scripts/exploration_map.gd").new();chart.register_landmarks(level)
 for node in level.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(level,["monk_forest","lantern_pass","three_lantern_city","gomez_stop","wind_bell","chick_camp","carl_terrace"])
 for f in level.campfires:print("FIRE ",f.name," ",f.seat_pads)

 var model:AABB=survey.measure_model()
 check(model.size.x>1.6 and model.size.y>1.8 and model.size.z>1.4 and survey.radius_for(model)>1.5,"actual detached fox model "+str(model))
 check(survey.valid_level(level,chart),"native actual resident source")
 var ret:Dictionary=survey.inspect_public_approach(level,chart)
 check(ret.approach_ready and not ret.return_ready and not ret.portal_ready,"existing public approach five native pads")
 if not ret.approach_ready:finish();return
 var vis:Dictionary=survey.visual_sources(level)
 check(vis.ok,"actual source vegetation records")
 # Nothing that grows stands in anybody's way: every way of the monks', a
 # hero and a half wide.
 var clipped:=0;var cache:={}
 for line in [FOREST.ROAD,FOREST.ROAD_ON,FOREST.FROM_CITY,FOREST.FROM_PARK,FOREST.THROUGH_BAMBOO,FOREST.TO_YARD,FOREST.GALLERY]:
  for i in line.size()-1:
   for k in 4:
    var q:Vector3=line[i].lerp(line[i+1],k/4.);var f:Dictionary=survey.floor_at(level,Vector2(q.x,q.z),q.y-1.9)
    if not f.is_empty() and survey.visually_blocked(vis.rows.slice(0,vis.forest_count),AABB(f.position+Vector3(-.55,.3,-.55),Vector3(1.1,1.7,1.1)),cache):clipped+=1;print("CONNECTOR in the way at ",q)
 cache.clear()
 check(clipped==0 and vis.pine_count>60 and vis.forest_count>400,"the monks' own planting keeps off their ways (%d planted, %d pines)"%[vis.forest_count,vis.pine_count])
 var nominate:Dictionary=survey.inspect_prepared(level,chart)
 check(nominate.placement_ready and not nominate.capture_ready and not nominate.portal_ready and not nominate.alias_confirmed,"unchanged exact nominated fringe and alias held")
 if not nominate.placement_ready:finish();return
 var graph:=build_graph(vis)
 var from:Vector3=ret.pads[0]-Vector3.UP
 var start:=graph.get_closest_point(from)
 var goal:=graph.get_closest_point(nominate.at)
 # A twig in between two spots that are clear themselves: round it, then.
 var twigs:={}
 for again in 12:
  var ids:=graph.get_id_path(start,goal);var shut:=0
  for i in ids.size()-1:
   var mid:Vector3=graph.get_point_position(ids[i]).lerp(graph.get_point_position(ids[i+1]),.5)
   var floor:Dictionary=survey.floor_at(level,Vector2(mid.x,mid.z),mid.y-1.9)
   if floor.is_empty() or survey.visually_blocked(vis.rows,AABB(floor.position+Vector3(-.55,.12,-.55),Vector3(1.1,1.85,1.1)),twigs):graph.disconnect_points(ids[i],ids[i+1]);shut+=1
  if shut==0:break
 twigs.clear()
 var path:=graph.get_point_path(start,goal)
 print("CONNECTOR FULL ",path.size()," start=",graph.get_point_position(start)," end=",graph.get_point_position(goal))
 for probe in [Vector3(-55,67,-405),Vector3(-44,67,-405),Vector3(-40,69,-400),Vector3(-13,65.6,-398),Vector3(20,60,-392),Vector3(24,61.2,-400),Vector3(95,52,-372),Vector3(72,54.45,-378.13),FOREST.THROUGH_BAMBOO[3]]:
  var id:=graph.get_closest_point(probe)
  print("CONNECTOR DEST ",probe," closest ",graph.get_point_position(id)," from fire ",graph.get_point_path(start,id).size()," from goal ",graph.get_point_path(goal,id).size())
 check(path.size()>2 and path[-1].distance_to(nominate.at)<1.1 and path[0].distance_to(from)<1.1,"connected full native graph from actual existing fire to nominated fringe")
 if path.size()>2:
  var meters:=0.
  for i in path.size()-1:meters+=path[i].distance_to(path[i+1])
  print("CONNECTOR METERS ",meters," path=",path)
  var edge_cache={}
  var edge_bad:=0
  for i in path.size()-1:
   var mid:Vector3=path[i].lerp(path[i+1],.5)
   var floor:Dictionary=survey.floor_at(level,Vector2(mid.x,mid.z),mid.y-1.9)
   if floor.is_empty() or survey.visually_blocked(vis.rows,AABB(floor.position+Vector3(-.55,.12,-.55),Vector3(1.1,1.85,1.1)),edge_cache):edge_bad+=1;print("CONNECTOR midpoint blocked ",mid)
  edge_cache.clear()
  print("CONNECTOR MIDPOINTS ",path.size()-1," blocked ",edge_bad)
  check(edge_bad==0,"native vegetation triangle clearance between graph samples")
  if not "--survey-only" in OS.get_cmdline_user_args():
   for who in ["stiffles","larry"]:
    var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
    pet.global_position=ret.pads[0];pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
    var reset_count:Array[int]=[0]
    pet.respawned.connect(func():reset_count[0]+=1)
    for i in 30:await physics_frame
    var ok=await walk(pet,path)
    check(ok,who+" actual Pet walks public approach all the way to nominated fringe")
    if ok:
     var back:=path.duplicate();back.reverse()
     check(await walk(pet,back),who+" actual Pet walks back to original public approach")
    check(reset_count[0]==0,who+" continuous walk, no respawn")
    pet.queue_free();await process_frame
 vis.clear();graph.clear()
 check(get_nodes_in_group("dimension_capture").is_empty() and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture or portal instantiated")
 finish()

## How far the nearest of the monks' ways is.
func monk_way(p:Vector2)->float:
 var out:=INF
 for line in [FOREST.ROAD,FOREST.ROAD_ON,FOREST.STAIRS,FOREST.STAIRS_2,FOREST.UP_EAST,FOREST.GALLERY,FOREST.THROUGH_BAMBOO,FOREST.TO_YARD,FOREST.FROM_CITY,FOREST.FROM_PARK,FOREST.HALL_WAY,FOREST.UPPER_WAY,FOREST.BELL_WAY,FOREST.QUIET_WAY]:out=minf(out,FOREST.beside(line,p).x)
 return out

## How far the nearest street or forest trail is.
func street(p:Vector2)->float:return minf(monk_way(p),load("res://scripts/world/lanterncity_capture_site_survey.gd").street_distance(p))

func build_graph(vis:Dictionary)->AStar3D:
 var graph:=AStar3D.new();var points={}
 var step:=.75
 var capsule:=CapsuleShape3D.new();capsule.radius=.52;capsule.height=1.65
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
 for ix in range(-140,201):
  for iz in range(-670,-403):
   var uv:=Vector2(ix*step,iz*step)
   if street(uv)>7.0 and survey.highway_distance(high,uv)>7.0 and uv.distance_to(Vector2(6,-485))>42.:continue
   # (from 2.1 m above the ground: the road goes through the West Gate, under its roof)
   var h:Dictionary=survey.floor_at(level,uv,high.land_face_y(uv.x,uv.y)-1.9)
   if h.is_empty() or h.normal.y<.70 or absf(h.position.y-high.land_face_y(uv.x,uv.y))>1.1:continue
   probe.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.03)
   if not space.intersect_shape(probe,1).is_empty():continue
   var box:=AABB(h.position+Vector3(-.55,.12,-.55),Vector3(1.1,1.85,1.1))
   var rows=[]
   var lo:=Vector2i(floori(box.position.x/4.),floori(box.position.z/4.));var hi:=Vector2i(floori(box.end.x/4.),floori(box.end.z/4.))
   for x in range(lo.x,hi.x+1):
    for z in range(lo.y,hi.y+1):rows.append_array(buckets.get(Vector2i(x,z),[]))
   if survey.visually_blocked(rows,box,cache):continue
   var id:=graph.get_available_point_id();graph.add_point(id,h.position);points[Vector2i(ix,iz)]=id
   # Favor existing public paths and forest trails rather than shortcuts.
   if street(uv)>2.0 and survey.highway_distance(high,uv)>2.:graph.set_point_weight_scale(id,1.6)
   tight.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.08)
   if not space.intersect_shape(tight,1).is_empty():graph.set_point_weight_scale(id,6.)
 for key:Vector2i in points:
  var a:int=points[key]
  for off:Vector2i in [Vector2i(1,0),Vector2i(0,1)]:
   var o:=key+off
   if not points.has(o):continue
   var b:int=points[o]
   if absf(graph.get_point_position(a).y-graph.get_point_position(b).y)>.56:continue
   graph.connect_points(a,b)
 print("MONK SITE graph ",graph.get_point_count())
 return graph

func walk(pet,path:PackedVector3Array)->bool:
 var i:=0;var stalled:=0;var best:=INF
 for tick in 42000:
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
