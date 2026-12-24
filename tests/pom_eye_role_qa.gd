extends SceneTree
const ACTOR=preload("res://scripts/snow_enemy.gd")
var checks:=0
var failures:=0
class Controller:
 extends Node3D
 var target:Node3D
 var strikes:=0
 func _playing():return true
 func closest_target(_zone,_at):return target
 func safe_movement(_member,_motion):return true
 func accept_enemy_strike(_member,_target,_direction,_force):strikes+=1
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize():run.call_deferred()
func run():
 var c=Controller.new();root.add_child(c)
 var target=Node3D.new();root.add_child(target);target.position=Vector3(0,0,.5);c.target=target
 var e=ACTOR.new().build(c,"test",Vector3.ZERO,false,1);c.add_child(e);e.set_physics_process(false)
 check(e.anim.current_animation=="emerge" and e.collision_layer==0 and e.emerge_left==.90,"production role starts authentic emergence, no collision")
 for i in 60:
  e._physics_process(.015)
  e.anim.advance(.015)
 check(e.shed_done and e.emerge_left<.0001,"existing crown shedding timing preserved")
 if e.emerge_left>0:e._physics_process(.015)
 check(e.anim.current_animation=="idle" and e.collision_layer==1 and is_zero_approx(e.mesh_root.position.y),"existing completion activates idle with grounded model")
 e.clock=2.;e.ready_at=1.
 e._physics_process(.016);check(e.anim.current_animation=="attack" and absf(e.windup_until-e.clock-.48)<.001,"actual production attack uses original .48 sec damage windup")
 e._physics_process(.47);check(c.strikes==0,"no early attack hit")
 e._physics_process(.016);check(c.strikes==1,"existing damage marker unchanged")
 var source=Node3D.new();root.add_child(source)
 check(e.take_ram(source,Vector3.FORWARD,1) and e.anim.current_animation=="hit" and e.life==1,"actual ram triggers hit with existing life")
 check(e.take_ram(source,Vector3.FORWARD,2) and e.anim.current_animation=="defeated" and e.life==0,"actual second ram triggers hold-collapse defeat")
 var general=ACTOR.new().build(c,"test",Vector3.ZERO,true,1);c.add_child(general);general.set_physics_process(false)
 check(general.anim.current_animation=="emerge" and general.emerge_left==.90 and general.collision_layer==0,"actual commander emergence uses same unchanged .90s and dormant collision")
 for i in 61:
  general._physics_process(.015)
  general.anim.advance(.015)
 check(general.shed_done and general.anim.current_animation=="idle" and general.collision_layer==1,"commander crown shedding and collision transition unchanged")
 general.clock=2.;general.ready_at=1.
 general._physics_process(.016);check(general.anim.current_animation=="attack" and absf(general.windup_until-general.clock-.74)<.001,"commander uses original .74 sec damage windup")
 var old_strikes=c.strikes
 general._physics_process(.73);check(c.strikes==old_strikes,"commander no early hit")
 general._physics_process(.016);check(c.strikes==old_strikes+1,"commander strike damage unchanged")
 check(general.take_ram(source,Vector3.FORWARD,1) and general.anim.current_animation=="hit" and general.life==2,"commander life and hit role unchanged")
 check(general.take_ram(source,Vector3.FORWARD,2) and general.take_ram(source,Vector3.FORWARD,3) and general.anim.current_animation=="defeated" and general.life==0,"commander third ram triggers held defeat")
 print("POM_EYE_ROLE_QA ",checks," checks ",failures," failures")
 quit(1 if failures else 0)
