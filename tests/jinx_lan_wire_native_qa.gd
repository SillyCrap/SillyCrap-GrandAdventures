extends "res://tests/snow_enemy_lan_wire_qa.gd"
## Compact actual ENet / NetCoop authentication and real imported visual
## assets; native supported plane rather than two full map worlds. The
## actual Main route/control harness is separate.
const JINX=preload("res://scripts/world/jinx_encounter.gd")
const SERVICE=preload("res://scripts/world/jinx_encounter_service.gd")
const WIRE=preload("res://scripts/world/jinx_lan_wire.gd")
var service
# The inherited snow fixture's Level is a RefCounted, while current
# production mansion sync asks for a Node-style optional entry lookup.
# This empty scoped test world has no mansion; implement only that interface.
class ScopeLevel extends Level:
 func get_node_or_null(_path):return null
func make_board():
 super.make_board()
 var prior=board.level
 var fixture=ScopeLevel.new()
 fixture.high=prior.high;fixture.campfires=prior.campfires;fixture.mine=prior.mine
 board.level=fixture
func actual_floor(at:Vector3)->Dictionary:
 var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at+Vector3.DOWN*2.,1)
 return root.world_3d.direct_space_state.intersect_ray(ray)
func make_service()->bool:
 service=SERVICE.new()
 if not service._bind(board):
  service.free();return false
 board.add_child(service)
 service.set_physics_process(false)
 return true
func fixture_actor(incident:int,at:Vector3)->CharacterBody3D:
 var points:=PackedVector3Array()
 for i in 16:points.append(at+Vector3(float(i)*.25,0.,0.))
 var actor=JINX.new()
 if not actor.configure(service,service.curse,{"points":points,"bounds":Rect2(82.,-296.,40.,44.)},incident,actual_floor,func(_p):return true):
  actor.free();return null
 service.actor=actor
 service.add_child(actor)
 actor.set_physics_process(false) # lease test isolates movement; real contact below.
 service.refresh_lan_collisions()
 return actor
func guest_entity(key:String):
 return net.jinx_wire._guest_known.get(key,{}).get("replica")
func run()->void:
 role=OS.get_environment("JINX_LAN_ROLE");sync_dir=OS.get_environment("JINX_LAN_SYNC")
 root.get_node("Game").reset()
 make_board();await physics_frame
 if not make_service():check(false,"authentic Jinx service source binding");quit(1);return
 if role=="host":await host_case()
 else:await guest_case()
 print("JINX REAL ENET SCOPE ",role," ",checks-failed,"/",checks)
 net.stop()
 quit(1 if failed else 0)

func host_case()->void:
 check(net.host(),"real ENet host");mark("server")
 if not await wait_for(func():return board.player(2)!=null and net.snow_remote_ready(2) and exists("blocked_initial")):
  check(false,"authenticated fresh guest");return
 var p=board.player(2).pet
 board.player(1).pet.global_position=Vector3(94.,.025,-279.)
 var at:Vector3=p.global_position+Vector3.RIGHT*2.
 var actor:=fixture_actor(1,at)
 if not is_instance_valid(actor):check(false,"authentic sprite actor configured");return
 var key:String=actor.network_key()
 mark("offered")
 await create_timer(.4).timeout
 check(not net.jinx_wire.ready_for(net,2,p,key),"delayed visual ACK never admits remote")
 check(actor.get_collision_exceptions().has(p) and p.get_collision_exceptions().has(actor),"actual unadmitted capsule exclusion both directions")
 mark("allow_initial")
 if not await wait_for(func():return net.jinx_wire.ready_for(net,2,p,key) and exists("actor_ready")):
  check(false,"actual guest authentic visual ACK");return
 service.refresh_lan_collisions()
 check(not actor.get_collision_exceptions().has(p) and not p.get_collision_exceptions().has(actor),"actual remote collision admission")
 var peerid:int=net.guests.keys()[0]
 var generation:int=net.jinx_wire._host_known[peerid].items[key].generation
 var orig:Vector3=p.global_position
 p.global_position+=Vector3.RIGHT*100.
 mark("away")
 check(await wait_for(func():return exists("removed_for_interest") and not net.jinx_wire.ready_for(net,2,p,key)),"far interest reliably revokes actual visual and readiness")
 service.refresh_lan_collisions()
 check(actor.get_collision_exceptions().has(p),"out-of-interest actor collision excluded")
 p.global_position=orig
 mark("return_near")
 check(await wait_for(func():return exists("stale_ack_sent")),"guest sent old generation ACK deliberately")
 check(not net.jinx_wire.ready_for(net,2,p,key),"authenticated but stale generation cannot re-admit")
 mark("allow_fresh")
 check(await wait_for(func():return net.jinx_wire.ready_for(net,2,p,key) and exists("reloaded")),"new visual generation admitted after honest new ACK")
 check(int(net.jinx_wire._host_known[peerid].items[key].generation)>generation,"new visual lease differs")
 service.refresh_lan_collisions()
 # Real native solver entry with actual Pet's ordinary physical hit
 # receiver. Do not inject a receipt or call consume/claim directly.
 actor.phase="run";actor.collision_layer=1;actor._shape.disabled=false
 actor.art.position.y=0.;actor._select_pose(actor.run_clip)
 p.global_position=actor.global_position-Vector3.RIGHT*.8
 p.facing=Vector3.RIGHT
 var hit:=false
 for i in 16:
  p.velocity=Vector3.RIGHT*8.
  p.move_and_slide()
  for j in p.get_slide_collision_count():
   if p.get_slide_collision(j).get_collider()==actor:
    p._hit_folk(actor,8.);hit=true;break
  if hit:break
  await physics_frame
 check(hit and service.curse.state.active.has(2) and not service.curse.state.active.has(1),"real physical Pet contact receipt curses exact P2 only")
 check(service.curse.state.seconds_left(2)>88. and service.curse.state.active[2].times.size() in [4,5],"actual native 90s randomized schedule")
 check(await wait_for(func():return exists("poof")),"guest genuine reliable hit poof")
 actor.queue_free();await physics_frame
 check(await wait_for(func():return exists("hit_removed")),"spent sprite removed remotely")
 # A different entity and generation: the actor ACK is insufficient.
 if not await wait_for(func():return exists("drop_blocked")):check(false,"drop delayed gate ready");return
 p.global_position=Vector3(100.,.025,-276.);p.velocity=Vector3.ZERO
 var curse=service.curse
 # Exercise the heavier certified anchor/tow path deterministically.
 # This only chooses the already native alternate kind; no receipt mint.
 curse._last_kind[2]="piano"
 curse._prepare(2,p)
 if not curse.pending.has(2):check(false,"actual native prop plan");return
 var pending:Dictionary=curse.pending[2]
 var dropkey:String=pending.wire_key
 mark("drop_offered")
 await create_timer(.45).timeout
 check(not net.jinx_wire.ready_for(net,2,p,dropkey) and curse.pending.has(2) and is_equal_approx(pending.left,curse.WARNING_TIME),"separate drop ACK required; full warning not consumed")
 mark("allow_drop")
 check(await wait_for(func():return net.jinx_wire.ready_for(net,2,p,dropkey) and exists("saw_shadow")),"native certified prop admission and shadow")
 if not await wait_for(func():return curse.live.any(func(row):return row.wire_key==dropkey)):
  check(false,"actual weighted object spawned");return
 var d
 for row in curse.live:
  if row.wire_key==dropkey:d=row.drop.get_ref();break
 check(is_instance_valid(d) and d.kind=="anchor" and d.mass==160.,"genuine 160kg anchor physical mass")
 check(await wait_for(func():return is_instance_valid(d) and d._impact,12.),"native actual solver impact")
 check(await wait_for(func():return exists("saw_prop") and exists("saw_impact")),"guest authentic prop and material impact")
 check(await wait_for(func():return exists("saw_rat") and curse._cleanup_workers>0,15.),"host native adult rat with guest replica")
 mark("disconnect")
 check(await wait_for(func():return board.player(2)==null and not curse.state.active.has(2)),"departure cancels curse of exact prior Pet")
 var next:=fixture_actor(2,Vector3(102.,.025,-276.))
 mark("rejoin")
 if not await wait_for(func():return board.player(2)!=null and exists("rejoined")):
  check(false,"actual rejoin");return
 var replacement=board.player(2).pet
 check(replacement!=p and not curse.state.active.has(2),"replacement seat has no earlier curse")
 check(await wait_for(func():return net.jinx_wire.ready_for(net,2,replacement,next.network_key()) and exists("new_lease")),"fresh peer gets actual fresh visual admission")
 next.queue_free();mark("done")

func guest_case()->void:
 if not await wait_for(func():return exists("server")):
  check(false,"host ready");return
 check(net.join("127.0.0.1"),"real loopback join")
 if not await wait_for(func():return net.is_guest()):check(false,"auth welcome");return
 var wire=net.jinx_wire
 check(not service._playing(),"guest director never runs authority")
 wire._guest_control=1<<60;mark("blocked_initial")
 if not await wait_for(func():return exists("allow_initial")):check(false,"host initial unack");return
 wire._guest_control=0
 if not await wait_for(func():return is_instance_valid(guest_entity("actor:1"))):
  check(false,"actual directional sprite admission");return
 var first=guest_entity("actor:1")
 var generation:int=wire._guest_known["actor:1"].generation
 var old_id:int=first.get_instance_id()
 check(first.sprite.card.mesh is QuadMesh and first.find_children("*","CollisionObject3D",true,false).is_empty(),"real sprite no gameplay body")
 mark("actor_ready")
 check(await wait_for(func():return exists("away") and not is_instance_valid(guest_entity("actor:1"))),"explicit remote visual revoke");mark("removed_for_interest")
 wire._guest_control=1<<60
 if not await wait_for(func():return exists("return_near")):check(false,"host returned");return
 net.rpc_id(1,"_jinx_ack","actor:1",generation)
 await create_timer(.15).timeout
 mark("stale_ack_sent")
 if not await wait_for(func():return exists("allow_fresh")):check(false,"host validated stale ACK");return
 wire._guest_control=0
 if not await wait_for(func():return is_instance_valid(guest_entity("actor:1"))):
  check(false,"current generation reload");return
 var loaded=guest_entity("actor:1")
 check(loaded.get_instance_id()!=old_id and int(wire._guest_known["actor:1"].generation)>generation,"real fresh visual instance/new lease")
 mark("reloaded")
 check(await wait_for(func():return is_instance_valid(loaded) and loaded.last_poof and loaded.audio.splat_count==1),"real guest poof and one-shot sound")
 mark("poof")
 check(await wait_for(func():return not is_instance_valid(guest_entity("actor:1"))),"spent replica retired");mark("hit_removed")
 wire._guest_control=1<<60;mark("drop_blocked")
 if not await wait_for(func():return exists("allow_drop")):check(false,"host observed separate drop gate");return
 wire._guest_control=0
 var dropkey:=""
 var deadline:=Time.get_ticks_msec()+22000
 var shadow:=false;var prop:=false;var impact:=false;var rat:=false
 while Time.get_ticks_msec()<deadline and not (shadow and prop and impact and rat):
  for key in wire._guest_known:
   var n=guest_entity(key)
   if not is_instance_valid(n):continue
   if n.kind=="drop":
    dropkey=key
    if n.shadow.visible and not shadow:shadow=true;mark("saw_shadow")
    if n.art.visible and not prop:
     prop=true;mark("saw_prop")
     check(n.find_children("*","CollisionObject3D",true,false).is_empty(),"guest actual prop no native physics")
    if n.prior_phase in ["land","fracture"] and not impact:
     impact=true;mark("saw_impact")
     check(n.asset=="anchor" and n.art.visible or n.asset=="piano" and n.fragments.any(func(f):return f.visible),"intact metal or indexed real fracture visual")
   elif n.kind=="rat" and not rat:
    rat=true;mark("saw_rat")
    check(is_instance_valid(n.anim) and n.asset=="tow" and n.ropes.size()==3,"adult original rat native tow animation and three ropes")
  await process_frame
 check(shadow and prop and impact and rat,"full independent visual hazard lifecycle")
 check(await wait_for(func():return exists("disconnect")),"host requested disconnect")
 net.stop()
 check(wire._guest_known.is_empty(),"stop clears all hazard replicas")
 check(await wait_for(func():return exists("rejoin")) and net.join("127.0.0.1"),"actual rejoin")
 if not await wait_for(func():return net.is_guest()):check(false,"reconnect welcome");return
 mark("rejoined")
 if await wait_for(func():return is_instance_valid(guest_entity("actor:2"))):mark("new_lease");check(true,"fresh reconnection actual new sprite")
 else:check(false,"fresh reconnection visual")
 check(await wait_for(func():return exists("done")),"host finished")
