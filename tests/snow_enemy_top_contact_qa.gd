extends SceneTree
## Real playable bodies, native falling/side contact, real three-member
## ordinary encounter and host authority. Isolated flat survey floor.
const EAST:="snow_east_approach"
var main:Node3D
var director:Node3D
var high:Node3D
var seat
var p:Node3D
var petscript:Script
var roster:Script
var pass_n:=0
var fail_n:=0
var pack:Array=[]
var center:Vector3
var respawns:=[0]

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String)->void:
 if ok:
  pass_n+=1;print("STOMP PASS ",label)
 else:
  fail_n+=1;printerr("STOMP FAIL ",label)

func frames(n:int)->void:
 for i in n:await physics_frame

func set_pet(def:Dictionary,where:Vector3)->void:
 if is_instance_valid(p):
  # This isolated fixture deliberately pauses the encounter director
  # across roster swaps; clear its previous occupant before freeing.
  if is_instance_valid(director) and director.zones[EAST].active:
   director.zones[EAST].occupants.clear()
  seat.pet=null
  p.set_physics_process(false);p.queue_free()
  await process_frame
 p=petscript.new();p.setup(def,"p1_");p.position=where
 p.forced={"move":Vector3.ZERO}
 main.add_child(p);seat.pet=p
 p.respawned.connect(func():respawns[0]+=1)
 await frames(4)
 if is_instance_valid(director) and director.zones[EAST].active:
  director.zones[EAST].occupants={1:p}

func base_setup()->bool:
 var helpers=load("res://tests/snow_enemy_playable_roster_qa.gd")
 main=helpers.MainFixture.new();root.add_child(main)
 high=helpers.FlatHigh.new();high.name="High";main.add_child(high);main.level.high=high
 var land:=Node3D.new();land.name="Land";high.add_child(land)
 var g:=StaticBody3D.new();g.name="Ground";land.add_child(g)
 var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(190,2.,180);col.shape=shape;g.position=Vector3(104,-1,-275);g.add_child(col)
 seat=helpers.Seat.new();main.players.append(seat)
 root.get_node("Game").set_checkpoint(Vector3(25,.10,-220),1)
 await set_pet(roster.STARTERS[0],Vector3(25,.10,-220))
 director=load("res://scripts/snow_enemy_encounters.gd").new().setup(main,317,true);main.add_child(director)
 await frames(3)
 var stretch:Dictionary=director.selected_stretch(EAST)
 if stretch.is_empty():return false
 var axis:Vector2=stretch.axis.normalized()
 var edge:Vector2=director._axis_edge(stretch,-1.)
 center=Vector3(stretch.center.x,.03,stretch.center.y)
 for i in range(12):
  var uv:=edge+axis*(-1.5+.4*i)
  p.global_position=Vector3(uv.x,.025,uv.y);p.velocity=Vector3.ZERO
  await frames(1)
  if director.pack_for(EAST).size()==3:break
 pack=director.pack_for(EAST)
 return pack.size()==3

func put_above(a:Node3D,height:=.40,offset:=Vector3.ZERO)->void:
 # Initial placement is fixture setup only. The next physics ticks fall
 # and solve the actual capsule/hero box contact without any method mock.
 p.global_position=a.global_position+Vector3.UP*((a.crown_collision.shape as CapsuleShape3D).height+height)+offset
 p.velocity=Vector3.DOWN*3.5
 p.forced={"move":Vector3.ZERO}
 p.facing=Vector3.FORWARD

func wait_stomp(a:Node3D,old:int)->bool:
 for i in 35:
  await physics_frame
  if a.stomp_count>old:return true
 return false

func run()->void:
 petscript=load("res://scripts/pet.gd");roster=load("res://scripts/characters.gd")
 root.get_node("Game").reset()
 if not await base_setup():
  check(false,"actual three-enemy group spawned through ordinary director");quit(1);return
 check(true,"actual three-enemy group spawned through ordinary director")
 director.set_physics_process(false) # Keep one real admitted pack through all roster swaps.
 var eye:Node3D=pack[0];var commander:Node3D=pack[2]
 var lives:Array=pack.map(func(e):return e.life)
 # Buried enemy has no collider yet and descent past its head does not stun.
 put_above(eye,.18)
 await frames(12)
 check(eye.emerge_left>0. and eye.stomp_count==0 and pack.map(func(e):return e.life)==lives,"falling while emerging cannot trigger")
 p.global_position=center+Vector3(0.,.03,6.);p.velocity=Vector3.ZERO
 for i in pack.size():
  var e:Node3D=pack[i];e.pace=0.;e.ready_at=e.clock+1000.
  e.global_position=center+Vector3(-3.+float(i)*3.,0.,0.)
 await frames(180)
 check(pack.all(func(e):return e.emerge_left<=0. and e.collision_layer==1),"all three original collision bodies fully emerge")
 # A real sideways run into the capsule is not a stomp.
 p.global_position=eye.global_position+Vector3(-1.6,.025,0.);p.velocity=Vector3.ZERO
 p.forced={"move":Vector3.RIGHT,"sprint":true}
 await frames(30)
 check(eye.stomp_count==0 and eye.life==lives[0],"grounded side contact neither stuns nor damages")
 p.forced={"move":Vector3.ZERO};p.velocity=Vector3.ZERO
 # A near-air descent displaced outside the real contact hull.
 put_above(eye,.20,Vector3(1.4,0.,0.))
 await frames(24)
 check(eye.stomp_count==0,"near-air pass outside capsule never stuns")
 check(not eye.accept_player_stomp(p,99,0,p.global_position,-2.),"forged/nonexistent collision index refused")
 # A short solid shelf at crown level reproduces walking onto a top from
 # an elevated road/step: no jump press or artificial downward velocity.
 var shelf:=StaticBody3D.new()
 var ledge:=CollisionShape3D.new();var shelf_box:=BoxShape3D.new();shelf_box.size=Vector3(2.,.25,2.4);ledge.shape=shelf_box
 shelf.add_child(ledge)
 var shelf_top:float=eye.global_position.y+(eye.crown_collision.shape as CapsuleShape3D).height+.06
 shelf.position=Vector3(eye.global_position.x-1.55,shelf_top-.125,eye.global_position.z)
 high.add_child(shelf)
 p.global_position=Vector3(eye.global_position.x-1.3,shelf_top+.025,eye.global_position.z);p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
 await frames(8)
 var walked_from_floor:bool=p.is_on_floor()
 var step_before:int=eye.stomp_count
 p.forced={"move":Vector3.RIGHT*.4}
 var stepped:=await wait_stomp(eye,step_before)
 check(walked_from_floor and stepped and p.velocity.y>4. and eye.stomp_count==step_before+1,"actual grounded step from a crown-height ledge stuns and bucks without a jump")
 p.forced={"move":Vector3.ZERO};shelf.queue_free()
 await frames(90)
 # Exercise each genuine playable rig, including the rigless slug. Alternate
 # between round eye and much taller commander; no character-specific gate.
 var defs:Array=roster.STARTERS.duplicate(true);defs.append(roster.SLUG.duplicate(true))
 for i in defs.size():
  await set_pet(defs[i],center+Vector3(0.,.03,6.))
  var e:Node3D=eye if i%2==0 else commander
  var old:int=e.stomp_count
  # Begin a committed attack on first use and verify contact interrupts it.
  if i==0:e._begin_roll(Vector3.RIGHT)
  elif i==1:e._begin_staff_swing(Vector3.LEFT)
  put_above(e)
  var got:=await wait_stomp(e,old)
  var origin:Vector3=p.global_position
  var launched:bool=got and p.velocity.y>4. and p.velocity.slide(Vector3.UP).length()>4.
  var stable:bool=got and e.is_stomp_stunned() and e.stomp_count==old+1 and e.stomp_until-e.clock>1.25
  check(got and launched and stable,"%s actual top on %s throws upward/outward; height %.2f" % [defs[i].model,e.name,p.body_h])
  if i<=1:
   check(not e._roll_live() and not e._staff_live() and e.windup_until==0. and e.anim.assigned_animation=="hit" and e._stomp_visual_on,"committed attack cancels into readable stun %d"%i)
   check(not director.accept_enemy_strike(e,p,Vector3.RIGHT,1.),"stunned actor cannot issue a damaging strike")
   check(not e.take_stomp() and e.stomp_count==old+1,"same window cannot refresh stun")
  await frames(12)
  if got:
   check(p.global_position.distance_to(origin)>.45,"%s actual movement follows launch rather than teleport" % defs[i].model)
  await frames(77)
  if got:check(not e.is_stomp_stunned() and not e._stomp_visual_on,"%s stun recovers after fixed deadline" % defs[i].model)
  check(pack.map(func(a):return a.life)==lives and director.remaining_hits(EAST,1)==3 and root.get_node("Game").snow_zone_ready(EAST),"%s stomp no health, damage or campaign clear mutation"%defs[i].model)
  # Only restore the fixture's target positions, never change actual HP.
  for j in pack.size():
   pack[j].global_position=center+Vector3(-3.+float(j)*3.,0.,0.)
   pack[j].velocity=Vector3.ZERO
   pack[j].ready_at=pack[j].clock+1000.;pack[j].target=null
 # Replicas remain visual-only, even with a stale host stun phase.
 var replica=load("res://scripts/snow_enemy.gd").new().build(director,EAST,center,false,1)
 replica.make_network_replica();director.add_child(replica)
 var row:Array=eye.network_row();row[9]="stunned";row[2]="hit"
 check(replica.apply_network_row(row,100) and replica._stomp_visual_on and replica.collision_layer==0 and not replica.accept_player_stomp(p,0,0,p.global_position,-1.),"remote pose row displays stun but cannot trigger gameplay")
 row[9]="idle";row[2]="idle"
 check(replica.apply_network_row(row,101) and not replica._stomp_visual_on and not replica.apply_network_row(row,100),"newest host phase removes stars and rejects stale rows")
 replica.queue_free()
 # Retreat, death and invalid phase retain no collision or repeated stun.
 var old:int=eye.stomp_count
 eye.begin_retreat(0.)
 check(not eye.take_stomp() and eye.stomp_count==old,"retreat rejects stomp")
 var old2:int=commander.stomp_count
 commander.defeat(Vector3.LEFT)
 check(not commander.take_stomp() and commander.stomp_count==old2,"defeated actor rejects stomp")
 check(respawns[0]==0,"no player respawn from harmless throws")
 main.queue_free();await process_frame
 print("SNOW STOMP QA ",pass_n," passed ",fail_n," failed")
 quit(1 if fail_n else 0)
