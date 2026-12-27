extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const BOUNDS=Rect2(-255,-962,120,100)
var level
var high
var space:PhysicsDirectSpaceState3D
var chart
var survey
var good:=0
var bad:=0
func _initialize()->void:
 create_timer(380.).timeout.connect(quit.bind(2))
 run.call_deferred()
func check(ok:bool,label:String)->bool:
 good+=int(ok);bad+=int(not ok);print("BRASS SITE ","PASS " if ok else "FAIL ",label);return ok
func run():
 survey=load("res://scripts/world/brassworks_capture_site_survey.gd")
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
 # Include the same actual carved mouth collision/render mesh used by
 # MountainRock.put_up(), not just the tile body.
 var mouth:=StaticBody3D.new();mouth.name="RockAroundMine";mouth.add_to_group("land")
 var mesh:=MeshInstance3D.new();mesh.mesh=high.rock.notes.mouths;mesh.material_override=it.skin();mouth.add_child(mesh)
 var cs:=CollisionShape3D.new();var solid:=ConcavePolygonShape3D.new();solid.set_faces(load("res://scripts/land/collision_faces.gd").extract(mesh.mesh));cs.shape=solid;mouth.add_child(cs);high.add_child(mouth)
 print("MOUNT ",count," cells ",things.list.size()," scatter and baked mouth collision")
 var bear=load("res://scripts/bear_wharf.gd");level.gloom=load("res://scripts/mount_gloom.gd").new().build(level,bear.SADDLE,bear.LAND,true,false);level.add_child(level.gloom)
 var wharf=level.gloom.get_node("MountGloomWharf")
 var cargo=load("res://scripts/gloom_lightning_harbor.gd").new().build(high);level.add_child(cargo)
 var lift=load("res://scripts/gloom_passenger_lift.gd").new().build(high);level.add_child(lift)
 print("WHARF ",wharf.global_position," basis ",wharf.global_basis)
 chart=load("res://scripts/exploration_map.gd").new();chart.register_landmarks(level)
 for node in level.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(level,["brassworks"])
 for f in level.campfires:print("FIRE ",f.name," ",f.seat_pads)

 var state=root.get_node("Game")
 var box:AABB=survey.measure_model()
 check(survey.source_contract(),"owner BeltonsIron alias unconfirmed, distinct Tarot #13")
 check(box.size.x>1.5 and box.size.y>1.8 and box.size.z>1.8 and survey.radius_for(box)>1.95,"native detached authentic Bellwraith source envelope")
 check(survey.valid_level(level,chart),"actual registered Brassworks with high baked floor, Gloom cargo and lift")
 var f:=Node3D.new()
 check(not survey.inspect_prepared(f,chart).placement_ready,"unmounted fake owner fails closed");f.free()
 var wallet=state.wallet_save();var cards=state.tarot_save();var cps=[]
 for slot in range(1,6):cps.append(state.checkpoint_for(slot))
 var ret:Dictionary=survey.inspect_public_approach(level,chart)
 check(ret.approach_ready and not ret.return_ready and not ret.portal_ready and ret.pads.size()==5,"all five original physical BrassworksYardFire pads registered; not a capture return")
 var vis:Dictionary=survey.visual_sources(level)
 check(vis.ok and vis.baked_count>250 and vis.rows.size()>500,"actual native source visual inventory including baked scatter and current wharf/cargo/lift")
 var nom:Dictionary=survey.inspect_prepared(level,chart)
 print("BRASS SITE NOMINATED ",nom)
 check(nom.placement_ready and not nom.return_ready and not nom.portal_ready and not nom.capture_ready and not nom.alias_confirmed and nom.public_approach.approach_ready,"exact native pocket geometry and visual clearance only")
 check(nom.get("samples",0)==33 and nom.get("floor_relief",INF)<.05,"33 full yaw ring samples, near-level floor")
 check(nom.get("lava_edge_distance",0.)>survey.radius_for(box)+1. and nom.get("rail_distance",0.)>10.,"outside actual lava and active rail envelopes")
 # Real source exclusions, no made-up obstacles.
 var where:Vector3=wharf.to_global(Vector3(-17.62,.84,36.34))
 check(not survey.inspect_pocket(level,chart,Vector2(where.x,where.z),box,vis).placement_ready,"working Brassworks freight apron excluded")
 where=wharf.to_global(Vector3(0,.84,7))
 check(not survey.inspect_pocket(level,chart,Vector2(where.x,where.z),box,vis).placement_ready,"actual ash crossing excluded as placement")
 check(not survey.inspect_pocket(level,chart,Vector2(-216,-889),box,vis).placement_ready,"lightning cargo and rail complex excluded")
 check(not survey.inspect_pocket(level,chart,Vector2(-157,-911.45),box,vis).placement_ready,"actual passenger saddle protected")
 check(not survey.inspect_pocket(level,chart,Vector2(-225,-903),box,vis).placement_ready,"ordinary mine approach protected")
 var lava:Vector3=level.gloom.lava_pools[0][0]
 check(not survey.inspect_pocket(level,chart,Vector2(lava.x,lava.z),box,vis).placement_ready,"existing lava pool protected")
 check(not survey.inspect_pocket(level,chart,Vector2(-151,-903),box,vis).placement_ready,"lower gorge shelf not usable placement")
 check(not survey.inspect_pocket(level,chart,survey.PREPARED_POINT,AABB(),vis).placement_ready,"missing authentic model fails closed")
 check(not survey.inspect_pocket(level,chart,survey.PREPARED_POINT,box,{}).placement_ready,"missing visual inventory fails closed")
 check(not survey.inspect_pocket(level,chart,Vector2(-213,-925),box,vis).placement_ready,"native footprint obstacle rejected")
 check(state.wallet_save()==wallet and state.tarot_save()==cards,"no wallet or Tarot state change during survey")
 var after=[]
 for slot in range(1,6):after.append(state.checkpoint_for(slot))
 check(cps==after,"no checkpoint mutation during read-only survey")
 if not nom.placement_ready or not ret.approach_ready:
  finish();return
 # Current actual intended centerline gap. Deep ray proves the opening is
 # not a walkable dry connector at the two existing deck endpoint heights.
 var gap_count:=0;var deep:=INF;var deep_hits:=0
 for i in range(29,41):
  var v:Vector3=wharf.to_global(Vector3(0,0,i*.5))
  var h:Dictionary=survey.floor_at(level,Vector2(v.x,v.z),172.)
  if h.is_empty():gap_count+=1
  var below=space.intersect_ray(PhysicsRayQueryParameters3D.create(v+Vector3.UP*8.,Vector3(v.x,100.,v.z),1))
  if not below.is_empty():deep=minf(deep,v.y-below.position.y);deep_hits+=1
 print("BRASS SITE ORIGINAL ASH GAP ",gap_count,"/12 center rays lacked near-level floor; deep hits in y100..180 ",deep_hits,"/12; shallowest detected drop ",deep if deep_hits>0 else "not measured")
 check(gap_count==0 and deep_hits==12 and absf(deep)<.1,"production carved-mouth geometry restores complete sampled ash crossing floor")
 var graph:=build_graph(vis)
 var start:Vector3=ret.pads[0]-Vector3.UP;var goal:Vector3=nom.at
 var a:=graph.get_closest_point(start);var b:=graph.get_closest_point(goal)
 var full:=graph.get_point_path(a,b)
 print("BRASS SITE FULL ROUTE ",full.size())
 print("BRASS SITE FULL GRAPH AVAILABLE ",not full.is_empty())
 var route_deck:=graph.get_point_path(a,graph.get_closest_point(wharf.to_global(Vector3(0,.84,29))))
 var route_land:=graph.get_point_path(graph.get_closest_point(Vector3(-222,172,-916.8)),b)
 print("BRASS SITE SPLITS ",route_deck.size()," ",route_land.size())
 check(route_deck.size()>2 and route_deck[0].distance_to(start)<.8 and route_deck[-1].distance_to(wharf.to_global(Vector3(0,.84,29)))<.8,"original public fire to actual wharf gangway approach")
 check(route_land.size()>2 and route_land[-1].distance_to(goal)<.8 and route_land[0].distance_to(Vector3(-222,172,-916.8))<.8,"native dry caldera side to nominated pocket")
 if not full.is_empty():
  check(full[0].distance_to(start)<.8 and full[-1].distance_to(goal)<.8,"full sampled graph connects existing Brassworks public pad to caldera candidate")
  for who in ["stiffles","larry"]:
   var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=ret.pads[0];pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for j in 30:await physics_frame
   var ok=await walk(pet,full)
   check(ok,who+" actual Pet reaches nominated pocket from BrassworksYardFire")
   if ok:
    var back:=full.duplicate();back.reverse();check(await walk(pet,back),who+" actual Pet walks back to BrassworksYardFire")
   pet.queue_free();await process_frame
 elif route_deck.size()>2 and route_land.size()>2:
  check(full.is_empty(),"full connector remains uncertified by conservative graph")
  for who in ["stiffles","larry"]:
   var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=ret.pads[0];pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for i in 30:await physics_frame
   var ok=await walk(pet,route_deck)
   check(ok,who+" actual Pet reaches existing wharf approach from public pad")
   if ok:
    var back:=route_deck.duplicate();back.reverse()
    check(await walk(pet,back),who+" actual Pet walks back to original pad")
   pet.queue_free();await process_frame
   # Independent QA start on native caldera side. No in-game teleport or
   # new checkpoint is created to pretend the missing connector works.
   pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=route_land[0]+Vector3.UP;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for i in 30:await physics_frame
   ok=await walk(pet,route_land)
   check(ok,who+" actual Pet reaches nominated pocket from native caldera side")
   if ok:
    var back:=route_land.duplicate();back.reverse();check(await walk(pet,back),who+" actual Pet walks back to native caldera side")
   pet.queue_free();await process_frame
 else:check(false,"split route native graph unavailable")
 check(get_nodes_in_group("dimension_capture").is_empty() and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture creature or portal instantiated")
 vis.clear();graph.clear()
 finish()

func finish()->void:
 print("BRASS SITE SUMMARY ",good,"/",good+bad)
 level.queue_free()
 for i in 5:await process_frame
 chart=null;high=null;level=null;space=null
 for i in 3:await process_frame
 quit(1 if bad else 0)

func build_graph(vis:Dictionary)->AStar3D:
 var graph:=AStar3D.new();var points={}
 var step:=.60
 var capsule:=CapsuleShape3D.new();capsule.radius=.44;capsule.height=1.78
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=capsule;probe.collision_mask=1|8|(1<<22)
 var buckets:Dictionary={}
 # Broad native visual rows, filter by actual candidate Y before bucketing.
 for row in vis.rows:
  # Carved mouths use identical mesh/collision triangles. Native ray/shape
  # queries already test this huge terrain surface; avoid scanning its
  # entire visual triangle array on each graph vertex.
  if row[2]==high.rock.notes.mouths:continue
  var a:AABB=row[0]
  if a.position.y>175. or a.end.y<170. or not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(Rect2(-232,-934,74,49)):continue
  var lo:=Vector2i(floori(a.position.x/4.),floori(a.position.z/4.));var hi:=Vector2i(floori(a.end.x/4.),floori(a.end.z/4.))
  for x in range(lo.x,hi.x+1):
   for z in range(lo.y,hi.y+1):
    var k:=Vector2i(x,z)
    if not buckets.has(k):buckets[k]=[]
    buckets[k].append(row)
 var cache={}
 var visual=load("res://scripts/world/monk_capture_site_survey.gd")
 for ix in range(-386,-270):
  for iz in range(-1555,-1476):
   var uv:=Vector2(ix*step,iz*step)
   var h:Dictionary=survey.floor_at(level,uv,172.)
   if h.is_empty() or absf(h.position.y-172.)>2.4 or h.normal.y<.70 or (h.position.y<172.76 and not survey.lava_clear(level,uv,.55)):continue
   # Confirm a standing capsule is not perched on a rail, isolated roof,
   # or ledge. Actual ray/collider, not terrain height prediction.
   var feet=true
   for d:Vector2 in [Vector2(.35,0),Vector2(-.35,0),Vector2(0,.35),Vector2(0,-.35)]:
    var foot:Dictionary=survey.floor_at(level,uv+d,172.)
    if foot.is_empty() or foot.normal.y<.68 or absf(foot.position.y-h.position.y)>.25:feet=false;break
   if not feet:continue
   probe.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.03)
   if not space.intersect_shape(probe,1).is_empty():continue
   var box:=AABB(h.position+Vector3(-.44,.20,-.44),Vector3(.88,1.68,.88))
   var rows=[]
   var lo:=Vector2i(floori(box.position.x/4.),floori(box.position.z/4.));var hi:=Vector2i(floori(box.end.x/4.),floori(box.end.z/4.))
   for x in range(lo.x,hi.x+1):
    for z in range(lo.y,hi.y+1):rows.append_array(buckets.get(Vector2i(x,z),[]))
   if visual.visually_blocked(rows,box,cache):continue
   var id:=graph.get_available_point_id();graph.add_point(id,h.position);points[Vector2i(ix,iz)]=id
 for key:Vector2i in points:
  var a:int=points[key]
  for off:Vector2i in [Vector2i(1,0),Vector2i(0,1)]:
   var o:=key+off
   if not points.has(o):continue
   var b:int=points[o]
   if absf(graph.get_point_position(a).y-graph.get_point_position(b).y)>.35:continue
   graph.connect_points(a,b)
 print("GRAPH ",graph.get_point_count())
 return graph
func walk(pet,path:PackedVector3Array)->bool:
 var i:=0;var stalled:=0;var best:=INF
 for tick in 14000:
  if i>=path.size():pet.forced={"move":Vector3.ZERO};return true
  var gap:Vector3=path[i]-pet.global_position
  var horiz:=Vector2(gap.x,gap.z).length()
  if horiz<.34:
   if absf(gap.y)>.9:print("wrong height ",pet.global_position," expected ",path[i]);return false
   i+=1;stalled=0;best=INF;continue
  if horiz<best-.02:best=horiz;stalled=0
  else:stalled+=1
  if stalled>120:print("stuck ",pet.global_position," target ",path[i]);return false
  if pet.global_position.y<172.61 and not survey.lava_clear(level,Vector2(pet.global_position.x,pet.global_position.z),.10):print("unsafe lava ",pet.global_position);return false
  pet.forced={"move":Vector3(gap.x,0,gap.z).normalized()*.65}
  await physics_frame
 return false

