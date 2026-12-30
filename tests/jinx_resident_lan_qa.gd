extends "res://tests/jinx_sprite_actual_main_qa.gd"
## Real native Main on both peers, normal NetCoop join and guest mapped
## stick. Test-only deterministic authored route opportunity and delayed
## visual admission (watermark) simulate loading a real visual slowly.
## No injected curse receipt or forged gameplay target.
const DROP_PLAN=preload("res://scripts/world/jinx_drop_planner.gd")
var net
var role:=""
var sync_dir:=""
func mark(s:String)->void:
 var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE)
 if f:f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_real(predicate:Callable,seconds:=30.)->bool:
 var deadline:=Time.get_ticks_msec()+int(seconds*1000.)
 while not predicate.call() and Time.get_ticks_msec()<deadline:await process_frame
 return predicate.call()
func motion_file(v:Vector3)->void:
 var file=FileAccess.open(sync_dir.path_join("heading"),FileAccess.WRITE)
 if file:file.store_var(v)
func read_motion()->Vector3:
 var file=FileAccess.open(sync_dir.path_join("heading"),FileAccess.READ)
 if file==null or file.get_length()<12:return Vector3.ZERO
 var v=file.get_var()
 return v if v is Vector3 and v.is_finite() else Vector3.ZERO
func mapped_input(v:Vector3)->void:
 var seat=main.player(1)
 if seat==null:return
 var yaw:float=seat.cam.yaw
 var right:=Vector3(cos(yaw),0.,-sin(yaw))
 var fwd:=Vector3(-sin(yaw),0.,-cos(yaw))
 var stick:=Vector2(v.dot(right),-v.dot(fwd)).limit_length(1.)
 for row in [["p1_right",maxf(stick.x,0.)],["p1_left",maxf(-stick.x,0.)],["p1_down",maxf(stick.y,0.)],["p1_up",maxf(-stick.y,0.)]]:
  if row[1]>.01:Input.action_press(row[0],row[1])
  else:Input.action_release(row[0])
 if v.length()>.01:Input.action_press("p1_sprint")
 else:Input.action_release("p1_sprint")

func run()->void:
 role=OS.get_environment("JINX_LAN_ROLE");sync_dir=OS.get_environment("JINX_LAN_SYNC")
 if sync_dir.is_empty() or role not in ["host","guest"]:ck(false,"fixture role/directory supplied");await finish();return
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true
 root.add_child(main);current_scene=main;await process_frame
 if not await wait_for(func():return not main.startup_world_pending() and main.pause!=null,2400):
  ck(false,"actual Main finished boot");await finish();return
 net=main.net
 if role=="host":await host_case()
 else:await guest_case()

func host_case()->void:
 main.start(0);await frames(25)
 if not ck(main.is_playing() and main.players.size()==1 and net.host(),"actual native resident Main ENet host"):
  await finish();return
 mark("server")
 if not ck(await wait_real(func():return main.player(2)!=null and net.snow_remote_ready(2) and exists("guest_suppressed"),120.),"authenticated fresh remote P2"):
  await finish();return
 p1=main.player(1).pet;p2=main.player(2).pet
 service=main.get_node_or_null("JinxEncounterService");snow=main.get_node_or_null("SnowEnemyEncounters")
 if not ck(is_instance_valid(service) and service._playing() and service._asset.get("visual","")=="directional_sprite","production resident LAN service and authentic sprite active"):
  await finish();return
 snow.set_physics_process(false);service.set_physics_process(false)
 p1.forced={"move":Vector3.ZERO}
 p2.global_position=Vector3(-48.,-9.3,-5.);p2.velocity=Vector3.ZERO
 await frames(80)
 var found:=await find_native_row()
 if not ck(not found.is_empty(),"actual authored West Pass snowy crossing survey"):
  await finish();return
 var plan:Dictionary=found.sample
 var unit:Vector3=plan.travel.normalized()
 var g:=floor_query(plan.origin-unit*.9)
 if g.is_empty():g=floor_query(plan.origin)
 if not ck(not g.is_empty() and await ground_pet(p2,g.position),"remote authoritative Pet supported on actual terrain"):
  await finish();return
 motion_file(unit);mark("move_initial")
 var offered:=false
 for i in 90:
  await physics_frame
  for sample in service._collect():
   if sample.body.get_ref()==p2 and service._offer([sample]):
    offered=true;break
  if offered:break
 if not ck(offered and is_instance_valid(service.actor),"remote mapped input enters actual service route"):
  await finish();return
 var actor=service.actor
 var key:String=actor.network_key()
 var incident:int=actor.incident
 ck(not net.jinx_wire.ready_for(net,2,p2,key) and actor.get_collision_exceptions().has(p2) and p2.get_collision_exceptions().has(actor),"unacknowledged remote excluded before risk")
 ck(not service.curse.claim_actual_hit(actor,2,incident),"no externally injected direct claim")
 await frames(26)
 ck(is_instance_valid(actor) and actor.phase=="emerge" and actor._shape.disabled and not net.jinx_wire.ready_for(net,2,p2,key),"delayed visual admission holds actual emergence harmless")
 mark("release_actor")
 if not ck(await wait_for(func():return is_instance_valid(actor) and actor.phase=="run" and net.jinx_wire.ready_for(net,2,p2,key),160),"fresh actual guest sprite ACK releases run"):
  await finish();return
 ck(not actor.get_collision_exceptions().has(p2) and not p2.get_collision_exceptions().has(actor),"admitted remote collision re-enabled")
 if not ck(await wait_for(func():return service.curse.state.active.has(2),210),"guest ordinary mapped movement physically hits native Jinx"):
  await finish();return
 motion_file(Vector3.ZERO);mark("stop_motion")
 ck(not service.curse.state.active.has(1) and service.curse.state.seconds_left(2)>88.,"only actual remote P2 cursed for original 90 seconds")
 ck(service.curse.state.active[2].times.size() in [4,5],"actual four or five randomized mishaps")
 ck(not service.curse.claim_actual_hit(actor,1,incident) and not service.curse.claim_actual_hit(actor,2,incident),"no duplicate or bystander claim")
 ck(await wait_real(func():return exists("guest_hit_poof"),8.),"guest saw actual one-shot sprite hit poof/audio")
 # Deterministic exercise of the first earned scheduled hazard; do not
 # accelerate or seed the gameplay timer, or manufacture a hit.
 if not await wait_real(func():return exists("guest_drop_suppressed"),6.):
  ck(false,"guest prepared delayed drop ACK");await finish();return
 var chosen:=await find_drop_place(found.window)
 if not ck(chosen.is_finite(),"actual native sky column/ground supports certified prop"):
  await finish();return
 if not ck(await ground_pet(p2,chosen),"remote target grounded under native drop plan"):
  await finish();return
 var director=service.curse
 director._prepare(2,p2)
 if not ck(director.pending.has(2),"real director prepares actual earned target drop"):
  await finish();return
 var pending:Dictionary=director.pending[2]
 var dropkey:String=pending.wire_key
 ck(not net.jinx_wire.ready_for(net,2,p2,dropkey),"actor ACK never authorizes independent drop")
 await frames(26)
 ck(director.pending.has(2) and not pending.admitted and is_equal_approx(pending.left,director.WARNING_TIME),"unacknowledged drop warning cannot start countdown")
 mark("release_drop")
 if not ck(await wait_for(func():return director.pending.has(2) and director.pending[2].admitted,150),"guest actual certified prop admission unlocks full warning"):
  await finish();return
 ck(await wait_real(func():return exists("guest_actual_shadow"),6.),"guest visible actual incoming warning shadow")
 if not ck(await wait_real(func():return director.live.any(func(row):return row.wire_key==dropkey),8.),"host creates real weighted physical drop"):
  await finish();return
 var body
 for row in director.live:
  if row.wire_key==dropkey:body=row.drop.get_ref();break
 ck(is_instance_valid(body) and body.mass in [120.,160.] and body is RigidBody3D,"host exact material object and genuine mass")
 ck(await wait_real(func():return is_instance_valid(body) and body._impact,10.),"host actual solver material impact")
 ck(await wait_real(func():return exists("guest_actual_prop"),8.),"guest authentic falling prop visual without physics")
 ck(await wait_real(func():return exists("guest_impact"),10.),"guest replicated material impact/fragment or intact landing")
 ck(await wait_real(func():return director._cleanup_workers>0,12.),"actual native original adult rat cleanup dispatch")
 ck(await wait_real(func():return exists("guest_rat"),10.),"guest original adult rat cleanup visual")
 ck(not service.curse.state.active.has(1),"host bystander never acquired curse")
 mark("done")
 ck(await wait_real(func():return main.player(2)==null,15.),"disconnect removed original authoritative seat")
 ck(await wait_for(func():return not director.state.active.has(2),120),"departed seat's curse cancelled")
 await finish()

func find_drop_place(row:Dictionary)->Vector3:
 var art_data:Dictionary=load("res://scripts/world/jinx_piano_asset.gd").build()
 if art_data.is_empty():return Vector3.INF
 var b:AABB=art_data.bounds
 var radius:=Vector2(b.size.x,b.size.z).length()
 var dims:=Vector3(radius,b.size.y,radius)
 art_data.art.free()
 var bounds:Rect2=row.bounds
 var excluded:Array[RID]=[p2.get_rid()]
 for x in range(1,ceili(bounds.size.x/.75)):
  for z in range(1,ceili(bounds.size.y/.75)):
   var uv:=bounds.position+Vector2(x*.75,z*.75)
   var g:=floor_query(Vector3(uv.x,0.,uv.y))
   if g.is_empty():continue
   var result:=DROP_PLAN.choose(root.world_3d.direct_space_state,g.position,Vector3.ZERO,dims,excluded,7.)
   if not result.is_empty():return g.position
  await process_frame
 return Vector3.INF

func guest_case()->void:
 if not ck(await wait_real(func():return exists("server"),120.) and net.join("127.0.0.1"),"actual native resident client join"):
  await finish();return
 if not ck(await wait_real(func():return net.is_guest() and main.is_playing(),25.),"actual authenticated welcome P2"):
  await finish();return
 service=main.get_node_or_null("JinxEncounterService")
 ck(is_instance_valid(service) and not service._playing(),"guest never runs authority service")
 var wire=net.jinx_wire
 # Simulate unavailable visual for the first reliable offer, then restore
 # normal monotonic acceptance before retry. Never forge a gameplay RPC.
 wire._guest_control=1<<60;mark("guest_suppressed")
 var saw_actor:=false
 var saw_poof:=false
 var dropped:=false
 var shadow_seen:=false
 var prop_seen:=false
 var impact_seen:=false
 var rat_seen:=false
 var deadline:=Time.get_ticks_msec()+180000
 while Time.get_ticks_msec()<deadline and not exists("done"):
  if exists("release_actor") and not saw_actor and wire._guest_control>1000000000:wire._guest_control=0
  var move:=read_motion() if exists("move_initial") else Vector3.ZERO
  for key in wire._guest_known:
   var n=wire._guest_known[key].replica
   if not is_instance_valid(n):continue
   if n.kind=="actor":
    if not saw_actor:
     saw_actor=true
     ck(is_instance_valid(n.sprite) and n.sprite.card.mesh is QuadMesh and not n is CollisionObject3D and n.find_children("*","CollisionObject3D",true,false).is_empty(),"guest exact directional sprite and no collision authority")
    if n.running and not n.last_poof and is_instance_valid(main.player(1)):
     var p=main.player(1).pet
     move=(n.target_position-p.global_position+Vector3(sin(n.target_yaw),0.,cos(n.target_yaw))*.24).slide(Vector3.UP).normalized()
    if n.last_poof and not saw_poof:
     saw_poof=true
     ck(n.audio.splat_count==1 and not n.sprite.visible and is_instance_valid(n.spark) and n.spark.emitted_burst==40,"guest actual one-shot hit poof and splat")
     mark("guest_hit_poof")
   elif n.kind=="drop":
    if n.shadow.visible and not shadow_seen:
     shadow_seen=true;mark("guest_actual_shadow")
     ck(not n.art.visible and n.asset in ["piano","anchor"],"guest shadow precedes certified actual drop")
    if n.art.visible and not prop_seen:
     prop_seen=true;mark("guest_actual_prop")
     ck(n.art.find_children("*","MeshInstance3D",true,false).size()>0 and n.find_children("*","CollisionObject3D",true,false).is_empty(),"guest exact material prop with no physics bodies")
    if n.prior_phase in ["fracture","land"] and not impact_seen:
     impact_seen=true;mark("guest_impact")
     ck(n.asset=="anchor" and n.art.visible or n.asset=="piano" and n.fragments.any(func(p):return p.visible),"guest real intact anchor or actual indexed fractured piano")
   elif n.kind=="rat" and not rat_seen:
    rat_seen=true;mark("guest_rat")
    ck(is_instance_valid(n.anim) and n.find_children("*","Skeleton3D",true,false).size()>0,"guest adult rat actual rig/animation")
  if exists("stop_motion"):move=Vector3.ZERO
  mapped_input(move)
  if saw_poof and not dropped and not wire._guest_known.keys().any(func(k):return k.begins_with("actor:")):
   dropped=true;wire._guest_control=1<<60;mark("guest_drop_suppressed")
  if dropped and exists("release_drop") and wire._guest_control>1000000000:wire._guest_control=0
  await process_frame
 mapped_input(Vector3.ZERO)
 ck(saw_actor and saw_poof and shadow_seen and prop_seen and impact_seen and rat_seen,"complete real guest visual sequence")
 # Real ENet disconnect; do not call Main.stop_being_guest()/reload while
 # finishing this independent test process.
 if is_instance_valid(net.peer):net.peer.close()
 await frames(3)
 await finish()
