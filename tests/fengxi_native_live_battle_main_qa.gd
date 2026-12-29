extends "res://tests/fengxi_mirror_visit_main_qa.gd"
## Actual Main, original native source city, real personal Inventory and
## six genuine private boar review contacts. No production receipt.
var last_threat_log:=-1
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
 check(await observe_native_phase(p,live,pressure_path),"actual autonomous telegraphed lateral dimensional move, no damage during phase")
 check(live.phase_repositions>0 and beast.global_position.distance_to(boss_origin)>1.6 and beast.last_support_gap<=beast.MAX_HOOF_GAP,"actual distinct source boar reposition and weighted real four-hoof seating")
 if live.phase_repositions==0 or p.death_active:await finish_main();return
 check(await auto_native_threat(p,live,false),"actual autonomous weighted original tusk strike physically injures owner")
 if p.death_active or beast.actual_strikes<1:await finish_main();return
 check(await auto_native_threat(p,live,true),"actual mapped jump evades physically witnessed authored tusk sweep")
 if p.death_active:await finish_main();return
 check(await native_six(p,live),"actual six distinct mapped owner contact epochs under real boar pressure")
 if p.death_active or beast.actual_player_contacts!=6:await finish_main();return
 for tick in 240:
  if beast.yielded and beast.motion=="":break
  await physics_frame
 check(beast.yielded and beast._response_markers==["bow_begin","bow_settled","yielded"] and beast.remaining_contacts==0,"actual original source native settled yield")
 check(await walk_native_device_reach(p,live),"actual owner physically reaches original yielded native head")
 check(await use_inventory(1),"actual genuine personal Inventory initiates native Fengxi review stabilization")
 await frames(10)
 check(beast.motion=="stabilize" and is_instance_valid(beast.device_visual) and beast.device_visual.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"actual original owned talisman geometry and native private render")
 for tick in 300:
  if beast.motion=="":break
  await physics_frame
 check(beast.complete_review and beast._response_markers==["connection","breath_peak","review_seal","review_finish"] and not beast.snapshot().awarded and g.marty_disturbance.row(1)==marty_baseline,"actual native last stabilization marker, no live receipt or reward")
 check(not g.marty_disturbance.has_stabilized_fengxi(1) and beast.sealed_fengxi_receipt_for_disposable_fixture(g)==null and not beast.is_fengxi_campaign_receipt_authorized(p,live.lease),"actual native Main review final marker cannot issue a live or disposable receipt token")
 check(not g.marty_disturbance.record_verified_fengxi(beast,p,live.lease,RefCounted.new()),"actual live Game rejects fabricated Fengxi token while public source remains closed")
 check(not beast.use_talisman_review(p,live.lease,g,true),"actual completed review refuses duplicate device")
 var graph=arena_graph(p,site,source_center)
 if graph.get_point_count()>2:
  var route_out=graph.get_point_path(graph.get_closest_point(p.global_position),graph.get_closest_point(board_path[-1]))
  check(route_out.size()>1 and await walk_city(p,route_out,site.room),"actual native body path around yielded boar to original copied connector")
 else:check(false,"actual native arena exit graph")
 board_path.reverse()
 check(await walk_city(p,board_path,site.room),"actual copied original city return path to tear")
 await tap(p,1);await frames(45)
 check(not site.owns(p) and p.global_position.distance_to(src)<1.5 and not site.room.visible and not is_instance_valid(live.actor),"actual native exact source B return and live battle/private room cleanup")
 check(p2.global_position.distance_to(p2src)<1. and p2._injury_sources==p2hp and b.cam.cam.environment==p2env and b.cam.cam.far==p2far and economy()==baseline and g.marty_disturbance.row(1)==marty_baseline and not g.marty_disturbance.row(2).has_talisman,"unrelated actual passive seat and all actual economic/quest/checkpoint state unchanged")
 check(runtime.stop_native_fengxi_review(),"safe explicit battle review retirement, no live campaign")
 await finish_main()

func observe_native_phase(p,live,path:PackedVector3Array)->bool:
 var actor=live.actor;var origin=actor.global_position;var hp=actor.player_health
 var warning=false;var saw_visual=false;var waypoint=0
 for i in 900:
  if p.death_active or not actor.active:return false
  if live.phase_busy():
   if not warning:
    warning=actor.global_position.distance_to(live.phase_origin)<.05
    saw_visual=is_instance_valid(live.phase_marker) and live.phase_marker.visible
    print("FENGXI LIVE PHASE WARNING ",live.phase_kind," at ",live.phase_target," actor ",actor.global_position," visible ",saw_visual)
   p.forced={"move":Vector3.ZERO}
  elif live.phase_repositions>0:
   p.forced={"move":Vector3.ZERO}
   return warning and saw_visual and actor.player_health==hp and actor.global_position.distance_to(origin)>1.6
  else:
   if waypoint<path.size()-1 and (path[waypoint]-p.global_position).slide(Vector3.UP).length()<.30:waypoint+=1
   var d=(path[waypoint]-p.global_position).slide(Vector3.UP)
   p.forced={"move":d.normalized()*clampf(d.length()*.6,0.,.65) if d.length()>.22 else Vector3.ZERO}
  await physics_frame
 p.forced={"move":Vector3.ZERO};return false

# Native test-only source pose measurement, same original source weighted
# contact surface as detached proof. The currently active pose is restored
# immediately in this same frame; no actor state, hit or player relocation.
func native_threat(p,live)->Dictionary:
 var actor=live.actor
 if live.phase_busy():return {}
 var measurement=load("res://tests/fengxi_native_threat_locator.gd").read(actor,p,space,live.visit.room.native_ground)
 if measurement.is_empty():return {}
 if last_threat_log!=actor.generation:
  last_threat_log=actor.generation
  print("FENGXI LIVE NATIVE ASSIGNED POSE ",measurement)
 return measurement.threat if measurement.restored else {}
func actual_projected_overlap(p,point:Vector3)->bool:
 return load("res://tests/fengxi_native_threat_locator.gd").actual_projected_overlap(p,point,space)
func auto_native_threat(p,live,dodge:bool)->bool:
 var actor=live.actor;var baseline=actor.actual_strikes
 var threat:Dictionary={};var generation=-1;var jumped=false;var airborne=false;var witnessed=false;var jump_generation=-1
 for i in 1500:
  if p.death_active or not actor.active:return false
  if not dodge and actor.actual_strikes>baseline:
   p.forced={"move":Vector3.ZERO};return actor.actual_strikes==baseline+1
  if dodge and jumped and actor.motion!="attack":
   p.forced={"move":Vector3.ZERO};return witnessed and airborne and actor.actual_strikes==baseline
  if live.phase_busy() or actor.motion not in ["","attack"]:
   threat={};generation=-1;p.forced={"move":Vector3.ZERO};await physics_frame;continue
  if threat.is_empty() or generation!=actor.generation:
   threat=native_threat(p,live);generation=actor.generation
  var mv:=Vector3.ZERO;var jump=false
  if not threat.is_empty() and not jumped:
   var delta=(threat.at-p.global_position).slide(Vector3.UP)
   if delta.length()>.065 and (actor.motion!="attack" or actor.age<.69):mv=delta.normalized()*clampf(delta.length()*.9,.10,.68)
   if actor.motion=="attack" and actor.age>=.70 and actor.age<.87 and p.is_on_floor():
    var overlap=actual_projected_overlap(p,threat.surface)
    if dodge and overlap:
     jumped=true;jump=true;witnessed=true;jump_generation=actor.generation
     print("FENGXI LIVE TUSK DODGE TAKEOFF age ",actor.age," current owner ",p.global_position," actual weighted threat ",threat.surface," tusk ",threat.name)
  if jumped and actor.generation==jump_generation and actor.motion=="attack" and actor.age>=.92 and actor.age<=1.12 and not p.is_on_floor() and p.global_position.y-actor.global_position.y>.65:
   airborne=true
  p.forced={"move":mv,"jump":jump,"hold":jump or (jumped and actor.motion=="attack" and actor.age<1.18)}
  await physics_frame
  if i%180==0:print("FENGXI LIVE THREAT ",i," role ",actor.motion," age ",actor.age," target ",threat," owner ",p.global_position," hits ",actor.actual_strikes)
 p.forced={"move":Vector3.ZERO};return false

func native_six(p,live)->bool:
 var actor=live.actor;var previous=actor.actual_player_contacts;var observed:Array=[]
 var dodge_hold=false
 for i in 4800:
  if p.death_active or not actor.active:return false
  var hit=actor.actual_player_contacts
  if hit>previous:
   observed.append(actor.last_player_epoch)
   check(hit==previous+1,"actual automatic Fengxi mapped native contact "+str(hit))
   previous=hit
  if hit==6:
   p.forced={"move":Vector3.ZERO}
   var epochs:Dictionary={}
   for e in observed:epochs[e]=true
   return observed.size()==6 and epochs.size()==6
  var delta=(actor.global_position-p.global_position).slide(Vector3.UP)
  var distance=delta.length();var aim=delta.normalized()
  var move:=Vector3.ZERO;var press=false;var held=false;var jump=false
  if actor.motion!="attack":dodge_hold=false
  if live.phase_busy():
   if p.winding:held=false
  elif p.winding:
   move=aim;held=p.wind_t<.35
  elif p.charging>0. or p.butt>0.:move=aim
  elif actor.motion=="recoil" or actor.motion=="yield":
   if distance<2.7:move=-aim*.6
   elif distance>3.1:move=aim*.5
  elif actor.motion=="attack" and actor.age>=.67 and actor.age<1.18:
   if p.is_on_floor():jump=true;dodge_hold=true
   move=-aim*.3
  elif not p.is_on_floor():move=aim*.25
  elif distance>2.85:move=aim*.65
  elif distance<2.2:move=-aim*.65
  elif p.facing.dot(aim)<.6:move=aim*.35
  else:move=aim;press=true;held=true
  p.forced={"move":move,"action":press,"action_held":held,"jump":jump,"hold":jump or dodge_hold,"sprint":false}
  await physics_frame
  if i%160==0:print("FENGXI LIVE COMBAT ",i," gap ",distance," role ",actor.motion," age ",actor.age," phase ",live.phase_kind," hp ",actor.player_health," contacts ",hit)
 p.forced={"move":Vector3.ZERO};return false
func walk_native_device_reach(p,live)->bool:
 var actor=live.actor
 if actor._native_device_reach(p,g):return true
 var forward=(actor.global_basis*Vector3.BACK).slide(Vector3.UP).normalized()
 var target=actor.global_position+forward*1.8
 # Actual source geometry approach around current boar, not body teleport.
 var away=(p.global_position-actor.global_position).slide(Vector3.UP).normalized()
 if away.length_squared()<.001:away=forward
 var radius=2.5
 var points=PackedVector3Array()
 var first=actor.global_position+away*radius;var f=actor._floor_xz(first)
 if f.is_empty():return false
 points.append(f.position)
 var angle=atan2(away.cross(forward).dot(Vector3.UP),away.dot(forward))
 var steps=maxi(1,ceili(absf(angle)/.35))
 for i in range(1,steps+1):
  var at=actor.global_position+away.rotated(Vector3.UP,angle*float(i)/steps)*radius
  var h=actor._floor_xz(at)
  if h.is_empty():return false
  points.append(h.position)
 var near=actor._floor_xz(target)
 if near.is_empty():return false
 points.append(near.position)
 return await walk_city(p,points,live.visit.room) and actor._native_device_reach(p,g)
func arena_graph(p,site,center:Vector3)->AStar3D:
 var graph=AStar3D.new();var points={}
 for i in range(-18,19):
  for j in range(-18,19):
   var at=center+Vector3(i*.6,0,j*.6)
   var uv=site.room.to_local(at);uv.y=site.room.ground_y(uv.x,uv.z)
   var fit=site._pose_fit(p,site.room.to_global(uv),true)
   if fit.is_empty():continue
   var id=graph.get_available_point_id();graph.add_point(id,fit.at);points[Vector2i(i,j)]=id
 for key in points:
  for o in [Vector2i(1,0),Vector2i(0,1)]:
   if points.has(key+o) and absf(graph.get_point_position(points[key]).y-graph.get_point_position(points[key+o]).y)<.34:graph.connect_points(points[key],points[key+o])
 return graph
