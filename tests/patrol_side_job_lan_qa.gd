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
 var exploration_map
 var quest_compass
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
var yak
var cop
var patrol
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
 print("PATROL LAN ","PASS " if ok else "FAIL ",what)
func mark(s:String):
 var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
 var start:=Time.get_ticks_msec()
 while not c.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
 return c.call()
func actor(label:String,role_:String,model:String,at:Vector3,extra:Dictionary={}):
 var n=load("res://scripts/npc.gd").new().setup({"name":label,"role":role_,"model":model,"height":1.9 if role_=="yak" else 1.2,"at":at,"voice":"","roam":0.,"speed":1.7 if role_=="yak" else .9,"gait":"hop" if role_=="ralph" else "walk"},host.folk)
 host.folk.add_child(n);n.global_position=at;n.set_physics_process(false);n.extra.merge(extra,true);host.folk.by_name[label]=n;host.folk.all.append(n)
 return n
func ground(x:float,z:float)->Vector3:return Vector3(x,load(LAND_PATH).ground_y(x,z)+.03,z)
func setup():
 host=Host.new();host.name="Main";root.add_child(host)
 var level=World.new();host.level=level;host.add_child(level)
 level.terrain=Ground.new();level.add_child(level.terrain)
 var town:=Town.new();town.name="LanternTown";level.town=town;level.add_child(town)
 var land=load(LAND_PATH).land().build();town.add_child(land)
 # Actual authored market/stalls, rail, ground, not a flat test box.
 var authored=load("res://scripts/world/lantern_town.gd")
 var paving=load("res://scripts/buildings/paving.gd")
 var streets=Node3D.new();streets.name="Streets";town.add_child(streets)
 paving.square(streets,PackedVector2Array(authored.SQUARE),level.terrain.ground_y,{"name":"LanternSquare","seed":4,"stones":"slabs","size":.85,"rings":[2.4,5.4],"ring":Vector2(4,2),"place":authored.CLEARED,"missing":.03})
 paving.street(streets,authored.CANAL_STREET,6.6,level.terrain.ground_y,{"name":"CanalStreet","seed":2,"size":.72,"place":authored.CLEARED,"missing":.03})
 var arch=authored.MAKER.own("lantern bridge",{"style":"temple","seed":3,"place":authored.CLEARED},authored._arch,130.0);arch.name="LanternBridge";arch.position=Vector3(0,.02,18.2);streets.add_child(arch)
 load("res://scripts/world/lantern_yard.gd").build(town,level.terrain.ground_y,town.made)
 host.folk=load("res://tests/side_quest_folk_fixture.gd").new();host.folk.main=host;host.add_child(host.folk);host.folk.set_process(false);host.folk.set_physics_process(false)
 cop=actor("Officer Brock","cop","badger",ground(.2,24.))
 yak=actor("Moo Shu","yak","yak",ground(-1.4,28.7))
 patrol=load("res://scripts/props/honey_patrol.gd").new();host.folk.add_child(patrol);host.folk.patrol=patrol
 patrol.build(host,cop,yak);patrol.set_physics_process(false)
 host.join(1);q=load("res://scripts/quests.gd").new().setup(host);host.quests=q;host.add_child(q);q.set_process(false)
 net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
 if role=="local":host.story=load("res://scripts/story.gd").new().setup(host);host.add_child(host.story);host.story.set_process(false)
 host.quest_compass=load("res://scripts/quest_compass.gd").new().setup(host);host.add_child(host.quest_compass);host.quest_compass.set_process(false)

const ID="moo_shu_patrol"
func job():return q.terrace_jobs.patrol_job
func offer()->bool:
 for turn in 4:
  for i in 300:
   q.schedule._seed=i+43
   if q.schedule.offer("Moo Shu",true,true)==ID:return true
  for j in 300:q.schedule.advance(1.,true,true)
 return false
func settle(p,at:Vector3):
 p.global_position=at;p.velocity=Vector3.ZERO;p.facing=Vector3.LEFT;p.forced={"move":Vector3.ZERO}
 for i in 15:
  await physics_frame;p._physics_process(1./60.)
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
func walk_goal()->Vector3:
 # Actual named yak's side, on the authored street and outside its shafts.
 var f=patrol.at(patrol.s+patrol.SHAFT+1.)-patrol.at(patrol.s+patrol.SHAFT);f.y=0.;f=f.normalized()
 return yak.global_position+Vector3(f.z,0.,-f.x)*2.25
func set_input(v:Vector2):
 for i in ["p1_left","p1_right","p1_up","p1_down"]:Input.action_release(i)
 if v.x<-.05:Input.action_press("p1_left",minf(1.,-v.x))
 elif v.x>.05:Input.action_press("p1_right",minf(1.,v.x))
 if v.y<-.05:Input.action_press("p1_up",minf(1.,-v.y))
 elif v.y>.05:Input.action_press("p1_down",minf(1.,v.y))
func guide(p,move:bool):
 var to=walk_goal()-p.global_position;to.y=0.
 # Feed actual inputs, not forced movement or position. Forward lead
 # keeps a matching pace; lateral error is corrected on the paved lane.
 var f=patrol.at(patrol.s+patrol.SHAFT+1.)-patrol.at(patrol.s+patrol.SHAFT);f.y=0.;f=f.normalized()
 var desired=(to*1.6+f*1.6)/(p.speed*.42)
 if desired.length()>1.:desired=desired.normalized()
 var v=Vector2(desired.x,desired.z) if move else Vector2.ZERO
 if role=="host":
  var fp=FileAccess.open(sync_dir.path_join("move"),FileAccess.WRITE)
  fp.store_string("%s,%s"%[v.x,v.y])
 else:
  p.forced={};set_input(v)
func tick(p,move:bool):
 guide(p,move)
 await physics_frame
 patrol._physics_process(1./60.);yak._physics_process(1./60.);cop._physics_process(1./60.)
 p._physics_process(1./60.);q._process(1./60.)
func earn(p,phase_:int)->bool:
 for i in 480:
  await tick(p,true)
  if i%90==0:print("PATROL step ",i," s ",patrol.s," yak ",yak.global_position," pet ",p.global_position," m ",job()._metres," floor ",p.is_on_floor()," dir ",p.velocity)
  if job().phase()>=phase_:return true
 guide(p,false);return false
func prepare(p):
 # Genuine existing board() is called normally when Brock climbs onto
 # his native seat. Start there instead of waiting the random 70–110s.
 check(job().actor()==yak and yak.has_visual(),"genuine native Moo Shu actor")
 check(not job().offer_ready(p,yak),"parked wagon cannot offer escort")
 patrol.board()
 await settle(p,ground(walk_goal().x,walk_goal().z))
 check(patrol.phase=="patrol" and cop.riding==patrol.seat and job().offer_ready(p,yak),"actual mounted native patrol available")
func scenario(p,slot:int):
 var gc=host.quest_compass
 gc.credit_purchase(slot) # fixture begins with one already purchased map fragment
 check(not gc.can_track(slot,ID),"unaccepted offer cannot be tracked")
 check(await press(p,"start") and q.state[ID]=="on" and q.carrier_seat[ID]==slot,"accept through physical interact at actual yak")
 var before=game.gold_for(slot)
 check(gc.can_track(slot,ID) and gc.target_position(slot,ID)==yak.global_position,"actual named live target in map projection")
 if role=="host":
  check(await wait_for(func():return exists("guide_seen")),"guest selected real guide through LAN")
 else:check(gc.select_quest(slot,ID),"local explicit guide selection")
 check(gc.saved_quest(slot)==ID and gc.available_fragments(slot)==0,"accepted seat spends exactly one existing map fragment")
 check(await press(p,"early") and job().phase()==0 and game.gold_for(slot)==before,"no early completion")
 # Standing while wagon genuinely travels does not yield a leg.
 for i in 60:await tick(p,false)
 check(job().phase()==0 and job()._metres<.4,"stationary player does not receive escort distance")
 if role=="host":
  var guest=p;var other=host.player(1).pet
  other.global_position=walk_goal();other.power_t+=.31;other.last_interact_t=other.power_t;q._process(.02)
  check(job().phase()==0 and q._job_pet(ID)==guest,"wrong host seat cannot claim guest job")
  other.global_position=ground(0,80)
 # Real guest input/local controls keep moving beside actor.
 check(await earn(p,1),"one native four-metre escort leg")
 var claim=q.to_save();q.restore(claim)
 check(job().phase()==1 and job()._metres==0. and q._job_pet(ID)==p,"saved complete leg and owner, transient distance resets")
 host.in_cutscene=true;q._process(.01)
 check(job().phase()==1 and job()._pet==null,"cutscene suspends only transient pace")
 host.in_cutscene=false
 check(await earn(p,2),"second real escort leg")
 guide(p,false)
 check(job().contact(p,yak),"report back close to genuine Moo Shu")
 check(await press(p,"done") and q.state[ID]=="done" and game.gold_for(slot)==before+1,"report to Moo Shu for exactly one gold")
 check(await press(p,"replay") and game.gold_for(slot)==before+1,"no payout replay")
 check(gc.saved_quest(slot)=="" and not gc.target_position(slot,ID).is_finite(),"completed quest clears live map target")
func local_run():
 var p=host.player(1).pet
 game.restore_wallets({"1":{"gold":5,"honey":0}})
 check(p.char_name=="Stiffles","local Stiffles")
 check(offer(),"seeded Moo Shu offer")
 await prepare(p);await scenario(p,1);set_input(Vector2.ZERO)
 print("PATROL LOCAL SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func host_run():
 check(net.host(),"actual ENet host");mark("ready")
 if not await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2),30.):check(false,"actual connected guest");quit(2);return
 var p=host.player(2).pet;host.player(1).pet.global_position=ground(0,80)
 game.restore_wallets({"1":{"gold":9,"honey":0},"2":{"gold":5,"honey":0}})
 check(p.char_name=="Larry","actual guest Larry")
 check(offer(),"seeded Moo Shu offer");await prepare(p);q._process(.02)
 check(await wait_for(func():return exists("offer_seen")),"guest saw private offer")
 await scenario(p,2)
 check(game.gold_for(1)==9,"other seat wallet unchanged")
 mark("done")
 check(await wait_for(func():return exists("guest_done")),"guest private completion visible")
 net.stop();print("PATROL LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func guest_run():
 check(await wait_for(func():return exists("ready"),30.),"host ready");check(net.join("127.0.0.1"),"real guest joined")
 check(await wait_for(func():return net.is_guest()),"guest welcome")
 check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.offer_art.live.has("Moo Shu:1")),"guest sees private exclamation");mark("offer_seen")
 for tag in ["start","early","done","replay"]:
  var start:=Time.get_ticks_msec()
  while not exists("press_"+tag) and Time.get_ticks_msec()-start<35000:
   if exists("move"):
    var f=FileAccess.open(sync_dir.path_join("move"),FileAccess.READ)
    if f:
     var parts=f.get_as_text().split(",")
     if parts.size()==2:set_input(Vector2(float(parts[0]),float(parts[1])))
   await process_frame
  set_input(Vector2.ZERO)
  if not exists("press_"+tag):check(false,"host press "+tag);break
  Input.action_press("p1_interact");await create_timer(.14).timeout;Input.action_release("p1_interact");await create_timer(.14).timeout
  if tag=="start":
   check(await wait_for(func():return net.guest_side_jobs.any(func(j):return j.id==ID and j.status=="Active")),"private accepted journal")
   check(await wait_for(func():return host.quest_compass.can_track(1,ID)),"guest sees active map option")
   check(host.quest_compass.select_quest(1,ID) and await wait_for(func():return host.quest_compass.saved_quest(1)==ID and host.quest_compass.available_fragments(1)==0 and host.quest_compass.target_position(1,ID).is_finite()),"guest authentic map request, one fragment spent and actual position")
   mark("guide_seen")
 check(await wait_for(func():return exists("done") and game.gold_for(2)==6 and net.guest_side_jobs.any(func(j):return j.id==ID and j.status=="Completed")),"guest completed journal and exact wallet")
 check(q.state.values().all(func(v):return v=="") and game.gold_for(1)==0,"guest has no local authority")
 mark("guest_done");net.stop();print("PATROL LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func run():
 role=OS.get_environment("PATROL_LAN_ROLE");sync_dir=OS.get_environment("PATROL_LAN_SYNC")
 game=root.get_node("Game");game.reset();setup();await physics_frame;await physics_frame
 if role=="local":await local_run()
 elif role=="host":await host_run()
 else:await guest_run()
