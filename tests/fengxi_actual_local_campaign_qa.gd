extends "res://tests/fengxi_native_live_battle_main_qa.gd"
## Actual disposable resident-local five-seat campaign. No debug enable,
## direct damage, inserted receipt or personal save. Physical fixture starts
## at genuine ordinary source checkpoints, not an entire game traversal.
func run()->void:
 seed(42)
 SURVEY=load("res://scripts/world/lanterncity_capture_site_survey.gd")
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
 root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing():await process_frame
 main.start(4,0);await frames(30)
 g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
 runtime=main.get_node_or_null("MartyDisturbanceRuntime")
 var a=main.player(1);var b=main.player(2);var p=a.pet;var p2=b.pet
 var p5=main.player(5).pet
 check(main.players.size()==5 and runtime.FENGXI_SITE.CAMPAIGN_MOUNT_READY and runtime.mirror.campaign_available() and not is_instance_valid(runtime.fengxi),"actual five native resident-local normal source, no automatic Fengxi actor/review before source interest")
 check(p.who=="stiffles" and p5.who=="alf","actual original local roster P1 Stiffles and P5 Alf")
 var site:Node
 g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
 var mansion=lv.get_node("ScaryMansion")
 var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
 for slot in range(2,6):place(main.player(slot).pet,mansion.to_global(Vector3(-5.+float(slot-2)*3.,0,-8.))+Vector3.UP*.15)
 place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);await frames(20)
 check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"native physical approach to authentic Marty")
 await tap(p,1)
 check(g.marty_disturbance.row(1).has_talisman and g.marty_disturbance.row(1).stabilized_ids.is_empty() and range(2,6).all(func(n):return not g.marty_disturbance.row(n).has_talisman),"actual personal Marty acceptance/device, all five unresolved, no unrelated possession")
 for tick in 1800:
  if runtime.mirror.prepared:break
  await process_frame
 check(runtime.mirror.prepared and not runtime.mirror.room.visible,"actual normal unresolved Niu Hu hidden prewarm remains available before city travel")
 var ret=SURVEY.inspect_public_approach(lv,chart)
 check(ret.approach_ready and not ret.return_ready,"authentic original city public pads source survey")
 if not ret.approach_ready:await finish_main();return
 var route=load("res://tests/fengxi_connector_qa.gd").ROUTE_XZ
 var path=PackedVector3Array()
 for xz in route:
  var h=load("res://tests/fengxi_connector_qa.gd").under_the_roofs(lv,xz)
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
 site=runtime.fengxi
 check(is_instance_valid(site) and site.campaign_available() and not site.review,"actual native campaign lazily initializes near authored original city, no debug review")
 if not is_instance_valid(site):await finish_main();return
 print("FENGXI ACTUAL SURVEY ",site.survey)
 for tick in 1800:
  if site.prepared:break
  await process_frame
 check(is_instance_valid(site.trace) and site.prepared and not site.room.visible,"source-native tear and prewarmed hidden copied city")
 if not site.prepared:await finish_main();return
 check(runtime._fengxi_warm_focus and not runtime.mirror.prepared and not is_instance_valid(runtime.mirror.room) and runtime.mirror.active.is_empty(),"actual only private Fengxi dense city prewarm resident; idle normal Niu Hu removed without a lease")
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
 var other_baselines:Dictionary={}
 for slot in range(2,6):
  var witness=main.player(slot);other_baselines[slot]=[witness.pet.global_position,witness.pet._injury_sources.duplicate(true),witness.cam.cam.environment,witness.cam.cam.far,g.marty_disturbance.row(slot)]
 await tap(p,1);await frames(12)
 check(not site.owns(p) and p.global_position.distance_to(src)<.8,"plain actual native B cannot activate Fengxi")
 check(runtime.request_talisman_use(p,2)=="unavailable" and runtime.request_talisman_use(p5,5)=="no_talisman","actual foreign seat and unowned device denied")
 check(await use_inventory(1),"actual normal personal Inventory enters Fengxi campaign")
 await frames(65)
 var live=site.battle_runtime
 check(site.owns(p) and is_instance_valid(live) and is_instance_valid(live.actor) and live.actor.active,"actual live native source boar mounts only after owner arrival")
 if not site.owns(p) or not is_instance_valid(live) or not is_instance_valid(live.actor):await finish_main();return
 var beast=live.actor
 check(site._campaign_visit() and beast.campaign_authorized and beast.remaining_contacts==6 and live.authorizes_native_actor(beast,p,1,live.lease) and not live.authorizes_native_actor(beast,p2,2,live.lease) and not live.authorizes_native_actor(beast,p5,5,live.lease),"actual production campaign six-contact lease, exact owner and no unrelated seat")
 check(not main.net.host() and not main.net.join("127.0.0.1") and main.net.mode==0 and main.net.status.contains("dimensional realm") and site.owns(p),"actual normal host/join refuses active private capture realm, no owner stranded")
 var mask=site.room.review_render_mask
 check(beast.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask) and mask==(1<<10) and range(2,6).all(func(n):return (main.player(n).cam.cam.cull_mask&mask)==0),"actual P1 private native beast render isolation excludes all four other seats")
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
 check(await use_inventory(1),"actual normal personal Inventory initiates native Fengxi stabilization")
 await frames(10)
 check(beast.motion=="stabilize" and is_instance_valid(beast.device_visual) and beast.device_visual.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"actual original owned talisman geometry and native private render")
 for tick in 300:
  if beast.motion=="":break
  await physics_frame
 check(beast.complete_review and beast._response_markers==["connection","breath_peak","review_seal","review_finish"] and beast.snapshot().awarded and g.marty_disturbance.has_stabilized_fengxi(1) and g.marty_disturbance.row(1).stabilized_ids==[LEDGER.FENGXI_ID] and g.marty_disturbance.row(1).has_talisman,"actual live production exact final native marker commits sole Fengxi owner receipt, Niu Hu remains unresolved")
 check(beast.sealed_fengxi_receipt_for_disposable_fixture(g)==null and not g.marty_disturbance.record_verified_fengxi(beast,p,live.lease,RefCounted.new()),"actual production cannot issue detached replay token or fabricate an additional receipt")
 check(range(2,6).all(func(n):return not g.marty_disturbance.has_stabilized_fengxi(n) and not g.marty_disturbance.has_stabilized_niu(n)),"only actual owner earns receipt, all other seats unresolved")
 check(LEDGER.journal_rows(g.marty_disturbance.row(1))[0].detail.contains("Fengxi’s disturbance is stabilized. Four disturbances remain"),"actual personal journal reflects Fengxi only and four still unresolved")
 check(not beast.use_talisman_review(p,live.lease,g,true),"actual completed review refuses duplicate device")
 var graph=arena_graph(p,site,source_center)
 if graph.get_point_count()>2:
  var route_out=graph.get_point_path(graph.get_closest_point(p.global_position),graph.get_closest_point(board_path[-1]))
  check(route_out.size()>1 and await walk_city(p,route_out,site.room),"actual native body path around yielded boar to original copied connector")
 else:check(false,"actual native arena exit graph")
 board_path.reverse()
 check(await walk_city(p,board_path,site.room),"actual copied original city return path to tear")
 await tap(p,1);await frames(45)
 print("FENGXI PRODUCTION REAL RETURN WITNESS source ",src," actual ",p.global_position," room ",site.room," marker ",site.trace," battle ",site.battle_runtime," private meta ",p.has_meta("fengxi_mirror_review"))
 check(not site.owns(p) and p.global_position.distance_to(src)<1.5 and not is_instance_valid(site.room) and not is_instance_valid(site.trace) and not is_instance_valid(site.battle_runtime) and not p.has_meta("fengxi_mirror_review"),"actual native exact source B return and completed owner private room/marker/actor fully disposed")
 for slot in range(2,6):
  var w=main.player(slot);var old=other_baselines[slot]
  check(w.pet.global_position.distance_to(old[0])<1. and w.pet._injury_sources==old[1] and w.cam.cam.environment==old[2] and w.cam.cam.far==old[3] and g.marty_disturbance.row(slot)==old[4],"actual unrelated passive seat %d unchanged in native ordinary world and personal ledger"%slot)
 check(economy()==baseline and g.marty_disturbance.row(1).stage==marty_baseline.stage,"actual no reward, economy, Tarot, Doc conversion or checkpoint mutation")
 var save=load("res://scripts/save_game.gd");var save_path="user://native_fengxi_local_campaign_disposable.json"
 check(save.save(main,save_path),"actual normal SaveGame saves genuine live owner receipt in disposable test")
 var disk=JSON.parse_string(FileAccess.get_file_as_string(save_path))
 check(disk is Dictionary and disk.wallets["1"].marty_disturbance.stabilized_ids==[LEDGER.FENGXI_ID] and disk.wallets["5"].get("marty_disturbance",{}).get("stabilized_ids",[]).is_empty(),"actual exact disk canonical Fengxi-only ownership")
 g.marty_disturbance.reset()
 check(save.load_into(main,save_path) and g.marty_disturbance.has_stabilized_fengxi(1) and not g.marty_disturbance.has_stabilized_niu(1) and not g.marty_disturbance.has_stabilized_fengxi(5),"actual normal SaveGame restores independent Fengxi receipt only")
 await frames(30)
 check(not site.owns(p) and not is_instance_valid(site.room) and not is_instance_valid(site.trace) and not runtime._fengxi_warm_focus,"actual completed sole owner releases hidden copy and does not respawn own tear")
 check(await use_inventory(1),"actual completed owner uses ordinary Inventory again")
 var menu=main.menu_for(1)
 check(is_instance_valid(menu) and menu._jui_local_result in ["locked","not_near_tear"] and menu._talisman_note.text.contains("Fengxi stabilized"),"actual normal UI shows saved Fengxi receipt and rejects replay, device permanent")
 if is_instance_valid(menu):menu.close()
 check(not site.owns(p) and not is_instance_valid(site.room) and g.marty_disturbance.row(1).has_talisman,"actual saved owner cannot replay or consume device")
 # Keep the completed P1 physically away from the original exposed
 # shoulder/path while independent P5 approaches. Use only native
 # source-backed shape-safe contiguous movement, no invulnerability.
 var quiet=quiet_city_path(p,site,path)
 check(quiet.size()>1 and await walk_city(p,quiet,lv),"actual P1 physically reaches original quiet source off P5 route")
 if quiet.size()<2:await finish_main();return
 await frames(12)
 place(p5,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);await frames(20)
 check(await walk_line(p5,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"actual P5 original Alf independently approaches genuine Marty")
 await tap(p5,5)
 check(g.marty_disturbance.row(5).has_talisman and not g.marty_disturbance.has_stabilized_fengxi(5) and g.marty_disturbance.has_stabilized_fengxi(1),"actual P5 independently entitled but unresolved, P1 retains receipt")
 place(p5,ret.pads[2]);await frames(16)
 check(await walk_city(p5,path,lv),"actual P5 original Alf physically reaches source city tear from original public pad")
 await frames(20)
 for tick in 1800:
  if site.prepared:break
  await process_frame
 check(site.prepared and is_instance_valid(site.trace) and not runtime.mirror.prepared,"actual P5 own unresolved source remount prewarm, one private hidden copy")
 if not site.prepared:await finish_main();return
 check(await settle_source(p5,site),"actual high-index Alf native current body fit at original source tear")
 var p5src=p5.global_position;var p1src=p.global_position;var p1hp=p._injury_sources.duplicate(true);var p1cam=main.player(1).cam.cam.environment
 check(await use_inventory(5),"actual P5 own normal Inventory button")
 await frames(65)
 var fresh=site.battle_runtime.actor if is_instance_valid(site.battle_runtime) else null
 check(site.owns(p5) and site._campaign_visit() and is_instance_valid(fresh) and fresh.campaign_authorized and fresh.owner_slot==5 and fresh.remaining_contacts==6 and fresh.player_health==3,"actual fresh independent P5 original native campaign lease and unearned state")
 if not site.owns(p5):await finish_main();return
 var mask5=site.room.review_render_mask
 check(mask5==(1<<14) and range(1,5).all(func(n):return (main.player(n).cam.cam.cull_mask&mask5)==0),"actual high-index native P5 private layer excluded from every other local camera")
 check(p.global_position.distance_to(p1src)<1. and p._injury_sources==p1hp and p.get_injury_health(&"fengxi_native_tusk_contact_review")==3 and main.player(1).cam.cam.environment==p1cam and not site.owns(p) and not p.has_meta("fengxi_mirror_review") and g.marty_disturbance.has_stabilized_fengxi(1) and not g.marty_disturbance.has_stabilized_fengxi(5),"actual completed P1 remains ordinary/witness, P5 has no borrowed receipt")
 await tap(p5,5);await frames(48)
 check(not site.owns(p5) and p5.global_position.distance_to(p5src)<1.5 and not g.marty_disturbance.has_stabilized_fengxi(5),"actual P5 deliberate native retreat returns original source without unearned receipt")
 check(main.dungeon_prepare_network() and not is_instance_valid(site.room) and not runtime._fengxi_warm_focus,"actual idle native city copy releases safely for network preparation")
 var hosted=main.net.host()
 check(hosted and main.net.mode==main.net.Mode.HOST and not site.campaign_available(),"actual normal LAN host starts only after private return; unsupported battle capability false")
 if hosted:
  await frames(12)
  check(await use_inventory(5),"actual P5 own normal Inventory in unsupported real LAN host")
  var unsupported=main.menu_for(5)
  check(is_instance_valid(unsupported) and unsupported._jui_local_result=="talisman_dormant" and unsupported._talisman_note.text.contains("offline local resident"),"actual unsupported network mode gives clear retained-device result")
  if is_instance_valid(unsupported):unsupported.close()
  check(not site.owns(p5) and not is_instance_valid(site.battle_runtime) and g.marty_disturbance.row(5).has_talisman and not g.marty_disturbance.has_stabilized_fengxi(5),"unsupported actual local hosted profile never captures or consumes device")
  main.net.stop()
 # Prior Fengxi receipt must not lock ordinary independent Niu Hu, even
 # while P5 is still unresolved at the original city. Real old source
 # checkpoint fixture starts the route, not a guessed field position.
 var niu=runtime.mirror
 SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
 await frames(15)
 var old_ret=SURVEY.inspect_return(lv,chart)
 check(old_ret.return_ready,"actual ordinary original Lantern five-seat pad survey after Fengxi campaign")
 if old_ret.return_ready:
  var floor=SURVEY.floor_at(lv,runtime.TRACE_POINT)
  var old_graph=build_graph()
  var old_path=old_graph.get_point_path(old_graph.get_closest_point(old_ret.pads[0]-Vector3.UP),old_graph.get_closest_point(floor.position))
  place(p,old_ret.pads[0]);await frames(20)
  check(old_path.size()>2 and await walk(p,old_path),"actual completed Fengxi owner physically approaches original independent Niu Hu source")
  await frames(12)
  var niu_src=p.global_position
  var attempts=0
  while attempts<4 and not niu.owns(p):
   attempts+=1
   check(await use_inventory(1),"actual normal unresolved Niu Hu Inventory use after owned Fengxi, attempt %d"%attempts)
   var other_menu=main.menu_for(1)
   if is_instance_valid(other_menu):other_menu.close()
   await frames(55)
   if not niu.owns(p):
    for tick in 1400:
     if niu.prepared or (not site.preparing and not runtime._fengxi_warm_focus):break
     await process_frame
  check(niu.owns(p) and niu._campaign_visit() and is_instance_valid(niu.battle_actor) and niu.battle_actor.campaign_authorized and g.marty_disturbance.has_stabilized_fengxi(1) and not g.marty_disturbance.has_stabilized_niu(1),"actual ordinary Niu Hu still mounts independently after genuine Fengxi receipt, no borrowed completion")
  if niu.owns(p):await tap(p,1);await frames(50)
  check(not niu.owns(p) and p.global_position.distance_to(niu_src)<1.5 and g.marty_disturbance.row(1).stabilized_ids==[LEDGER.FENGXI_ID],"actual independent Niu Hu ordinary native return retains only earned Fengxi receipt")
 await finish_main()

func settle_source(p,site)->bool:
 if site._pose_fit(p,p.global_position,false).is_empty():
  var candidates:Array[Vector3]=[]
  for r:float in [.4,.8,1.2,1.6,2.0]:
   for i in 12:
    var d=Vector2.from_angle(TAU*float(i)/12.)*r
    var fit=site._pose_fit(p,site.trace_at+Vector3(d.x,0,d.y),false)
    if not fit.is_empty():candidates.append(fit.at)
  candidates.sort_custom(func(a,b):return a.distance_squared_to(p.global_position)<b.distance_squared_to(p.global_position))
  if candidates.is_empty() or not await walk_city(p,PackedVector3Array([candidates[0]]),lv):return false
  await frames(10)
 return p.is_on_floor() and p.global_position.distance_to(site.trace_at)<2.6 and not site._pose_fit(p,p.global_position,false).is_empty()
func quiet_city_path(p,site,approach:PackedVector3Array)->PackedVector3Array:
 var start:Vector3=p.global_position
 var candidates:Array=[]
 for radius:float in [5.,7.,9.,11.]:
  for angle in 16:
   var d=Vector2.from_angle(TAU*float(angle)/16.)*radius
   var points=PackedVector3Array();var prior=start;var ok=true
   for step in int(ceil(radius/.45)):
    var xy=Vector2(start.x,start.z)+d*minf(1.,(step+1)*.45/radius)
    var hit=SURVEY.floor_at(lv,xy)
    if hit.is_empty():ok=false;break
    var fit=site._pose_fit(p,hit.position,false)
    if fit.is_empty() or absf(fit.at.y-prior.y)>.36:ok=false;break
    points.append(fit.at);prior=fit.at
   if not ok or points.size()<3:continue
   var separation=INF
   for q in approach:separation=minf(separation,prior.distance_to(q))
   if separation>=5. and (main.story.checkpoint_bear.site.is_empty() or prior.distance_to(main.story.checkpoint_bear.anchor)>29.):candidates.append([radius,points,separation])
  if not candidates.is_empty():break
 if candidates.is_empty():return PackedVector3Array()
 print("FENGXI ACTUAL QUIET SOURCE ",candidates[0][1][-1]," approach separation ",candidates[0][2])
 return candidates[0][1]
