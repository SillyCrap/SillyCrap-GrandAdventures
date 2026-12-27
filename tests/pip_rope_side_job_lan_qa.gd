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
var pip
var squeak
var nib
var rope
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
 print("ROPE LAN ","PASS " if ok else "FAIL ",what)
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
 var cast=load("res://scripts/folk.gd").CAST
 for label in ["Pip","Squeak","Nib"]:
  var def=cast.filter(func(d):return d.name==label)[0]
  var kid=host.folk._add(def)
  kid.global_position=ground(def.at.x,def.at.z);kid.set_physics_process(false)
  if label=="Pip":pip=kid
  elif label=="Squeak":squeak=kid
  else:nib=kid
 rope=load("res://scripts/props/jump_rope.gd").new().build(squeak.home+Vector3(0,.32,0),nib.home+Vector3(0,.32,0))
 host.folk.add_child(rope);rope.set_process(false);rope.held_by(squeak,nib)
 pip.extra["job"]="jump";pip.extra["rope"]=rope
 squeak.extra["job"]="turn";squeak.extra["face"]=PI*.5
 nib.extra["job"]="turn";nib.extra["face"]=-PI*.5
 host.join(1);q=load("res://scripts/quests.gd").new().setup(host);host.quests=q;host.add_child(q);q.set_process(false)
 net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
 if role=="local":host.story=load("res://scripts/story.gd").new().setup(host);host.add_child(host.story);host.story.set_process(false)
 host.quest_compass=load("res://scripts/quest_compass.gd").new().setup(host);host.add_child(host.quest_compass);host.quest_compass.set_process(false)


const ID="pip_rope_practice"
func job():return q.terrace_jobs.rope_job
func offer()->bool:
 for turn in 4:
  for i in 300:
   q.schedule._seed=i+43
   if q.schedule.offer("Pip",true,true)==ID:return true
  for j in 300:q.schedule.advance(1.,true,true)
 return false
func settle(p,at:Vector3):
 p.global_position=at;p.velocity=Vector3.ZERO;p.facing=Vector3.FORWARD;p.forced={"move":Vector3.ZERO}
 for i in 16:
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
var pip_did_hop:=false
func tick(p):
 await physics_frame
 rope._process(1./60.)
 pip._physics_process(1./60.);squeak._physics_process(1./60.);nib._physics_process(1./60.)
 if not pip.is_on_floor() and pip.velocity.y>1.:pip_did_hop=true
 p._physics_process(1./60.);q._process(1./60.)
func wait_cue(p)->bool:
 for i in 180:
  await tick(p)
  if job()._cue_end>=0. and not job()._jumping:return true
 return false
func do_jump(p,tag:String,score:bool)->bool:
 var old:int=job().phase()
 var from:Vector3=p.global_position
 var peak:=0.
 if role=="host":
  p.forced={"move":Vector3.ZERO};mark("jump_"+tag)
 else:
  p.forced={};await process_frame;Input.action_press("p1_jump")
 var departed=false
 for i in 198:
  await tick(p)
  if i==0 and role!="host":Input.action_release("p1_jump")
  if not p.is_on_floor() and p._checkpoint_jump:departed=true
  peak=maxf(peak,p.global_position.y-from.y)
  if departed and p.is_on_floor():break
 print("ROPE JUMP ",tag," native ",departed," peak ",peak," landed ",p.is_on_floor()," phase ",job().phase()," rope turn ",rope.turns)
 return departed and peak>=.18 and p.is_on_floor() and job().phase()==old+(1 if score else 0)
func prepare(p):
 # The actual authentic actors, their real original role and rope bindings.
 check(job().actor()==pip and pip.has_visual() and squeak.has_visual() and nib.has_visual(),"three authentic native rat kids")
 for i in 20:await tick(p)
 check(job().rope(pip)==rope and rope.turning(),"actual named kids hold and turn the original native rope")
 var spots=job().lanes(p,rope)
 print("ROPE actual surveyed lanes ",spots," kids ",pip.global_position," ",squeak.global_position," ",nib.global_position)
 check(not spots.is_empty(),"real paved ground and full first-jump overhead clearance outside the rope")
 if spots.is_empty():return false
 await settle(p,spots[0]+Vector3.UP*.03)
 check(p.is_on_floor() and job().contact(p,pip),"actual grounded owner beside kids not in their rope")
 return true
func scenario(p,slot:int):
 var gc=host.quest_compass
 gc.credit_purchase(slot)
 check(not gc.can_track(slot,ID),"unaccepted offer cannot be tracked")
 check(await press(p,"start") and q.state[ID]=="on" and q.carrier_seat[ID]==slot,"accept through physical interact at actual Pip")
 var before=game.gold_for(slot)
 check(gc.can_track(slot,ID) and gc.target_position(slot,ID)==pip.global_position,"actual named live target in map projection")
 if role=="host":
  check(await wait_for(func():return exists("guide_seen")),"guest selected real guide through LAN")
 else:check(gc.select_quest(slot,ID),"local explicit guide selection")
 check(gc.saved_quest(slot)==ID and gc.available_fragments(slot)==0,"accepted seat spends exactly one existing map fragment")
 check(await press(p,"early") and job().phase()==0 and game.gold_for(slot)==before,"no early completion")
 check(await wait_cue(p),"actual rope phase opens native cue")
 # Wait through a complete real cue rather than jumping; no score.
 for i in 42:await tick(p)
 check(job().phase()==0 and not job()._jumping,"stationary player does not receive a skip")
 if role=="host":
  var other=host.player(1).pet
  other.global_position=p.global_position+Vector3(0,0,.25);other.power_t+=.31;other.last_interact_t=other.power_t;q._process(.02)
  check(job().phase()==0 and q._job_pet(ID)==p,"wrong host seat cannot claim guest job")
  other.global_position=ground(0,80)
 else:
  # Real jump outside the cue does not pay.
  if job()._cue_end>=0.:
   for i in 40:await tick(p)
  check(await do_jump(p,"offbeat",false),"real offbeat grounded jump gives no score")
 for i in 3:
  check(await wait_cue(p),"actual real rope phase cue %d"%i)
  if i==1:
   host.in_cutscene=true;q._process(.02)
   check(job().phase()==1 and job()._cue_end<0.,"cutscene cancels transient cue, not completed skip")
   host.in_cutscene=false
   for k in 30:await tick(p)
   check(await wait_cue(p),"fresh rope cue after resuming")
  check(await do_jump(p,"real%d"%i,true),"native timed grounded takeoff and landing %d"%i)
  if i==0:
   var claim=q.to_save();q.restore(claim)
   check(job().phase()==1 and job()._cue_end<0. and q._job_pet(ID)==p,"save restores exact owner and completed skip, no transient cue")
 check(rope.turns>2 and pip_did_hop,"original rope still turning and Pip genuinely skipping")
 check(await press(p,"done") and q.state[ID]=="done" and game.gold_for(slot)==before+1,"report to Pip for exactly one gold")
 check(await press(p,"replay") and game.gold_for(slot)==before+1,"no payout replay")
 check(gc.saved_quest(slot)=="" and not gc.target_position(slot,ID).is_finite(),"completed quest clears live map target")
func local_run():
 var p=host.player(1).pet
 game.restore_wallets({"1":{"gold":5,"honey":0}})
 check(p.char_name=="Stiffles","local Stiffles")
 check(offer(),"seeded Pip offer")
 if not await prepare(p):quit(2);return
 await scenario(p,1)
 check(not q.schedule.ready_again(ID),"completed job has ordinary repeat cooldown")
 # Advance the actual authoritative ledger at its native 1s maximum
 # instead of spending ten real minutes idle in a scripted test.
 for i in 601:q.schedule.advance(1.,true,true)
 check(q.schedule.ready_again(ID) and offer(),"repeat is eventually offered by its normal randomized schedule")
 check(await press(p,"repeat") and q.state[ID]=="on" and job().phase()==0 and game.gold_for(1)==6,"repeat accepts a fresh zero-score job")
 var left:float=q.schedule.remaining(ID)
 check(left>599. and left<=600.,"fresh repeat has ten active minutes")
 p.menu_input_blocked=true
 for i in 10:q._process(1.)
 check(q.schedule.remaining(ID)==left,"paused owner does not lose accepted time")
 p.menu_input_blocked=false
 for i in 600:q._process(1.)
 check(q.state[ID]=="" and q.schedule.remaining(ID)==0. and game.gold_for(1)==6,"actual accepted expiry removes job without payout")
 print("ROPE LOCAL SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func host_run():
 check(net.host(),"actual ENet host");mark("ready")
 if not await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2),30.):check(false,"actual connected guest");quit(2);return
 var p=host.player(2).pet;host.player(1).pet.global_position=ground(0,80)
 game.restore_wallets({"1":{"gold":9,"honey":0},"2":{"gold":5,"honey":0}})
 check(p.char_name=="Larry","actual guest Larry")
 check(offer(),"seeded Pip offer")
 if not await prepare(p):quit(2);return
 q._process(.02);check(await wait_for(func():return exists("offer_seen")),"guest saw private offer")
 await scenario(p,2)
 check(game.gold_for(1)==9,"other seat wallet unchanged")
 mark("done")
 check(await wait_for(func():return exists("guest_done")),"guest private completion visible")
 net.stop();print("ROPE LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func guest_run():
 check(await wait_for(func():return exists("ready"),30.),"host ready");check(net.join("127.0.0.1"),"real guest joined")
 check(await wait_for(func():return net.is_guest()),"guest welcome")
 check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.offer_art.live.has("Pip:1")),"guest sees private exclamation");mark("offer_seen")
 var cue_stamp:=-1
 for tag in ["start","early","real0","real1","real2","done","replay"]:
  var jump:bool=tag.begins_with("real")
  if not await wait_for(func():return exists(("jump_" if jump else "press_")+tag),40.):
   check(false,"host action "+tag);break
  if jump:
   check(await wait_for(func():return net._side_cue_revision>cue_stamp,1.),"guest received a fresh actual private rope cue "+tag)
   cue_stamp=net._side_cue_revision
  var input_name:="p1_jump" if jump else "p1_interact"
  Input.action_press(input_name);await create_timer(.14).timeout;Input.action_release(input_name);await create_timer(.14).timeout
  if tag=="start":
   check(await wait_for(func():return net.guest_side_jobs.any(func(j):return j.id==ID and j.status=="Active")),"private accepted journal")
   check(await wait_for(func():return host.quest_compass.can_track(1,ID)),"guest sees active map option")
   check(host.quest_compass.select_quest(1,ID) and await wait_for(func():return host.quest_compass.saved_quest(1)==ID and host.quest_compass.available_fragments(1)==0 and host.quest_compass.target_position(1,ID).is_finite()),"guest authentic map request, one fragment spent and actual position")
   mark("guide_seen")
 check(await wait_for(func():return exists("done") and game.gold_for(2)==6 and net.guest_side_jobs.any(func(j):return j.id==ID and j.status=="Completed")),"guest completed journal and exact wallet")
 check(q.state.values().all(func(v):return v=="") and game.gold_for(1)==0,"guest has no local authority")
 mark("guest_done");net.stop();print("ROPE LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
func run():
 role=OS.get_environment("ROPE_LAN_ROLE");sync_dir=OS.get_environment("ROPE_LAN_SYNC")
 game=root.get_node("Game");game.reset();setup();await physics_frame;await physics_frame
 if role=="local":await local_run()
 elif role=="host":await host_run()
 else:await guest_run()
