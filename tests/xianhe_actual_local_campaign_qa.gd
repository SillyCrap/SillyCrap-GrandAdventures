extends "res://tests/xianhe_live_battle_main_qa.gd"
## Actual disposable five-seat normal resident-local production candidate.
## No debug enable, no inserted receipt, no direct damage.
func _initialize()->void:
 create_timer(900.).timeout.connect(quit.bind(2))
 run.call_deferred()
func run()->void:
 seed(42)
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
 root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing():await process_frame
 main.start(4,0);await frames(30)
 g=root.get_node("Game");lv=main.level;chart=main.exploration_map;space=lv.get_world_3d().direct_space_state
 runtime=main.get_node_or_null("MartyDisturbanceRuntime")
 var a=main.player(1);var b=main.player(2);var p=a.pet;var p2=b.pet
 var p5=main.player(5).pet
 check(main.players.size()==5 and runtime.XIANHE_SITE.CAMPAIGN_MOUNT_READY and runtime.mirror.campaign_available() and not is_instance_valid(runtime.xianhe),"actual normal resident five seats, no automatic Xianhe before source interest")
 var site:Node
 g.mansion_entry.restore({"version":1,"hits":3,"intro_seen":true});await frames(15)
 var mansion=lv.get_node("ScaryMansion")
 var spec=load("res://scripts/rider_waite_guide_plan.gd").spec_by_id(LEDGER.MARTY_ID)
 for slot in range(2,6):place(main.player(slot).pet,mansion.to_global(Vector3(-5.+float(slot-2)*3.,0,-8.))+Vector3.UP*.15)
 place(p,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);await frames(20)
 check(await walk_line(p,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"native physical approach to authentic Marty")
 await tap(p,1)
 check(g.marty_disturbance.row(1).has_talisman and g.marty_disturbance.row(1).stabilized_ids.is_empty() and range(2,6).all(func(n):return not g.marty_disturbance.row(n).has_talisman),"actual P1 personal Marty acceptance/device only, all five unresolved")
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
 await frames(20)
 site=runtime.xianhe
 check(is_instance_valid(site) and site.campaign_available() and not site.review,"actual lazy normal Xianhe campaign initializes only near authentic source")
 if not is_instance_valid(site):await finish_main();return
 for tick in 1800:
  if site.prepared:break
  await process_frame
 check(is_instance_valid(site.trace) and site.prepared and not site.room.visible,"actual native source tear and hidden counterpart prewarm")
 if not site.prepared:await finish_main();return
 check(runtime._xianhe_warm_focus and not runtime.mirror.prepared and not is_instance_valid(runtime.mirror.room) and (not is_instance_valid(runtime.fengxi) or not runtime.fengxi.prepared),"actual one dense private source prewarm only")
 check(p.is_on_floor() and site._trace_supported() and not site._pose_fit(p,p.global_position,false).is_empty(),"actual exact active body source return fit")
 var src=p.global_position;var p2src=p2.global_position;var p2hp=p2._injury_sources.duplicate(true);var p2env=b.cam.cam.environment;var p2far=b.cam.cam.far
 var baseline=economy();var marty_baseline=g.marty_disturbance.row(1).duplicate(true)
 var passive_rows:Dictionary={}
 for slot in range(2,6):
  var witness=main.player(slot);passive_rows[slot]=[witness.pet.global_position,witness.pet._injury_sources.duplicate(true),witness.cam.cam.environment,witness.cam.cam.far,g.marty_disturbance.row(slot)]
 var heading=p.facing;var yaw=a.cam.yaw;var pitch=a.cam.pitch
 await tap(p,1);await frames(30)
 check(not site.owns(p) and p.global_position.distance_to(src)<.8,"plain B never enters Xianhe")
 check(runtime.request_talisman_use(p,2)=="unavailable" and runtime.request_talisman_use(p5,5)=="no_talisman","foreign seat and actual unowned P5 device use denied")
 check(await use_inventory(1),"actual native personal Inventory button")
 await frames(65)
 print("XIANHE LIVE ACTUAL BATTLE MOUNT ",site.battle_runtime.last_mount_failure if is_instance_valid(site.battle_runtime) else "no runtime"," source owner ",site.active)
 check(site.owns(p) and p.global_position.distance_to(site.active.mirror_origin)<1.,"actual native dimensional entry to certified counterpart bridge")
 if not site.owns(p):await finish_main();return
 check(p.facing.dot(heading)>.95 and absf(angle_difference(a.cam.yaw,yaw))<.35 and absf(a.cam.pitch-pitch)<.15,"actual native character and camera heading preserved")
 var mask=site.room.render_mask
 check(site.room.visible and mask>0 and a.cam.cam.environment==site.room.review_environment and a.cam.cam.far==420.,"actual private atmosphere and copied bridge visible")
 check((a.cam.cam.cull_mask&mask)!=0 and (b.cam.cam.cull_mask&mask)==0 and site.room.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"owner-only counterpart geometry and camera")
 check(p2.global_position.distance_to(p2src)<1. and p2._injury_sources==p2hp and b.cam.cam.environment==p2env and b.cam.cam.far==p2far,"unrelated ordinary seat no private effect")
 check(not main.play_as(a,"Larry") and not main.dungeon_prepare_network(),"no detached actor swap or unsupported network start")
 var live=site.battle_runtime
 var beast=live.actor if is_instance_valid(live) else null
 check(site._campaign_visit() and is_instance_valid(beast) and beast.active and beast.campaign_authorized and beast.remaining_contacts==6 and live.authorizes_native_actor(beast,p,1,live.lease) and not live.authorizes_native_actor(beast,p2,2,live.lease),"actual normal source crane native six-contact campaign owner authority only")
 if not is_instance_valid(beast) or not beast.active:await finish_main();return
 check(not main.net.host() and not main.net.join("127.0.0.1") and main.net.mode==0 and main.net.status.contains("dimensional realm") and site.owns(p),"actual host/join refuses active private capture realm")
 check(beast.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"actual source skin and contact cues private render")
 var initial=beast.global_position;var initial_health=beast.player_health
 check(await actual_automatic_flight(p,beast),"actual automatic native original wingbeat, real flight movement, tell and weighted talon clearance with no injury")
 if not beast.active or beast.actual_flight_completions==0:await finish_main();return
 check(await actual_automatic_threat(p,beast,false),"actual original autonomous weighted wing physically injures real owner")
 if p.death_active or beast.actual_strikes<1:await finish_main();return
 check(await actual_automatic_threat(p,beast,true),"actual owner deliberately evades an autonomous source contact")
 if p.death_active:await finish_main();return
 check(await mapped_six(p,beast),"actual six unique mapped owner contact epochs under authentic wing/beak pressure")
 if p.death_active or beast.achieved_contacts!=6:await finish_main();return
 for i in 240:
  if beast.yielded and beast.motion=="":break
  await physics_frame
 check(beast.yielded and beast.response_markers==["bow_begin","bow_settled","yielded"] and beast.remaining_contacts==0,"actual original native bow after six real hits")
 check(await walk_device_reach(p,beast),"actual native owner reaches original yielded source and valid personal device")
 check(await use_inventory(1),"actual own Inventory initiates source native stabilization")
 await frames(10)
 check(main.menu_for(1)==null and not p.menu_input_blocked and beast.motion=="stabilize" and is_instance_valid(beast.device_visual) and beast.device_visual.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask),"actual native original talisman geometry private ownership")
 for i in 300:
  if beast.motion=="":break
  await physics_frame
 check(beast.complete_review and beast.awarded and beast.response_markers==["connection","breath_peak","review_seal","review_finish"] and g.marty_disturbance.row(1).stabilized_ids==[LEDGER.XIANHE_ID] and g.marty_disturbance.row(1).has_talisman,"actual normal final native marker commits sole Xianhe owner receipt and retains device")
 print("XIANHE LIVE ACTUAL DEVICE RESULT ",beast.motion," markers ",beast.response_markers," complete ",beast.complete_review," cancellations ",beast.device_cancellations," owner menu ",p.menu_input_blocked)
 if not beast.complete_review:await finish_main();return
 check(beast.sealed_xianhe_receipt_for_disposable_fixture(g)==null and not g.marty_disturbance.record_verified_xianhe(beast,p,live.lease,RefCounted.new()),"actual genuine normal completion cannot issue review token or duplicate arbitrary receipt")
 check(range(2,6).all(func(n):return g.marty_disturbance.row(n).stabilized_ids.is_empty()) and not g.marty_disturbance.has_stabilized_niu(1) and not g.marty_disturbance.has_stabilized_fengxi(1),"actual own Xianhe only, other two and all unrelated seats remain unresolved")
 check(LEDGER.journal_rows(g.marty_disturbance.row(1))[0].detail.contains("Xianhe stabilized. Four disturbances remain"),"actual personal journal reports sole Xianhe and four unresolved")
 check(not beast.use_talisman_review(p,live.lease,g),"actual complete review refuses duplicate device")
 var mirror_src:Vector3=site.active.mirror_origin
 check(await actual_native_return(p,site,mirror_src),"actual mapped native owner walks original copied bridge back to tear")
 await tap(p,1);await frames(45)
 await frames(30)
 check(not site.owns(p) and p.global_position.distance_to(src)<1.5 and not is_instance_valid(site.room) and not is_instance_valid(site.trace) and not is_instance_valid(site.battle_runtime) and not p.has_meta("xianhe_mirror_review"),"actual exact B source return and sole completed owner's private actor/room/marker fully retired")
 for slot in range(2,6):
  var witness=main.player(slot);var old=passive_rows[slot]
  check(witness.pet.global_position.distance_to(old[0])<1. and witness.pet._injury_sources==old[1] and witness.cam.cam.environment==old[2] and witness.cam.cam.far==old[3] and g.marty_disturbance.row(slot)==old[4],"actual passive local seat %d unchanged"%slot)
 check(economy()==baseline and g.marty_disturbance.row(1).stage==marty_baseline.stage,"actual no extra economy, ordinary checkpoint, Tarot or Doc change")
 var save=load("res://scripts/save_game.gd");var save_path="user://native_xianhe_local_campaign_disposable.json"
 check(save.save(main,save_path),"actual ordinary SaveGame writes genuine own Xianhe receipt")
 var disk=JSON.parse_string(FileAccess.get_file_as_string(save_path))
 check(disk is Dictionary and disk.wallets["1"].marty_disturbance.stabilized_ids==[LEDGER.XIANHE_ID] and disk.wallets["5"].get("marty_disturbance",{}).get("stabilized_ids",[]).is_empty(),"actual canonical own Xianhe-only disk row and unrelated seat empty")
 g.marty_disturbance.reset()
 check(save.load_into(main,save_path) and g.marty_disturbance.has_stabilized_xianhe(1) and not g.marty_disturbance.has_stabilized_niu(1) and not g.marty_disturbance.has_stabilized_fengxi(1) and not g.marty_disturbance.has_stabilized_xianhe(5),"actual normal disk reload restores genuine own Xianhe receipt only")
 await frames(30)
 check(not site.owns(p) and not is_instance_valid(site.room) and not is_instance_valid(site.trace) and not runtime._xianhe_warm_focus,"actual completed saved owner does not remount source")
 if p.global_position.distance_to(src)>1.5:
  place(p,path[0]+Vector3.UP*.12);await frames(16)
  check(await walk_small(p,path),"actual saved owner renews original native source approach after ordinary reload")
 check(await use_inventory(1),"actual completed owner normal Inventory still available")
 var menu=main.menu_for(1)
 check(is_instance_valid(menu) and menu._jui_local_result=="locked" and menu._talisman_note.text.contains("Xianhe stabilized"),"actual saved own receipt UI refuses replay")
 if is_instance_valid(menu):menu.close()
 check(not site.owns(p) and not is_instance_valid(site.room) and g.marty_disturbance.row(1).has_talisman,"actual permanent device retained and replay not mounted")
 # Physically leave the exact source stance for a quiet original public
 # approach farther back along the verified native north road, away
 # from independent P5 entry. No ordinary-world invulnerability.
 var back=path.duplicate();back.reverse()
 check(await walk_small(p,back),"actual P1 physically walks original road away from P5 source stance")
 var next=Vector2(-61.3,-850.)
 var yy:float=lv.high.land_face_y(next.x,next.y)
 var h=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(next.x,yy+4.,next.y),Vector3(next.x,yy-5.,next.y),1,[p.get_rid()]))
 if not h.is_empty():check(await walk_small(p,[h.position]),"actual P1 original north road quiet witness")
 check(main.play_as(main.player(5),"Larry"),"actual independent P5 switches to native Larry while ordinary")
 p5=main.player(5).pet
 place(p5,mansion.to_global(Vector3(0,0,-6.))+Vector3.UP*.15);await frames(20)
 check(await walk_line(p5,[mansion.to_global(spec.local+Vector3(-2.,0.,0.))]),"actual independent P5 physically approaches authentic Marty")
 await tap(p5,5)
 check(g.marty_disturbance.row(5).has_talisman and not g.marty_disturbance.has_stabilized_xianhe(5) and g.marty_disturbance.has_stabilized_xianhe(1),"actual independent P5 device, unresolved; P1 retained")
 place(p5,path[0]+Vector3.UP*.12);await frames(16)
 check(await walk_small(p5,path),"actual original native Larry P5 maps source approach")
 for tick in 1800:
  if site.prepared:break
  await process_frame
 check(site.prepared and is_instance_valid(site.trace) and not runtime.mirror.prepared,"actual P5 unresolved native source remount")
 if not site.prepared:await finish_main();return
 var p5origin=p5.global_position
 var p1pos=p.global_position;var p1hp=p._injury_sources.duplicate(true);var p1env=a.cam.cam.environment;var p1far=a.cam.cam.far
 check(await use_inventory(5),"actual P5 own normal Inventory device")
 await frames(65)
 var b5=site.battle_runtime.actor if is_instance_valid(site.battle_runtime) else null
 check(site.owns(p5) and site._campaign_visit() and is_instance_valid(b5) and b5.campaign_authorized and b5.owner_slot==5 and site.room.render_mask==(1<<14),"actual independent P5 Larry native campaign private layer")
 check(g.marty_disturbance.has_stabilized_xianhe(1) and p._injury_sources==p1hp and a.cam.cam.environment==p1env and a.cam.cam.far==p1far and p.global_position.distance_to(p1pos)<1.,"actual completed P1 passive ordinary private state unchanged during P5 source")
 if site.owns(p5):
  await tap(p5,5);await frames(45)
 check(not site.owns(p5) and p5.global_position.distance_to(p5origin)<1.5 and not g.marty_disturbance.has_stabilized_xianhe(5) and g.marty_disturbance.row(5).has_talisman,"actual independent P5 safely returns unresolved, retained device")
 check(main.dungeon_prepare_network(),"actual idle private copies safely prepare ordinary network")
 await finish_main()
