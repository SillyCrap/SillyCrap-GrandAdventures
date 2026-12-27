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
class World extends Node3D:
	var mine
	var valley
	var high
	var town
	var jui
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
	var quest_compass
	var powerups:Array=[]
	var narrator
	var popups:=0
	var reactions:=0
	func powered_up(_p,_kind):popups+=1
	func react(_p,_line,_col):reactions+=1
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
		add_child(p);p.set_physics_process(false);p.global_position=Vector3(200,69,-450)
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
		p.puppet=true;p.set_physics_process(true)
	func stop_being_guest():guest=false

const JUI=preload("res://scripts/world/jui_regions.gd")
var cat
var alf
var quest
var game
var regional
var powers
var host:Host
var net
var grove
var hermit
var row:Array
var role:String
var sync_dir:String
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	if ok:passed+=1
	else:failed+=1
	print("ANTI LAN ","PASS " if ok else "FAIL ",what)
func mark(s:String):
	var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=12.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
	return c.call()
func floor_at(at:Vector3,size:=Vector3(12,1,12))->void:
	var floor_=StaticBody3D.new();var cs=CollisionShape3D.new();var box=BoxShape3D.new();box.size=size
	cs.shape=box;floor_.add_child(cs);floor_.position=at+Vector3(-2,-.535,-2);host.level.add_child(floor_)
func setup():
	regional=load("res://scripts/regional_power_ups.gd");powers=load("res://scripts/powers.gd");host=Host.new();host.name="Main";root.add_child(host)
	host.level=World.new();host.add_child(host.level)
	row=JUI.SITES[2]
	floor_at(row[1])
	grove=load("res://scripts/props/jui_jui.gd").new();grove.name="JuiGrove";host.level.add_child(grove);host.level.jui=grove
	grove.regions[row[0]]={"legacy":false,"center":row[1],"approach":row[1],"spec":row[2],"berry_at":row[3],"guard":row[4],"points":[],"bodies":[],"landed":false,"visual":false,"retry":0.0,"wind":Vector3.ZERO,"berry":null,"berry_state":{}}
	host.folk=load("res://scripts/folk.gd").new();host.folk.main=host
	host.folk.set_process(false);host.folk.set_physics_process(false)
	hermit=load("res://scripts/npc.gd").new().setup({"name":"Ja-Wu","role":"herder","model":"jui_herder","height":1.15,"at":row[4],"voice":"ram","pitch":1.35,"speed":1.5,"roam":2.0,"stream_visual":true},host.folk)
	host.add_child(hermit);hermit.ensure_visual();hermit.set_physics_process(false)
	host.folk.all.append(hermit);host.folk.by_name["Ja-Wu"]=hermit
	hermit.extra["grove"]=grove;hermit.extra["grove_region"]=row[0]
	cat=load("res://scripts/npc.gd").new().setup({"name":"Chef Purrcy","role":"cat","model":"cat_frantic","height":.95,"at":row[1],"voice":"rat","speed":2.3,"roam":0.},host.folk)
	host.add_child(cat);cat.ensure_visual();cat.set_physics_process(false);host.folk.all.append(cat);host.folk.by_name["Chef Purrcy"]=cat
	alf=load("res://scripts/npc.gd").new().setup({"name":"Alf","role":"alf","model":"alf","height":1.45,"at":row[1]+Vector3(-3,0,1),"voice":"alf","speed":1.1,"roam":0.},host.folk)
	host.add_child(alf);alf.ensure_visual();alf.set_physics_process(false);host.folk.all.append(alf);host.folk.by_name["Alf"]=alf
	alf.start_guitar(60.,false,false);alf.routine=[[alf.global_position,"busk",30.]];alf.routine_i=0;alf.extra["at_stop"]=true;alf.state="play"
	host.join(1)
	quest=load("res://scripts/quests.gd").new().setup(host);host.quests=quest;host.add_child(quest);quest.set_process(false)
	host.quest_compass=load("res://scripts/quest_compass.gd").new();host.quest_compass.main=host;host.add_child(host.quest_compass)
	net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
	grove.activate(host)
	if role=="guest":
		# Real obsolete initial guest area exists before welcome; it must
		# be hidden, purged, and unable to grant client-local powers.
		var obsolete=load("res://scripts/props/power_up.gd").new().build(row[3],host,"giant")
		host.add_child(obsolete);host.powerups.append(obsolete)
func offer(id:String)->bool:
	for turn in 4:
		for i in 300:
			quest.schedule._seed=i+43
			if quest.schedule.offer(quest.JOBS[id].giver,true,true)==id:return true
		for j in 300:quest.schedule.advance(1.,true,true)
	return false
func click(p,at:Vector3,tag:String)->bool:
	p.global_position=at;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
	mark("press_"+tag)
	if not await wait_for(func():return p.forced.get("interact",false)):return false
	p.power_t+=.31
	load("res://scripts/powers.gd").steer(p,p._read_input(),.016)
	quest._process(.02);await physics_frame
	return true
func run():
	role=OS.get_environment("ANTI_LAN_ROLE");sync_dir=OS.get_environment("ANTI_LAN_SYNC")
	game=root.get_node("Game");game.reset();setup();await physics_frame;await physics_frame
	var id:String=row[0];var g:Dictionary=grove.regions[id]
	if role=="host":
		check(net.host(),"native host");mark("ready")
		if not await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2)):check(false,"join");quit(2);return
		var p=host.player(2).pet;var p1=host.player(1).pet
		game.restore_wallets({"1":{"gold":9,"honey":0},"2":{"gold":4,"honey":0}})
		host.quest_compass._stocks={1:1,2:1}
		p.global_position=row[1];p1.global_position=row[1]+Vector3(0,0,80)
		if not await wait_for(func():return g.visual and is_instance_valid(g.berry)):check(false,"grove");quit(3);return
		cat.global_position=g.approach;cat.extra["rare_grove_visit"]={"id":id,"grove":grove,"points":[g.approach,g.guard],"leg":1,"pause_until":0.}
		cat.home=cat.global_position
		var b=g.berry
		# Real genuine berry at surveyed supported authored site.
		b.drop_here(g.berry_at,"")
		check(offer("alf_honey_weed"),"seeded Alf offer")
		p.global_position=alf.global_position+Vector3(.5,0,0)
		check(await wait_for(func():return exists("alf_offer_seen")),"guest authentic private offer marker")
		check(await click(p,p.global_position,"alf_start") and quest.state.alf_honey_weed=="on" and game.gold_for(2)==1 and game.gold_for(1)==9,"remote purchases 3-gold original honey parcel")
		quest.anti.step(.02)
		check(await wait_for(func():return exists("alf_cargo_seen")),"guest actual honey blunt cargo art")
		check(await click(p,p.global_position,"alf_early") and quest.state.alf_honey_weed=="on" and game.gold_for(2)==1,"no immediate refund at busk")
		alf.routine=[[alf.global_position,"smoke",30.]];alf.state="idle"
		check(await click(p,p.global_position,"alf_done") and quest.state.alf_honey_weed=="done" and game.gold_for(2)==2,"actual smoke stop returns only one gold")
		check(offer("purrcy_berry_errand"),"seeded Purrcy furry errand")
		p.global_position=cat.global_position+Vector3(.5,0,0)
		check(await click(p,p.global_position,"cat1_start") and quest.state.purrcy_berry_errand=="on","remote accepts unpaid errand")
		check(host.quest_compass.saved_quest(2)=="" and host.quest_compass.can_track(2,"purrcy_berry_errand") and not host.quest_compass.can_track(1,"purrcy_berry_errand"),"no automatic or cross-seat quest selection")
		mark("map_ready")
		check(await wait_for(func():return exists("map_seen")) and host.quest_compass.saved_quest(2)=="purrcy_berry_errand" and host.quest_compass.available_fragments(2)==0 and host.quest_compass.available_fragments(1)==1,"explicit real remote guide consumes only own fragment")
		# Actual native collision pickup is the only grant path.
		p.global_position=b.global_position+Vector3.UP*.12
		await physics_frame;await physics_frame
		check(await wait_for(func():return quest.anti.phase("purrcy_berry_errand")==1 and not b.visible),"actual plain berry collected from native area")
		quest.anti.step(.02)
		check(await wait_for(func():return exists("cat_cargo_seen")),"guest sees genuine carried berry")
		check(await click(p,cat.global_position+Vector3(.5,0,0),"cat1_done") and quest.state.purrcy_berry_errand=="done" and game.gold_for(2)==2,"no reward; no gold minted")
		b.drop_here(g.berry_at,"");await physics_frame
		check(offer("purrcy_gold_trick"),"seeded next Purrcy errand")
		check(await click(p,cat.global_position+Vector3(.5,0,0),"cat2_start") and quest.state.purrcy_gold_trick=="on","remote second trick")
		p.global_position=b.global_position+Vector3.UP*.12
		await physics_frame;await physics_frame
		check(await wait_for(func():return quest.anti.phase("purrcy_gold_trick")==1),"actual second berry collection")
		quest.anti.step(.02)
		var saved=quest.to_save();quest.restore(saved);quest.anti.step(.02)
		check(quest.anti.phase("purrcy_gold_trick")==1 and quest._job_pet("purrcy_gold_trick")==p,"saved owner and phase")
		game.spend_gold(1,2)
		check(await click(p,cat.global_position+Vector3(.5,0,0),"cat2_done") and quest.state.purrcy_gold_trick=="done" and game.gold_for(2)==0 and game.gold_for(1)==9,"theft clamps at one remaining gold; host untouched")
		check(cat.extra.has("anti_escape") and cat._cat().length()>cat.speed,"same actual Purrcy runs along supported escape")
		var done=quest.to_save();quest.restore(done)
		check(await click(p,cat.global_position+Vector3(.5,0,0),"replay") and game.gold_for(2)==0 and game.gold_for(1)==9,"saved completion cannot replay theft")
		mark("done");check(await wait_for(func():return exists("final_seen")),"guest complete private state")
		# Complete history is superseded only after gameplay cooldown; a
		# repeated explicit purchase costs 3 once, then expires with no refund.
		for j in 610:quest.schedule.advance(1.,true,true)
		quest._process(.01)
		alf.routine=[[alf.global_position,"busk",30.]];alf.state="play"
		game.add_gold(3,2)
		check(quest.state.alf_honey_weed=="done" and quest._can_offer("alf_honey_weed") and offer("alf_honey_weed"),"repeat becomes eligible after cooldown")
		check(await click(p,alf.global_position+Vector3(.5,0,0),"alf_repeat") and quest.state.alf_honey_weed=="on" and game.gold_for(2)==0,"new explicit purchase charges once")
		quest.anti.step(.02);mark("repeat_ready")
		check(await wait_for(func():return exists("repeat_seen")),"guest repeat journal timer and parcel")
		var start_left:float=quest.schedule.remaining("alf_honey_weed")
		for j in 599:quest.schedule.expire(1.,[2])
		check(quest.schedule.remaining("alf_honey_weed")<=1.0 and quest.schedule.remaining("alf_honey_weed")>0.,"owner timer near expiry")
		var saved_timer=quest.to_save();quest.restore(saved_timer)
		check(absf(quest.schedule.remaining("alf_honey_weed")-(start_left-599.))<.0001,"save/load keeps actual remaining active time")
		quest._process(1.)
		check(quest.state.alf_honey_weed=="" and not quest.props.has("alf_honey_weed") and game.gold_for(2)==0 and game.gold_for(1)==9,"expiry removes real cargo without refund/extra debit")
		mark("expired")
		check(await wait_for(func():return exists("expired_seen")),"guest expired journal and cargo removal")
	else:
		check(await wait_for(func():return exists("ready")),"host ready");check(net.join("127.0.0.1"),"real native join")
		check(await wait_for(func():return net.is_guest()),"guest welcome")
		check(await wait_for(func():return is_instance_valid(net._side_visual) and net._side_visual.offer_art.live.has("Alf:1")),"actual authenticated private exclamation");mark("alf_offer_seen")
		for tag in ["alf_start","alf_early","alf_done","cat1_start","cat1_done","cat2_start","cat2_done","replay"]:
			if not await wait_for(func():return exists("press_"+tag)):check(false,"press "+tag);break
			Input.action_press("p1_interact");await create_timer(.14).timeout;Input.action_release("p1_interact");await create_timer(.14).timeout
			if tag=="alf_start":
				check(await wait_for(func():return "Alf’s honey parcel" in net.guest_side_cargo and net._side_visual.live.has("cargo:alf_honey_weed") and not net._side_visual.offer_art.live.has("Alf:1")),"marker gone on accept, authentic parcel and private cargo");mark("alf_cargo_seen")
			if tag=="cat1_start":
				check(await wait_for(func():return exists("map_ready") and host.quest_compass.can_track(1,"purrcy_berry_errand")) and host.quest_compass.saved_quest(1)=="","guest manually chooses genuine active target")
				check(host.quest_compass.select_quest(1,"purrcy_berry_errand"),"actual authenticated map request")
				check(await wait_for(func():return host.quest_compass.saved_quest(1)=="purrcy_berry_errand" and host.quest_compass.available_fragments(1)==0 and is_instance_valid(host.quest_compass._guest_marker)),"guest actual compass and own stock consumed");mark("map_seen")
				check(await wait_for(func():return "Plain Jui Jui for Purrcy" in net.guest_side_cargo and net._side_visual.live.has("cargo:purrcy_berry_errand")),"native carried Jui shown on guest");mark("cat_cargo_seen")
		check(await wait_for(func():return exists("done") and net.guest_side_jobs.filter(func(j):return j.status=="Completed").size()==3 and game.gold_for(2)==0),"three private completions, actual authoritative wallet")
		check(quest.state.values().all(func(v):return v=="") and game.gold_for(1)==0,"guest never mutates local quest or other wallet")
		mark("final_seen")
		check(await wait_for(func():return exists("press_alf_repeat")),"repeat action ready")
		Input.action_press("p1_interact");await create_timer(.14).timeout;Input.action_release("p1_interact");await create_timer(.14).timeout
		check(await wait_for(func():return exists("repeat_ready") and net.guest_side_jobs.any(func(j):return j.id=="alf_honey_weed" and j.status=="Active" and "min left" in j.detail) and "Alf’s honey parcel" in net.guest_side_cargo),"repeat private journal shows remaining active time");mark("repeat_seen")
		check(await wait_for(func():return exists("expired") and not net.guest_side_jobs.any(func(j):return j.id=="alf_honey_weed") and not "Alf’s honey parcel" in net.guest_side_cargo and game.gold_for(2)==0),"timeout private journal disappears, no refund");mark("expired_seen")
	net.stop();print("ANTI LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
