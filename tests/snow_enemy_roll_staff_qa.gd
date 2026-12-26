extends SceneTree
## Real Pet + ordinary production director, actual rigs and physics on a
## controlled open native floor. Fixed placement only isolates attack trials;
## the companion playable roster test uses actual movement to clear each pack.
const LIVE=preload("res://tests/snow_enemy_live_play_qa.gd")
var DIRECTOR:Script
var d:Node3D
var p:Node3D
var check_count:=0
var failures:=0
const EAST:="snow_east_approach"
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 check_count+=1
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
func tick(n:int)->void:
 for i in n:await physics_frame
func recover()->void:
 for i in 240:
  await tick(1)
  if p.is_on_floor() and p.can_return_to_checkpoint() and (not is_instance_valid(p.rig) or not p.rig.ragdolling):
   if i>=75:return
func stop()->void:
 p.forced={"move":Vector3.ZERO,"action":false,"action_held":false,"sprint":false}
func set_positions(enemy:Node3D,c:Vector3,axis:Vector3,distance:float)->void:
 enemy.global_position=c
 enemy.velocity=Vector3.ZERO
 enemy.origin=c
 p.global_position=c+axis*distance
 p.velocity=Vector3.ZERO
 stop()
 enemy.ready_at=enemy.clock+.10
 enemy.cooldown_until=0.
 enemy.windup_until=0.
 enemy.stagger_until=0.
func run()->void:
 DIRECTOR=load("res://scripts/snow_enemy_encounters.gd")
 var game:=root.get_node("Game")
 game.reset()
 var host=LIVE.MainFixture.new();root.add_child(host)
 var high=LIVE.FlatHigh.new();host.add_child(high);host.level.high=high
 var land:=Node3D.new();land.name="Land";high.add_child(land)
 var g:=StaticBody3D.new();g.name="Ground";land.add_child(g)
 var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(190.,2.,180.);col.shape=box;g.position=Vector3(104,-1,-275);g.add_child(col)
 var pet=load("res://scripts/pet.gd");p=pet.new();p.setup("stiffles","p1_");p.position=Vector3(25,.10,-220);stop();host.add_child(p)
 var seat=LIVE.Seat.new();seat.pet=p;host.players.append(seat)
 game.set_checkpoint(Vector3(25,.10,-220),1)
 await tick(5)
 d=DIRECTOR.new().setup(host,317,true);host.add_child(d)
 await tick(3)
 var selected:Dictionary=d.selected_stretch(EAST)
 check(not selected.is_empty(),"genuine ordinary road selected")
 if selected.is_empty():quit(1);return
 var axis2:Vector2=selected.axis.normalized()
 var axis:=Vector3(axis2.x,0.,axis2.y)
 var edge:Vector2=d._axis_edge(selected,-1.)
 for i in range(12):
  var uv:=edge+axis2*(-1.5+.4*i)
  p.global_position=Vector3(uv.x,.025,uv.y)
  await tick(1)
  if d.pack_for(EAST).size()==3:break
 var pack:Array=d.pack_for(EAST)
 check(pack.size()==3,"real director created full enemy group")
 if pack.size()!=3:quit(1);return
 for e in pack:e.set_physics_process(false)
 var eye:Node3D=pack[0];var staff:Node3D=pack[2]
 # Disable only non-tested actors and force no damage/attack timers.
 for e in pack:
  e.emerge_left=0.;e.mesh_root.position.y=0.;e.collision_layer=1;e._play("idle")
  e.global_position=Vector3(25,.025,-220)
 var c2:Vector2=selected.center
 var c:=Vector3(c2.x,.03,c2.y)-axis*2.
 set_positions(eye,c,axis,3.45);eye.set_physics_process(true)
 var initial_health:int=d.remaining_hits(EAST,1)
 var upside:=false;var top_travel:=0.;var max_y:=0.;var attack_seen:=false
 for i in 130:
  await tick(1)
  if eye.roll_attack_count>0:
   attack_seen=true
   upside=upside or eye.mesh_root.global_basis.y.normalized().dot(Vector3.UP)<-.75
   top_travel=maxf(top_travel,(eye.global_position-c).slide(Vector3.UP).length())
   max_y=maxf(max_y,eye.global_position.y)
  if attack_seen and not eye._roll_live():break
 check(attack_seen,"actual medium-range target starts rolling lunge")
 check(upside,"actual original eye mesh visibly tumbles around source pivot")
 check(top_travel>1.3 and top_travel<=eye.ROLL_MAX_DISTANCE+.18,"bounded medium roll travel "+str(top_travel))
 check(max_y<.15,"upright actual capsule stays grounded during roll")
 print("ROLL CONTACT hp=",initial_health," -> ",d.remaining_hits(EAST,1)," gap=",eye.global_position.distance_to(p.global_position)," stopped=",eye.roll_stopped," party=",d.zones[EAST].occupants.keys())
 check(d.remaining_hits(EAST,1)==initial_health-1,"standing in committed roll takes exactly one real hit")
 await recover()
 # Roll again with a lateral sprint during telegraph. No hit may home.
 set_positions(eye,c,axis,3.45)
 var rolls:int=eye.roll_attack_count
 var hp:int=d.remaining_hits(EAST,1)
 var steered:=false
 var side:=axis.cross(Vector3.UP)
 for i in 135:
  await tick(1)
  if eye.roll_attack_count>rolls and not steered:
   steered=true
   p.forced={"move":side,"sprint":true,"action":false,"action_held":false}
  if steered and i%2==0 and (p.global_position-(c+axis*3.45)).dot(side)>2.0:stop()
  if steered and not eye._roll_live():break
 check(steered and d.remaining_hits(EAST,1)==hp,"real lateral input avoids committed roll without a new dodge button")
 eye.set_physics_process(false);eye.global_position=Vector3(25,.025,-220);eye.collision_layer=0
 await tick(10)
 set_positions(staff,c,axis,1.31);staff.set_physics_process(true)
 var staff_hp:int=d.remaining_hits(EAST,1)
 var attack_count:int=staff.staff_swing_count
 var saw_clip:=false
 for i in 95:
  await tick(1)
  if staff.staff_swing_count>attack_count and staff.anim.current_animation=="attack":saw_clip=true
  if staff.staff_swing_count>attack_count and staff.windup_until<=0.:break
 check(saw_clip,"actual general close staff action plays original native attack")
 check(d.remaining_hits(EAST,1)==staff_hp-1,"close staff strike accepts exactly one hit")
 await recover()
 set_positions(staff,c,axis,1.31)
 attack_count=staff.staff_swing_count;hp=d.remaining_hits(EAST,1);steered=false
 for i in 110:
  await tick(1)
  if staff.staff_swing_count>attack_count and not steered:
   steered=true
   p.forced={"move":side,"sprint":true,"action":false,"action_held":false}
  if steered and (p.global_position-(c+axis*1.31)).dot(side)>2.:stop()
  if steered and staff.windup_until<=0.:break
 print("STAFF DODGE hp=",hp," -> ",d.remaining_hits(EAST,1)," steered=",steered," delta=",p.global_position-staff.global_position," player floor=",p.is_on_floor()," party=",d.zones[EAST].occupants.keys())
 check(steered and d.remaining_hits(EAST,1)==hp,"sidestepping during authentic staff telegraph avoids damage")
 host.queue_free();await process_frame
 print("SNOW ROLL AND STAFF ",check_count-failures,"/",check_count)
 quit(1 if failures else 0)
