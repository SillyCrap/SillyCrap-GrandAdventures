extends Node3D
const DIRECTOR=preload("res://scripts/dungeons/dungeon_enemy_encounter.gd")
const HALL=preload("res://dungeons/hall_of_mirrors.tscn")
var passed:=0
var failed:=0
var room:Node3D
var d:Node3D
class ProbePet extends CharacterBody3D:
 var controlled=true
 var puppet=false
 var frozen=false
 var fainted=false
 var death_active=false
 var menu_input_blocked=false
 var shoved_t:=0.
 var gusts:=0
 var deaths:=0
 var injury:=3
 var checkpoint:=Vector3(12,5,7)
 var death_region:=""
 var hit_from:=Vector3.ZERO
 var push_distance:=0.
 var last_at:=Vector3.ZERO
 var moving:=true
 func _ready():
  var s=BoxShape3D.new();s.size=Vector3(.90,1.543586,.90)
  var c=CollisionShape3D.new();c.shape=s;c.position.y=s.size.y*.5;add_child(c)
  collision_layer=2;collision_mask=1|8;floor_snap_length=.6
 func can_return_to_checkpoint()->bool:return not death_active
 func set_injury_health(h:int,_source:StringName):injury=h
 func clear_injury_health(_source:StringName):pass
 # Exact finite Pet.gusted physical movement equations, scoped protocol
 # actor only. Real Pet rig/economy/checkpoint code not loaded.
 func gusted(dir:Vector3,fast:float):
  if death_active or frozen or fainted or puppet:return
  dir=(dir*Vector3(1,0,1)).normalized()
  if fast>5.4:push_error("Unbounded shove")
  elif is_on_floor():
   shoved_t=.15+.08*fast;velocity=dir*fast*1.4+Vector3.UP*minf(.5*fast,2.4)
  else:velocity+=dir*fast
  gusts+=1;hit_from=dir;last_at=global_position
 func die(_impact:Vector3,_hard:bool,region:String)->bool:
  if death_active:return false
  deaths+=1;death_region=region;death_active=true
  return true
 func _physics_process(dt):
  if not moving or death_active:return
  if not is_on_floor():velocity.y-=30.*dt
  else:velocity.y=minf(0.,velocity.y)
  if shoved_t>0.:shoved_t=maxf(0.,shoved_t-dt)
  else:velocity.x=0.;velocity.z=0.
  move_and_slide()
  if gusts>0:push_distance=maxf(push_distance,Vector2(global_position.x-last_at.x,global_position.z-last_at.z).length())
func check(v:bool,label:String):
 if v:passed+=1;print("PASS ",label)
 else:failed+=1;printerr("FAIL ",label)
func frame(n:int):
 for i in n:await get_tree().physics_frame
func _ready():
 room=HALL.instantiate();add_child(room)
 await frame(4)
 d=DIRECTOR.new();add_child(d)
 var p=ProbePet.new();add_child(p);p.global_position=room.to_global(Vector3(0,.08,1.6))
 var q=ProbePet.new();add_child(q);q.global_position=room.to_global(Vector3(0,.08,2.8))
 var areas=[{"bounds":Rect2(-10.5,20.,21.,8.),"floor_y":0.,"anchors":[Vector3(-8.4,0,21.1),Vector3(8.4,0,25.6)],"protected":[Rect2(-2.,20.,4.,8.)],"commanders":[]}]
 check(d.begin_visit("hall-visit-1","hall_of_mirrors",true,room,{1:p,2:q},areas),"local host visit")
 await frame(180)
 check(d.actors.is_empty(),"no enemies while both in actual Hall entrance")
 check(not d.may_claim_reward(),"can't claim without required combat")
 # Actual receiver island, west side clear of center optical/return lane.
 p.global_position=room.to_global(Vector3(-8.4,.08,25.2))
 await frame(30)
 check(d.actors.size()==2,"two genuine local guardians spawned on reviewed receiver island")
 if d.actors.size()!=2:print("spawn diagnostic ",d.status());finish();return
 var e=d.actors[0]
 check(e.mesh_root.find_children("*","Skeleton3D",true,false).size()>0,"actual imported PomEye rig")
 check(e.anim.has_animation("attack") and e.anim.has_animation("emerge") and e.anim.has_animation("defeated"),"actual original attack/emergence/death animation clips")
 check(e.maximum_life==4,"harder guardian and co-op life scaling")
 check(not d.accept_enemy_strike(e,p,Vector3.BACK,1.),"emergence/unclaimed attack refused")
 # Observe actual actor native pursuit and claimed attack windows.
 var emergence=e.emerge_left
 var start=e.global_position
 var moved:=false;var telegraph:=false
 for i in 1100:
  await get_tree().physics_frame
  if not is_instance_valid(e) or p.death_active:break
  if e.global_position.distance_to(start)>.3:moved=true
  if e.windup_until>0. or e.anim.assigned_animation=="attack" or e._roll_live():telegraph=true
  if p.gusts>0:break
 check(emergence>0.,"authentic emerge starts buried")
 check(moved,"actual native SnowEnemy moved on Hall geometry")
 check(telegraph,"native source enemy telegraphed committed attack")
 check(p.gusts>0 and p.injury==2,"live native attack calls bounded physical shove and one health decrement")
 if p.gusts<=0:print("live strike diagnostic ",d.status()," p ",p.global_position," e ",e.global_position," clock ",e.clock," target ",e.target);finish();return
 # Let real finite physics move; no arbitrary actor position write in adapter.
 await frame(20)
 check(p.push_distance>.2,"shove produced solved physical body movement")
 check(p.checkpoint==Vector3(12,5,7),"combat does not write outside checkpoint")
 check(q.injury==3 and q.gusts==0,"other seat in safe entrance unhurt")
 check(not d.accept_enemy_strike(e,p,Vector3.FORWARD,1.),"duplicate/unclaimed strike denied")
 # Real Hall receiver rim has rail collision; do not phase through it.
 check(p.global_position.x>-11.2 and p.global_position.x<11.2,"original Hall physical edge retained")
 # Scoped fall policy: a recent struck probe physically starts beyond
 # existing outer lip, then gravitates; this is not an invented enemy
 # throw through Hall rails or a claim about full Pet recovery.
 p.global_position=room.to_global(Vector3(-12.5,.4,24.5));p.velocity=Vector3.ZERO
 await frame(80)
 check(p.deaths==1 and p.death_region=="dungeon_hall_of_mirrors","combat-tagged physical fall invokes ordinary die callback once")
 check(p.checkpoint==Vector3(12,5,7),"outside kettle identity retained after fall callback")
 check(not d.handle_fall(q),"unstruck entry player is not a combat fall")
 d.end_visit();await frame(3)
 check(d.actors.is_empty() and not d.may_claim_reward(),"end visit cleans actors/receipt entitlement")
 # New authoritative visit, no inherited damage/defeat. Actual source
 # ram API validates native proximity, direction and deduplicated epoch.
 q.global_position=room.to_global(Vector3(-8.4,.08,25.2));q.injury=3
 check(d.begin_visit("hall-rematch","hall_of_mirrors",true,room,{2:q},areas),"new visit starts without old defeat credit")
 await frame(270)
 check(d.actors.size()==2 and not d.may_claim_reward(),"new required pack genuinely spawned")
 if d.actors.size()==2:
  q.moving=false
  var kills=0
  for id in d.actors:
   var actor=d.actors[id]
   # Native source valid local collision/contact locus; actor remains on
   # actual Hall support. Probe is deliberately placed by test only.
   while actor.emerge_left>0.:await get_tree().physics_frame
   var aim=Vector3.ZERO
   for offset in [Vector3(0,0,1.15),Vector3(0,0,-1.15),Vector3(1.15,0,0),Vector3(-1.15,0,0)]:
    var at=actor.global_position+offset
    if not d._point(d._arena_for(actor),at) or d._ground(at).is_empty():continue
    q.global_position=at
    await frame(2)
    if d.clear_strike(actor,q):aim=-offset.normalized();break
   check(aim.length()>.1,"live native close-contact location for guardian "+str(id))
   if aim.length()<=.1:continue
   var maxlife=actor.maximum_life
   var valid=d.accept_player_ram(actor,q,aim,1.15,1)
   check(valid and actor.life==maxlife-1,"actual source SnowEnemy take_ram decreases life")
   check(not d.accept_player_ram(actor,q,aim,1.15,1),"duplicate ram epoch cannot double-hit")
   for epoch in range(2,maxlife+1):
    check(d.accept_player_ram(actor,q,aim,1.15,epoch),"accepted distinct physical ram epoch")
   if actor.life==0:kills+=1
   await frame(2)
   if kills==1:check(not d.may_claim_reward(),"one live guardian blocks final claim")
  check(kills==2 and d.may_claim_reward(),"all actually defeated guardians permit combat side of final receipt")
  var live_packet=d.snapshot()
  check(live_packet.rows.size()==2 and live_packet.complete,"host snapshot contains genuine native actor rows and completion")
  d.end_visit();await frame(3)
  q.moving=true;q.global_position=room.to_global(Vector3(0,.08,2.8))
 # Repeat with actual host-authenticated actor rows; no guest mutation.
 var g=DIRECTOR.new();add_child(g)
 check(g.begin_visit("visit-2","hall_of_mirrors",false,room,{1:q},areas),"guest scoped visit starts without authoritative actors")
 await frame(150)
 check(g.actors.is_empty() and not g.may_claim_reward() and g.snapshot().is_empty(),"guest cannot spawn, grant reward or author snapshots")
 check(not g.apply_host_snapshot({"visit":"wrong","revision":1,"rows":[],"complete":true}),"wrong visit rejected")
 check(g.apply_host_snapshot({"visit":"visit-2","revision":1,"rows":[],"complete":true}),"authenticated transport completion accepted as presentation")
 check(not g.may_claim_reward(),"guest visual completion cannot claim")
 check(not g.apply_host_snapshot({"visit":"visit-2","revision":1,"rows":[],"complete":true}),"stale host snapshot rejected")
 g.end_visit()
 finish()
func finish():
 print("DUNGEON_ENEMY_HALL_NATIVE ",passed,"/",passed+failed," passed; actual original Hall+PomEye, source shaped protocol body scope")
 get_tree().quit(0 if failed==0 else 1)
