extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const BOUNDS=Rect2(-255,-965,125,115)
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
 high.heights.resize(high.w*high.d)
 for j in high.d:
  for i in high.w:high.heights[j*high.w+i]=high.fine[(high.fine_z+j*2)*high.rock.w+high.fine_x+i*2]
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
 print("BUILD MINE")
 level.mine=load("res://scripts/jade_mine.gd").new().build(level);level.add_child(level.mine)
 print("BUILD HIGH LAKE")
 high.add_child(load("res://scripts/high_lake_adventure.gd").new().build(high))
 print("BUILD GOLDEN")
 level.add_child(load("res://scripts/golden_honey_route.gd").new().build(level))
 print("BUILD UPPER ANNEX")
 var p:=Vector3(-157,225,-911.45)
 var annex=load("res://scripts/circuit_existing_dock_extension.gd").new().build(high,load("res://scripts/gloom_passenger_lift.gd").EXIT,p,p+Vector3.BACK*6.,PI,&"gloom");level.add_child(annex)
 var cargo=load("res://scripts/gloom_lightning_harbor.gd").new().build(high);level.add_child(cargo)
 var lift=load("res://scripts/gloom_passenger_lift.gd").new().build(high);level.add_child(lift)
 print("WHARF ",wharf.global_position," basis ",wharf.global_basis)
 for i in 3:await process_frame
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
 # Corrected actual carved-mouth walking floor, preserving earlier scenario.
 var gap_count:=0;var deep:=INF;var deep_hits:=0
 for i in range(29,41):
  var v:Vector3=wharf.to_global(Vector3(0,0,i*.5))
  var h:Dictionary=survey.floor_at(level,Vector2(v.x,v.z),172.)
  if h.is_empty():gap_count+=1
  var below=space.intersect_ray(PhysicsRayQueryParameters3D.create(v+Vector3.UP*8.,Vector3(v.x,100.,v.z),1))
  if not below.is_empty():deep=minf(deep,v.y-below.position.y);deep_hits+=1
 print("BRASS SITE ORIGINAL ASH GAP ",gap_count,"/12 center rays lacked near-level floor; deep hits in y100..180 ",deep_hits,"/12; shallowest detected drop ",deep if deep_hits>0 else "not measured")
 check(gap_count==0 and deep_hits==12 and absf(deep)<.1,"production carved-mouth geometry restores complete sampled ash crossing floor")
 # Add all actual built mine, high lake, annex and golden-route visual mesh rows
 var extra_meshes=level.find_children("*","MeshInstance3D",true,false)
 var vis_rows=vis.rows
 var seen={}
 for row in vis_rows:seen[[row[1],row[2]]]=true
 for n in extra_meshes:
  if n.mesh==null:continue
  var b:AABB=n.global_transform*n.mesh.get_aabb()
  if b.position.y>176 or b.end.y<169 or not Rect2(b.position.x,b.position.z,b.size.x,b.size.z).intersects(Rect2(-246,-939,90,70)):continue
  if seen.has([n.global_transform,n.mesh]) or n.mesh==high.rock.notes.mouths:continue
  # Land render/collision triangles are already exact native shapes.
  if high.get_node("Land").is_ancestor_of(n):continue
  vis_rows.append([b,n.global_transform,n.mesh,String(n.get_path())]);seen[[n.global_transform,n.mesh]]=true
 print("FULL LOCAL VISUAL ROWS ",vis_rows.size())
 var extended=survey.inspect_geometry(level,chart,survey.PREPARED_POINT,box)
 check(extended.get("geometry_ready",false) and not load("res://scripts/world/monk_capture_site_survey.gd").visually_blocked(vis_rows,extended.visual_box),"selected static pocket also clears complete additional local visual mesh inventory")
 var graph:=build_graph(vis)
 var start:Vector3=ret.pads[0]-Vector3.UP;var goal:Vector3=nom.at
 var a:=graph.get_closest_point(start);var b:=graph.get_closest_point(goal)
 var full:=PackedVector3Array()
 # True walking slice beneath the elevated secret rail; exact lower bridge
 # is physically connected while the broad ray sees its overhead roof.
 var roof_pos:Vector3=wharf.to_global(Vector3(0,0,3.))
 var roof:Dictionary=survey.floor_at(level,Vector2(roof_pos.x,roof_pos.z),172.)
 var lower:Dictionary=survey.ash_walk_floor(level,chart,Vector2(0,3.))
 print("NATIVE RAIL ABOVE ASH ",roof.get("position",Vector3.INF)," lower ",lower.get("position",Vector3.INF))
 check(not lower.is_empty() and lower.collider.name=="OreTransferTrestle" and absf(lower.position.y-172.84)<.02 and not roof.is_empty() and roof.collider.name=="CalderaSecretRail" and roof.position.y-lower.position.y>2.5,"bounded native ash walking ray excludes overhead CalderaSecretRail")
 check(survey.ash_walk_floor(level,chart,Vector2(-3,0)).is_empty(),"bounded ash query does not nominate off-bridge coordinates")
 var route_deck:=graph.get_point_path(a,graph.get_closest_point(wharf.to_global(Vector3(0,.84,29))))
 var route_land:=graph.get_point_path(graph.get_closest_point(Vector3(-222,172,-916.8)),b)
 print("BRASS SITE SPLITS ",route_deck.size()," ",route_land.size())
 check(route_deck.size()>2 and route_deck[0].distance_to(start)<.8 and route_deck[-1].distance_to(wharf.to_global(Vector3(0,.84,29)))<.8,"original public fire to actual wharf gangway approach")
 check(route_land.size()>2 and route_land[-1].distance_to(goal)<.8 and route_land[0].distance_to(Vector3(-222,172,-916.8))<.8,"native dry caldera side to nominated pocket")
 # Follow real source transverse lane just 0.65m off bridge center,
 # not a new structure. The shorter exit avoids the native mine-mouth rock.
 var lane:=PackedVector3Array()
 var lane_ok:=true
 for j in range(93):
  var z:=29.-float(j)*.5
  var h:Dictionary=survey.ash_walk_floor(level,chart,Vector2(.65,z))
  if h.is_empty() or not route_lava_clear(h.position,.35):lane_ok=false;print("UNSAFE ASH SAMPLE ",z," ",h);break
  lane.append(h.position)
 check(lane_ok and lane.size()==93,"93 actual ash lane samples from freight deck to native caldera at local z−17, no lava contact")
 var candidate_exit:Vector3=wharf.to_global(Vector3(.65,0,-17))
 var safe:=tail_graph(graph,vis)
 var exit_id:=safe.get_closest_point(candidate_exit)
 var goal_id:=safe.get_closest_point(goal)
 print("TAIL SAFE GRAPH ",safe.get_point_count()," entry ",safe.get_point_position(exit_id)," goal ",safe.get_point_position(goal_id))
 var tail:=safe.get_point_path(exit_id,goal_id)
 safe.clear()
 var tail_ok:=tail.size()>2 and tail[0].distance_to(candidate_exit)<.9 and tail[-1].distance_to(goal)<.9
 check(tail_ok,"native collision/visual-envelope conservative caldera tail avoids original basalt and prop blockers")
 if lane_ok and tail_ok and route_deck.size()>2:
  full=route_deck.duplicate();full.append_array(lane);full.append_array(tail);full.append(goal)
 print("CONTINUOUS ROUTE ",full.size())
 if not full.is_empty():
  # Advisory sampled visual contact check. Existing SeatedDockJoinery at
  # the public fire overlaps the conservative body slab; no live route
  # obstruction observed. This is not a device-render or model skin audit.
  var visual=load("res://scripts/world/monk_capture_site_survey.gd");var cache={};var blockers={}
  for u in full:
   var b3:=AABB(u+Vector3(-.46,.23,-.46),Vector3(.92,.85,.92))
   for row in vis.rows:
    if row[2]==high.rock.notes.mouths or not row[0].intersects(b3):continue
    if visual.visually_blocked([row],b3,cache):
     var label:String=row[3] if row.size()>3 else row[2].resource_path+" "+str(row[0])
     if not blockers.has(label):blockers[label]=[u,0]
     blockers[label][1]+=1
  for label in blockers:print("ADVISORY VISUAL CONTACT ",label," ",blockers[label])
  check(blockers.keys().all(func(label):return String(label).contains("SeatedDockJoinery") and blockers[label][0].distance_to(ret.center)<4.0),"sampled common route upper-body envelope clear except existing checkpoint-side joinery advisory")
  check(full[0].distance_to(start)<.8 and full[-1].distance_to(goal)<.02,"continuous surveyed floor route connects public Brassworks approach to exact candidate")
  for seat in 2:
   var who:="stiffles" if seat==0 else "larry"
   var pad:Vector3=ret.pads[seat]-Vector3.UP
   var begin:=graph.get_point_path(graph.get_closest_point(pad),graph.get_closest_point(wharf.to_global(Vector3(0,.84,29))))
   var route:=PackedVector3Array([pad]);route.append_array(begin);route.append_array(lane);route.append_array(tail);route.append(goal)
   check(begin.size()>2 and begin[0].distance_to(pad)<.9,"actual own public seat pad connects to shared wharf approach "+who)
   var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p%d_"%(seat+1));pet.controlled=true;root.add_child(pet)
   pet.global_position=ret.pads[seat];pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for j in 30:await physics_frame
   var respawns=[0]
   pet.respawned.connect(func():respawns[0]+=1)
   var ok=await walk(pet,route)
   check(ok and pet.global_position.distance_to(goal)<.55,who+" actual Pet reaches exact nominated pocket from own BrassworksYardFire seat pad")
   if ok:
    var back:=route.duplicate();back.reverse()
    var returned=await walk(pet,back)
    check(returned and pet.global_position.distance_to(pad)<.55,who+" actual Pet walks back to own exact BrassworksYardFire seat pad")
   check(respawns[0]==0 and not pet.fainted,who+" no respawn/death or unexpected movement on continuous roundtrip")
   pet.queue_free();await process_frame
 else:check(false,"unable to certify continuous route")
 check(get_nodes_in_group("dimension_capture").is_empty() and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture creature or portal instantiated")
 vis.clear();graph.clear()
 finish()

func finish()->void:
 print("BRASS CONTINUOUS SUMMARY ",good,"/",good+bad)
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
  if a.position.y>175. or a.end.y<170. or not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(Rect2(-246,-939,90,70)):continue
  var lo:=Vector2i(floori(a.position.x/4.),floori(a.position.z/4.));var hi:=Vector2i(floori(a.end.x/4.),floori(a.end.z/4.))
  for x in range(lo.x,hi.x+1):
   for z in range(lo.y,hi.y+1):
    var k:=Vector2i(x,z)
    if not buckets.has(k):buckets[k]=[]
    buckets[k].append(row)
 var cache={}
 var visual=load("res://scripts/world/monk_capture_site_survey.gd")
 for ix in range(-410,-265):
  for iz in range(-1565,-1450):
   var uv:=Vector2(ix*step,iz*step)
   var h:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(uv.x,173.25,uv.y),Vector3(uv.x,168.,uv.y),1))
   if h.is_empty() or absf(h.position.y-172.)>4.0 or h.normal.y<.70 or not route_lava_clear(h.position,.35):continue
   # Confirm a standing capsule is not perched on a rail, isolated roof,
   # or ledge. Actual ray/collider, not terrain height prediction.
   var feet=true
   for d:Vector2 in [Vector2(.35,0),Vector2(-.35,0),Vector2(0,.35),Vector2(0,-.35)]:
    var q:=uv+d
    var foot:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x,173.25,q.y),Vector3(q.x,168.,q.y),1))
    if foot.is_empty() or foot.normal.y<.68 or absf(foot.position.y-h.position.y)>.25:feet=false;break
   if not feet:continue
   probe.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.03)
   if not space.intersect_shape(probe,1).is_empty():continue
   var box:=AABB(h.position+Vector3(-.44,.20,-.44),Vector3(.88,1.68,.88))
   var rows=[]
   var lo:=Vector2i(floori(box.position.x/4.),floori(box.position.z/4.));var hi:=Vector2i(floori(box.end.x/4.),floori(box.end.z/4.))
   for x in range(lo.x,hi.x+1):
    for z in range(lo.y,hi.y+1):rows.append_array(buckets.get(Vector2i(x,z),[]))
   # Physical-only route proposal; actual visuals checked later.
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
 var last:Vector3=pet.global_position
 var moved:=0.
 var longest:=0.
 for tick in 14000:
  var current:Vector3=pet.global_position
  var stride:=current.distance_to(last);moved+=stride;longest=maxf(longest,stride);last=current
  if stride>1. or pet.fainted or not route_lava_clear(current,.35):
   print("INVALID MOVEMENT ",stride," ",current," lava edge ",nearest_lava(current));return false
  if i>=path.size():
   pet.forced={"move":Vector3.ZERO}
   print("ACTUAL MOVEMENT ",pet.char_name," metres ",moved," max frame ",longest," end ",pet.global_position," grounded ",pet.is_on_floor())
   return pet.is_on_floor()
  var gap:Vector3=path[i]-pet.global_position
  var horiz:=Vector2(gap.x,gap.z).length()
  if horiz<.42:
   if absf(gap.y)>.9:print("wrong height ",pet.global_position," expected ",path[i]);return false
   i+=1;stalled=0;best=INF;continue
  if horiz<best-.02:best=horiz;stalled=0
  else:stalled+=1
  if stalled>120:
   print("stuck ",pet.global_position," target ",path[i]," velocity ",pet.velocity," on_floor ",pet.is_on_floor()," wall ",pet.is_on_wall()," jump? ",pet.glide)
   for n in pet.get_slide_collision_count():
    var hit=pet.get_slide_collision(n)
    print("BLOCK ",hit.get_collider().get_path()," normal ",hit.get_normal()," at ",hit.get_position())
   return false
  if not route_lava_clear(pet.global_position,.35):print("unsafe lava ",pet.global_position," edge ",nearest_lava(pet.global_position));return false
  pet.forced={"move":Vector3(gap.x,0,gap.z).normalized()*.65}
  await physics_frame
 return false


func nearest_lava(at:Vector3)->float:
 var best:=INF
 for row in level.gloom.lava_pools:
  var pos:Vector3=row[0]
  best=minf(best,Vector2(pos.x,pos.z).distance_to(Vector2(at.x,at.z))-float(row[1]))
 return best

func route_lava_clear(at:Vector3,margin:float)->bool:
 return at.y>=level.gloom.c.y+.60 or nearest_lava(at)>margin

## Spatially indexed actual source triangles in the caldera tail. Read-only,
## candidate QA helper; no changes to the native render or collision.
func tail_graph(graph:AStar3D,vis:Dictionary)->AStar3D:
 var bounds:=Rect2(-232,-934,34,34)
 var bins:Dictionary={}
 var cache:Dictionary={}
 for row in vis.rows:
  var broad:AABB=row[0]
  if row[2]==high.rock.notes.mouths or broad.end.y<171.9 or broad.position.y>174. or not Rect2(broad.position.x,broad.position.z,broad.size.x,broad.size.z).intersects(bounds):continue
  var mesh:Mesh=row[2]
  if not cache.has(mesh):cache[mesh]=mesh.get_faces()
  var faces:PackedVector3Array=cache[mesh]
  var tf:Transform3D=row[1]
  for j in range(0,faces.size(),3):
   var a:=tf*faces[j];var b:=tf*faces[j+1];var c:=tf*faces[j+2]
   var box:=AABB(a,Vector3.ZERO).expand(b).expand(c).grow(.001)
   if box.end.y<171.9 or box.position.y>174. or not Rect2(box.position.x,box.position.z,maxf(.002,box.size.x),maxf(.002,box.size.z)).intersects(bounds):continue
   var lo:=Vector2i(floori(maxf(box.position.x,bounds.position.x)/2.),floori(maxf(box.position.z,bounds.position.y)/2.))
   var hi:=Vector2i(floori(minf(box.end.x,bounds.end.x)/2.),floori(minf(box.end.z,bounds.end.y)/2.))
   for x in range(lo.x,hi.x+1):
    for z in range(lo.y,hi.y+1):
     var key:=Vector2i(x,z)
     if not bins.has(key):bins[key]=[]
     bins[key].append([box,[a,b,c]])
 var safe:=AStar3D.new()
 var visual=load("res://scripts/world/monk_capture_site_survey.gd")
 for id:int in graph.get_point_ids():
  var at:=graph.get_point_position(id)
  if not bounds.has_point(Vector2(at.x,at.z)) or absf(at.y-172.)>1.3:continue
  # Conservative standing cylinder, floor decorative coating excluded.
  var box:=AABB(at+Vector3(-.58,.23,-.58),Vector3(1.16,1.42,1.16))
  var lo:=Vector2i(floori(box.position.x/2.),floori(box.position.z/2.));var hi:=Vector2i(floori(box.end.x/2.),floori(box.end.z/2.))
  var blocked:=false
  for x in range(lo.x,hi.x+1):
   for z in range(lo.y,hi.y+1):
    for tri in bins.get(Vector2i(x,z),[]):
     if tri[0].intersects(box) and visual._cylinder_intersects(tri[1],box):blocked=true;break
    if blocked:break
   if blocked:break
  if not blocked:safe.add_point(id,at)
 for id:int in safe.get_point_ids():
  for neighbor:int in graph.get_point_connections(id):
   if neighbor>id and safe.has_point(neighbor):safe.connect_points(id,neighbor)
 return safe
