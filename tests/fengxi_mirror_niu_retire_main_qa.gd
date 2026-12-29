extends "res://tests/fengxi_mirror_visit_main_qa.gd"
## Focused genuine source review retirement and real normal Niu Hu smoke.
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
 check(await use_inventory(1),"actual native owned Fengxi Inventory entry before retirement")
 await frames(45)
 check(site.owns(p) and p.global_position.distance_to(site.room.native_entry.global_position)<3.,"actual source private Fengxi entry, no battle/capture")
 if not site.owns(p):await finish_main();return
 check(p.die(),"actual native Pet KO in Fengxi review")
 for tick in 420:
  if not p.death_active and not site.owns(p):break
  await physics_frame
 check(not site.owns(p) and not p.death_active and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2.,"actual native KO existing ordinary kettle before Niu Hu smoke")
 check(economy()==baseline and g.marty_disturbance.row(1)==marty_baseline,"actual review retirement no unrelated receipt/economy/checkpoint")
 check(runtime.stop_native_fengxi_review() and not site.review and not is_instance_valid(site.room),"safe explicit Fengxi review retirement")
 await verify_ordinary_niu(p)
 await finish_main()
