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
var casey
var ralph
var scan
var market_scan
var rope_scan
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
 load("res://scripts/world/lantern_tavern.gd").build(town,level.terrain.ground_y,town.made)
 casey=actor("Casey","casey","casey",ground(21.4,-7.4))
 ralph=actor("Ralph","ralph","ralph",ground(9.65,9.78))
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
func instrumentation():
 var script:=GDScript.new()
 script.source_code='extends "res://scripts/terrace_jobs.gd"\nvar calls:=0\nvar micros:=0\nfunc _ground(deck:Node3D,index:int)->Vector3:\n calls+=1\n var start:=Time.get_ticks_usec()\n var result:=super._ground(deck,index)\n micros+=Time.get_ticks_usec()-start\n return result'
 assert(script.reload()==OK)
 scan=script.new().setup(q)
 var old=q.terrace_jobs;q.add_child(scan);q.terrace_jobs=scan;old.free()
 script=GDScript.new()
 script.source_code='extends "res://scripts/market_training_jobs.gd"\nvar calls:=0\nvar micros:=0\nfunc ground(yards:Node3D,index:int)->Vector3:\n calls+=1\n var start:=Time.get_ticks_usec()\n var result:=super.ground(yards,index)\n micros+=Time.get_ticks_usec()-start\n return result'
 assert(script.reload()==OK)
 market_scan=script.new().setup(q);scan.market=market_scan
 script=GDScript.new()
 script.source_code='extends "res://scripts/pip_rope_side_job.gd"\nvar calls:=0\nvar micros:=0\nfunc _support(p:Pet,r:JumpRope,nominal:Vector3)->Vector3:\n calls+=1\n var start:=Time.get_ticks_usec()\n var result:=super._support(p,r,nominal)\n micros+=Time.get_ticks_usec()-start\n return result'
 assert(script.reload()==OK)
 rope_scan=script.new().setup(q);scan.rope_job=rope_scan
func sample(p,other):
 var fixed:=OS.get_environment("AUDIT_FIXED")=="1"
 # Both seats are eligible and close to the real original rope.
 p.global_position=ground(9,3);other.global_position=ground(-5,3)
 for i in 10:await physics_frame
 check(offer(),"seeded real Pip offer")
 var visible1:=0;var visible2:=0
 for i in 60:
  q._process(.15)
  if q._offer_rows(p,1).any(func(r):return r[0]=="offer:"+ID):visible1+=1
  if q.network_visual_rows(other,2).any(func(r):return r[0]=="offer:"+ID):visible2+=1
 print("AUDIT PIP 60 dual seat iterations: ",rope_scan.calls," native supports; ",rope_scan.micros," us; visible ",visible1," / ",visible2)
 check(visible1>0 and visible2>0,"both seats see private real offer")
 if fixed:check(rope_scan.calls<=60,"bounded per-seat support")
 # Native givers present but far vertically from actual target: no render or support work.
 for id in ["casey_spare_jug","ralph_missing_creel"]:
  var a=casey if id.begins_with("casey") else ralph
  var original:Vector3=a.global_position
  a.global_position+=Vector3.UP*100.
  p.global_position=a.global_position+Vector3(.8,0,0);other.global_position=ground(0,80)
  for i in 300:
   q.schedule._seed=i+43
   if q.schedule.offer(q.JOBS[id].giver,true,true)==id:break
  check(q.schedule.offer(q.JOBS[id].giver,true,true)==id,"seeded "+id)
  var probe=scan if a==casey else market_scan
  probe._survey_left=0. # model a cold survey, not a previous nearby seat cache
  var n:int=probe.calls
  var start:int=probe.micros
  var rows=q.network_visual_rows(p,1)
  print("AUDIT elevated viewer ",id,": ",probe.calls-n," native surveys; ",probe.micros-start," us; offered ",rows.any(func(r):return r[0]=="offer:"+id))
  if fixed:check(probe.calls==n and not rows.any(func(r):return r[0]=="offer:"+id),"no distant ground probe or impossible offer "+id)
  a.global_position=original
 # None of the six jobs should perform physical support probes with all seats away.
 p.global_position=Vector3(-24,159,-650);other.global_position=p.global_position+Vector3.UP*100.
 var total:int=scan.calls+market_scan.calls+rope_scan.calls
 for i in 60:q._process(.15);q.network_visual_rows(other,2)
 check(scan.calls+market_scan.calls+rope_scan.calls==total,"60 far/vertical updates no physical surveys")
 print("AUDIT SUMMARY ",passed,"/",passed+failed)
func offer_id(id:String)->bool:
 for i in 300:
  q.schedule._seed=i+43
  if q.schedule.offer(q.JOBS[id].giver,true,true)==id:return true
 return false
func accepted_move(p,slot:int):
 game.restore_wallets({"1":{"gold":5,"honey":0},"2":{"gold":5,"honey":0}})
 var other=host.player(1 if slot==2 else 2).pet
 other.global_position=Vector3(-24,159,-650)
 for id in ["casey_spare_jug","ralph_missing_creel"]:
  var a=casey if id.begins_with("casey") else ralph
  if a==ralph:
   # A real authored Canal Street chat stop provides a walkable contact.
   ralph.global_position=ground(-4.6,41.4)
   ralph.routine=load("res://scripts/folk.gd").ROUTINES.Ralph.duplicate(true)
   ralph.routine_i=2;ralph._routine()
  p.global_position=a.global_position+Vector3(-.85,0,0) if a==casey else ground(-2.5,41.4)
  await physics_frame
  check(offer_id(id),"native scheduled "+id)
  check(await press(p,id+"_start") and q.state[id]=="on" and q.carrier_seat[id]==slot,"actual input accepts "+id)
  var prop:Node3D=scan.jug if a==casey else market_scan.creel
  if not is_instance_valid(prop):check(false,"authentic pickup leased "+id);continue
  var at:=prop.global_position
  if role=="host":
   mark(id+"_near")
   check(await wait_for(func():return exists(id+"_near_seen")),"remote near visual delivered")
  var left:float=q.schedule.remaining(id)
  p.global_position=at+Vector3.UP*100.
  await physics_frame
  q._process(.15)
  var count:int=scan.calls+market_scan.calls+rope_scan.calls
  for i in 20:q._process(.15)
  check(not is_instance_valid(scan.jug if a==casey else market_scan.creel) and count==scan.calls+market_scan.calls+rope_scan.calls,"vertical separation releases pickup and avoids scans "+id)
  check(q.schedule.remaining(id)<left and q.state[id]=="on","active timer continues away "+id)
  if role=="host":
   mark(id+"_far")
   check(await wait_for(func():return exists(id+"_far_seen")),"remote far visual withdrawn, journal retained")
  var saved=q.to_save();q.restore(saved);q._process(.15)
  check(q.schedule.remaining(id)>0. and q._job_pet(id)==p and not is_instance_valid(scan.jug if a==casey else market_scan.creel),"save restores durable phase, not distant prop "+id)
  # Native support is temporarily blocked by a real solid box (not a mocked ray).
  var blocker:=StaticBody3D.new();var collision:=CollisionShape3D.new();var box:=BoxShape3D.new()
  box.size=Vector3(.7,.32,.7);collision.shape=box;blocker.add_child(collision);host.level.add_child(blocker)
  blocker.global_position=at+Vector3.UP*.16
  p.global_position=at+Vector3(1.5,0,0);await physics_frame;await physics_frame
  var attempts:int=scan.calls+market_scan.calls
  for i in 20:q._process(.016)
  check(scan.calls+market_scan.calls-attempts<=1 and not is_instance_valid(scan.jug if a==casey else market_scan.creel),"blocked local support not rescanned every frame "+id)
  blocker.queue_free();await process_frame;await physics_frame
  p.global_position=at;await physics_frame;q._process(.6)
  check(is_instance_valid(scan.jug if a==casey else market_scan.creel),"near return remounts actual pickup "+id)
  check(await press(p,id+"_pickup") and scan.phase(id)==1 and is_instance_valid(q.props.get(id)),"actual native pickup "+id)
  p.global_position=Vector3(-24,159,-650);q._process(.15)
  check(is_instance_valid(q.props.get(id)) and q.props[id].get_parent()==p.model_root,"carried prop follows owner through departure "+id)
  p.global_position=a.global_position+Vector3(-.85,0,0) if a==casey else ground(-2.5,41.4);await physics_frame
  var gold:int=game.gold_for(slot)
  check(await press(p,id+"_done") and q.state[id]=="done" and game.gold_for(slot)==gold+q.JOBS[id].pay,"authentic return and payout "+id)
  check(game.gold_for(1 if slot==2 else 2)==5,"other wallet unchanged")
 print("ACCEPTED SUMMARY ",passed,"/",passed+failed)
func local_run():
 host.join(2);instrumentation()
 await sample(host.player(1).pet,host.player(2).pet)
 await accepted_move(host.player(1).pet,1)
 quit(0 if failed==0 else 1)
func host_run():
 check(net.host(),"actual ENet host");mark("ready")
 if not await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2),30.):check(false,"actual connected guest");quit(2);return
 instrumentation()
 await sample(host.player(1).pet,host.player(2).pet)
 await accepted_move(host.player(2).pet,2)
 mark("done");check(await wait_for(func():return exists("guest_done"),10.),"actual guest completed")
 net.stop();quit(0 if failed==0 else 1)
func guest_run():
 check(await wait_for(func():return exists("ready"),45.),"host ready");check(net.join("127.0.0.1"),"actual guest joined")
 check(await wait_for(func():return net.is_guest()),"actual guest welcome")
 for id in ["casey_spare_jug","ralph_missing_creel"]:
  var visual:="casey:jug" if id.begins_with("casey") else "ralph:creel"
  for stage in ["start","pickup","done"]:
   if not await wait_for(func():return exists("press_"+id+"_"+stage),30.):check(false,"host press "+stage);break
   Input.action_press("p1_interact");await create_timer(.14).timeout;Input.action_release("p1_interact");await create_timer(.14).timeout
   if stage=="start":
    check(await wait_for(func():return exists(id+"_near") and is_instance_valid(net._side_visual) and net._side_visual.live.has(visual)),"actual guest sees native pickup");mark(id+"_near_seen")
    check(await wait_for(func():return exists(id+"_far") and not net._side_visual.live.has(visual) and net.guest_side_jobs.any(func(j):return j.id==id and j.status=="Active")),"actual guest far visual removed; journal retained");mark(id+"_far_seen")
 check(await wait_for(func():return exists("done") and game.gold_for(2)==7,30.),"host audit and real guest payouts completed")
 mark("guest_done");net.stop();quit(0 if failed==0 else 1)
func run():
 role=OS.get_environment("ROPE_LAN_ROLE");sync_dir=OS.get_environment("ROPE_LAN_SYNC")
 game=root.get_node("Game");game.reset();setup();await physics_frame;await physics_frame
 if role=="local":await local_run()
 elif role=="host":await host_run()
 else:await guest_run()
