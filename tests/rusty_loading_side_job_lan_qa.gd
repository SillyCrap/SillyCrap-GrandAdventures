extends SceneTree
class Seat extends RefCounted:
 var slot:=1
 var pet:Node3D
 var remote:=false
 var leaving:=false
 var map_notice
 var view:=Control.new()
 var cam:=Cam.new()
 var tag:=Label.new()
class Cam:
 var yaw:=0.
 func follow(_p):pass
class Swap:
 static func swap(_a,_b):pass
 static func stand_in(_p):return null
class Ground extends Node:
 func ground_y(x:float,z:float)->float:return load("res://scripts/world/lantern_land.gd").ground_y(x,z)
class Town extends Node3D:
 var made:Dictionary={}
 var snowman:Node3D
class World extends Node3D:
 var valley
 var mine
 var high
 var terrain:Node
 var town:Node3D
 var snow_ground
class Host extends Node3D:
 const HONEY_SWAP=Swap
 var level:Node3D
 var stiffles
 var players:Array=[]
 var extra_pets:Array=[]
 var folk
 var net
 var hud
 var weather
 var touch
 var story
 var banter
 var quests
 var quest_compass
 var exploration_map
 var in_cutscene:=false
 var guest:=false
 var state:=1
 var notices:Array=[]
 func is_playing()->bool:return true
 func has_mirror_assignments():return false
 func player(slot:int):
  for seat in players:
   if seat.slot==slot:return seat
  return null
 func free_slot():
  for i in range(1,6):
   if player(i)==null:return i
  return -1
 func menu_for(_slot:int):return null
 func _flash(t:String):notices.append(t)
 func react(_who,_text,_color):pass
 func _layout(_b):pass
 func _refresh_menu_pause():pass
 func all_pets():return players.map(func(s):return s.pet)+extra_pets
 func make_pet(slot:int):
  var p=load("res://scripts/pet.gd").new();p.setup(load("res://scripts/characters.gd").of(slot),"p%d_"%slot);p.controlled=true
  add_child(p);p.set_physics_process(false);p.global_position=Vector3(-24,159,-650)
  return p
 func join(slot:int,device:=-1):
  var s:=Seat.new();s.slot=slot;s.remote=device>=300;s.pet=make_pet(slot);players.append(s)
  add_child(s.view);s.view.size=Vector2(640,360);add_child(s.tag)
  if slot==1:stiffles=s.pet
  return s
 func leave(s):
  players.erase(s);s.pet.queue_free();s.view.queue_free()
 func puppet_pet(n:String):
  for p in all_pets():
   if p.char_name==n:return p
  var p=make_pet(1 if n=="Stiffles" else 2);p.puppet=true;p.controlled=false;extra_pets.append(p);return p
 func become_guest(n):
  guest=true
  var s=player(1)
  var original=s.pet
  var p=puppet_pet(n)
  if p!=original:
   extra_pets.erase(p);original.controlled=false;original.puppet=true;extra_pets.append(original);s.pet=p
  p.puppet=true
 func stop_being_guest():guest=false

var host:Host
var net
var q
var belton
var ralph
var rusty
var game
var role:String
var sync_dir:String
var passed:=0
var failed:=0
const LAND_PATH="res://scripts/world/lantern_land.gd"
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
 if ok:passed+=1
 else:failed+=1
 print("MARKET LAN ","PASS " if ok else "FAIL ",what)
func mark(s:String):
 var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
 var start:=Time.get_ticks_msec()
 while not c.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
 return c.call()
func actor(label:String,role_:String,model:String,at:Vector3,extra:Dictionary={}):
 var n=load("res://scripts/npc.gd").new().setup({"name":label,"role":role_,"model":model,"height":.90 if role_=="ralph" else 1.55,"at":at,"voice":"","roam":0.,"speed":0.,"gait":"hop" if role_=="ralph" else "walk"},host.folk)
 host.folk.add_child(n);n.global_position=at;n.set_physics_process(false);n.extra.merge(extra,true);host.folk.by_name[label]=n;host.folk.all.append(n)
 return n
func ground(x:float,z:float)->Vector3:return Vector3(x,load(LAND_PATH).ground_y(x,z)+.03,z)
func setup():
 host=Host.new();host.name="Main";root.add_child(host)
 var level=World.new();host.level=level;host.add_child(level)
 level.terrain=Ground.new();level.add_child(level.terrain)
 var town:=Town.new();town.name="LanternTown";level.town=town;level.add_child(town)
 var land=load(LAND_PATH).land().build();town.add_child(land)
 # Actual complete authored Lantern Town buildings, market, road, bridge and yard.
 town.made=load("res://scripts/world/lantern_town.gd").build(town,level.terrain.ground_y)
 host.folk=load("res://tests/side_quest_folk_fixture.gd").new();host.folk.main=host;host.add_child(host.folk);host.folk.set_process(false);host.folk.set_physics_process(false)
 var def=load("res://scripts/folk.gd").CAST.filter(func(d):return d.name=="Rusty")[0]
 rusty=host.folk._add(def);rusty.global_position=ground(def.at.x,def.at.z);rusty.set_physics_process(false)
 rusty.extra["spots"]=[Vector3(10.2,0,4.4),Vector3(6.2,0,47.4)]
 rusty.extra["loading_stack"]=host.folk._crates(Vector3(11,0,4.2))
 host.folk._crates(Vector3(7,0,47.6))
 host.join(1);q=load("res://scripts/quests.gd").new().setup(host);host.quests=q;host.add_child(q);q.set_process(false)
 net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)

const ID="rusty_loading"
func job():return q.terrace_jobs.rusty_job
func offer()->bool:
 for i in 300:
  q.schedule._seed=i+43
  if q.schedule.offer("Rusty",true,true)==ID:return true
 return false
func press(p,tag:String)->bool:
 p.forced={"move":Vector3.ZERO}
 if role=="host":
  mark("press_"+tag)
  if not await wait_for(func():return p.forced.get("interact",false)):return false
 else:
  p.forced={};await process_frame;Input.action_press("p1_interact")
 p.power_t+=.31
 var edge=p._read_input()
 if not edge.get("interact",false):
  await process_frame;edge=p._read_input()
 load("res://scripts/powers.gd").steer(p,edge,.016)
 q._process(.02);Input.action_release("p1_interact");await process_frame
 return true
func local_walk(p,at:Vector3)->bool:
 for i in 180:
  var to:Vector3=at-p.global_position;to.y=0.
  if to.length()<.22:p.forced={"move":Vector3.ZERO};return true
  p.forced={"move":to.normalized()*.55}
  await physics_frame;p._physics_process(1./60.);q._process(1./60.)
 p.forced={"move":Vector3.ZERO};return false
func host_local_b(p):
 p.forced={};await process_frame;Input.action_press("p1_interact")
 p.power_t+=.31;var edge=p._read_input()
 if not edge.get("interact",false):await process_frame;edge=p._read_input()
 load("res://scripts/powers.gd").steer(p,edge,.016);q._process(.02);Input.action_release("p1_interact");await process_frame
func sample(p,slot:int):
 p.global_position=ground(9,5)
 await physics_frame;await physics_frame
 check(job().actor()==rusty and rusty.has_visual() and is_instance_valid(job().stack()),"authentic working rat and real authored stack")
 var site:int=job().survey(p)
 print("RUSTY lane ",site," stack ",job().stack().global_position," actor ",rusty.global_position)
 for i in job().DIRECTIONS.size():
  var rows=[]
  for j in range(5):rows.append(job()._slot(p,job().stack(),i,j,j<4))
  print("RUSTY tested lane ",i," ",rows)
 check(site>=0,"real native supported loading lane")
 if site<0:return
 check(offer(),"seeded Rusty")
 check(await press(p,"start") and q.state[ID]=="on" and q.carrier_seat[ID]==slot,"actual B accepts")
 check(is_instance_valid(job().crate),"detailed original crate mounted")
 if not is_instance_valid(job().crate):return
 print("RUSTY accepts lane ",job().lane," at ",job().crate.global_position)
 var before=game.gold_for(slot)
 var gc=host.quest_compass
 gc.credit_purchase(slot)
 check(gc.can_track(slot,ID),"accepted original physical target guide")
 if role=="local":check(gc.select_quest(slot,ID),"one local map fragment used")
 else:check(await wait_for(func():return exists("guide_seen")),"actual guest guide paid")
 # Wrong side cannot move.
 var direction:Vector3=job().DIRECTIONS[job().lane]
 p.global_position=job().crate.global_position-direction*.95
 await physics_frame
 check(await press(p,"wrong") and job().phase()==0,"wrong side cannot advance")
 var original:Vector3=job().crate.global_position
 var blocker:=StaticBody3D.new();var collision:=CollisionShape3D.new();var box:=BoxShape3D.new()
 box.size=Vector3(.55,.7,.55);collision.shape=box;blocker.add_child(collision);host.level.add_child(blocker)
 blocker.global_position=original-direction*.65+Vector3.UP*.35
 p.global_position=original+direction*1.2;await physics_frame;await physics_frame
 check(await press(p,"blocked") and job().phase()==0 and job().crate.global_position.distance_to(original)<.01,"real solid obstruction blocks crate and reward")
 blocker.queue_free();await process_frame;await physics_frame
 if role=="host":
  var other=host.player(1).pet
  other.global_position=original+direction*1.2;await physics_frame
  await host_local_b(other)
  check(job().phase()==0 and q._job_pet(ID)==p,"real local non-owner B cannot move remote claim")
  other.global_position=Vector3(-24,159,-650)
 else:
  p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
  for k in 14:await physics_frame;p._physics_process(1./60.)
  check(p.is_on_floor(),"native player grounded at loading lane")
 for i in 4:
  var at:Vector3=job().crate.global_position
  if role=="local" and i>0:
   check(await local_walk(p,at+direction*1.20),"native Stiffles walks to next push position")
  else:p.global_position=at+direction*1.20;await physics_frame
  check(await press(p,"push%d"%i) and job().phase()==i+1,"real body sweep push %d"%i)
  print("RUSTY push ",i," phase ",job().phase()," from ",at," to ",job().crate.global_position)
  for j in 20:q._process(.016)
  if i==0:
   var save=q.to_save()
   p.global_position=at+Vector3.UP*100.;q._process(.15)
   check(not is_instance_valid(job().crate) and job().phase()==1,"far vertical no crate, partial progress retained")
   if role=="host":
    mark("far");check(await wait_for(func():return exists("far_seen")),"actual remote visual withdrawn while claim persists")
   q.restore(save);q._process(.15)
   check(not is_instance_valid(job().crate) and job().phase()==1,"save restores progress without distant art")
   p.global_position=at+direction*.55;await physics_frame;q._process(.15)
   check(is_instance_valid(job().crate),"near return remounts exact stage")
   if role=="host":
    mark("near");check(await wait_for(func():return exists("near_seen")),"actual remote visual remounted")
  if job().phase()!=i+1:return
 check(job().phase()==4 and is_instance_valid(job().crate),"placed crate remains at actual woodpile")
 var final_at:Vector3=job().crate.global_position
 var placed_save=q.to_save()
 p.global_position=Vector3(-24,159,-650);q._process(.15)
 check(not is_instance_valid(job().crate) and job().phase()==4 and gc.target_position(slot,ID).is_finite(),"placed crate unloads, guide now points to named worker")
 q.restore(placed_save);q._process(.15)
 check(not is_instance_valid(job().crate) and job().phase()==4,"save preserves delivered stage without distant crate")
 p.global_position=ground(9,5);await physics_frame;q._process(.15)
 print("RUSTY placed remount ",job().lane," phase ",job().phase()," nominal ",job().nominal(job().stack(),job().lane,job().phase())," slot ",job()._slot(p,job().stack(),job().lane,job().phase(),false)," retry ",job()._retry," owner ",q._job_pet(ID)==p)
 check(is_instance_valid(job().crate) and job().crate.global_position.distance_to(final_at)<.03,"placed crate remounts at exact final point before turn-in")
 # Verify the native working rat can reach his actual pile stop with
 # the quest crate still physically present.
 var work:Vector3=rusty.extra.spots[0]
 p.global_position=ground(7,3);await physics_frame
 for i in 120:
  await physics_frame;rusty._physics_process(1./60.)
  if rusty.global_position.slide(Vector3.UP).distance_to(work.slide(Vector3.UP))<.50:break
 check(rusty.global_position.slide(Vector3.UP).distance_to(work.slide(Vector3.UP))<.50,"native Rusty reaches his real work stop beside loaded crate")
 p.global_position=rusty.global_position+Vector3(0,0,.95);await physics_frame
 check(await press(p,"done") and q.state[ID]=="done" and game.gold_for(slot)==before+1,"actual Rusty return one gold")
 check(rusty.cur_anim=="act","actual Rusty native reaction")
 check(await press(p,"replay") and game.gold_for(slot)==before+1,"no replay")
func local_run():
 game.restore_wallets({"1":{"gold":5,"honey":0}})
 await sample(host.player(1).pet,1)
 var p=host.player(1).pet
 check(not q.schedule.ready_again(ID),"ordinary repeat cooldown")
 for i in 601:q.schedule.advance(1.,true,true)
 check(q.schedule.ready_again(ID) and offer(),"normal recurring random offer")
 p.global_position=ground(9,5);await physics_frame
 check(await press(p,"repeat") and q.state[ID]=="on" and job().phase()==0 and game.gold_for(1)==6,"fresh repeat")
 var left:float=q.schedule.remaining(ID)
 p.menu_input_blocked=true
 for i in 10:q._process(1.)
 check(q.schedule.remaining(ID)==left,"paused owner preserves timer")
 p.menu_input_blocked=false;p.global_position=Vector3(-24,159,-650)
 for i in 600:q._process(1.)
 check(q.state[ID]=="" and q.schedule.remaining(ID)==0. and not is_instance_valid(job().crate) and game.gold_for(1)==6,"ten active minutes expiry away without award")
 print("RUSTY LOCAL SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func host_run():
 check(net.host(),"actual ENet host");mark("ready")
 if not await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2),30.):check(false,"actual guest");quit(2);return
 host.player(1).pet.global_position=Vector3(-24,159,-650)
 game.restore_wallets({"1":{"gold":9,"honey":0},"2":{"gold":5,"honey":0}})
 await sample(host.player(2).pet,2)
 check(game.gold_for(1)==9,"other seat wallet unchanged")
 mark("done");check(await wait_for(func():return exists("guest_done")),"guest completion")
 net.stop();print("RUSTY HOST SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func guest_run():
 check(await wait_for(func():return exists("ready"),40.),"actual host ready")
 check(net.join("127.0.0.1"),"actual joined")
 check(await wait_for(func():return net.is_guest()),"actual welcome")
 for tag in ["start","wrong","blocked","push0","push1","push2","push3","done","replay"]:
  if not await wait_for(func():return exists("press_"+tag),35.):check(false,"action "+tag);break
  Input.action_press("p1_interact");await create_timer(.14).timeout;Input.action_release("p1_interact");await create_timer(.14).timeout
  if tag=="start":
   check(await wait_for(func():return net.guest_side_jobs.any(func(j):return j.id==ID and j.status=="Active") and is_instance_valid(net._side_visual) and net._side_visual.live.has("rusty:crate")),"actual private journal and visible original crate")
   check(await wait_for(func():return host.quest_compass.can_track(1,ID)),"actual map selection enabled")
   check(host.quest_compass.select_quest(1,ID) and await wait_for(func():return host.quest_compass.saved_quest(1)==ID),"authenticated guest map selection")
   mark("guide_seen")
  if tag=="push0":
   check(await wait_for(func():return exists("far") and not net._side_visual.live.has("rusty:crate") and net.guest_side_jobs.any(func(j):return j.id==ID and j.status=="Active")),"actual guest distant prop withdrawn, journal retained");mark("far_seen")
   check(await wait_for(func():return exists("near") and net._side_visual.live.has("rusty:crate")),"actual guest remount");mark("near_seen")
 check(await wait_for(func():return exists("done") and game.gold_for(2)==6 and net.guest_side_jobs.any(func(j):return j.id==ID and j.status=="Completed")),"actual guest reward and journal")
 check(q.state.values().all(func(v):return v=="") and game.gold_for(1)==0,"guest no authority")
 mark("guest_done");net.stop();print("RUSTY GUEST SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func run():
 role=OS.get_environment("RUSTY_LAN_ROLE");sync_dir=OS.get_environment("RUSTY_LAN_SYNC")
 game=root.get_node("Game");game.reset();setup()
 if role!="guest":
  host.story=load("res://scripts/story.gd").new().setup(host);host.add_child(host.story);host.story.set_process(false)
 host.quest_compass=load("res://scripts/quest_compass.gd").new().setup(host);host.add_child(host.quest_compass);host.quest_compass.set_process(false)
 await physics_frame;await physics_frame
 if role=="local":await local_run()
 elif role=="host":await host_run()
 else:await guest_run()
