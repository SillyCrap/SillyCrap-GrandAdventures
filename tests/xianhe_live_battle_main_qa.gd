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
 check(runtime.enable_native_xianhe_battle_review(),"strict independent actual bridge native battle review")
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
 check(is_instance_valid(beast) and beast.active and beast.remaining_contacts==6 and live.authorizes_native_actor(beast,p,1,live.lease) and not live.authorizes_native_actor(beast,p2,2,live.lease),"actual source crane native six-contact private owner authority only")
 if not is_instance_valid(beast) or not beast.active:await finish_main();return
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
 check(beast.complete_review and beast.response_markers==["connection","breath_peak","review_seal","review_finish"] and g.marty_disturbance.row(1)==marty_baseline,"actual authored final native device marker, no persistent receipt")
 print("XIANHE LIVE ACTUAL DEVICE RESULT ",beast.motion," markers ",beast.response_markers," complete ",beast.complete_review," cancellations ",beast.device_cancellations," owner menu ",p.menu_input_blocked)
 if not beast.complete_review:await finish_main();return
 # Actual live Main explicit review may never mint a live or detached
 # receipt even after every genuine native source final marker.
 var disposable=load("res://scripts/game.gd").new()
 disposable.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
 check(not beast.campaign_authorized and not beast.awarded and beast.sealed_xianhe_receipt_for_disposable_fixture(g)==null and beast.sealed_xianhe_receipt_for_disposable_fixture(disposable)==null and not beast.is_xianhe_campaign_receipt_authorized(p,live.lease),"actual genuine completed live review never produces a live or detached opaque receipt")
 check(not g.marty_disturbance.record_verified_xianhe(beast,p,live.lease,RefCounted.new()) and not disposable.marty_disturbance.record_verified_xianhe_disposable_fixture(disposable,beast,p,live.lease,RefCounted.new()) and not g.marty_disturbance.has_stabilized_xianhe(1),"actual live and detached wallets refuse fabricated token from genuine completed explicit Main review")
 disposable.free()
 check(not beast.use_talisman_review(p,live.lease,g),"actual complete review refuses duplicate device")
 var mirror_src:Vector3=site.active.mirror_origin
 check(await actual_native_return(p,site,mirror_src),"actual mapped native owner walks original copied bridge back to tear")
 await tap(p,1);await frames(45)
 check(not site.owns(p) and p.global_position.distance_to(src)<1.5 and not site.room.visible and not is_instance_valid(live.actor),"actual native source B return and real actor cleanup")
 check(p2.global_position.distance_to(p2src)<1. and p2._injury_sources==p2hp and b.cam.cam.environment==p2env and b.cam.cam.far==p2far and economy()==baseline and g.marty_disturbance.row(1)==marty_baseline and not g.marty_disturbance.row(2).has_talisman,"actual passive ordinary seat and own checkpoint/economy/quest unchanged")
 check(runtime.stop_native_xianhe_review(),"safe explicit Xianhe native battle review retirement")
 await finish_main()
func actual_automatic_flight(p,actor)->bool:
 var origin=actor.global_position;var hp=actor.player_health;var saw_tell=false;var wing_moved=false
 var prior=Vector3.INF
 for i in 1200:
  if not actor.active or p.death_active:return false
  p.forced={"move":Vector3.ZERO}
  if actor.motion=="flight":
   if actor.age<actor.FLIGHT_TELL and actor.global_position.distance_to(origin)<.05:saw_tell=true
   var pts=actor.native_surface("left_wing")
   if not pts.is_empty():
    var local=actor.to_local(pts[0])
    if prior.is_finite() and local.distance_to(prior)>.025:wing_moved=true
    if not prior.is_finite():prior=local
  if actor.actual_flight_completions>0:
   print("XIANHE LIVE ACTUAL FLIGHT ",actor.flight_distance," step ",actor.flight_max_step," gap ",actor.flight_min_hover)
   return saw_tell and wing_moved and actor.player_health==hp and actor.flight_distance>2.5 and actor.flight_max_step<=actor.MAX_STEP+.0001 and actor.flight_min_hover>=actor.MIN_HOVER_GAP
  await physics_frame
 return false

func threat_for_current(p,actor,role:String)->Dictionary:
 if actor.motion!=role or role not in ["wing","beak"]:return {}
 var age:float=actor.age
 var prior_anatomy=actor.last_anatomy.duplicate(true);var prior_obstruction=actor.last_obstruction.duplicate(true)
 var options=[]
 var times=[.77,.84,.91,1.] if role=="wing" else [.70,.75,.82]
 var h:Vector3=p.col.shape.size*.5
 for t in times:
  actor._pose(actor.roles[role].clip,t)
  for key in actor._role_patches(role):
   for point in actor.native_surface(key):
    var d=(point-actor.global_position).slide(Vector3.UP)
    if d.length()<.35:continue
    var at=point+d.normalized()*minf(h.x,h.z)*.43
    var f=actor._native_floor(at)
    if f.is_empty():continue
    at.y=f.position.y
    var posed=Transform3D(p.col.global_basis,at+p.col.position+Vector3.UP*.035)
    var relative=posed.affine_inverse()*point
    if absf(relative.x)>h.x+.03 or absf(relative.y)>h.y-.045 or absf(relative.z)>h.z+.03:continue
    var body=PhysicsShapeQueryParameters3D.new();body.shape=p.col.shape;body.collision_mask=p.collision_mask;body.exclude=[p.get_rid(),actor.floor_body.get_rid()];body.transform=posed
    if not space.intersect_shape(body,1).is_empty():continue
    if not actor._anatomy_clear(key,point,posed.origin):continue
    options.append({"at":at,"surface":point,"patch":key,"sample_time":t,"distance":at.distance_to(p.global_position)})
 actor._pose(actor.roles[role].clip,age);actor._refresh_receivers()
 actor.last_anatomy=prior_anatomy;actor.last_obstruction=prior_obstruction
 options.sort_custom(func(a,b):return a.distance<b.distance)
 return options[0] if not options.is_empty() else {}

func actual_automatic_threat(p,actor,dodge:bool)->bool:
 var baseline=actor.actual_strikes;var gen=-1;var target={};var dodged=false;var saw_tell=false
 for i in 1800:
  if p.death_active or not actor.active:return false
  if not dodge and actor.actual_strikes>baseline:p.forced={"move":Vector3.ZERO};return saw_tell and actor.actual_strikes==baseline+1 and actor.last_patch=="left_wing"
  if dodge and dodged and actor.motion=="":
   p.forced={"move":Vector3.ZERO};return saw_tell and actor.actual_strikes==baseline
  var delta=(actor.global_position-p.global_position).slide(Vector3.UP)
  var mv=Vector3.ZERO
  if actor.motion=="wing":
   if gen!=actor.generation:
    gen=actor.generation;target=threat_for_current(p,actor,"wing")
    print("XIANHE LIVE NATIVE WING THREAT ",target," actor ",actor.global_position," owner ",p.global_position)
   if actor.age<.65 and not target.is_empty():
    saw_tell=saw_tell or actor._cues[0].visible
    var d=(target.at-p.global_position).slide(Vector3.UP)
    if d.length()>.055:mv=d.normalized()*clampf(d.length()*.9,.09,.66)
    if dodge and actor.age>=.42 and d.length()<.48:
     dodged=true;mv=-delta.normalized()*.90
   elif dodge and dodged:mv=-delta.normalized()*.85
  elif actor.motion=="beak":
   # Grounded owner remains below original high beak contact.
   mv=Vector3.ZERO
  elif actor.motion=="" and delta.length()>2.45:mv=delta.normalized()*.48
  p.forced={"move":mv};await physics_frame
 p.forced={"move":Vector3.ZERO};return false

func mapped_six(p,actor)->bool:
 var last=actor.achieved_contacts;var epochs=[]
 for i in 5700:
  if p.death_active or not actor.active:return false
  if actor.achieved_contacts>last:
   epochs.append(actor.last_player_epoch);last=actor.achieved_contacts
   print("XIANHE LIVE REAL OWNER CONTACT ",last," epoch ",actor.last_player_epoch," source receiver ",actor.last_receiver)
  if last==6:
   p.forced={"move":Vector3.ZERO}
   var distinct={}
   for e in epochs:distinct[e]=true
   return epochs.size()==6 and distinct.size()==6
  var delta=(actor.global_position-p.global_position).slide(Vector3.UP);var gap=delta.length();var aim=delta.normalized()
  var mv=Vector3.ZERO;var press=false;var hold=false;var jump=false
  if actor.motion in ["flight","flight_descent"]:
   if gap>3.2:mv=aim*.3
  elif p.winding:mv=aim;hold=p.wind_t<.34
  elif p.charging>0. or p.butt>0.:mv=aim
  elif actor.motion in ["recoil","yield"]:
   if gap<2.7:mv=-aim*.58
   elif gap>3.2:mv=aim*.3
  elif actor.motion=="wing" and actor.age>.48 and actor.age<1.13:
   mv=-aim*.64
  elif gap>2.6:mv=aim*.65
  elif gap<2.1:mv=-aim*.45
  elif p.is_on_floor():
   mv=aim;press=true;hold=true
  p.forced={"move":mv,"action":press,"action_held":hold,"jump":jump};await physics_frame
 p.forced={"move":Vector3.ZERO};return false
func walk_device_reach(p,actor)->bool:
 var choices=[]
 var head:Vector3=actor._head()
 # Test-only source pose read: choose a genuine usable native stance
 # that remains within the authored head's reach throughout the real
 # device animation. Restore the exact yielded pose before mapped walk.
 var heads:Array[Vector3]=[]
 for i in 7:
  actor._pose(actor.roles.stabilize.clip,float(i)/6.*float(actor.roles.stabilize.duration));heads.append(actor._head())
 actor._pose(actor.roles.yield.clip,float(actor.roles.yield.duration));actor._refresh_receivers()
 for r:float in [.9,1.2,1.5,1.8]:
  for i in 12:
   var d=Vector2.from_angle(TAU*float(i)/12.)*r
   var at=head+Vector3(d.x,0.,d.y)
   var f=actor._native_floor(at)
   if f.is_empty():continue
   at.y=f.position.y
   var center=at+p.col.position+Vector3.UP*.065
   if heads.any(func(h):return center.distance_to(h)>actor.DEVICE_REACH-.13) or not actor._line_block(center,head).is_empty():continue
   var q=PhysicsShapeQueryParameters3D.new();q.shape=p.col.shape;q.collision_mask=p.collision_mask;q.exclude=[p.get_rid(),actor.floor_body.get_rid()];q.transform=Transform3D(p.col.global_basis,center)
   if space.intersect_shape(q,1).is_empty():choices.append(at)
 choices.sort_custom(func(a,b):return a.distance_squared_to(p.global_position)<b.distance_squared_to(p.global_position))
 for at in choices.slice(0,5):
  if await walk_small(p,[at]) and actor._device_reach(p,g):return true
 return false
func actual_native_return(p,site,mirror_src:Vector3)->bool:
 var current:Vector3=p.global_position
 # Same authentic lane if presently clear. Recheck exact body footprint
 # across the real deck before physically walking; never force lateral wall.
 var direct=true
 var steps=maxi(1,ceili(current.distance_to(mirror_src)/.32))
 for i in steps+1:
  if site._pose_fit(p,current.lerp(mirror_src,float(i)/steps),true).is_empty():direct=false;break
 if direct and await walk_small(p,[mirror_src]):return true
 var graph=AStar3D.new();var nodes={}
 for zi in range(-1655,-1614):
  for xi in range(-2,3):
   var at=site.room.to_global(site.room.deck_at(float(zi)*.5))+Vector3.RIGHT*float(xi)*.55
   var fit=site._pose_fit(p,at,true)
   if fit.is_empty():continue
   var id=graph.get_available_point_id();graph.add_point(id,fit.at);nodes[Vector2i(xi,zi)]=id
 for key in nodes:
  for off in [Vector2i.RIGHT,Vector2i.DOWN]:
   if not nodes.has(key+off):continue
   var a=nodes[key];var b=nodes[key+off]
   if not site._pose_fit(p,graph.get_point_position(a).lerp(graph.get_point_position(b),.5),true).is_empty():graph.connect_points(a,b)
 if graph.get_point_count()<2:return false
 var route=graph.get_point_path(graph.get_closest_point(p.global_position),graph.get_closest_point(mirror_src))
 if route.is_empty():return false
 var points:Array=[]
 for at in route:points.append(at)
 points.append(mirror_src)
 return await walk_small(p,points)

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
