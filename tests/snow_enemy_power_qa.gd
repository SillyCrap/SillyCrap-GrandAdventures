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
 eye.ready_at=eye.clock+100.
 await tick(8)
 # Production selector: only actual available, supported candidates.
 d.qa_power_chance=1.
 d.power_offered_at=-100.
 d.zones[EAST].pack=[eye]
 d._offer_contest(EAST,d.zones[EAST])
 check(eye.contest_kind in ["gloves","honey"] and is_instance_valid(eye.contest_visual),"real production candidate has original berry and icon")
 var before:Vector3=eye.global_position
 var spot:Vector3=eye.contest_at
 # Player starts moving for interception, without fake take() call.
 eye.set_physics_process(false)
 p.forced={"move":(spot-p.global_position).slide(Vector3.UP).normalized(),"sprint":true}
 for i in 90:
  await tick(1)
  if eye.contest_kind=="":break
 stop()
 check(eye.contest_kind=="" and p.power in ["gloves","honey"] and eye.buff_kind=="","player physically intercepted same berry, no opponent grant")
 load("res://scripts/powers.gd").end(p)
 # Restore authentic three actors, isolate contact scene positions.
 d.zones[EAST].pack=pack
 set_positions(eye,c,axis,3.4);eye.set_physics_process(true);eye.ready_at=eye.clock+100.
 await tick(8)
 var side:=axis.cross(Vector3.UP)
 spot=eye.global_position+side*2.15
 spot.y=.025
 eye.offer_power("gloves",spot)
 before=eye.global_position
 for i in 150:
  await tick(1)
  if eye.buff_kind!="":break
 check(eye.buff_kind=="gloves" and eye.contest_kind=="" and eye.global_position.distance_to(before)>1.1,"real physical approach wins boxing berry")
 check(is_instance_valid(eye.buff_visual) and eye.buff_visual.get_child_count()==2 and eye.buff_visual.get_child(0).get_child(0).mesh!=null,"authentic two floating red glove meshes")
 # Real grounded AI punch, not manual damage call.
 eye.set_physics_process(false)
 await recover()
 eye.set_physics_process(true)
 set_positions(eye,c,axis,1.56);eye.ready_at=eye.clock+.10
 var hp:int=d.remaining_hits(EAST,1)
 var saw_wind:=false;var travel:=0.;var punch_count:int=eye.punch_count
 for i in 110:
  await tick(1)
  if eye.punch_count>punch_count and eye.punch_live():
   saw_wind=saw_wind or eye.clock-eye.punch_started<eye.PUNCH_WINDUP
   travel=maxf(travel,eye.buff_visual.get_child(eye.punch_side).position.z)
  if eye.punch_count>punch_count and not eye.punch_live():break
 print("GLOVE HIT ",hp," -> ",d.remaining_hits(EAST,1)," travel=",travel)
 check(saw_wind and travel>1.4,"visible windup and actual floating glove extends 1.4m+")
 check(d.remaining_hits(EAST,1)==hp-1,"actual glove sweep inflicts exactly one hit")
 eye.set_physics_process(false)
 await recover()
 eye.set_physics_process(true)
 set_positions(eye,c,axis,1.56);eye.ready_at=eye.clock+.10
 hp=d.remaining_hits(EAST,1);punch_count=eye.punch_count
 var dodging:=false
 for i in 120:
  await tick(1)
  if eye.punch_count>punch_count and not dodging:
   dodging=true;p.forced={"move":side,"sprint":true}
  if dodging and (p.global_position-(c+axis*1.56)).dot(side)>1.9:stop()
  if dodging and not eye.punch_live():break
 stop()
 print("DODGE ",dodging," hp ",hp," -> ",d.remaining_hits(EAST,1)," offset ",(p.global_position-(c+axis*1.56)).dot(side)," rag ",p.rig.ragdolling)
 check(dodging and d.remaining_hits(EAST,1)==hp,"lateral input dodges committed fixed-direction glove punch")
 # Actual expired effect release.
 eye.buff_until=eye.clock+.05;await tick(8)
 check(eye.buff_kind=="" and not is_instance_valid(eye.buff_visual),"temporary gloves expired and geometry freed")
 # Player earned boxing glove power hits ordinary enemy through actual Powers action.
 eye.set_physics_process(false)
 await recover()
 eye.set_physics_process(true)
 set_positions(eye,c,axis,1.4);eye.ready_at=eye.clock+100.
 load("res://scripts/powers.gd").grant(p,"gloves")
 p.facing=-axis
 var old:int=eye.life
 p.forced={"move":Vector3.ZERO,"action":true}
 await tick(3);stop()
 print("JAB old ",old," now ",eye.life," p power ",p.power," gap ",p.global_position.distance_to(eye.global_position)," eligible ",d.is_local_player(p)," face ",p.facing," group ",d.zones[EAST].occupants.keys())
 check(eye.life==old-1,"real player power action removes one enemy HP")
 p.forced={"move":Vector3.ZERO,"action":true}
 await tick(5);stop()
 check(eye.life==old-1,"held action cannot repeat damage before cooldown")
 load("res://scripts/powers.gd").end(p)
 # A real downward top collision interrupts an actively seeking enemy.
 set_positions(eye,c,axis,1.4);eye.ready_at=eye.clock+100.
 eye.offer_power("honey",eye.global_position+side*2.)
 await tick(7)
 var seeking_before:Vector3=eye.global_position
 eye.set_physics_process(false)
 p.global_position=eye.global_position+Vector3.UP*((eye.crown_collision.shape as CapsuleShape3D).height+.35)
 p.velocity=Vector3.DOWN*3.5
 stop()
 var st:int=eye.stomp_count
 for i in 35:
  await tick(1)
  if eye.stomp_count>st:break
 check(eye.stomp_count==st+1 and eye.is_stomp_stunned() and eye.contest_kind=="honey" and eye.contest_interrupted_until>eye.clock,"actual downward stomp interrupts seeking without consuming contested berry")
 eye.set_physics_process(true)
 await tick(12)
 check(eye.contest_kind=="honey" and eye.buff_kind=="" and eye.global_position.distance_to(seeking_before)<.4,"stunned contender cannot claim power during recovery")
 eye.clear_contest()
 # Honey can be won by general, visually distinct; no collider scaling.
 eye.set_physics_process(false);eye.global_position=Vector3(25,.025,-220);eye.collision_layer=0
 set_positions(staff,c,axis,3.55);staff.set_physics_process(true);staff.ready_at=staff.clock+100.
 staff.offer_power("honey",staff.global_position+side*2.0)
 for i in 150:
  await tick(1)
  if staff.buff_kind!="":break
 check(staff.buff_kind=="honey" and staff.buff_visual.get_child_count()==5,"staff general physically obtains honey with gold sparks")
 d._retreat_attempt(EAST)
 check(staff.buff_kind=="" and not is_instance_valid(staff.buff_visual) and not d.zones[EAST].active,"safe exit clears contested power visuals and state")
 print("SNOW POWER CONTEST ",check_count-failures,"/",check_count)
 quit(1 if failures else 0)
