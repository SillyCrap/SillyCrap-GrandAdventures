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
 var quests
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
var walter
var casey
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
 print("TERRACE LAN ","PASS " if ok else "FAIL ",what)
func mark(s:String):
 var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
 var start:=Time.get_ticks_msec()
 while not c.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
 return c.call()
func actor(label:String,role_:String,model:String,at:Vector3,extra:Dictionary={}):
 var n=load("res://scripts/npc.gd").new().setup({"name":label,"role":role_,"model":model,"height":.85 if role_=="walter" else 1.75,"at":at,"voice":"","roam":0.,"speed":0.,"gait":"waddle" if role_=="walter" else "stagger"},host.folk)
 host.folk.add_child(n);n.global_position=at;n.set_physics_process(false);n.extra.merge(extra,true);host.folk.by_name[label]=n;host.folk.all.append(n)
 return n
func ground(x:float,z:float)->Vector3:return Vector3(x,load(LAND_PATH).ground_y(x,z)+.03,z)
func setup():
 host=Host.new();host.name="Main";root.add_child(host)
 var level=World.new();host.level=level;host.add_child(level)
 level.terrain=Ground.new();level.add_child(level.terrain)
 var town:=Town.new();town.name="LanternTown";level.town=town;level.add_child(town)
 var land=load(LAND_PATH).land().build();town.add_child(land)
 # Actual native authored Tumbledown Tavern and collision deck, not a box.
 load("res://scripts/world/lantern_tavern.gd").build(town,level.terrain.ground_y,town.made)
 host.folk=load("res://tests/side_quest_folk_fixture.gd").new();host.folk.main=host;host.add_child(host.folk);host.folk.set_process(false);host.folk.set_physics_process(false)
 walter=actor("Walter","walter","walter",ground(-6,-29),{"sells":"flying","next_fly":99999.})
 walter.path=load("res://scripts/folk.gd").PATHS.terrace;walter.speed=.9
 casey=actor("Casey","casey","casey",ground(21.4,-7.4));casey.speed=1.
 host.join(1);q=load("res://scripts/quests.gd").new().setup(host);host.quests=q;host.add_child(q);q.set_process(false)
 net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
func offer(id:String)->bool:
 for turn in 4:
  for i in 300:
   q.schedule._seed=i+43
   if q.schedule.offer(q.JOBS[id].giver,true,true)==id:return true
  for j in 300:q.schedule.advance(1.,true,true)
 return false
func click(p,at:Vector3,tag:String)->bool:
 p.global_position=at;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
 mark("press_"+tag)
 if not await wait_for(func():return p.forced.get("interact",false)):return false
 p.power_t+=.31
 load("res://scripts/powers.gd").steer(p,p._read_input(),.016)
 if tag=="walter_start":
  # Existing paid-shop input path is actually invoked first, before
  # quests. It must reserve this intended quest B rather than charge.
  walter._serve("flying",2.6)
 q._process(.02);await physics_frame
 return true
func near(n,offset:=Vector3(.85,0,0))->Vector3:return n.global_position+offset
func fly_step(p,follow:bool)->void:
 # Real native physics body and existing original NPC driver; scoped
 # fixture disables unrelated actors, not flight or floor collision.
 await physics_frame
 p.power_t+=1./60.
 if follow:p.global_position=walter.global_position+Vector3(.80,0,.5)
 walter._physics_process(1./60.)
 q._process(1./60.)
func local_click(p,at:Vector3)->void:
 p.global_position=at;p.velocity=Vector3.ZERO;p.forced={}
 p.power_t+=.31
 await process_frame
 Input.action_press("p1_interact")
 var edge:Dictionary=p._read_input()
 if not edge.get("interact",false):
  await process_frame
  edge=p._read_input()
 load("res://scripts/powers.gd").steer(p,edge,.016)
 q._process(.02)
 Input.action_release("p1_interact")
 await process_frame
func local_run():
 var p=host.player(1).pet
 game.restore_wallets({"1":{"gold":0,"honey":0}})
 check(p.char_name=="Stiffles","actual local Stiffles")
 check(offer("casey_spare_jug"),"local seeded Casey")
 await local_click(p,near(casey,Vector3(-.85,0,0)))
 check(q.state.casey_spare_jug=="on" and is_instance_valid(q.terrace_jobs.jug),"actual local controller accepts Casey")
 if not is_instance_valid(q.terrace_jobs.jug):quit(2);return
 p.global_position=q.terrace_jobs.jug.global_position
 await physics_frame
 q._process(.02)
 check(preload("res://scripts/ui/context_interaction_offers.gd").choose(p).get("verb","")=="Pick up Casey’s spare jug","actual eligible floor jug has interact cue")
 await local_click(p,q.terrace_jobs.jug.global_position)
 check(q.terrace_jobs.phase("casey_spare_jug")==1 and q.props.has("casey_spare_jug"),"Stiffles real local deck pickup")
 await local_click(p,near(casey,Vector3(-.85,0,0)))
 check(q.state.casey_spare_jug=="done" and game.gold_for(1)==1,"Stiffles actual local delivers one gold")
 check(casey.cur_anim=="act","Casey authentic handoff act")
 check(offer("walter_ground_school"),"local seeded Walter")
 await local_click(p,near(walter,Vector3(.8,0,.5)))
 check(q.state.walter_ground_school=="on" and game.gold_for(1)==1,"actual local accepts without extra charge")
 for i in 700:
  await fly_step(p,true)
  if q.terrace_jobs.phase("walter_ground_school")==2 and walter.extra.get("fly","")=="":
   break
 check(q.terrace_jobs.phase("walter_ground_school")==2,"Stiffles witnesses actual native Walter routine")
 await local_click(p,near(walter,Vector3(.8,0,.5)))
 check(q.state.walter_ground_school=="done" and game.gold_for(1)==3 and walter.cur_anim=="brush","Stiffles finishes for 2 gold and native brush reaction")
 print("TERRACE LOCAL SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func run():
 role=OS.get_environment("TERRACE_LAN_ROLE");sync_dir=OS.get_environment("TERRACE_LAN_SYNC")
 game=root.get_node("Game");game.reset();setup();await physics_frame;await physics_frame
 if role=="local":await local_run();return
 if role=="host":
  check(net.host(),"real ENet host");mark("ready")
  if not await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2)):check(false,"connected remote seat");quit(2);return
  var p=host.player(2).pet;var p1=host.player(1).pet
  p1.global_position=ground(0,80)
  game.restore_wallets({"1":{"gold":9,"honey":0},"2":{"gold":5,"honey":0}})
  check(offer("walter_ground_school"),"real seeded Walter offer")
  p.global_position=near(walter,Vector3(.8,0,.5));q._process(.02)
  check(await wait_for(func():return exists("walter_offer_seen")),"guest actual nearby private exclamation")
  check(await click(p,p.global_position,"walter_start") and q.state.walter_ground_school=="on" and q.carrier_seat.walter_ground_school==2 and game.gold_for(2)==5,"actual remote B accepts Walter without buying lesson")
  check(await click(p,p.global_position,"walter_early") and q.state.walter_ground_school=="on" and game.gold_for(2)==5,"cannot report before real flight")
  # Give Walter genuine floor contact, then let his normal scheduled
  # practice transition from flaps through real body takeoff/landing.
  p.global_position=ground(5,5)
  for i in 200:
   await fly_step(p,false)
   if walter.extra.get("fly","")=="flap":break
  check(walter.extra.get("fly","")=="flap" and q.terrace_jobs.phase("walter_ground_school")==0,"offscreen/other seat does not advance actual attempt")
  p.global_position=near(walter,Vector3(.8,0,.5))
  var flap_seen:=false;var hop_seen:=false;var flop_seen:=false;var brush_seen:=false
  for i in 540:
   await fly_step(p,true)
   var flight:String=walter.extra.get("fly","")
   if flight=="flap" and walter.cur_anim=="flap":flap_seen=true
   if flight=="hop" and walter.cur_anim=="special" and walter.velocity.y>=0.:hop_seen=true
   if flight=="flop" and walter.is_on_floor():flop_seen=true
   if flight=="brush" and walter.cur_anim=="brush":brush_seen=true
   if q.terrace_jobs.phase("walter_ground_school")==2 and flight=="":break
  check(flap_seen and hop_seen and flop_seen and brush_seen and walter.extra.get("flops",0)>0,"original clips and actual native body flight/landing/brush")
  check(q.terrace_jobs.phase("walter_ground_school")==2,"actual witnessed flap and grounded landing registered")
  var save=q.to_save();q.restore(save)
  check(q.terrace_jobs.phase("walter_ground_school")==2 and q._job_pet("walter_ground_school")==p,"saved genuine observation phase/seat")
  check(await click(p,near(walter,Vector3(.8,0,.5)),"walter_done") and q.state.walter_ground_school=="done" and game.gold_for(2)==7 and game.gold_for(1)==9,"remote Walter two gold, host untouched")
  check(offer("casey_spare_jug"),"seeded Casey offer")
  p.global_position=near(casey,Vector3(-.85,0,0));q._process(.02)
  check(q.terrace_jobs._survey()>=0,"actual deck physics support and clearance")
  check(await click(p,p.global_position,"casey_start") and q.state.casey_spare_jug=="on" and is_instance_valid(q.terrace_jobs.jug),"actual remote Casey starts and deck jug exists")
  check(await wait_for(func():return exists("jug_seen")),"guest authentic near deck jug")
  p1.global_position=q.terrace_jobs.jug.global_position
  p1.power_t+=.31;p1.last_interact_t=p1.power_t;q._process(.02)
  check(q.terrace_jobs.phase("casey_spare_jug")==0,"local wrong seat cannot take remote cargo")
  p1.global_position=ground(0,80)
  check(await click(p,near(casey,Vector3(-.85,0,0)),"casey_early") and q.state.casey_spare_jug=="on" and game.gold_for(2)==7,"no reward without actual jug")
  var at:Vector3=q.terrace_jobs.jug.global_position
  check(await click(p,at,"jug_pickup") and q.terrace_jobs.phase("casey_spare_jug")==1 and is_instance_valid(q.props.get("casey_spare_jug")) and not is_instance_valid(q.terrace_jobs.jug),"actual native deck contact picks up real jug, attached to remote pet")
  check(await wait_for(func():return exists("cargo_seen")),"guest authentic attached cargo")
  var saved=q.to_save();q.restore(saved);q.terrace_jobs.step(.02)
  check(q.terrace_jobs.phase("casey_spare_jug")==1 and q._job_pet("casey_spare_jug")==p and q.props.has("casey_spare_jug"),"save/restore same seat and real cargo")
  check(await click(p,near(casey,Vector3(-.85,0,0)),"casey_done") and q.state.casey_spare_jug=="done" and game.gold_for(2)==8 and game.gold_for(1)==9,"Casey hands off for one gold, no other seat touched")
  check(await click(p,near(casey,Vector3(-.85,0,0)),"replay") and game.gold_for(2)==8,"same completion cannot replay")
  mark("done")
  check(await wait_for(func():return exists("guest_done")),"guest private completion")
 else:
  check(await wait_for(func():return exists("ready")),"host ready");check(net.join("127.0.0.1"),"native guest joins")
  check(await wait_for(func():return net.is_guest()),"guest welcome")
  check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.offer_art.live.has("Walter:1")),"guest native private Walter offer art");mark("walter_offer_seen")
  for tag in ["walter_start","walter_early","walter_done","casey_start","casey_early","jug_pickup","casey_done","replay"]:
   if not await wait_for(func():return exists("press_"+tag),35.):check(false,"host press "+tag);break
   Input.action_press("p1_interact");await create_timer(.14).timeout;Input.action_release("p1_interact");await create_timer(.14).timeout
   if tag=="casey_start":
    check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.live.has("casey:jug") and net.guest_side_jobs.any(func(j):return j.id=="casey_spare_jug")),"guest native jug and accepted private journal");mark("jug_seen")
   if tag=="jug_pickup":
    check(await wait_for(func():return "Casey’s spare stoneware jug" in net.guest_side_cargo and net._side_visual.live.has("cargo:casey_spare_jug")),"guest genuine attached jug and private cargo");mark("cargo_seen")
  check(await wait_for(func():return exists("done") and game.gold_for(2)==8 and net.guest_side_jobs.filter(func(j):return j.status=="Completed").size()==2),"remote private two completed and correct wallet")
  check(q.state.values().all(func(v):return v=="") and game.gold_for(1)==0,"no guest-local authority or other wallet award")
  mark("guest_done")
 net.stop();print("TERRACE LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
