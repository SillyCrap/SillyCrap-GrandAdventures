extends "res://tests/marty_disturbance_main_qa.gd"
## Actual Main, real physical Marty and personal inventory device action.
## Explicit test REVIEW enable is not a public setting. No creature grant.
func use_inventory(slot:int)->bool:
 main.open_menu(slot)
 await process_frame
 var menu=main.menu_for(slot)
 if menu==null:return false
 menu._show("inventory");await process_frame;menu._jui_refresh()
 var use=menu._talisman_button
 if not is_instance_valid(use) or not use.visible or use.disabled:return false
 use.pressed.emit()
 await frames(8)
 return true
func mirror_graph(mirror,p)->AStar3D:
 var graph=AStar3D.new();var points={}
 for i in range(-41,4):
  for j in range(-21,9):
   var uv=Vector2(i*.7,j*.7)
   var candidate=mirror.room.to_global(Vector3(uv.x,mirror.room.ground_y(uv.x,uv.y),uv.y))
   var fit=mirror._pose_fit(p,candidate,true)
   if fit.is_empty():continue
   var id=graph.get_available_point_id();graph.add_point(id,fit.at);points[Vector2i(i,j)]=id
 for key in points:
  for off in [Vector2i(1,0),Vector2i(0,1)]:
   if not points.has(key+off):continue
   var a=points[key];var b=points[key+off]
   if absf(graph.get_point_position(a).y-graph.get_point_position(b).y)<=.39:graph.connect_points(a,b)
 print("MIRROR NATIVE PATH GRAPH ",graph.get_point_count())
 return graph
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
 check(is_instance_valid(mirror) and not mirror.review and not mirror.prepared,"actual Main runtime installed dormant")
 g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
 var mansion=lv.get_node("ScaryMansion")
 var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
 place(p2,mansion.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15)
 place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15)
 await frames(20)
 check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"actual hero walks to authentic Marty")
 await tap(p,1)
 check(g.marty_disturbance.row(1).stage==1 and g.marty_disturbance.row(1).has_talisman and not g.marty_disturbance.row(2).has_talisman,"Marty actually grants only personal device on mapped B")
 check(mirror.enable_native_review(),"explicit native review enabled, no public activation")
 var ret=SURVEY.inspect_return(lv,chart)
 check(ret.return_ready,"real existing original Lantern kettle survey")
 if not ret.return_ready:await finish_main();return
 var baseline=economy()
 for i in 2400:
  if mirror.prepared:break
  await process_frame
 check(mirror.prepared and not mirror.room.visible,"mirror prewarmed hidden before activation")
 if not mirror.prepared:await finish_main();return
 var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT)
 check(not floor.is_empty(),"original physical shoulder floor")
 var graph=build_graph();var goal=graph.get_closest_point(floor.position);var from=graph.get_closest_point(ret.pads[0]-Vector3.UP)
 var path=graph.get_point_path(from,goal);check(path.size()>2,"native route from real original kettle")
 place(p,ret.pads[0]);await frames(30)
 check(await walk(p,path),"actual hero physically approaches residue")
 await frames(6)
 check(is_instance_valid(runtime._trace),"accepted owner's physical tear mounts")
 var original_trace_id=runtime._trace.get_instance_id()
 var src=p.global_position;var p2src=p2.global_position;var p2env=b.cam.cam.environment;var p2far=b.cam.cam.far
 var yaw=a.cam.yaw;var pitch=a.cam.pitch;var facing=p.facing
 await tap(p,1);await frames(45)
 check(not mirror.owns(p) and p.global_position.distance_to(src)<.8 and g.marty_disturbance.row(1).stage==2,"plain B investigates, never begins dimensional battle")
 check(runtime.request_talisman_use(p,2)=="unavailable","actual foreign seat device-use denied")
 check(await use_inventory(1),"actual native Inventory button personal device use")
 await frames(45)
 print("MIRROR ACTUAL POST ENTRY ",p.global_position," room ",mirror.room.global_position," active ",mirror.active)
 check(mirror.owns(p) and p.global_position.distance_to(mirror.room.global_position)<60.,"actual owner inventory action enters native mirror")
 check(is_instance_valid(runtime._trace) and runtime._trace.get_instance_id()==original_trace_id and SURVEY._lower_floor(lv,runtime._native_trace_support()),"exact verified source tear remains resident while owner away, support still native")
 if not mirror.owns(p):await finish_main();return
 check(Vector2(mirror.room.to_local(p.global_position).x,mirror.room.to_local(p.global_position).z).distance_to(Vector2(src.x,src.z))<1.05,"same original shoulder x/z in mirrored realm")
 check(p.facing.dot(facing)>.95 and absf(a.cam.pitch-pitch)<.15 and absf(angle_difference(a.cam.yaw,yaw))<.35,"relative orientation retained")
 check(p2.global_position.distance_to(p2src)<1. and b.cam.cam.environment==p2env and b.cam.cam.far==p2far,"passive player and camera unchanged")
 var mask=mirror.room.review_render_mask
 check(mask>0 and mirror.room.visible and (a.cam.cam.cull_mask&mask)!=0 and (b.cam.cam.cull_mask&mask)==0,"room visible only on actual owner private render layer")
 check(mirror.room.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"every copied room visual on actual owner render layer")
 check(mirror.room.native_ground.collision_layer==1 and mirror.room.membrane_body.collision_layer==(1|(1<<22)),"private visual lease does not change native physical containment masks")
 check(g.marty_disturbance.row(1).stage==2 and g.marty_disturbance.row(1).has_talisman and not g.marty_disturbance.row(2).has_talisman and economy()==baseline,"no report prerequisite, checkpoint, reward or capture mutation")
 check(not main.play_as(a,"Larry"),"old owned actor cannot hand detached pose to a replacement")
 var route=mirror_graph(mirror,p)
 var mpath=route.get_point_path(route.get_closest_point(p.global_position),route.get_closest_point(mirror.room.arena_center.global_position))
 check(mpath.size()>2,"native mirror shoulder-to-square actual body-volume path")
 if mpath.size()>2:
  check(await walk(p,mpath),"actual hero walks into recognizable mirror square")
  mpath.reverse();check(await walk(p,mpath),"actual hero walks back toward original counterpart tear")
 var save=load("res://scripts/save_game.gd")
 check(save.save(main,"user://niu_mirror_visit_qa.json"),"normal actual save in review realm")
 await tap(p,1);await frames(45)
 print("MIRROR ACTUAL POST EXIT ",p.global_position," active ",mirror.active)
 check(not mirror.owns(p) and p.global_position.distance_to(src)<1.2,"mapped B return to same original shoulder")
 check(economy()==baseline,"roundtrip no checkpoint or reward mutation")
 check(not mirror.room.visible and mirror.room.review_render_mask==0,"prewarm hidden again after actual exit")
 check(is_instance_valid(runtime._trace) and runtime._trace.get_instance_id()==original_trace_id and SURVEY._lower_floor(lv,runtime._native_trace_support()),"same verified source tear stays live beneath returned hero")
 # Native death sequence is invoked only as a test recovery fixture, not
 # claimed to be a beast attack. No checkpoint write or invented award.
 check(await use_inventory(1),"repeat actual owned device action")
 print("MIRROR REPEAT inventory status ",main.pause._jui_local_result," trace ",is_instance_valid(runtime._trace)," source proof ",runtime._native_trace_support())
 await frames(45)
 check(mirror.owns(p),"re-enter review after prior successful exit")
 if mirror.owns(p):
  check(p.die(),"actual native Pet lethal recovery test")
  for i in 420:
   if not p.death_active and not mirror.owns(p):break
   await physics_frame
  check(not mirror.owns(p) and not p.death_active and p.global_position.distance_to(g.checkpoint_spawn_for(1))<2.,"actual KO completes original kettle recovery and releases lease")
  check(economy()==baseline and not mirror.room.visible and a.cam.cam.far!=95.,"KO restores owner view, no checkpoint or reward mutation")
 await finish_main()
