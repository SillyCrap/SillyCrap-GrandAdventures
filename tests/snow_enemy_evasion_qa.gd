extends SceneTree
## Real Pet + ordinary production director, actual rigs and physics.
## Fixed placement establishes the approach; windup, charge and contact use
## the real Pet input loop and native collision.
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
 var c:=Vector3(c2.x,.03,c2.y)-axis*1.
 var side:=axis.cross(Vector3.UP)
 for enemy in [eye,staff]:
  set_positions(enemy,c,axis,3.4)
  # Real Pet input starts a visibly pawing charge. Enemy attack
  # is not triggered artificially: it reads the actual pose/motion.
  enemy.set_physics_process(true)
  enemy.ready_at=enemy.clock+3.
  await tick(5)
  p.facing=-axis
  var old:int=enemy.life
  var before:Vector3=enemy.global_position
  var start_count:int=enemy.evade_count
  check(start_count==0,"ordinary proximity without attack does not bait evasion")
  p.forced={"move":-axis,"action":true,"action_held":true,"sprint":false}
  var saw_clip:=false
  var max_h:=0.
  var max_side:=0.
  var back:=0.
  var saw_wind:=false
  var evaded:=false
  var harmless:=true
  for f in 32:
   await tick(1)
   saw_wind=saw_wind or p.winding
   evaded=evaded or enemy.evade_count>start_count
   if enemy.is_evading():
    saw_clip=saw_clip or enemy.anim.assigned_animation in ["walk","run"]
    harmless=harmless and not d.claim_attack_window(enemy,p,1.)
   var delta:Vector3=enemy.global_position-before
   max_side=maxf(max_side,absf(delta.dot(side)))
   max_h=maxf(max_h,delta.y)
   back=maxf(back,-delta.dot(axis))
   # Commit the actual charged strike in a fixed direction, not homing.
   p.forced={"move":-axis,"action":false,"action_held":f<15,"sprint":false}
  print("EVADE ",enemy.name," side=",max_side," up=",max_h," back=",back," hp=",old," -> ",enemy.life," count=",enemy.evade_count-start_count)
  check(saw_wind and evaded and saw_clip,"visible real windup causes authentic leg animation and enemy evasion")
  check(max_side>.50 and (max_h>.055 if not enemy.commander else max_h<.08 and back>.12),"distinct physical round hop or grounded general backstep")
  check(enemy.life==old,"committed straight charge misses the moving body, not invisible invulnerability")
  check(harmless,"evasion cannot simultaneously claim an outgoing attack")
  check(enemy.evade_count-start_count==1,"same visible gesture triggers at most one evade")
  check(enemy.clock<enemy.evade_recover_until or enemy.clock<enemy.evade_next,"bounded recovery remains after evasion")
  # Chase the real relocated actor with a fresh eligible gesture.
  # The same normal contact route can punish it; no fake damage method.
  var dodges_before:int=enemy.evade_count
  var punished:=false
  for f in 400:
   await tick(1)
   if enemy.life<old:punished=true;break
   if not is_instance_valid(enemy):break
   var delta:Vector3=(enemy.global_position-p.global_position).slide(Vector3.UP)
   var unit:=delta.normalized()
   var press:bool=p.charging<=0. and p.butt<=0. and not p.winding and p.is_on_floor() and delta.length()<2.3 and p.facing.dot(unit)>.45
   p.forced={"move":unit,"action":press,"action_held":false,"sprint":false}
  check(punished,"same native hero contact can reach and punish relocated enemy")
  check(enemy.evade_count-dodges_before<=2,"finite bounded evasion cannot become invulnerable")
  enemy.set_physics_process(false);enemy.global_position=Vector3(25,.025,-220);enemy.collision_layer=0
  stop()
  p.global_position=Vector3(c.x,.10,c.z)
  p.velocity=Vector3.ZERO
  await tick(10)
 # Protected outward boundary denied even for supported floor.
 eye.global_position=Vector3(edge.x,.03,edge.y)+axis*.20
 check(not d.safe_evasion(eye,-axis,1.65),"evasion cannot leave surveyed road boundary")
 host.queue_free();await process_frame
 print("SNOW ENEMY EVASION ",check_count-failures,"/",check_count)
 quit(1 if failures else 0)
