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
 # Actual authored market/stalls, rail, ground, not a flat test box.
 var authored=load("res://scripts/world/lantern_town.gd")
 var paving=load("res://scripts/buildings/paving.gd")
 var streets=Node3D.new();streets.name="Streets";town.add_child(streets)
 paving.square(streets,PackedVector2Array(authored.SQUARE),level.terrain.ground_y,{"name":"LanternSquare","seed":4,"stones":"slabs","size":.85,"rings":[2.4,5.4],"ring":Vector2(4,2),"place":authored.CLEARED,"missing":.03})
 paving.street(streets,authored.CANAL_STREET,6.6,level.terrain.ground_y,{"name":"CanalStreet","seed":2,"size":.72,"place":authored.CLEARED,"missing":.03})
 var arch=authored.MAKER.own("lantern bridge",{"style":"temple","seed":3,"place":authored.CLEARED},authored._arch,130.0);arch.name="LanternBridge";arch.position=Vector3(0,.02,18.2);streets.add_child(arch)
 load("res://scripts/world/lantern_yard.gd").build(town,level.terrain.ground_y,town.made)
 host.folk=load("res://tests/side_quest_folk_fixture.gd").new();host.folk.main=host;host.add_child(host.folk);host.folk.set_process(false);host.folk.set_physics_process(false)
 ralph=actor("Ralph","ralph","ralph",ground(9.65,9.78))
 ralph.routine=load("res://scripts/folk.gd").ROUTINES.Ralph.duplicate(true)
 belton=actor("Belton","belton","belton",ground(-4.6,26.4))
 belton.routine=load("res://scripts/folk.gd").ROUTINES.Belton.duplicate(true);belton.routine_i=1
 host.join(1);q=load("res://scripts/quests.gd").new().setup(host);host.quests=q;host.add_child(q);q.set_process(false)
 net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
const RALPH="ralph_missing_creel"
const BELTON="belton_footwork"
func market():return q.terrace_jobs.market
func offer(id:String)->bool:
 for turn in 4:
  for i in 300:
   q.schedule._seed=i+43
   if q.schedule.offer(q.JOBS[id].giver,true,true)==id:return true
  for j in 300:q.schedule.advance(1.,true,true)
 return false
func settle(p,at:Vector3,look:=Vector3.LEFT):
 p.global_position=at;p.velocity=Vector3.ZERO;p.facing=look;p.forced={"move":Vector3.ZERO}
 for i in 15:
  await physics_frame;p._physics_process(1./60.)
func walk(p,points:Array)->bool:
 # Real CharacterBody3D traversal via production movement and bridge.
 for target in points:
  var reached=false
  for i in 390:
   var to:Vector3=target-p.global_position;to.y=0
   if to.length()<.45:reached=true;break
   p.forced={"move":to.normalized()*.85}
   await physics_frame;p._physics_process(1./60.);q._process(1./60.)
  if not reached:
   print("MARKET WALK stuck ",p.global_position," toward ",target);return false
 p.forced={"move":Vector3.ZERO}
 return true
func press(p,tag:String,shop:="")->bool:
 p.forced={"move":Vector3.ZERO}
 if role=="host":
  mark("press_"+tag)
  if not await wait_for(func():return p.forced.get("interact",false)):return false
 else:
  p.forced={};await process_frame
  Input.action_press("p1_interact")
 p.power_t+=.31
 # Actual production input edge -> Powers.steer -> ordinary quest process.
 var edge=p._read_input()
 if not edge.get("interact",false):
  await process_frame;edge=p._read_input()
 load("res://scripts/powers.gd").steer(p,edge,.016)
 if not shop.is_empty():ralph._serve(shop)
 q._process(.02)
 Input.action_release("p1_interact");await process_frame
 return true
func prepare_belton():
 # Run the actual training routine at its authored stop. No fake actor flag.
 belton._routine()
 for i in 12:
  await physics_frame;belton._physics_process(1./60.)
func training_tick(p):
 await physics_frame;p._physics_process(1./60.);belton._physics_process(1./60.);q._process(1./60.)
func await_cue(p)->bool:
 for i in 360:
  await training_tick(p)
  if market()._cue_left>0.:return true
 return false
func dodge(p,tag:String)->bool:
 # Only a real host-authorized signature edge controls the actual avatar.
 # A real native movement clip and resulting body displacement must score.
 var old:int=market().phase(BELTON)
 if role=="host":
  p.forced={"move":Vector3.ZERO};mark("dodge_"+tag)
  if not await wait_for(func():return p.forced.get("signature",false)):return false
 else:
  p.forced={};await process_frame;Input.action_press("p1_signature")
 var from:Vector3=p.global_position
 await training_tick(p)
 Input.action_release("p1_signature")
 var real:bool=market()._dodging(p)
 for i in 65:
  await training_tick(p)
  if market().phase(BELTON)>old:break
 print("DODGE ",tag," ",real," moved ",p.global_position.distance_to(from)," phase ",market().phase(BELTON))
 return real and market().phase(BELTON)==old+1 and p.global_position.slide(Vector3.UP).distance_to(from.slide(Vector3.UP))>.22
func local_run():
 var p=host.player(1).pet
 game.restore_wallets({"1":{"gold":5,"honey":0}})
 check(p.char_name=="Stiffles","actual local Stiffles")
 check(market()._survey()>=0,"native paved Canal Street actual dry floor support and clearance")
 check(offer(RALPH),"seeded Ralph")
 # Ralph also has this real chat stop beside Canal Street. It allows
 # continuous native local travel; LAN separately checks the stall seller.
 ralph.global_position=ground(-4.6,41.4);ralph.routine_i=2;ralph._routine()
 await settle(p,ground(-2.5,41.4))
 check(market()._contact(p,ralph),"native Ralph normal chat stop reachable")
 check(await press(p,"r_start") and q.state[RALPH]=="on" and game.gold_for(1)==5,"local accepts real scheduled actor")
 if not is_instance_valid(market().creel):check(false,"genuine trap leased");quit(2);return
 var at:Vector3=market().creel.global_position
 check(await walk(p,[ground(.6,41.4),ground(.4,31.),ground(0.,24.3),at]),"native Stiffles actually walks paved Canal Street to trap")
 q._process(.02)
 check(preload("res://scripts/ui/context_interaction_offers.gd").choose(p).get("verb","")=="Pick up Ralph’s fishing trap","local physical quest trap shows actual interact cue")
 check(await press(p,"r_pickup") and market().phase(RALPH)==1 and is_instance_valid(q.props.get(RALPH)),"local authentic trap picked up")
 check(preload("res://scripts/ui/context_interaction_offers.gd").choose(p).get("verb","")!="Pick up Ralph’s fishing trap","pickup offer disappears once trap carried")
 check(await walk(p,[ground(0.,24.3),ground(.4,31.),ground(.6,41.4),ground(-2.5,41.4)]),"returns along same real street with cargo")
 check(await press(p,"r_done") and q.state[RALPH]=="done" and game.gold_for(1)==6 and ralph.extra.get("flips",0)>0,"authentic Ralph flip/chuckle and one gold")
 await prepare_belton()
 check(offer(BELTON),"seeded Belton")
 await settle(p,ground(-1.8,26.4))
 check(market()._train(belton) and market()._safe_dodge(p,belton),"real coach at authored stop and actual guarded dodge strip")
 check(await press(p,"b_start") and q.state[BELTON]=="on","local accepts training")
 for i in 3:
  check(await await_cue(p),"real coach cue %d"%i)
  check(await dodge(p,"local%d"%i),"native Stiffles dodge movement %d"%i)
  if i<2:await settle(p,ground(-1.8,26.4))
 check(market().phase(BELTON)==3,"all three local dodges")
 await settle(p,ground(belton.global_position.x+1.9,belton.global_position.z))
 check(market()._contact(p,belton),"local final actual coach contact")
 var ok=await press(p,"b_done")
 print("LOCAL FINAL ",q.state[BELTON]," gold ",game.gold_for(1)," pose ",belton.cur_anim," contact ",market()._contact(p,belton)," distance ",p.global_position.distance_to(belton.global_position))
 check(ok and q.state[BELTON]=="done" and game.gold_for(1)==8,"local two gold handoff")
 print("MARKET LOCAL SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func host_run():
 check(net.host(),"actual ENet host");mark("ready")
 if not await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2),30.):check(false,"actual connected guest");quit(2);return
 var p=host.player(2).pet;var p1=host.player(1).pet
 p1.global_position=ground(0,80)
 game.restore_wallets({"1":{"gold":9,"honey":0},"2":{"gold":5,"honey":0}})
 check(p.char_name=="Larry","actual guest Larry")
 check(offer(RALPH),"seeded Ralph offer");await settle(p,ground(9.65,11.23));q._process(.02)
 check(await wait_for(func():return exists("ralph_offer_seen")),"guest private Ralph offer")
 check(await press(p,"r_start","insult") and q.state[RALPH]=="on" and q.carrier_seat[RALPH]==2 and game.gold_for(2)==5,"guest accepts without accidental insult sale")
 if not is_instance_valid(market().creel):check(false,"genuine trap");quit(2);return
 var at:Vector3=market().creel.global_position
 check(await press(p,"r_early","insult") and market().phase(RALPH)==0 and game.gold_for(2)==5,"cannot turn in or charge during accepted task")
 # Send first real position so guest receives the exact imported model.
 await settle(p,at+Vector3(.4,0,0));q._process(.02)
 check(await wait_for(func():return exists("creel_seen")),"guest visible authentic leased trap")
 p1.global_position=at;p1.power_t+=.31;p1.last_interact_t=p1.power_t;q._process(.02)
 check(market().phase(RALPH)==0,"wrong host seat cannot steal guest pickup")
 p1.global_position=ground(0,80)
 check(await press(p,"r_pickup") and market().phase(RALPH)==1 and is_instance_valid(q.props.get(RALPH)),"real guest picks up native trap")
 check(await wait_for(func():return exists("cargo_seen")),"guest private cargo and model")
 var saved=q.to_save();q.restore(saved);market().step(.02)
 check(q._job_pet(RALPH)==p and market().phase(RALPH)==1 and q.props.has(RALPH),"save restores owner and actual carried mesh")
 await settle(p,ground(9.65,11.23))
 check(await press(p,"r_done","insult") and q.state[RALPH]=="done" and game.gold_for(2)==6 and game.gold_for(1)==9 and ralph.extra.get("flips",0)>0,"Ralph actual flip and one gold only guest")
 await prepare_belton()
 check(offer(BELTON),"seeded Belton")
 await settle(p,ground(-1.8,26.4));q._process(.02)
 check(market()._train(belton) and market()._safe_dodge(p,belton),"native train stop and physical dodge clearance")
 check(await press(p,"b_start") and q.state[BELTON]=="on" and q.carrier_seat[BELTON]==2,"remote accepts")
 check(await press(p,"b_early") and market().phase(BELTON)==0 and game.gold_for(2)==6,"early return no credit")
 check(await await_cue(p),"native coach first cue")
 host.in_cutscene=true;q._process(.02)
 check(market().phase(BELTON)==0 and market()._cue_left==0.,"cutscene cancels private transient training cue")
 host.in_cutscene=false
 check(await await_cue(p),"coach resumes only with a new cue")
 # Walk away: no observation score and stale timing cue is discarded.
 p.global_position=ground(2.,40.);q._process(.03)
 check(market().phase(BELTON)==0 and market()._cue_left==0.,"leaving the district clears cue without credit")
 await settle(p,ground(-1.8,26.4))
 for i in 3:
  check(await await_cue(p),"actual native coach cue %d"%i)
  check(await dodge(p,"remote%d"%i),"native Larry side shuffle %d"%i)
  if i==0:
   var claim=q.to_save();q.restore(claim)
   check(market().phase(BELTON)==1 and market()._cue_left==0. and q._job_pet(BELTON)==p,"saved progress, transient cue not replayed")
  if i<2:await settle(p,ground(-1.8,26.4))
 check(market().phase(BELTON)==3,"three genuine dodges")
 await settle(p,ground(-1.8,26.4))
 check(await press(p,"b_done") and q.state[BELTON]=="done" and game.gold_for(2)==8 and game.gold_for(1)==9,"remote completion two gold and untouched other wallet")
 check(await press(p,"b_replay") and game.gold_for(2)==8,"no reward replay")
 mark("done")
 check(await wait_for(func():return exists("guest_done")),"guest private completed two jobs")
 net.stop();print("MARKET LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func guest_run():
 check(await wait_for(func():return exists("ready"),30.),"host ready");check(net.join("127.0.0.1"),"real guest joined")
 check(await wait_for(func():return net.is_guest()),"guest welcome")
 check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.offer_art.live.has("Ralph:1")),"guest sees private exclamation");mark("ralph_offer_seen")
 for tag in ["r_start","r_early","r_pickup","r_done","b_start","b_early","remote0","remote1","remote2","b_done","b_replay"]:
  var sig:bool=tag.begins_with("remote")
  if not await wait_for(func():return exists(("dodge_" if sig else "press_")+tag),40.):
   check(false,"host action "+tag);break
  if tag=="remote0":check(await wait_for(func():return net._side_cue_revision>=0),"guest received private authentic Belton cue")
  var input_name:="p1_signature" if sig else "p1_interact"
  Input.action_press(input_name);await create_timer(.14).timeout;Input.action_release(input_name);await create_timer(.14).timeout
  if tag=="r_early":
   check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.live.has("ralph:creel") and net.guest_side_jobs.any(func(j):return j.id==RALPH)),"native guest trap and accepted private journal");mark("creel_seen")
  if tag=="r_pickup":
   check(await wait_for(func():return "Ralph’s bamboo fish trap" in net.guest_side_cargo and net._side_visual.live.has("cargo:"+RALPH)),"genuine attached trap and private cargo");mark("cargo_seen")
 check(await wait_for(func():return exists("done") and game.gold_for(2)==8 and net.guest_side_jobs.filter(func(j):return j.status=="Completed").size()==2),"actual guest completed journal and wallet")
 check(q.state.values().all(func(v):return v=="") and game.gold_for(1)==0,"guest has no gameplay authority or other payout")
 mark("guest_done");net.stop();print("MARKET LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func run():
 role=OS.get_environment("MARKET_LAN_ROLE");sync_dir=OS.get_environment("MARKET_LAN_SYNC")
 game=root.get_node("Game");game.reset();setup();await physics_frame;await physics_frame
 if role=="local":await local_run()
 elif role=="host":await host_run()
 else:await guest_run()
