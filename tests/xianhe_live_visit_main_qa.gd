extends "res://tests/niu_mirror_visit_main_qa.gd"
## Current actual resident Main, strictly explicit debug review.
## Native actual original north-road source shoulder 17/17.
const ROUTE:Array=[Vector2(-54.59734,-855.7552),Vector2(-52.32125,-857.7095),Vector2(-53.,-858.5)]
func _initialize()->void:
 create_timer(900.).timeout.connect(quit.bind(2))
 run.call_deferred()
func run()->void:
 seed(42)
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
 root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing():await process_frame
 main.start(1,0);await frames(30)
 g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
 runtime=main.get_node_or_null("MartyDisturbanceRuntime")
 var a=main.player(1);var b=main.player(2);var p=a.pet;var p2=b.pet
 check(not is_instance_valid(runtime.xianhe),"normal Main no unapproved Xianhe activation")
 check(runtime.enable_native_xianhe_review(),"strict independent actual bridge native review")
 var site=runtime.xianhe
 g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
 var mansion=lv.get_node("ScaryMansion")
 var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
 place(p2,mansion.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15)
 place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);await frames(20)
 check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"native physical approach to authentic Marty")
 await tap(p,1)
 check(g.marty_disturbance.row(1).has_talisman and not g.marty_disturbance.row(2).has_talisman,"actual personal Marty acceptance/device")
 var path:Array=[]
 var reg=load("res://scripts/world/alternate_dimension_location_registry.gd")
 var bridge=reg.resolve_owner(lv,"bridge")
 check(is_instance_valid(bridge) and bridge.get_meta("stone_span_m",0.)==40. and bridge.get_meta("open_water_arches",0)==3,"actual exact owner confirmed source bridge")
 for xz:Vector2 in ROUTE:
  var y:float=lv.high.land_face_y(xz.x,xz.y)
  var h=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(xz.x,y+4.,xz.y),Vector3(xz.x,y-5.,xz.y),1,[p.get_rid()]))
  if h.is_empty() or h.collider!=lv.high.get_node_or_null("Land/Ground"):break
  path.append(h.position)
 check(path.size()>2 and path.size()==ROUTE.size(),"actual original native pre-certified hidden source shoulder route")
 if path.size()<3 or path.size()!=ROUTE.size():await finish_main();return
 place(p,path[0]+Vector3.UP*.12);await frames(16)
 check(await walk_small(p,path),"actual mapped native original road approach")
 for tick in 1800:
  if site.prepared:break
  await process_frame
 check(is_instance_valid(site.trace) and site.prepared and not site.room.visible,"actual native source tear and hidden counterpart prewarm")
 if not site.prepared:await finish_main();return
 check(p.is_on_floor() and site._trace_supported() and not site._pose_fit(p,p.global_position,false).is_empty(),"actual exact active body source return fit")
 var src=p.global_position;var p2src=p2.global_position;var p2hp=p2._injury_sources.duplicate(true);var p2env=b.cam.cam.environment;var p2far=b.cam.cam.far
 var baseline=economy();var marty_baseline=g.marty_disturbance.row(1).duplicate(true)
 var heading=p.facing;var yaw=a.cam.yaw;var pitch=a.cam.pitch
 await tap(p,1);await frames(30)
 check(not site.owns(p) and p.global_position.distance_to(src)<.8,"plain B never enters Xianhe")
 check(runtime.request_talisman_use(p,2)=="unavailable","foreign seat device use denied")
 check(await use_inventory(1),"actual native personal Inventory button")
 await frames(65)
 check(site.owns(p) and p.global_position.distance_to(site.active.mirror_origin)<1.,"actual native dimensional entry to certified counterpart bridge")
 if not site.owns(p):await finish_main();return
 check(p.facing.dot(heading)>.95 and absf(angle_difference(a.cam.yaw,yaw))<.35 and absf(a.cam.pitch-pitch)<.15,"actual native character and camera heading preserved")
 var mask=site.room.render_mask
 check(site.room.visible and mask>0 and a.cam.cam.environment==site.room.review_environment and a.cam.cam.far==420.,"actual private atmosphere and copied bridge visible")
 check((a.cam.cam.cull_mask&mask)!=0 and (b.cam.cam.cull_mask&mask)==0 and site.room.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"owner-only counterpart geometry and camera")
 check(p2.global_position.distance_to(p2src)<1. and p2._injury_sources==p2hp and b.cam.cam.environment==p2env and b.cam.cam.far==p2far,"unrelated ordinary seat no private effect")
 check(not main.play_as(a,"Larry") and not main.dungeon_prepare_network(),"no detached actor swap or unsupported network start")
 var mirror_src=p.global_position
 var rr:Array=[]
 for z:float in [-825.,-821.,-817.,-813.,-809.]:
  rr.append(site.room.to_global(site.room.deck_at(z)))
 rr.sort_custom(func(m,n):return m.distance_squared_to(mirror_src)<n.distance_squared_to(mirror_src))
 check(await walk_small(p,rr),"actual native copied original bridge walking")
 rr.reverse();rr.append(mirror_src)
 check(await walk_small(p,rr),"actual native copied bridge walk back to tear")
 await tap(p,1);await frames(45)
 check(not site.owns(p) and p.global_position.distance_to(src)<1.5 and not site.room.visible,"actual mapped B exact source return")
 check(economy()==baseline and g.marty_disturbance.row(1)==marty_baseline and not g.marty_disturbance.row(2).has_talisman,"no economy checkpoint or capture mutation")
 check(await use_inventory(1),"actual repeated personal Inventory use")
 await frames(65)
 check(site.owns(p),"real repeat entry")
 if site.owns(p):
  var obstacle=StaticBody3D.new();obstacle.name="DisposableSourceReturnObstruction";obstacle.collision_layer=1;obstacle.collision_mask=0
  var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(1.4,1.4,1.4);shape.shape=box;obstacle.add_child(shape)
  main.add_child(obstacle);obstacle.global_position=site.active.source+Vector3.UP*.70
  await frames(6)
  check(site._pose_fit(p,site.active.source,false).is_empty(),"actual native return blocked by real source obstacle")
  await tap(p,1);await frames(45)
  check(not site.owns(p) and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2. and not site.room.visible,"blocked return existing ordinary native kettle")
  obstacle.queue_free();await frames(8)
  check(economy()==baseline and g.marty_disturbance.row(1)==marty_baseline,"blocked actual native return not a new checkpoint or capture")
  place(p,path[0]+Vector3.UP*.12);await frames(15)
  check(await walk_small(p,path),"actual renewed source road approach after ordinary kettle fallback")
  check(await use_inventory(1),"actual third fresh personal Inventory route")
  await frames(65)
  check(site.owns(p),"actual native re-entry after safe fallback")
  if site.owns(p):
   check(p.die(),"actual native Pet lethal recovery fixture, not battle damage")
   for tick in 420:
    if not p.death_active and not site.owns(p):break
    await physics_frame
   check(not site.owns(p) and not p.death_active and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2.,"native lethal ordinary checkpoint return")
   check(not site.room.visible and a.cam.cam.far!=420. and economy()==baseline and g.marty_disturbance.row(1)==marty_baseline,"native KO camera cleanup no capture reward or checkpoint")
 check(runtime.stop_native_xianhe_review() and not site.review and not is_instance_valid(site.room) and runtime.mirror.is_physics_processing(),"safe explicit Xianhe teardown restores ordinary encounter readiness")
 await verify_ordinary_niu(p)
 await finish_main()
func walk_small(p,path:Array)->bool:
 for pt:Vector3 in path:
  var reached=false
  for i in 600:
   var d=(pt-p.global_position).slide(Vector3.UP)
   if p.fainted or p.death_active:return false
   if d.length()<.19 and absf(pt.y-p.global_position.y)<.4 and p.is_on_floor():reached=true;break
   p.forced={"move":d.normalized()*clampf(d.length()*.72,.12,.65)};await physics_frame
  if not reached:print("XIANHE MAIN NATIVE WALK STALL ",p.global_position," -> ",pt);return false
 p.forced={"move":Vector3.ZERO};return true

## Xianhe-specific compatibility. Never call a different review fixture.
func verify_ordinary_niu(p)->void:
 await frames(12)
 SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
 var niu=runtime.mirror
 for tick in 2400:
  if niu.prepared:break
  await process_frame
 print("XIANHE RETIRE NIU WARM prepared=",niu.prepared," preparing=",niu.preparing," attempted=",niu._prewarm_attempted," campaign=",niu.campaign_available()," physics=",niu.is_physics_processing()," current=",p.global_position," ledger=",g.marty_disturbance.row(1))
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
    print("XIANHE RETIRE OLD KETTLE OCCUPANCY pad=",pad," floor=",h.get("position",Vector3.INF)," body=",h.get("collider")," standing=",not h.is_empty() and probe._standing_clear(space,h.position)," drop=",probe._full_body_lands(space,pad)," currentP1=",p.global_position)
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
  var before:Vector3=p.global_position
  # The previous actual test reached legal native pad clearance before its
  # final arbitrary graph waypoint. Stop as soon as the real five-pad
  # physical objective is established; no teleport or ignored obstruction.
  for waypoint in clear_path:
   if not await walk(p,PackedVector3Array([waypoint])):break
   await frames(3)
   if SURVEY.inspect_return(lv,chart).return_ready:break
  p.forced={"move":Vector3.ZERO};await frames(12)
  check(p.global_position.distance_to(before)>.65 and SURVEY.inspect_return(lv,chart).return_ready,"actual mapped physical clearance of occupied ordinary five-pad return")
 var old_ret=SURVEY.inspect_return(lv,chart)
 print("XIANHE RETIRE NIU ACTUAL RETURN ",old_ret," current ",p.global_position)
 check(old_ret.return_ready,"strict ordinary exact old Lantern source pad resurvey after physical clearance")
 if not old_ret.return_ready:return
 var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT)
 var graph=build_graph();var target=graph.get_closest_point(floor.position);var origin=graph.get_closest_point(p.global_position)
 var old_path=graph.get_point_path(origin,target)
 check(old_path.size()>2 and await walk(p,old_path),"real ordinary Niu Hu original continuous physical route after Xianhe retirement")
 await frames(8)
 var old_origin=p.global_position
 check(await use_inventory(1),"ordinary live Niu Hu inventory activation after Xianhe review")
 await frames(65)
 check(niu.owns(p) and niu._campaign_visit() and is_instance_valid(niu.battle_actor) and niu.battle_actor.campaign_authorized,"genuine normal Niu Hu production actor actually mounted after review retirement")
 if niu.owns(p):
  await tap(p,1);await frames(50)
 check(not niu.owns(p) and p.global_position.distance_to(old_origin)<1.5 and not g.marty_disturbance.has_stabilized_niu(1),"actual normal Niu Hu physical return, no fabricated stabilization")
 var site=runtime.xianhe
 check(runtime.enable_native_xianhe_review() and runtime.xianhe==site and site.review,"explicit Xianhe review restart after ordinary Niu Hu safe return")
 check(runtime.stop_native_xianhe_review() and not site.review and runtime.mirror.is_physics_processing(),"second explicit Xianhe native review retirement restores ordinary runtime")
 check(main.dungeon_prepare_network(),"idle review cleanup permits ordinary networking preparation")
