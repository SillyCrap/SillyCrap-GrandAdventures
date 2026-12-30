extends "res://tests/snow_enemy_lan_wire_qa.gd"
## Actual native enemy models and authenticated guest action transport.
## Scoped board uses the existing floor fixture and deliberate Pet contact
## dispatch, not a full mountain or a claimed human-played real collision.
func run():
 role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
 root.get_node("Game").reset()
 make_board();await physics_frame
 if role=="host":
  check(net.host(),"real ENet host");mark("server")
  check(await wait_for(func():return board.player(2)!=null),"guest joins authoritative seat")
  if board.player(2)==null:quit(1);return
  var p=board.player(2).pet
  var other=board.player(1).pet
  other.global_position=Vector3(94.,.025,-279.)
  check(await wait_for(func():return net.snow_remote_ready(2)),"fresh input lease")
  var pack=create_pack()
  for a in pack:a.set_physics_process(false)
  check(await wait_for(func():return net.snow_actor_ready(2,pack[0]) and net.snow_actor_ready(2,pack[1])),"both native rigs acknowledged")
  for i in range(2):
   var a=pack[i];var away=pack[1-i];var tag=str(i)
   away.global_position=Vector3(94.,.025,-279.);away.collision_layer=0
   a.emerge_left=0.;a.mesh_root.position=Vector3.ZERO;a.collision_layer=1
   a.global_position=p.global_position+Vector3(1.8,.03,0.)
   a.mesh_root.rotation.y=-PI/2.
   a.velocity=Vector3.DOWN*4.
   await physics_frame
   a.move_and_slide();a.apply_floor_snap()
   a._play("idle")
   p.facing=Vector3.RIGHT
   check(a.is_on_floor(),"native grounded guard "+tag)
   mark("prepare"+tag)
   check(await wait_for(func():return p.forced.get("action",false)),"real guest action edge "+tag)
   p._snow_ram_begin("charge");p.charging=1.
   check(a._begin_guard(p,p.snow_ram_epoch,Vector3.LEFT),"current frontal guard admits "+tag)
   check(await wait_for(func():return exists("guard"+tag)),"guest sees initial guard "+tag)
   a.clock+=a.GUARD_LEAD+.01
   var hp:int=a.life;var hits:int=a.hits_taken;var count:int=a.guard_block_count
   check(a._guard_blocks(p,Vector3.RIGHT,p.snow_ram_epoch),"real guard angle, seat and epoch "+tag)
   p._hit_folk(a,12.)
   check(a.guard_block_count==count+1 and a.life==hp and a.hits_taken==hits,"contact dispatch deflects without damage "+tag)
   check(a.dimensional_fx.phase=="guard_recoil" and is_equal_approx(a.guard_recoil_until-a.clock,a.GUARD_RECOVER),"successful block enters bounded recoil "+tag)
   p._hit_folk(a,12.)
   check(a.guard_block_count==count+1 and a.life==hp,"duplicate contact cannot restart phase "+tag)
   check(await wait_for(func():return exists("recoil"+tag)),"guest sees native recoil "+tag)
   a.clock=a.guard_recover_until+.01;a._play("idle")
   check(await wait_for(func():return exists("idle"+tag)),"guest returns to idle "+tag)
   p.charging=0.
   mark("complete"+tag)
  mark("done")
 else:
  check(await wait_for(func():return exists("server")),"host ready")
  check(net.join("127.0.0.1"),"real loopback join")
  check(await wait_for(func():return net.is_guest()),"guest authenticated")
  check(await wait_for(func():return net._snow_replicas.size()==2),"two real imported replicas")
  var actors:Array=net._snow_replicas.values()
  for i in range(2):
   var tag=str(i);var a
   for x in actors:
    if x.commander==(i==1):a=x
   check(is_instance_valid(a),"expected actual native actor "+tag)
   if not is_instance_valid(a):quit(1);return
   check(await wait_for(func():return exists("prepare"+tag)),"host prepares actor "+tag)
   Input.action_press("p1_action")
   check(await wait_for(func():return a.dimensional_fx.phase=="guard"),"guest sees host guard "+tag)
   Input.action_release("p1_action")
   mark("guard"+tag)
   check(await wait_for(func():return a.dimensional_fx.phase=="guard_recoil"),"guest enters replicated successful-block phase "+tag)
   var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
   var mod=sk.get_node_or_null("CombatPerformance")
   check(mod!=null and sk.get_bone_count()==(23 if i==0 else 67),"actual imported modifier and joints "+tag)
   if mod!=null:
    # Compare the actual skinned skeleton at identical authored clip time.
    # This explicit source sample is separate from the live packet timing.
    var joint:=sk.find_bone("forearm.L" if i==1 else "upper_paw.L")
    var fixed_clip_time:float=a.anim.current_animation_position
    sk.reset_bone_poses();a.anim.seek(fixed_clip_time,true);a.anim.advance(0.)
    var original:=sk.get_bone_pose_rotation(joint)
    var old_age:float=a.dimensional_fx.phase_time
    a.dimensional_fx.phase_time=.075
    mod._process_modification_with_delta(1./60.)
    check(original.angle_to(sk.get_bone_pose_rotation(joint))>.04,"imported skinned limb visibly responds at recoil peak "+tag)
    a.dimensional_fx.phase_time=old_age
   check(a.network_replica and a.collision_layer==0 and not a.take_ram(board.player(1).pet,Vector3.RIGHT,99),"guest replica cannot damage "+tag)
   check(a.guard_block_count==0 and a.life==a.maximum_life,"guest presentation not authoritative contact "+tag)
   mark("recoil"+tag)
   check(await wait_for(func():return a.dimensional_fx.phase=="idle"),"guest sees end of recoil "+tag)
   mark("idle"+tag)
   check(await wait_for(func():return exists("complete"+tag)),"host completes block "+tag)
  check(await wait_for(func():return exists("done")),"both native actors finished")
 print("SNOW GUARD RECOIL ENET ",role," ",checks-failed,"/",checks)
 net.stop();quit(1 if failed else 0)
