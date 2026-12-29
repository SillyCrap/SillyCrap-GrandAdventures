extends "res://tests/niu_mirror_visit_main_qa.gd"
## Targeted current-source repeat-entry and actual recovery retake. The
## earlier 30/31 native Main route already proved physical Marty grant,
## private cull, actual square walk and save; this test restores the normal
## personally owned device save row, not a fabricated capture result.
func run()->void:
 seed(42)
 SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
 root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing():await process_frame
 main.start(1,0);await frames(30)
 g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
 runtime=main.get_node_or_null("MartyDisturbanceRuntime")
 var mirror=runtime.mirror
 var a=main.player(1);var b=main.player(2);var p=a.pet;var p2=b.pet
 g.marty_disturbance.restore_row(1,{"stage":2,"has_talisman":true})
 check(g.marty_disturbance.row(1).has_talisman and not g.marty_disturbance.row(2).has_talisman,"genuine accepted device save fixture, no capture")
 var mansion=lv.get_node("ScaryMansion")
 place(p2,mansion.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15)
 place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15)
 await frames(20)
 var ret=SURVEY.inspect_return(lv,chart)
 check(ret.return_ready,"existing ordinary Lantern kettle pads certified")
 if not ret.return_ready:await finish_main();return
 check(mirror.enable_native_review(),"explicit native review")
 for i in 2400:
  if mirror.prepared:break
  await process_frame
 check(mirror.prepared and not mirror.room.visible,"mirror physically prewarmed hidden")
 if not mirror.prepared:await finish_main();return
 var baseline=economy()
 var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT);var graph=build_graph()
 var goal=graph.get_closest_point(floor.position);var from=graph.get_closest_point(ret.pads[0]-Vector3.UP)
 var path=graph.get_point_path(from,goal)
 check(path.size()>2,"native source approach path")
 place(p,ret.pads[0]);await frames(30)
 check(await walk(p,path),"real owner approaches tear from actual kettle")
 await frames(8)
 check(is_instance_valid(runtime._trace),"real source tear independently mounted")
 if not is_instance_valid(runtime._trace):await finish_main();return
 var source=p.global_position;var id=runtime._trace.get_instance_id()
 check(await use_inventory(1),"actual first inventory use");await frames(45)
 check(mirror.owns(p) and is_instance_valid(runtime._trace) and runtime._trace.get_instance_id()==id and SURVEY._lower_floor(lv,runtime._native_trace_support()),"same native source tear retained only for exact active detached owner")
 if not mirror.owns(p):await finish_main();return
 await tap(p,1);await frames(45)
 check(not mirror.owns(p) and p.global_position.distance_to(source)<1.2 and is_instance_valid(runtime._trace) and runtime._trace.get_instance_id()==id,"ordinary exit and original tear still retained beneath returning Pet")
 check(await use_inventory(1),"actual second device use");await frames(45)
 check(mirror.owns(p) and g.marty_disturbance.row(1).has_talisman,"second actual entry succeeds without consuming device")
 if not mirror.owns(p):await finish_main();return
 # Deliberate real external geometry obstruction of the original tear and
 # original saved source pose, not a weaker floor-query bypass.
 var obstacle=StaticBody3D.new();obstacle.name="NativeReviewReturnObstruction";obstacle.collision_layer=1;obstacle.collision_mask=0
 var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(2.,2.,2.);col.shape=shape;obstacle.add_child(col);lv.add_child(obstacle);obstacle.global_position=source+Vector3.UP
 await frames(8)
 check(not is_instance_valid(runtime._trace),"real external obstruction retires source tear despite live owner lease")
 await tap(p,1);await frames(55)
 check(not mirror.owns(p) and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2. and not mirror.room.visible,"blocked exact shoulder return uses actual ordinary personal kettle and releases mirror")
 obstacle.queue_free();await frames(12)
 check(economy()==baseline and g.marty_disturbance.row(1).has_talisman,"blocked return never mutates checkpoint, currency or owned device")
 check(await walk(p,path),"actual actor reapproaches original shoulder after obstruction removed")
 await frames(10)
 check(is_instance_valid(runtime._trace) and SURVEY._lower_floor(lv,runtime._native_trace_support()),"ordinary source remount only after obstruction removed, native floor rechecked")
 check(await use_inventory(1),"third actual inventory use");await frames(45)
 check(mirror.owns(p),"actual re-entry after original fallback")
 if mirror.owns(p):
  check(p.die(),"actual native Pet lethal recovery fixture")
  for i in 420:
   if not p.death_active and not mirror.owns(p):break
   await physics_frame
  check(not mirror.owns(p) and not p.death_active and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2.,"native KO returns to original personal kettle and releases mirror")
  check(economy()==baseline and not mirror.room.visible and a.cam.cam.far!=95. and g.marty_disturbance.row(1).has_talisman,"KO restores owner view, original wallet and device")
 await finish_main()
