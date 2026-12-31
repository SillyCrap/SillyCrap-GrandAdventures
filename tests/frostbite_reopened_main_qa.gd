extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
# Production NPCs stream authentic model/animation leases near players.
# Check persistent identity immediately, then the real imported rig once a
# player reaches the temple. Never force a model mount in this fixture.
func hush_rig_ready(quiet)->bool:
 if not is_instance_valid(quiet) or not quiet.has_visual() or not is_instance_valid(quiet.anim):return false
 if not quiet.anim.has_animation("idle") or not quiet.anim.has_animation("sit"):return false
 var skeletons:Array=quiet.model.find_children("*","Skeleton3D",true,false)
 return not skeletons.is_empty() and skeletons[0].get_bone_count()>0 and quiet.collision_layer==0

func wait_hush_rig(quiet)->bool:
 var until:=Time.get_ticks_msec()+18000
 while Time.get_ticks_msec()<until:
  if hush_rig_ready(quiet) and quiet.is_on_floor():return true
  await physics_frame
 return false

func run()->void:
 var game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true;root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(0,0)
 for f in 80:await physics_frame
 var mountain=game.level.high
 var towns=mountain.towns
 var plan=load("res://scripts/frostbite_monastery_plan.gd")
 for key in ["FrostbiteTrailFire","FrostbiteCourtFire"]:
  var fire=game.level.get_node_or_null(key)
  if fire==null or fire.seat_pads.size()!=5:
   print("FROSTBITE MAIN CHECKPOINT FAIL ",key);quit(7);return
  print("FROSTBITE MAIN CHECKPOINT ",key," ",fire.global_position," five seats ",fire.seat_pads)
 var stage=towns.get_node_or_null("FrostbiteSnowballYard")
 if stage==null or not stage.ready_yard:print("FROSTBITE SNOWBALL YARD FAIL");quit(11);return
 print("FROSTBITE MAIN snowball yard staged real penguins ",stage.feet)
 var names=["Brother Tenzo","Brother Yak","Sister Dawa","Little Brother Pema","Abbot Gyal"]
 for name in names:
  var monk=game.folk.by_name.get(name)
  if monk==null or monk.routine.size()!=3 or absf(monk.home.y-plan.Y)>1.:
   print("FROSTBITE MAIN MONK FAIL ",name," ",monk.home if monk else null);quit(8);return
  print("FROSTBITE MAIN MONK ",name," ",monk.home," ",monk.routine)
 var path:Array=[]
 for q:Vector2 in [Vector2(-117,-747),Vector2(-124,-748.25)]:
  path.append(Vector3(q.x,mountain.land_face_y(q.x,q.y),q.y))
 for p:Vector3 in plan.ROAD:
  path.append(Vector3(p.x,mountain.land_face_y(p.x,p.z),p.z))
 path.append(Vector3(-78.2,mountain.land_face_y(-78.2,-766.9),-766.9))
 var bell_i:=path.size()-1
 path.append(Vector3(-75.,mountain.land_face_y(-75.,-762.),-762.))
 # A real staircase lead from the public courtyard up to the ornate
 # principal hall, without jumping across the visible stone risers.
 var hall=towns.houses.filter(func(h):return absf(h.position.x+82.6)<.05)[0]
 var stair=hall.get_node_or_null("ShelfAccessRamp")
 if stair==null:print("FROSTBITE MAIN HALL STAIRS MISSING");quit(9);return
 var toe:Vector3=hall.to_global(stair.get_meta("toe"))
 var top:Vector3=hall.to_global(stair.get_meta("top"))
 print("FROSTBITE MAIN STAIR ",toe," ",top)
 var entry:Vector3=hall.to_global(Vector3(0,.015,3.12))
 var inside:Vector3=hall.get_node("ShelfHouse/QuietHallCenter").global_position
 var quiet=game.folk.by_name.get("Brother Hush")
 if not is_instance_valid(quiet) or quiet.char_name!="Brother Hush" or not game.folk.all.has(quiet) or quiet.visual_path()!="res://assets/models/stiffles.glb" or not quiet.authentic_visual_available() or quiet.routine.size()!=3 or quiet.collision_layer!=0:
  print("FROST QUIET HALL persistent real monk missing, wrong identity/asset/routine, or blocking");quit(13);return
 var hush_id:int=quiet.get_instance_id()
 var hush_home:Vector3=hall.to_local(quiet.home)
 if absf(hush_home.y)>.3 or absf(hush_home.x)>4.1 or absf(hush_home.z)>2.4:
  print("FROST QUIET HALL MONK home is outside room ",hush_home);quit(13);return
 print("FROST QUIET HALL persistent nonblocking identity; initial visual resident=",quiet.has_visual()," stream=",quiet.stream_visual," home=",hush_home)
 var court_test:=[Vector3(-84.,mountain.land_face_y(-84.,-763.),-763.),Vector3(toe.x+(toe.x-top.x)*.27,mountain.land_face_y(toe.x+(toe.x-top.x)*.27,toe.z+(toe.z-top.z)*.27),toe.z+(toe.z-top.z)*.27),toe,top,entry,inside,entry,top,toe,Vector3(-84.,mountain.land_face_y(-84.,-763.),-763.)]
 # The game may retain another player near the previous checkpoint; stage
 # each independently ONCE, then use real movement and interact only.
 var p1=game.player(1).pet
 if "--hush-only" in OS.get_cmdline_user_args():
  # Scoped actual Main smoke: stand at the original public courtyard once,
  # let production streaming/physics run normally, then physically enter
  # and return via the unchanged original staircase.
  p1.global_position=court_test[0]+Vector3.UP*.16;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO}
  for f in 25:await physics_frame
  if not await wait_hush_rig(quiet):
   print("FROST QUIET HALL MONK nearby real stream lease or floor failed");quit(13);return
  if quiet.get_instance_id()!=hush_id or game.folk.by_name.get("Brother Hush")!=quiet:
   print("FROST QUIET HALL MONK replaced persistent identity");quit(13);return
  print("FROST QUIET HALL MONK nearby authentic visual, grounded, same identity ",quiet.cur_anim," ",quiet.global_position)
  if not await walk(p1,game,court_test,"FROST HUSH scoped physical hall entry/exit"):quit(3);return
  var q:Vector3=hall.to_local(quiet.global_position)
  if not hush_rig_ready(quiet) or not quiet.is_on_floor() or absf(q.y)>.3 or absf(q.x)>4.1 or absf(q.z)>2.4:
   print("FROST QUIET HALL MONK failed during public approach ",q);quit(13);return
  print("FROST HUSH STREAM SCOPE PASS native Main lease and same nonblocking grounded monk throughout local hall route ",q)
  game.queue_free();await process_frame;quit();return
 var p2=game.join(2,1).pet
 for i in 2:
  var p=p1 if i==0 else p2
  var other=p2 if i==0 else p1
  other.global_position=Vector3(0,13,-181);other.velocity=Vector3.ZERO;other.forced={"move":Vector3.ZERO}
  p.global_position=path[0]+Vector3.UP*.16;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
  for f in 25:await physics_frame
  if not await walk(p,game,path.slice(0,bell_i+1),"FROST MAIN P%d pilgrim ascent"%(i+1)):quit(1);return
  var count:int=towns.bell_rings
  p.forced={"move":Vector3.ZERO,"interact":true}
  for f in 8:await physics_frame
  p.forced={"move":Vector3.ZERO}
  if towns.bell_rings<=count:
   print("FROST MAIN INTERACT FAIL ",p.position," bell ",towns.bell.position," count ",towns.bell_rings);quit(5);return
  print("FROST MAIN P%d interactive bronze bell rang"%(i+1))
  if i==0:
   for frame in 240:await physics_frame
   print("FROSTBITE real penguin action cycles ",stage.catches," active ",stage.active)
   if not stage.active or stage.catches<1:print("FROSTBITE snowball action failed");quit(12);return
  if not await walk(p,game,path.slice(bell_i+1),"FROST MAIN P%d courtyard"%(i+1)):quit(2);return
  if not await wait_hush_rig(quiet):
   print("FROST QUIET HALL MONK nearby real stream lease or floor failed");quit(13);return
  if quiet.get_instance_id()!=hush_id or game.folk.by_name.get("Brother Hush")!=quiet:
   print("FROST QUIET HALL MONK replaced persistent identity");quit(13);return
  if not await walk(p,game,court_test,"FROST MAIN P%d hall stairs and interior"%(i+1)):quit(3);return
  var q:Vector3=hall.to_local(quiet.global_position)
  if not hush_rig_ready(quiet) or not quiet.is_on_floor() or absf(q.y)>.3 or absf(q.x)>4.1 or absf(q.z)>2.4:
   print("FROST QUIET HALL MONK left room ",q);quit(13);return
  print("FROST HALL MONK PASS ",quiet.cur_anim," grounded inside ",q)
  var back:=path.duplicate();back.reverse()
  if not await walk(p,game,back,"FROST MAIN P%d downhill"%(i+1)):quit(4);return
 print("FROSTBITE REOPENED MAIN PASS both real Pets both ways, original interactive bell, court and walk-in hall, five named routines plus Brother Hush, both five-seat checkpoints")
 game.queue_free();await process_frame;quit()
