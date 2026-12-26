extends SceneTree
## Real Pet source models, actual ordinary General staff attack/health
## admission and real extreme fall; analytic local effect lifetime/motion.
const LIVE=preload("res://tests/snow_enemy_live_play_qa.gd")
const EAST:="snow_east_approach"
var checks:=0
var failures:=0
var PET:Script
var DIRECTOR:Script
var FX:Script
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
func tick(n:int)->void:
 for i in n:await physics_frame
func make_floor(parent:Node3D,at:Vector3,size:Vector3)->void:
 var body:=StaticBody3D.new();body.name="Ground"
 var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;col.shape=box
 body.position=at;body.add_child(col);parent.add_child(body)
func hero(host:Node3D,def,at:Vector3)->Node3D:
 var p:Node3D=PET.new();p.setup(def,"p1_");p.position=at;p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
 host.add_child(p);return p
func staff_trial(def,expected:String,nonfatal:=false)->void:
 var game=root.get_node("Game");game.reset()
 var host=LIVE.MainFixture.new();root.add_child(host)
 var high=LIVE.FlatHigh.new();host.add_child(high);host.level.high=high
 var land:=Node3D.new();land.name="Land";high.add_child(land)
 make_floor(land,Vector3(104,-1,-275),Vector3(190,2,180))
 var p:=hero(host,def,Vector3(25,.10,-220))
 var seat=LIVE.Seat.new();seat.pet=p;host.players.append(seat)
 game.set_checkpoint(Vector3(25,.10,-220),1)
 var count:=[0];p.respawned.connect(func():count[0]+=1)
 await tick(5)
 var d:Node3D=DIRECTOR.new().setup(host,317,true);host.add_child(d)
 await tick(3)
 var selected:Dictionary=d.selected_stretch(EAST)
 if selected.is_empty():check(false,"real ordinary road selected");host.queue_free();return
 var axis2:Vector2=selected.axis.normalized()
 var axis:=Vector3(axis2.x,0.,axis2.y)
 var edge:Vector2=d._axis_edge(selected,-1.)
 for i in range(12):
  var uv:=edge+axis2*(-1.5+.4*i)
  p.global_position=Vector3(uv.x,.025,uv.y)
  await tick(1)
  if d.pack_for(EAST).size()==3:break
 var pack:Array=d.pack_for(EAST)
 if pack.size()!=3:check(false,"actual ordinary pack");host.queue_free();return
 for e in pack:
  e.set_physics_process(false);e.emerge_left=0.;e.mesh_root.position.y=0.;e.collision_layer=1;e._play("idle")
  e.global_position=Vector3(25,.025,-220)
 var staff:Node3D=pack[2]
 var c2:Vector2=selected.center
 var c:=Vector3(c2.x,.03,c2.y)-axis*2.
 staff.global_position=c;staff.velocity=Vector3.ZERO;staff.origin=c
 p.global_position=c+axis*1.31;p.velocity=Vector3.ZERO
 staff.ready_at=staff.clock+.10;staff.cooldown_until=0.;staff.windup_until=0.;staff.stagger_until=0.
 d.zones[EAST].health[1]=2 if nonfatal else 1
 staff.set_physics_process(true)
 var observed:=false
 for i in 120:
  await tick(1)
  if (p.rig and p.rig.ragdolling) or p.death_active:observed=true;break
 check(observed and staff.staff_swing_count>0,p.who+" real General staff impact")
 if nonfatal:
  check(not p.death_active and p.death_impact_kind.is_empty() and not p.death_impact_shown and d.remaining_hits(EAST,1)==1,"nonfatal hard hit remains ordinary knockdown")
  host.queue_free();await process_frame;await tick(2);return
 if not p.death_active:
  check(false,p.who+" lethal staff triggers death");host.queue_free();await process_frame;return
 check(p.death_impact_kind==expected and is_instance_valid(p.death_rig) and p.death_rig.bodies.size()>=15,p.who+" authoritative kind "+expected+" and true whole-body limp first")
 var min_limp:=false
 for i in 80:
  await tick(1)
  if p.death_age<.33 and not p.death_impact_shown and not p.death_rig.bodies.is_empty():min_limp=true
  if p.death_impact_shown:break
 check(min_limp and p.death_impact_shown and p.death_age>=p.IMPACT_LIMP_MIN and p.death_age<=p.IMPACT_LIMP_MAX+.05,p.who+" only transforms after physical limp/contact window")
 if not p.death_impact_shown:
  host.queue_free();await process_frame;return
 var effect:Node3D=p.death_impact_fx
 var at:Vector3=p.death_impact_origin
 var instance:int=effect.get_instance_id()
 check(not p.model.visible and p.death_rig.bodies.is_empty() and effect.kind==expected and effect.global_position.distance_to(at)<.01,p.who+" body actually replaced by local cosmetic effect and no remaining physical corpse")
 check(count[0]==0 and d.remaining_hits(EAST,1)==0 and not d.accept_enemy_strike(staff,p,axis,1.1),p.who+" no duplicate damage or early teleport")
 p._transform_death_impact()
 check(is_instance_valid(effect) and p.death_impact_fx.get_instance_id()==instance and not p.claim_screen_death(),"duplicate impact and late screen claim rejected")
 for i in 180:
  await tick(1)
  if count[0]>0:break
 check(count[0]==1 and not p.death_active and p.model.visible and not is_instance_valid(p.death_rig) and p.global_position.distance_to(game.checkpoint_spawn_for(1))<1.5,p.who+" same safe checkpoint return")
 await tick(80)
 check(not is_instance_valid(effect),p.who+" one-shot effect fully reclaimed")
 host.queue_free();await process_frame;await tick(3)

func fall_trial(def,height:float,hard:bool)->void:
 var game=root.get_node("Game");game.reset()
 var host:=Node3D.new();root.add_child(host);make_floor(host,Vector3(100.,49.,-250.),Vector3(35,2,35))
 var p:=hero(host,def,Vector3(100.,50.05,-250.))
 game.set_checkpoint(Vector3(110.,50.1,-250.),1)
 await tick(8)
 p.global_position+=Vector3.UP*height;p.velocity=Vector3.ZERO
 var has_death:=false
 var has_splat:=false
 var count:=[0];p.respawned.connect(func():count[0]+=1)
 for i in 400:
  await tick(1)
  has_death=has_death or p.death_active
  has_splat=has_splat or p.death_impact_shown
  if count[0]>0:break
 check(has_death and has_splat==hard and count[0]==1,"actual "+str(height)+"m solid-floor fatal fall "+("transforms" if hard else "retains full limp"))
 host.queue_free();await process_frame;await tick(2)

func effects_scope()->void:
 for kind in FX.KINDS:
  var fx:Node3D=FX.new().setup(kind,Vector3(100,50,-250),Vector3.RIGHT,1.,872)
  root.add_child(fx)
  fx.set_process(false)
  fx._update(.13)
  var before:Transform3D=fx.sampled_transform
  fx._update(.38)
  var after:Transform3D=fx.sampled_transform
  check(fx.globs.multimesh.instance_count>=15 and before!=after and before.is_finite() and after.is_finite(),kind+" analytic particle trajectories visibly change native transforms")
  check(fx.find_children("*","PhysicsBody3D",true,false).is_empty(),kind+" no gameplay bodies")
  if kind=="jadeite":
   check(fx.local_flash.omni_range<4. and not fx.local_flash.shadow_enabled and fx.local_flash.light_energy<.01 and not fx.bolt.visible,"jadeite short local flash only, no lasting world light")
  elif kind=="honey":
   check(is_instance_valid(fx.pool) and fx.rings.size()==1,"honey spreading amber puddle and ripple")
  elif kind=="bubbles":
   check(is_instance_valid(fx.pops) and fx.pops.multimesh.instance_count==15,"iridescent film bubbles and staggered pop rims")
  else:
   check(fx.globs.multimesh.use_colors,"soft rising smoke has individual fade/tints")
  fx.queue_free();await process_frame

 var airborne:Node3D=FX.new().setup("honey",Vector3(100,60,-250),Vector3.RIGHT,1.,87,Vector3.ZERO)
 root.add_child(airborne)
 check(not is_instance_valid(airborne.pool) and airborne.rings.is_empty(),"midair hard honey burst does not create a floating puddle")
 airborne.queue_free();await process_frame
 var slope:=Vector3(.3,.9,.2).normalized()
 var grounded:Node3D=FX.new().setup("honey",Vector3(100,50,-250),Vector3.RIGHT,1.,87,slope)
 root.add_child(grounded)
 check(grounded.pool.basis.y.normalized().dot(slope)>.999 and grounded.rings[0].basis.y.normalized().dot(slope)>.999,"honey puddle and ripple conform to actual contact normal")
 grounded.queue_free();await process_frame

func run()->void:
 PET=load("res://scripts/pet.gd");DIRECTOR=load("res://scripts/snow_enemy_encounters.gd");FX=load("res://scripts/death_impact_fx.gd")
 var roster=load("res://scripts/characters.gd").STARTERS
 check(FX.kind_for("ralph",Vector3(100,50,-250),"snow_mine_approach")=="jadeite" and FX.kind_for("walter",Vector3(-190,-30,-80),"")=="honey","mine and honey region override character palette")
 await effects_scope()
 await staff_trial(roster[0],"honey",true)
 await staff_trial(roster[0],"honey")
 await staff_trial(roster[9],"smoke")
 await staff_trial(roster[7],"bubbles")
 await staff_trial(roster[3],"jadeite")
 await fall_trial(roster[0],18.,false)
 await fall_trial(roster[0],26.,true)
 print("DEATH IMPACT QA ",checks-failures,"/",checks)
 quit(1 if failures else 0)
