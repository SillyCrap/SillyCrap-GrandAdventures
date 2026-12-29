extends "res://tests/niu_hu_site_survey_qa.gd"
## Actual Main and authentic guided mansion / native lower terrain. Test begins
## from an already-open mansion save stage, not a forged live combat/capture.
const LEDGER=preload("res://scripts/story/marty_disturbance_state.gd")
var main
var runtime
var g
func frames(n:int)->void:
 for _i in n:await physics_frame
func tap(p,slot:int)->void:
 p.forced.clear()
 await frames(3)
 var action:="p%d_interact"%slot
 Input.action_press(action)
 await physics_frame
 await process_frame
 Input.action_release(action)
 await frames(8)
func economy()->Array:
 var out:Array=[]
 for k in range(1,6):
  out.append([g.gold_for(k),g.honey_for(k),g.jui_conversions.row(k),g.checkpoint_for(k),g.tarot_for(k)])
 return out
func place(p,at:Vector3)->void:
 p.global_position=at
 p.velocity=Vector3.ZERO
 p.forced={"move":Vector3.ZERO}
func walk_line(p,points:Array)->bool:
 for goal:Vector3 in points:
  var best:=INF
  var stalled:=0
  for _f in 650:
   var d:Vector3=(goal-p.global_position).slide(Vector3.UP)
   if d.length()<.38 and p.is_on_floor():
    p.forced={"move":Vector3.ZERO}
    break
   p.forced={"move":d.normalized()*clampf(d.length()*.6,.25,.7)}
   if d.length()<best-.02:best=d.length();stalled=0
   else:stalled+=1
   if stalled>120 or _f==649:
    print("MARTY WALK BLOCK ",p.global_position," -> ",goal)
    return false
   await physics_frame
 return true
func run()->void:
 seed(42)
 SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true
 root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing():await process_frame
 main.start(1,0)
 await frames(30)
 g=root.get_node("Game")
 runtime=main.get_node_or_null("MartyDisturbanceRuntime")
 lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
 check(runtime!=null and runtime.get_script().resource_path=="res://scripts/story/marty_disturbance_runtime.gd","actual quest runtime mounted through real Main")
 if runtime==null:await finish_main();return
 var p1=main.player(1).pet
 var p2=main.player(2).pet
 var manor:Node3D=main.level.get_node("ScaryMansion")
 var guides=load("res://scripts/rider_waite_guide_plan.gd")
 var row:Dictionary=guides.spec_by_id(LEDGER.MARTY_ID)
 var guide=main.folk.by_name.get(row.name)
 check(is_instance_valid(guide) and guide.get_meta("stable_character_id")==LEDGER.MARTY_ID,"actual Marty at original authentic workstation")
 var pre_wallet:Dictionary=g.wallet_save()
 var tarot:Dictionary=g.tarot_save()
 check(LEDGER.journal_rows(g.marty_disturbance.row(1)).is_empty(),"unaccepted quest absent from journal")
 await tap(p1,1)
 check(g.marty_disturbance.row(1).stage==0,"ordinary remote interact at spawn does not accept Marty")
 # Load the authentic saved entrance milestone, then use the real mansion
 # floor/collisions and physical controller approach for the quest.
 g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true})
 await frames(30)
 var starting:Vector3=manor.to_global(Vector3(0,0,-6.))
 var target:Vector3=manor.to_global(row.local+Vector3(-2.,0.,0.))
 place(p2,manor.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15)
 place(p1,starting+Vector3.UP*.18)
 await frames(30)
 check(await walk_line(p1,[target]),"P1 physically walks actual courtyard to Marty")
 var accept_economy:=economy()
 await tap(p1,1)
 check(g.marty_disturbance.row(1).stage==1 and g.marty_disturbance.row(1).has_talisman and g.marty_disturbance.row(2).stage==0 and not g.marty_disturbance.row(2).has_talisman,"P1 fresh mapped Interact accepts own quest and gives actual device only to P1")
 check(LEDGER.journal_rows(g.marty_disturbance.row(1)).size()==2,"accepted quest and five owner-location clues visible")
 check(economy()==accept_economy,"acceptance grants no economy, checkpoint or Tarot state")
 await tap(p1,1)
 check(g.marty_disturbance.row(1).stage==1,"repeat talk never grants evidence")
 # Actual current lower terrain/checkpoint survey at old Lantern Town.
 # Both actual controlled bodies remain well away from old public pads
 # while the existing read-only fit test requires empty return volumes.
 place(p2,manor.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15);await frames(25)
 var ret:Dictionary=SURVEY.inspect_return(lv,chart)
 print("MARTY CURRENT LEGACY RETURN ",ret)
 for fire in lv.campfires:
  if is_instance_valid(fire) and fire.get_meta("checkpoint_site","")=="lantern_town":
   print("MARTY CURRENT RETURN OWNER ",fire.name," ",fire.global_position," ",fire.checkpoint_position()," ",fire.seat_pads)
 check(ret.return_ready,"existing old LanternTown five-pad return remains valid")
 if not ret.return_ready:await finish_main();return
 var trace_point:Vector2=runtime.TRACE_POINT
 var direct:Dictionary=SURVEY.inspect_pocket(lv,chart,trace_point,runtime.TRACE_BOUNDS)
 print("MARTY EXACT EMPTY TRACE POCKET ",trace_point," ",direct)
 var small_sites:Array=[]
 var reasons:Dictionary={}
 for x in range(-31,-19):
  for z in range(-18,-6):
   var point:=Vector2(x,z)
   var candidate:Dictionary=SURVEY.inspect_pocket(lv,chart,point,runtime.TRACE_BOUNDS)
   var why:String=candidate.get("reason","unknown")
   reasons[why]=int(reasons.get(why,0))+1
   if candidate.placement_ready:small_sites.append(candidate.at)
  await physics_frame
 print("MARTY ACTUAL SMALL SITE SEARCH ",reasons," clear ",small_sites)
 check(direct.get("placement_ready",false),"exact authored trace point at native empty current shoulder")
 if not direct.get("placement_ready",false):await finish_main();return
 var floor:Dictionary=SURVEY.floor_at(lv,trace_point)
 check(not floor.is_empty(),"live actual native west shoulder floor")
 var graph:=build_graph()
 var goal:=graph.get_closest_point(floor.position)
 var from:=graph.get_closest_point(ret.pads[0]-Vector3.UP)
 var path:PackedVector3Array=graph.get_point_path(from,goal)
 var from2:=graph.get_closest_point(ret.pads[1]-Vector3.UP)
 var path2:PackedVector3Array=graph.get_point_path(from2,goal)
 check(path.size()>2 and path2.size()>2 and path[-1].distance_to(floor.position)<1.0 and path2[-1].distance_to(floor.position)<1.0,"native separate body-width old-spawn routes from both original pads")
 if path.size()<3 or path2.size()<3:await finish_main();return
 print("MARTY TRACE ROUTES P1 ",path.size()," ",path[0]," -> ",path[-1]," P2 ",path2.size()," ",path2[0]," -> ",path2[-1])
 # P2 first: use the exact actual route with no quest; neither proximity
 # nor a genuine interact may record any evidence before acceptance.
 place(p2,ret.pads[1]);await frames(28)
 check(await walk(p2,path2),"P2 physically walks second native route to trace")
 await tap(p2,2)
 check(g.marty_disturbance.row(2).stage==0 and not is_instance_valid(runtime._trace),"unaccepted P2 proximity and real B yield nothing")
 var back2:=path2.duplicate();back2.reverse()
 check(await walk(p2,back2),"P2 physically returns to original roadway")
 place(p2,manor.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15)
 place(p1,ret.pads[0]);await frames(30)
 check(await walk(p1,path),"P1 physically walks all native route waypoints to trace")
 await frames(10)
 print("MARTY LIVE TRACE SURVEY ",runtime._trace_survey_result," current ",p1.global_position," active ",is_instance_valid(runtime._trace)," state ",g.marty_disturbance.row(1))
 check(is_instance_valid(runtime._trace) and runtime._trace_survey_result.get("placement_ready",false) and not runtime._trace_survey_result.get("capture_ready",true),"noncollision residue persists at verified shoulder under P1")
 if not is_instance_valid(runtime._trace):await finish_main();return
 check(runtime._trace.find_children("*","CollisionObject3D",true,false).is_empty(),"residue does not create blocking collision")
 check(g.marty_disturbance.row(1).stage==1,"proximity and current support alone grant no evidence")
 if runtime.mirror.SITE.CAMPAIGN_MOUNT_READY:
  check(runtime.mirror.campaign_available() and not runtime.mirror.owns(p1) and not g.marty_disturbance.has_stabilized_niu(1),"actual normal local campaign is available but residue proximity alone never activates or captures; explicit Inventory route independently tested")
 else:
  check(runtime.request_talisman_use(p1,1)=="talisman_dormant","actual device owner at real tear receives dormant message, not yet battle")
 check(runtime.request_talisman_use(p1,2)=="unavailable","foreign seat denied device use")
 # Separate occupancy fixture after both continuous route proofs. Put the
 # unaccepted teammate where P1 was, without modifying any floor/collision.
 var near_path:=path.slice(maxi(0,path.size()-8),path.size())
 near_path.reverse()
 check(await walk(p1,near_path),"P1 steps back while preserving nearby marker")
 place(p2,floor.position+Vector3.UP*.25);await frames(28)
 check(is_instance_valid(runtime._trace) and SURVEY._lower_floor(lv,runtime._native_trace_support()),"actual teammate over marker does not invalidate real terrain support")
 await tap(p2,2)
 check(g.marty_disturbance.row(2).stage==0 and g.marty_disturbance.row(1).stage==1 and is_instance_valid(runtime._trace),"teammate's fresh B cannot grant foreign or unaccepted receipt")
 place(p2,manor.to_global(Vector3(-5,0,-6.))+Vector3.UP*.15);await frames(12)
 near_path.reverse()
 check(await walk(p1,near_path),"P1 physically reapproaches same marker")
 var trace_economy:=economy()
 await tap(p1,1)
 check(economy()==trace_economy,"physical trace grants no economy, checkpoint or Tarot state")
 check(g.marty_disturbance.row(1).stage==2 and g.marty_disturbance.row(2).stage==0,"P1 physically records own Niu Hu residue; P2 untouched")
 await tap(p1,1)
 check(g.marty_disturbance.row(1).stage==2,"repeat trace interaction cannot fake report or capture")
 var back:=path.duplicate();back.reverse()
 check(await walk(p1,back),"P1 walks back from trace to original route")
 # Return to the already-open mansion district as a fixture region transition,
 # then walk the same authentic courtyard and report using mapped B.
 place(p1,starting+Vector3.UP*.18);await frames(24)
 check(await walk_line(p1,[target]),"P1 physically returns across the authentic courtyard")
 var report_economy:=economy()
 await tap(p1,1)
 check(economy()==report_economy,"report grants no economy, checkpoint or Tarot state")
 check(g.marty_disturbance.row(1).stage==3 and g.marty_disturbance.row(2).stage==0,"P1 reports real evidence only; capture/stabilization remains unresolved")
 check(g.wallet_save()["1"].get("marty_disturbance")=={"stage":3,"has_talisman":true,"stabilized_ids":[]},"real game wallet serializes accepted investigation stage and personal device")
 var after:Dictionary=g.wallet_save()
 for slot in ["1","2"]:
  check(after[slot].get("jui")==pre_wallet[slot].get("jui"),"P"+slot+" no false dungeon tool or Jui reward")
 check(g.tarot_save()==tarot,"Marty did not alter Tarot")
 # Save file through the actual SaveGame entry point, load using its normal
 # wallet parser, and explicitly recheck older rows without the quest field.
 var save=load("res://scripts/save_game.gd")
 var save_path:="user://marty_quest_qa.json"
 check(save.save(main,save_path),"actual gameplay save succeeds")
 g.marty_disturbance.reset()
 check(save.load_into(main,save_path) and g.marty_disturbance.row(1).stage==3 and g.marty_disturbance.row(2).stage==0,"actual save reload restores only P1's reported stage")
 var old_wallet:=after.duplicate(true)
 old_wallet["1"].erase("marty_disturbance")
 g.restore_wallets(old_wallet)
 check(g.marty_disturbance.row(1).stage==0 and g.gold_for(1)==after["1"].gold and g.honey_for(1)==after["1"].honey,"old save wallet missing quest defaults safely")
 check(LEDGER.valid_wire({"stage":3,"has_talisman":true,"stabilized_ids":[]}) and not LEDGER.valid_wire({"stage":3.0,"has_talisman":true,"stabilized_ids":[]}) and not LEDGER.valid_wire({"stage":4}) and not LEDGER.valid_wire({"stage":2,"captured":true}),"strict bounded private wire rejects extra fields/floats/fake capture")
 await finish_main()
func scan_team_reserve()->void:
 # Current assembled Main geometry, five-seat battle reserve. A geometry
 # candidate is not a combat trigger, capture authorization or new checkpoint.
 var reserve:=AABB(Vector3(-4.1,0.,-4.1),Vector3(8.2,3.25,8.2))
 var radius:float=SURVEY.clearance_radius(reserve)
 if not SURVEY.valid_level(lv,chart):
  print("MARTY ARENA current level source contract invalid; no scan")
  return
 var tested:=0
 var reasons:Dictionary={}
 var feasible:Array=[]
 for x in range(-60,60,3):
  for z in range(-54,66,3):
   var point:=Vector2(x,z)
   if point.distance_to(Vector2(SURVEY.OLD_START.x,SURVEY.OLD_START.z))>SURVEY.MAX_DISTANCE:continue
   var result:Dictionary=SURVEY.inspect_pocket(lv,chart,point,reserve)
   var reason:String=result.get("reason","unknown")
   reasons[reason]=int(reasons.get(reason,0))+1
   tested+=1
   if result.placement_ready:feasible.append(result)
  if x%9==0:await physics_frame
 print("MARTY ACTUAL TEAM RESERVE radius ",radius," tested ",tested," failures/reasons ",reasons," feasible ",feasible)
 check(feasible.all(func(row):return not row.portal_ready and not row.capture_ready),"native arena geometry survey grants no capture or portal")
func finish_main()->void:
 print("MARTY ACTUAL MAIN SUMMARY ",good,"/",good+bad)
 if is_instance_valid(main):main.queue_free()
 await process_frame
 quit(1 if bad else 0)
