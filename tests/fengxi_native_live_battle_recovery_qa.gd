extends "res://tests/fengxi_native_live_battle_main_qa.gd"
## Actual live native phase obstruction and real three-tusk KO; no direct
## death injection, receipt, public activation or world source changes.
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
 check(runtime.enable_native_fengxi_battle_review(),"explicit named native actual battle review, not campaign activation")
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
 check(await use_inventory(1),"actual personal Inventory enters Fengxi battle review")
 await frames(65)
 var live=site.battle_runtime
 check(site.owns(p) and is_instance_valid(live) and is_instance_valid(live.actor) and live.actor.active,"actual live native source boar mounts only after owner arrival")
 if not site.owns(p) or not is_instance_valid(live) or not is_instance_valid(live.actor):await finish_main();return
 var beast=live.actor
 check(beast.remaining_contacts==6 and live.authorizes_native_actor(beast,p,1,live.lease) and not live.authorizes_native_actor(beast,p2,2,live.lease),"actual six-contact lease, exact owner and no unrelated seat")
 var mask=site.room.review_render_mask
 check(beast.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask) and (b.cam.cam.cull_mask&mask)==0,"actual native beast private render isolation")
 var source_center=site.room.native_arena.global_position
 var boss_origin=beast.global_position
 var board_path=PackedVector3Array()
 for i in range(route.size()-1,14,-1):
  var uv=route[i]-Vector2(site.SITE.SOURCE_ORIGIN.x,site.SITE.SOURCE_ORIGIN.z)
  board_path.append(site.room.to_global(Vector3(uv.x,site.room.ground_y(uv.x,uv.y),uv.y)))
 check(await walk_city(p,board_path,site.room),"actual owner walks copied original city to lower-market outer approach")
 var pressure_path=PackedVector3Array()
 for i in range(14,11,-1):
  var uv=route[i]-Vector2(site.SITE.SOURCE_ORIGIN.x,site.SITE.SOURCE_ORIGIN.z)
  pressure_path.append(site.room.to_global(Vector3(uv.x,site.room.ground_y(uv.x,uv.y),uv.y)))
 var direction=(pressure_path[-1]-source_center).slide(Vector3.UP).normalized()
 pressure_path.append(source_center+direction*4.3)
 check(await blocked_phase_then_retry(p,live,pressure_path),"actual native blocked telegraph cannot rebase, then genuine visible retry")
 if not is_instance_valid(live.actor) or live.phase_repositions==0 or p.death_active:await finish_main();return
 var old_actor_id=beast.get_instance_id()
 check(await auto_native_threat(p,live,false),"actual native first weighted tusk contact hurts owner")
 check(beast.actual_strikes==1 and beast.player_health==2 and not p.death_active,"first genuine automatic source contact, HP2")
 if p.death_active or beast.actual_strikes!=1:await finish_main();return
 check(await auto_native_threat(p,live,false),"actual mapped reapproach and second distinct weighted tusk hit")
 check(beast.actual_strikes==2 and beast.player_health==1 and not p.death_active,"second genuine automatic source contact, HP1")
 if p.death_active or beast.actual_strikes!=2:await finish_main();return
 check(await lethal_native_threat(p,live),"third genuine automatic weighted tusk contact invokes actual native Pet death")
 var strikes=beast.actual_strikes if is_instance_valid(beast) else 0
 check(p.death_active and strikes==3,"actual three genuine authored tusk strikes, no direct die fixture")
 for tick in 600:
  if not p.death_active and not site.owns(p):break
  await physics_frame
 check(not p.death_active and not site.owns(p) and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2.,"actual lethal weighted combat returns existing ordinary native kettle")
 check(not is_instance_valid(live.actor) and not live.phase_busy() and not site.room.visible and a.cam.cam.far!=420. and eco_passive(p2,p2src,p2hp,p2env,p2far,b) and economy()==baseline and g.marty_disturbance.row(1)==marty_baseline,"actual weighted lethal cleanup/private/passive/checkpoint/economy/no receipt")
 if site.owns(p) or p.death_active:await finish_main();return
 # Genuine original public city pad fixture and mapped reapproach after KO,
 # never directly place the owner on the actual hidden tear.
 place(p,ret.pads[2]);await frames(16)
 var again=await walk_city(p,path,lv)
 if again and p.global_position.distance_to(src)>.5:again=await walk_city(p,PackedVector3Array([src]),lv)
 await frames(12)
 check(again and p.is_on_floor() and site._trace_supported(),"real fresh original city physical route after weighted native KO")
 check(await use_inventory(1),"actual fresh owned Inventory after real combat KO")
 await frames(65)
 check(site.owns(p) and is_instance_valid(live.actor) and live.actor.active and live.actor.get_instance_id()!=old_actor_id and live.actor.actual_strikes==0 and live.actor.actual_player_contacts==0 and live.actor.remaining_contacts==6 and live.actor.player_health==3 and live.actual_phases==0,"actual genuine fresh six-contact boar/HP3/phase state after real KO, no stale state")
 if site.owns(p):
  await tap(p,1);await frames(45)
 check(not site.owns(p) and not is_instance_valid(live.actor) and not site.room.visible and p.global_position.distance_to(src)<1.5,"actual fresh encounter native B source return/cleanup before combat")
 check(eco_passive(p2,p2src,p2hp,p2env,p2far,b) and economy()==baseline and g.marty_disturbance.row(1)==marty_baseline and runtime.stop_native_fengxi_review(),"actual repeated cleanup no personal/other-seat receipt or reward, explicit review ends")
 await finish_main()
func eco_passive(p2,at,hp,env,far,pl)->bool:
 return p2.global_position.distance_to(at)<1. and p2._injury_sources==hp and pl.cam.cam.environment==env and pl.cam.cam.far==far
func blocked_phase_then_retry(p,live,path:PackedVector3Array)->bool:
 var actor=live.actor;var hp=actor.player_health;var waypoint=0
 var obstruction:StaticBody3D
 var native_denied=false;var warning=false;var denied=false;var retry_warning=false
 var first_origin=Vector3.INF;var owner_during=Vector3.INF
 for i in 1200:
  if p.death_active or not actor.active:break
  if live.phase_busy():
   p.forced={"move":Vector3.ZERO}
   if not warning:
    warning=live.phase_kind=="side_step" and is_instance_valid(live.phase_marker) and live.phase_marker.visible
    first_origin=actor.global_position;owner_during=p.global_position
    obstruction=StaticBody3D.new();obstruction.name="DisposableNativeFengxiPhaseTargetWall";obstruction.collision_layer=1;obstruction.collision_mask=0
    var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(1.4,1.5,1.4);shape.shape=box;obstruction.add_child(shape)
    live.visit.room.add_child(obstruction);obstruction.global_position=live.phase_target+Vector3.UP*.75
    print("FENGXI LIVE PHASE ACTUAL TEST BLOCK target ",live.phase_target," owner ",owner_during," source actor ",first_origin)
    await frames(4)
    native_denied=live.phase_busy() and actor.native_phase_fit(live.phase_target).is_empty()
   elif denied and not retry_warning:
    retry_warning=is_instance_valid(live.phase_marker) and live.phase_marker.visible and live.phase_kind=="side_step"
  elif warning and not denied:
   denied=native_denied and live.phase_cancels>0 and live.phase_repositions==0 and actor.global_position.distance_to(first_origin)<.05 and actor.player_health==hp and p.global_position.distance_to(owner_during)<.8
   print("FENGXI LIVE PHASE NATIVE BLOCK RESULT fit denied=",native_denied," cancels=",live.phase_cancels," source actual=",actor.global_position," player actual=",p.global_position," hp=",actor.player_health)
   check(denied,"real solid destination invalidates actual native phase commit, actor and owner unforced/unhurt")
   if is_instance_valid(obstruction):obstruction.queue_free();obstruction=null
   if not denied:return false
  elif denied and live.phase_repositions>0:
   p.forced={"move":Vector3.ZERO};return retry_warning and actor.global_position.distance_to(first_origin)>1.6 and actor.last_support_gap<=actor.MAX_HOOF_GAP and actor.player_health==hp
  elif not warning:
   if waypoint<path.size()-1 and (path[waypoint]-p.global_position).slide(Vector3.UP).length()<.30:waypoint+=1
   var d=(path[waypoint]-p.global_position).slide(Vector3.UP)
   p.forced={"move":d.normalized()*clampf(d.length()*.6,0.,.65) if d.length()>.22 else Vector3.ZERO}
  else:p.forced={"move":Vector3.ZERO}
  await physics_frame
 if is_instance_valid(obstruction):obstruction.queue_free()
 p.forced={"move":Vector3.ZERO};return false
func lethal_native_threat(p,live)->bool:
 var actor=live.actor;var previous=actor.actual_strikes
 var threat:Dictionary={};var generation=-1
 for i in 1500:
  if not is_instance_valid(actor):return false
  if p.death_active:
   p.forced={"move":Vector3.ZERO};return actor.actual_strikes==previous+1 and actor.player_health==0
  if not actor.active:return false
  if live.phase_busy() or actor.motion not in ["","attack"]:
   threat={};generation=-1;p.forced={"move":Vector3.ZERO};await physics_frame;continue
  if threat.is_empty() or generation!=actor.generation:
   threat=native_threat(p,live);generation=actor.generation
  var mv:=Vector3.ZERO
  if not threat.is_empty():
   var delta=(threat.at-p.global_position).slide(Vector3.UP)
   if delta.length()>.065 and (actor.motion!="attack" or actor.age<.69):mv=delta.normalized()*clampf(delta.length()*.9,.10,.68)
  p.forced={"move":mv}
  await physics_frame
  if i%180==0:print("FENGXI LIVE REAL LETHAL CONTACT ",i," role ",actor.motion," age ",actor.age," native strikes ",actor.actual_strikes," hp ",actor.player_health)
 p.forced={"move":Vector3.ZERO};return false
