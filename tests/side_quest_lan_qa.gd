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
 print("SIDE LAN ","PASS " if ok else "FAIL ",what)
func mark(s:String):
 var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
 var start:=Time.get_ticks_msec()
 while not c.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
 return c.call()
func actor(label:String,role_:String,model:String,at:Vector3,extra:Dictionary={}):
 var n=load("res://scripts/npc.gd").new().setup({"name":label,"role":role_,"model":model,"height":1.0,"at":at,"voice":"","roam":0.,"speed":0.},host.folk)
 host.folk.add_child(n);n.global_position=at;n.set_physics_process(false);n.extra.merge(extra,true);host.folk.by_name[label]=n;host.folk.all.append(n)
 return n
func ground(x:float,z:float)->Vector3:return Vector3(x,load(LAND_PATH).ground_y(x,z)+.03,z)
func upper_patch(high:Node3D,x0:float,z0:float,w:int,h:int)->void:
 var data:=PackedFloat32Array()
 for iz in h:
  for ix in w:
   var x:=x0+ix*4.;var z:=z0+iz*4.
   var y:float=high.height_at(x,z);data.append(y)
   high.heights[int((z+1000.)/4.)*high.w+int((x+260.)/4.)]=y
 var body:=StaticBody3D.new();body.position=Vector3(x0+(w-1)*2.,0,z0+(h-1)*2.)
 var shape:=HeightMapShape3D.new();shape.map_width=w;shape.map_depth=h;shape.map_data=data
 var col:=CollisionShape3D.new();col.shape=shape;col.scale=Vector3(4.,1.,4.);body.add_child(col);host.level.add_child(body)

func new_setup():
 host=Host.new();host.name="Main";root.add_child(host)
 var level=World.new();host.level=level;host.add_child(level)
 level.terrain=Ground.new();level.add_child(level.terrain)
 # Native authored Lantern ground, actual streets/stalls and cart. Only
 # this district, not two full mountains. Actual scene builders unchanged.
 var town:=Town.new();town.name="LanternTown";level.town=town;level.add_child(town)
 var high=load("res://scripts/high_mountain.gd").new();level.high=high;level.add_child(high)
 high.w=131;high.d=191;high.heights.resize(high.w*high.d);high.towns=load("res://scripts/climb_towns.gd").new();high.add_child(high.towns)
 upper_patch(high,100.,-632.,12,12);upper_patch(high,0.,-944.,12,14)
 var land=load(LAND_PATH).land().build();town.add_child(land)
 town.made=load("res://scripts/world/lantern_town.gd").build(town,level.terrain.ground_y)
 town.snowman=load("res://scripts/props/snowman.gd").new().build(ground(-2.9,52.7));town.add_child(town.snowman)
 host.folk=load("res://tests/side_quest_folk_fixture.gd").new();host.folk.main=host;host.add_child(host.folk);host.folk.set_process(false);host.folk.set_physics_process(false)
 var sm:Vector3=town.snowman.global_position
 actor("Tiny","ratkid","rat",sm+Vector3(-.9,0,0))
 actor("Bean","ratkid","rat",sm+Vector3(-1.5,0,.8))
 actor("Dot","ratkid","rat",sm+Vector3(-1.4,0,-.7))
 actor("Auntie Clover","cow","cow",ground(2,31))
 actor("Carl","carl","carl",ground(8.7,38))
 var gm=actor("Gomez","gomez","gomez",ground(9.6,1.4),{"sells":"chestnuts"})
 host.folk._barrel_fire(gm.home+Vector3(.9,0,.5))
 var lane=load("res://scripts/trail_markets.gd").new();level.add_child(lane);lane._porch("GrannyRamCharmLane",Vector3(-4.85,2.4,-34.4),PI*.5,"red");lane._wool_shop();lane.art.flush("WoolAndCharms")
 actor("Granny Ram","ram","ram",lane.to_global(Vector3(0,.05,.9)),{"sells":"charms"})
 var alf=actor("Alf","alf","alf",ground(3,43))
 alf.start_guitar(60.,false,false);alf.routine=[[alf.global_position,"busk",30.]];alf.routine_i=0;alf.extra["at_stop"]=true;alf.state="play"
 actor("Innkeeper Bo","ram","ram",ground(2,42));actor("Abbot Gyal","ram","ram",ground(1,49))
 actor("Old Wen","gomez","gomez",ground(-2,42))
 actor("Ringside Rocco","referee","rat",Vector3(14,high.ground_y(14,-924),-924))
 host.join(1)
 q=load("res://scripts/quests.gd").new().setup(host);host.quests=q;host.add_child(q);q.set_process(false)
 net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
func offer(id:String)->bool:
 for turn in 4:
  for i in 120:
   q.schedule._seed=i+43
   if q.schedule.offer(q.JOBS[id].giver,true,true)==id:return true
  for j in 300:q.schedule.advance(1.,true,true)
 return false
func click(p,at:Vector3,tag:String)->bool:
 p.global_position=at;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
 mark("press_"+tag)
 if not await wait_for(func():return p.forced.get("interact",false)):
  print("EDGE TIMEOUT ",tag," known ",net.guests," forced ",p.forced);return false
 # Real remote cumulative action fed into actual Pet input / Powers.steer.
 p.power_t+=.31
 load("res://scripts/powers.gd").steer(p,p._read_input(),.016)
 q._process(.02);await physics_frame
 return true
func near(n,offset:=Vector3(.85,0,0))->Vector3:return n.global_position+offset
func run():
 role=OS.get_environment("SIDE_LAN_ROLE");sync_dir=OS.get_environment("SIDE_LAN_SYNC")
 game=root.get_node("Game");game.reset();new_setup();await physics_frame;await physics_frame
 if role=="host":
  check(net.host(),"real ENet host");mark("server")
  check(await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2)),"real connected remote seat")
  var p=host.player(2).pet
  var p1=host.player(1).pet
  p1.global_position=ground(0,80)
  game.restore_wallets({"1":{"gold":9,"honey":0},"2":{"gold":0,"honey":0}})
  check(offer("tiny_snowman"),"deterministic real Tiny offer")
  check(await click(p,near(host.folk.by_name.Tiny,Vector3(0,0,1.2)),"snow_start") and q.state.tiny_snowman=="on" and q.carrier_seat.tiny_snowman==2,"real remote B accepts Tiny")
  check(await wait_for(func():return exists("snow_seen")),"guest actual private journal and nearby loose snow pile")
  var pat=q._snowman_anchor
  var away:Vector3=q.rocco_job.cache.global_position+Vector3(0,0,-8)
  var remaining:float=q.schedule.remaining("tiny_snowman")
  p1.global_position=away;p.global_position=away+Vector3(2,0,0)
  q._process(.25)
  check(q._snowman_anchor==pat and pat.get_child_count()==0 and q.snowman_target(2)==pat and pat.get_child_count()==0,"both seats away unload snow objective art but compass retains same point")
  check(q.schedule.remaining("tiny_snowman")<remaining and q.state.tiny_snowman=="on" and q.carrier_seat.tiny_snowman==2,"away accepted clock and remote claim remain live")
  mark("snow_away")
  check(await wait_for(func():return exists("snow_away_seen")),"guest nearby art actually releases after leaving area")
  p1.global_position=pat.global_position;p1.power_t+=.31;p1.last_interact_t=p1.power_t
  q._process(.05)
  check(pat.get_child_count()==3 and q.snowman_phase()==0 and game.gold_for(1)==9,"local seat alone remounts area but cannot act on guest's quest")
  p1.global_position=away;p.global_position=pat.global_position
  q._process(.05)
  check(pat.get_child_count()==3 and q.snowman_phase()==0,"remote seat alone keeps original local objective resident")
  mark("snow_back")
  check(await wait_for(func():return exists("snow_back_seen")),"guest actual snow art remounts without duplicate")
  for i in 3:
   q._sync_snowman_anchor()
   check(await click(p,q._snowman_anchor.global_position,"snow_"+str(i)) and q.snowman_phase()==i+1,"remote native snow pat %d"%i)
  check(await click(p,near(host.folk.by_name.Tiny,Vector3(0,0,1.2)),"snow_done") and q.state.tiny_snowman=="done" and game.gold_for(2)==1,"remote snowman pays one gold once")
  check(offer("carl_milk_run"),"deterministic dairy offer")
  check(await click(p,near(host.folk.by_name["Auntie Clover"]),"milk_start") and q.state.carl_milk_run=="on" and q.props.has("carl_milk_run"),"remote milk acceptance and real attached pail")
  check(await wait_for(func():return exists("milk_seen")),"guest authentic cargo art and private cargo menu")
  var wrong=p1;wrong.global_position=q._milk_counter().global_position
  check(not q._milk_can_deliver(wrong),"wrong seat cannot deliver remote-owned pail")
  p1.global_position=ground(0,80)
  check(await click(p,q._milk_counter().global_position,"milk_finish") and q.state.carl_milk_run=="done" and game.gold_for(2)==3,"remote actual counter delivery pays two")
  check(offer("gomez_barrel"),"deterministic Gomez offer")
  check(await click(p,near(host.folk.by_name.Gomez,Vector3(-.85,0,0)),"logs_start") and q.state.gomez_barrel=="on","remote Gomez job accepted")
  var logs=q._gomez_anchor
  p1.global_position=away;p.global_position=away
  q._process(.20)
  check(q.gomez_phase()==0 and q._gomez_anchor==logs and logs.get_child_count()==0 and q.gomez_target(2)==logs,"distant authored fuel geometry releases, logical optional map target persists")
  p.global_position=logs.global_position;q._process(.05)
  check(logs.get_child_count()==1 and logs.get_child(0).get_meta("fuel_source","")!="","remote approach remounts exactly one authentic split-log asset")
  q._sync_gomez()
  check(await click(p,q._gomez_anchor.global_position,"logs_pickup") and q.gomez_phase()==1,"remote real logs pickup")
  check(await wait_for(func():return exists("logs_seen")),"guest sees carried authentic firewood")
  q._sync_gomez()
  check(await click(p,q._gomez_anchor.global_position,"logs_drop") and q.gomez_phase()==2,"remote actual barrel fuel delivery")
  check(await click(p,near(host.folk.by_name.Gomez,Vector3(-.85,0,0)),"logs_done") and q.state.gomez_barrel=="done" and game.gold_for(2)==4,"remote Gomez one-gold reward")
  check(offer("granny_chimes"),"deterministic Granny offer")
  check(await click(p,near(host.folk.by_name["Granny Ram"],Vector3(.6,0,.0)),"granny_start") and q.state.granny_chimes=="on","remote actual Granny offer")
  for i in 3:
   q._sync_granny()
   check(await click(p,q._granny_anchor.global_position,"granny_"+str(i)) and q.granny_phase()==i+1,"remote real bank ring %d"%i)
  check(await click(p,near(host.folk.by_name["Granny Ram"],Vector3(.6,0,0)),"granny_done") and q.state.granny_chimes=="done" and game.gold_for(2)==5,"remote Granny one-gold reward")
  check(offer("alf_band_practice"),"deterministic Alf offer")
  var alf=host.folk.by_name.Alf
  check(await click(p,near(alf),"alf_start") and q.state.alf_band_practice=="on","remote original busker offer")
  for i in 3:
   p.global_position=near(alf);alf.clock+=2.
   alf._play_tune()
   check(await click(p,near(alf),"alf_"+str(i)) and q.alf_phase()==i+1,"remote actual guitar cue %d"%i)
  check(await click(p,near(alf),"alf_done") and q.state.alf_band_practice=="done" and game.gold_for(2)==7,"remote Alf two-gold reward")
  check(offer("delivery"),"deterministic legacy delivery offer")
  check(await click(p,near(host.folk.by_name["Innkeeper Bo"]),"crate_start") and q.state.delivery=="on","remote legacy delivery accepts")
  check(await wait_for(func():return exists("crate_seen")),"guest crate art and private journal")
  mark("disconnect")
  check(await wait_for(func():return host.player(2)==null),"remote seat disconnected")
  q._sync_carriers()
  check(q._job_pet("delivery")==null and not q.props.has("delivery"),"remote quest cannot silently transfer to host on disconnect")
  var saved=q.to_save();q.restore(saved)
  check(q.remote_claims.delivery and q.carrier_seat.delivery==2 and q._job_pet("delivery")==null,"remote ownership survives actual job save/restore dictionary")
  mark("rejoin")
  check(await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2)),"rejoin authoritative same seat")
  p=host.player(2).pet;q._sync_carriers()
  check(q._job_pet("delivery")==p and q.props.has("delivery"),"same-seat cargo restored on reconnect")
  check(await click(p,near(host.folk.by_name["Abbot Gyal"]),"crate_done") and q.state.delivery=="done" and game.gold_for(2)==11 and game.gold_for(1)==9,"remote legacy deliver pays four; host wallet untouched")
  check(offer("hat"),"deterministic Old Wen hat offer")
  check(await click(p,near(host.folk.by_name["Old Wen"]),"hat_start") and q.state.hat=="on","remote Old Wen accepts first cardless hat job")
  var hat:Node3D=q.props.hat
  p.global_position=hat.global_position+Vector3(0,0,5)
  q._process(.05)
  check(is_instance_valid(q._hat_visual),"actual nearby original thief and hat art")
  check(await wait_for(func():return exists("hat_seen")),"guest actual nearby hat visual lease")
  for i in 5:q._process(.65)
  p.global_position=hat.global_position;q._process(.05)
  check(q.hat_recovered and not hat.visible,"host actual revealed hat pickup")
  check(await click(p,near(host.folk.by_name["Old Wen"]),"hat_done") and q.state.hat=="done" and game.gold_for(2)==13,"remote return hat two-gold reward")
  var rocco=q.rocco_job
  for t in 4:
   if rocco.offer_available():break
   for i in 120:
    q.schedule._seed=i+43
    if rocco.offer_available():break
   if not rocco.offer_available():
    for i in 300:q.schedule.advance(1.,true,true)
  check(rocco.offer_available(),"seeded special Rocco offer")
  check(await click(p,near(rocco.referee),"rocco_start") and rocco.stage==1 and rocco.carrier_seat==2,"remote Rocco actual bell offer bound seat")
  p.global_position=rocco.cache.global_position+Vector3(0,0,5)
  q._process(.05)
  check(is_instance_valid(rocco._cache_drop),"actual summit nearby clapper drop")
  check(await wait_for(func():return exists("rocco_seen")),"guest sees authentic summit clapper")
  for i in 5:q._process(.65)
  check(await click(p,rocco.cache.global_position,"rocco_pickup") and rocco.stage==2 and is_instance_valid(rocco.carried_prop),"remote actual clapper pickup cargo")
  check(await wait_for(func():return exists("clapper_seen")),"guest clapper attached to actual puppet")
  q._process(.65)
  check(await click(p,near(rocco.referee),"rocco_done") and rocco.stage==3 and game.gold_for(2)==16,"remote restored bell three-gold reward")
  check(offer("kids_hide_seek"),"deterministic hide-and-seek offer")
  check(await click(p,near(host.folk.by_name.Tiny,Vector3(0,0,1.2)),"hide_start") and q.state.kids_hide_seek=="on" and q._hide_routes.size()==3,"remote actual authored three hiding routes")
  var hide_save=q.to_save()
  p1.global_position=away;p.global_position=away
  q.restore(hide_save)
  var before_hide:float=q.schedule.remaining("kids_hide_seek")
  q._process(.25);q._process(.25)
  check(q.state.kids_hide_seek=="on" and not q._hide_started and q._hide_routes.is_empty() and q._hide_plan_retry_ms==0 and q.schedule.remaining("kids_hide_seek")<before_hide,"loaded far-away hide quest keeps logical clock without surveying routes")
  p.global_position=host.folk.by_name.Tiny.global_position+Vector3(0,0,1.2)
  q._process(.05)
  check(q._hide_started and q._hide_routes.size()==3,"remote approach restores actual saved hide route survey")
  # Advance the real NPC route mode along native validated paths; scoped
  # fixture disables unrelated town AI, not the route or actual contact.
  for i in 3:
   var kid=host.folk.by_name[["Tiny","Bean","Dot"][i]]
   kid.global_position=q._hide_routes[i][-1]+Vector3.UP*.035
   kid.extra["hide_seek_path"]=[];kid._hide_seek_want()
  q._hide_tick()
  check(q._hide_ready,"actual hiding state at surveyed market points")
  for i in 3:
   var kid=host.folk.by_name[["Tiny","Bean","Dot"][i]]
   # Use the final real approach point toward the hidden child; exact
   # line-of-sight and distance checked by production can_find.
   var at:Vector3=kid.global_position
   var offset:Vector3=(q._hide_routes[i][-2]-at).slide(Vector3.UP).normalized()*.65
   check(await click(p,at+offset,"hide_"+str(i)) and q.hide_mask&(1<<i)!=0,"remote real occlusion-aware child find %d"%i)
  check(q.state.kids_hide_seek=="done" and game.gold_for(2)==18 and game.gold_for(1)==9,"remote hide-and-seek two-gold reward, host unchanged")
  mark("done")
  check(await wait_for(func():return exists("final_seen")),"guest final private completion and wallet confirmed")
  # New local owner after completed remote jobs: use an actual B stamp,
  # then a test-shortened countdown rather than waiting 20 minutes.
  for i in 620:q.schedule.advance(1.,true,true)
  check(offer("gomez_barrel"),"local repeat offer after ordinary cooldown")
  p1.global_position=near(host.folk.by_name.Gomez,Vector3(-.85,0,0))
  p1.power_t+=.31;p1.last_interact_t=p1.power_t
  q._process(.02)
  check(q.state.gomez_barrel=="on" and q.carrier_seat.gomez_barrel==1,"local real press can accept nearby job after remote completion")
  p1.global_position=away
  if q.state.gomez_barrel=="on":q.schedule._accepted["gomez_barrel"].remaining=.02
  q._process(.05)
  check(q.state.gomez_barrel=="" and not is_instance_valid(q._gomez_anchor) and game.gold_for(1)==9,"away local quest expires with no reward or retained prop")
 else:
  check(await wait_for(func():return exists("server")),"server ready");check(net.join("127.0.0.1"),"native guest connects")
  check(await wait_for(func():return net.is_guest()),"guest welcome")
  var tags=["snow_start","snow_0","snow_1","snow_2","snow_done","milk_start","milk_finish","logs_start","logs_pickup","logs_drop","logs_done","granny_start","granny_0","granny_1","granny_2","granny_done","alf_start","alf_0","alf_1","alf_2","alf_done","crate_start","crate_done","hat_start","hat_done","rocco_start","rocco_pickup","rocco_done","hide_start","hide_0","hide_1","hide_2"]
  for tag in tags:
   if tag=="crate_done":
    check(await wait_for(func():return exists("disconnect")),"host requests disconnect");net.stop()
    check(await wait_for(func():return exists("rejoin")),"same seat rejoin permitted");check(net.join("127.0.0.1"),"reconnect");check(await wait_for(func():return net.is_guest()),"rejoin welcome")
   if not await wait_for(func():return exists("press_"+tag)):check(false,"host waits "+tag);break
   Input.action_press("p1_interact");await create_timer(.14).timeout;Input.action_release("p1_interact");await create_timer(.14).timeout
   if tag=="snow_start":
    check(await wait_for(func():return net.guest_side_jobs.any(func(j):return j.id=="tiny_snowman") and is_instance_valid(net._side_visual) and net._side_visual.live.has("snowman:pat")),"private journal + actual loose snow visual");mark("snow_seen")
    check(await wait_for(func():return exists("snow_away") and not net._side_visual.live.has("snowman:pat")),"remote visual lease retired away, private journal still present");mark("snow_away_seen")
    check(await wait_for(func():return exists("snow_back") and net._side_visual.live.has("snowman:pat")),"same remote local visual lease restored");mark("snow_back_seen")
   elif tag=="milk_start":
    check(await wait_for(func():return "Clover’s sealed milk pail" in net.guest_side_cargo and is_instance_valid(net._side_visual) and net._side_visual.live.has("cargo:carl_milk_run")),"guest pail art/cargo");mark("milk_seen")
   elif tag=="logs_pickup":
    check(await wait_for(func():return "Gomez’s split logs" in net.guest_side_cargo and net._side_visual.live.has("cargo:gomez_barrel")),"guest real split logs");mark("logs_seen")
   elif tag=="crate_start":
    check(await wait_for(func():return "Bo's honey crate" in net.guest_side_cargo and net._side_visual.live.has("cargo:delivery")),"guest real crate");mark("crate_seen")
   elif tag=="hat_start":
    check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.live.has("drop:hat")),"guest real hat drop art");mark("hat_seen")
   elif tag=="rocco_start":
    check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.live.has("drop:rocco")),"guest real clapper drop art");mark("rocco_seen")
   elif tag=="rocco_pickup":
    check(await wait_for(func():return "Rocco's bell clapper" in net.guest_side_cargo and net._side_visual.live.has("cargo:rocco")),"guest carried clapper art");mark("clapper_seen")
  check(await wait_for(func():return exists("done") and game.gold_for(2)==18 and net.guest_side_jobs.filter(func(j):return j.status=="Completed").size()==9),"private final journal and authoritative wallet")
  var snap=load("res://scripts/pause_adventure.gd").snapshot(host,1)
  check(snap.jobs.size()==9 and snap.cargo.is_empty() and game.gold_for(1)==0,"actual guest menu projection; no guest save award")
  check(q.state.values().all(func(v):return v==""),"guest local quest ledger unchanged")
  mark("final_seen")
 net.stop();print("SIDE LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
