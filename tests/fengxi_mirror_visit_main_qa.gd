extends "res://tests/niu_mirror_visit_main_qa.gd"
## Real resident Main. Explicit review only. No beast actor/receipt/grant.
func _initialize()->void:
 create_timer(900.).timeout.connect(quit.bind(2))
 run.call_deferred()
# Exact prior native-city connector test tolerances. A real Pet box on
# a sloped source plane rests at highest footprint support, not center.
# No geometry/action/entry rule is relaxed by this fixture.
func walk_city(pet,path:PackedVector3Array,source:Node)->bool:
 var i:=0;var stalled:=0;var best:=INF
 for tick in 20000:
  if i>=path.size():pet.forced={"move":Vector3.ZERO};return true
  var gap:Vector3=path[i]-pet.global_position
  var horizontal:=Vector2(gap.x,gap.z).length()
  if horizontal<.38:
   if absf(gap.y)>.9 and not actual_city_support(pet,path[i],source):
    print("FENGXI LIVE SLOPE FAIL ",pet.global_position," expected ",path[i]," grounded ",pet.is_on_floor()," normal ",pet.get_floor_normal())
    return false
   i+=1;stalled=0;best=INF;continue
  if horizontal<best-.02:best=horizontal;stalled=0
  else:stalled+=1
  if stalled>100:
   print("FENGXI LIVE ROUTE BLOCK ",pet.global_position," -> ",path[i])
   for j in pet.get_slide_collision_count():
    print("FENGXI LIVE NATIVE CONTACT ",pet.get_slide_collision(j).get_collider().get_path()," ",pet.get_slide_collision(j).get_normal())
   return false
  pet.forced={"move":Vector3(gap.x,0,gap.z).normalized()*.65}
  await physics_frame
 return false
func actual_city_support(pet,target:Vector3,source:Node)->bool:
 if not pet.is_on_floor() or pet.get_floor_normal().y<cos(deg_to_rad(50.)) or absf(pet.global_position.y-target.y)>1.45:return false
 var p:Vector3=pet.global_position
 var half:float=pet.col.shape.size.x*.5
 var top:float=-INF;var center:float=-INF;var ok:=false
 for offset:Vector2 in [Vector2.ZERO,Vector2(-half,-half),Vector2(half,-half),Vector2(-half,half),Vector2(half,half),Vector2(half,0),Vector2(-half,0),Vector2(0,half),Vector2(0,-half)]:
  var q:=p+Vector3(offset.x,0,offset.y)
  var h:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.18,q-Vector3.UP*1.7,1,[pet.get_rid()]))
  if h.is_empty() or not source.is_ancestor_of(h.collider):continue
  top=maxf(top,h.position.y)
  if offset==Vector2.ZERO:center=h.position.y
  if h.normal.y>=cos(deg_to_rad(50.)):ok=true
 var fits:=ok and is_finite(center) and is_finite(top) and absf(p.y-top)<.38 and absf(p.y-center)<1.1
 if not fits:print("FENGXI LIVE SLOPE SUPPORT FAIL top ",top," center ",center," position ",p," target ",target)
 return fits
func run()->void:
 seed(42)
 SURVEY=load("res://scripts/world/lanterncity_capture_site_survey.gd")
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
 root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing():await process_frame
 main.start(1,0);await frames(30)
 g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
 runtime=main.get_node_or_null("MartyDisturbanceRuntime")
 var a=main.player(1);var b=main.player(2);var p=a.pet;var p2=b.pet
 check(not is_instance_valid(runtime.fengxi),"normal Main does not mount public Fengxi review")
 check(runtime.enable_native_fengxi_review(),"explicit named native review, not campaign activation")
 var site=runtime.fengxi
 g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
 var mansion=lv.get_node("ScaryMansion")
 var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
 place(p2,mansion.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15)
 place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);await frames(20)
 check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"native physical approach to authentic Marty")
 await tap(p,1)
 check(g.marty_disturbance.row(1).has_talisman and not g.marty_disturbance.row(2).has_talisman,"actual personal Marty acceptance/device")
 var ret=SURVEY.inspect_public_approach(lv,chart)
 check(ret.approach_ready and not ret.return_ready,"authentic original city public pads source survey")
 if not ret.approach_ready:await finish_main();return
 var route=load("res://tests/fengxi_connector_qa.gd").ROUTE_XZ
 var path=PackedVector3Array()
 for xz in route:
  var h=SURVEY.floor_at(lv,xz)
  if h.is_empty():break
  path.append(h.position)
 check(path.size()==route.size(),"actual Main original source connector native floors")
 if path.size()!=route.size():await finish_main();return
 # Disposable physical fixture starts at genuine registered public pad,
 # not a fabricated claim of completing whole game route or new kettle.
 place(p,ret.pads[2]);await frames(16)
 var reached=await walk_city(p,path,lv)
 check(reached,"actual mapped native physical walk from city pad to original eastern tear")
 if not reached:await finish_main();return
 await frames(20)
 print("FENGXI ACTUAL SURVEY ",site.survey)
 for tick in 1800:
  if site.prepared:break
  await process_frame
 check(is_instance_valid(site.trace) and site.prepared and not site.room.visible,"source-native tear and prewarmed hidden copied city")
 if not site.prepared:await finish_main();return
 # If the exact original route endpoint's current body support slope is
 # unsuitable for exact roundtrip seating, inspect actual native candidate
 # footing within tear reach and physically walk to it. Never teleport.
 if site._pose_fit(p,p.global_position,false).is_empty():
  var candidates:Array[Vector3]=[]
  for r:float in [.4,.8,1.2,1.6,2.0]:
   for i in 12:
    var dir=Vector2.from_angle(TAU*float(i)/12.)*r
    var at=site.trace_at+Vector3(dir.x,0,dir.y)
    var fit=site._pose_fit(p,at,false)
    if not fit.is_empty():candidates.append(fit.at)
  candidates.sort_custom(func(m,n):return m.distance_squared_to(p.global_position)<n.distance_squared_to(p.global_position))
  if not candidates.is_empty():await walk_city(p,PackedVector3Array([candidates[0]]),lv)
  await frames(10)
 check(p.global_position.distance_to(site.trace_at)<2.6 and p.is_on_floor() and site._trace_supported(),"actual native grounded arrival within discovered tear reach")
 print("FENGXI LIVE SOURCE BODY ",site._pose_fit(p,p.global_position,false)," p ",p.global_position," trace ",site.trace_at)
 var src=p.global_position;var p2src=p2.global_position;var p2hp=p2._injury_sources.duplicate(true);var p2env=b.cam.cam.environment;var p2far=b.cam.cam.far
 var baseline=economy();var marty_baseline=g.marty_disturbance.row(1).duplicate(true)
 var heading=p.facing;var yaw=a.cam.yaw;var pitch=a.cam.pitch
 await tap(p,1);await frames(30)
 check(not site.owns(p) and p.global_position.distance_to(src)<.8,"plain B never enters Fengxi")
 check(runtime.request_talisman_use(p,2)=="unavailable","foreign seat device use denied")
 check(await use_inventory(1),"actual native personal Inventory button")
 await frames(45)
 print("FENGXI ENTRY ",p.global_position," expected ",site.room.native_entry.global_position," active ",site.active)
 check(site.owns(p) and p.global_position.distance_to(site.room.native_entry.global_position)<3.,"actual native dimensional entry from original tear")
 if not site.owns(p):await finish_main();return
 check(p.facing.dot(heading)>.95 and absf(angle_difference(a.cam.yaw,yaw))<.35 and absf(a.cam.pitch-pitch)<.15,"actual relative heading and camera orientation")
 var mask=site.room.review_render_mask
 check(site.room.visible and mask>0 and a.cam.cam.environment==site.room.review_environment and a.cam.cam.far==420.,"native private owner camera/style and copied city")
 check((a.cam.cam.cull_mask&mask)!=0 and (b.cam.cam.cull_mask&mask)==0 and site.room.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"all copied geometry owner-only render layer")
 check(p2.global_position.distance_to(p2src)<1. and p2._injury_sources==p2hp and b.cam.cam.environment==p2env and b.cam.cam.far==p2far,"actual passive ordinary seat unchanged")
 check(not main.play_as(a,"Larry") and not main.dungeon_prepare_network(),"no detached roster or unsupported network start")
 var board_path=PackedVector3Array()
 for i in range(route.size()-1,11,-1):
  var uv=route[i]-Vector2(site.SITE.SOURCE_ORIGIN.x,site.SITE.SOURCE_ORIGIN.z)
  board_path.append(site.room.to_global(Vector3(uv.x,site.room.ground_y(uv.x,uv.y),uv.y)))
 board_path.append(site.room.native_arena.global_position)
 check(await walk_city(p,board_path,site.room),"real owner walks copied recognizable city into lower-market arena")
 board_path.reverse()
 check(await walk_city(p,board_path,site.room),"real owner walks copied city back to counterpart")
 await tap(p,1);await frames(45)
 check(not site.owns(p) and p.global_position.distance_to(src)<1.5 and not site.room.visible,"actual mapped B exact source return and hidden room")
 check(economy()==baseline and g.marty_disturbance.row(1)==marty_baseline and not g.marty_disturbance.row(2).has_talisman,"no economy, checkpoint or capture mutation")
 check(await use_inventory(1),"actual repeated personal Inventory use")
 await frames(45)
 check(site.owns(p),"real repeat entry")
 if site.owns(p):
  # Test-only genuine physics obstruction placed at exact saved source.
  # Original city remains untouched after fixture cleanup.
  var obstacle=StaticBody3D.new();obstacle.name="DisposableSourceReturnObstruction";obstacle.collision_layer=1;obstacle.collision_mask=0
  var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(1.4,1.4,1.4);shape.shape=box;obstacle.add_child(shape)
  main.add_child(obstacle);obstacle.global_position=site.active.source+Vector3.UP*.70
  await frames(6)
  check(site._pose_fit(p,site.active.source,false).is_empty(),"actual native return blocked by real disposable source obstacle")
  await tap(p,1);await frames(45)
  check(not site.owns(p) and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2. and not site.room.visible,"actual blocked return falls back to existing ordinary native kettle")
  obstacle.queue_free();await frames(8)
  check(economy()==baseline and g.marty_disturbance.row(1)==marty_baseline,"blocked return grants no checkpoint, receipt or reward")
  # Reuse genuine original registered city pad as disposable start and
  # walk native source geometry again; no direct tear relocation.
  place(p,ret.pads[2]);await frames(16)
  var again=await walk_city(p,path,lv)
  if again and p.global_position.distance_to(src)>.5:again=await walk_city(p,PackedVector3Array([src]),lv)
  await frames(10)
  check(again and p.is_on_floor() and site._trace_supported(),"real renewed original native city approach after blocked fallback")
  if not again:await finish_main();return
  check(await use_inventory(1),"actual third fresh device use after blocked fallback")
  await frames(45)
  check(site.owns(p),"native re-entry after safe fallback")
  if site.owns(p):
   check(p.die(),"native Pet lethal recovery fixture, not a capture battle")
   for tick in 420:
    if not p.death_active and not site.owns(p):break
    await physics_frame
   check(not site.owns(p) and not p.death_active and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2.,"Native ordinary kettle KO recovery")
   check(not site.room.visible and a.cam.cam.far!=420. and economy()==baseline and g.marty_disturbance.row(1)==marty_baseline,"KO owner private view release, no capture reward/checkpoint")
 check(runtime.stop_native_fengxi_review() and not site.review and not is_instance_valid(site.room) and runtime.mirror.is_physics_processing(),"explicit safe Fengxi end restores normal Niu Hu review-independent readiness")
 await verify_ordinary_niu(p)
 await finish_main()

## Separate native regression after actual Fengxi teardown. The old
## Lantern original survey rejects occupied real pads; after KO P1
## actually stands at that exact ordinary checkpoint. Walk clear first.
func verify_ordinary_niu(p)->void:
 await frames(12)
 SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
 var niu=runtime.mirror
 for tick in 2400:
  if niu.prepared:break
  await process_frame
 print("FENGXI RETIRE NIU WARM prepared=",niu.prepared," preparing=",niu.preparing," attempted=",niu._prewarm_attempted," campaign=",niu.campaign_available()," physics=",niu.is_physics_processing()," current=",p.global_position," ledger=",g.marty_disturbance.row(1))
 check(niu.prepared and not niu.room.visible,"real ordinary Niu Hu hidden source prewarm after review retirement")
 check(niu.campaign_available() and not niu.review,"real ordinary Niu Hu public campaign authority restored")
 if not niu.prepared or not niu.campaign_available():return
 var prior=SURVEY.inspect_return(lv,chart)
 if not prior.return_ready:
  var probe=load("res://scripts/upper_route_checkpoints.gd")
  for fire in lv.campfires:
   if not is_instance_valid(fire) or fire.get_meta("checkpoint_site","")!=SURVEY.RETURN_SITE or fire.global_position.distance_to(SURVEY.RETURN_FIRE)>.12:continue
   for pad:Vector3 in fire.seat_pads:
    var h=probe._floor_at(space,pad-Vector3.UP,1.)
    print("FENGXI RETIRE OLD KETTLE OCCUPANCY pad=",pad," floor=",h.get("position",Vector3.INF)," body=",h.get("collider")," standing=",not h.is_empty() and probe._standing_clear(space,h.position)," drop=",probe._full_body_lands(space,pad)," currentP1=",p.global_position)
  var clearance_graph=build_graph();var current=clearance_graph.get_closest_point(p.global_position)
  var options:Array=[]
  for id in clearance_graph.get_point_ids():
   var at=clearance_graph.get_point_position(id)
   if at.distance_to(SURVEY.RETURN_FIRE)<6. or at.distance_to(SURVEY.RETURN_FIRE)>10.:continue
   options.append([at.distance_to(p.global_position),id])
  options.sort_custom(func(m,n):return m[0]<n[0])
  var clear_path=PackedVector3Array()
  for candidate in options:
   var selected=clearance_graph.get_point_path(current,candidate[1])
   if selected.size()>2:clear_path=selected;break
  check(clear_path.size()>2 and await walk(p,clear_path),"actual owner physically walks clear of occupied old Lantern return pads")
  await frames(12)
 var old_ret=SURVEY.inspect_return(lv,chart)
 print("FENGXI RETIRE NIU ACTUAL RETURN ",old_ret," current ",p.global_position)
 check(old_ret.return_ready,"strict ordinary exact old Lantern source pad resurvey after physical clearance")
 if not old_ret.return_ready:return
 var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT)
 var graph=build_graph();var target=graph.get_closest_point(floor.position);var origin=graph.get_closest_point(p.global_position)
 var old_path=graph.get_point_path(origin,target)
 check(old_path.size()>2 and await walk(p,old_path),"real ordinary Niu Hu original continuous physical route after Fengxi retirement")
 await frames(8)
 var old_origin=p.global_position
 check(await use_inventory(1),"ordinary live Niu Hu inventory activation after Fengxi review")
 await frames(65)
 check(niu.owns(p) and niu._campaign_visit() and is_instance_valid(niu.battle_actor) and niu.battle_actor.campaign_authorized,"genuine normal Niu Hu production actor actually mounted after review retirement")
 if niu.owns(p):
  await tap(p,1);await frames(50)
 check(not niu.owns(p) and p.global_position.distance_to(old_origin)<1.5 and not g.marty_disturbance.has_stabilized_niu(1),"actual normal Niu Hu physical return, no fabricated stabilization")
 var site=runtime.fengxi
 check(runtime.enable_native_fengxi_review() and runtime.fengxi==site and site.review,"explicit Fengxi review restart after ordinary Niu Hu safe return")
 check(runtime.stop_native_fengxi_review() and not site.review and runtime.mirror.is_physics_processing(),"second explicit native review retirement restores ordinary runtime")
 check(main.dungeon_prepare_network(),"idle review cleanup permits ordinary networking preparation")
