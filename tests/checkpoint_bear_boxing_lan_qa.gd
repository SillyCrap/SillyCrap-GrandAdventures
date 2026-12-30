extends SceneTree
## Actual ENet, remote authenticated controls, physical campfire and ordinary Bear.
const ORIGIN=Vector3.ZERO
const PRIOR_WINS:=24
const ESCAPE=preload("res://scripts/visual/checkpoint_bear_escape.gd")
var role:String
var sync_dir:String
var board
var net
var checks:=0
var failed:=0
var specials
var powers
class Level:
	extends Node3D
	const TERRACE_TOP=0.
	const SHELF_TOP=0.
	var mine
	var snow_ground
	var campfires: Array=[]
class Seat:
	var slot:int
	var pet
	var remote:=false
	var leaving:=false
	var view:=Control.new()
	var cam
	var tag:=Label.new()
class Cam:
	var yaw:=0.
	func follow(_p):pass
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
class Board:
	extends Node3D
	const HONEY_SWAP=Swap
	var net
	var stiffles
	var players:Array=[]
	var extra_pets:Array=[]
	var state:=1
	var guest:=false
	var level:Level
	var exploration_map
	var hud
	var touch
	var weather
	var folk
	var story
	var narrator
	var quest_compass
	var in_cutscene:=false
	var victories:=0
	func is_playing():return state==1
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
	func _layout(_b):pass
	func _refresh_menu_pause():pass
	func _flash(_s):pass
	func react(_p,_m,_c,_important:=false):pass
	func feel(_at,_v,_r):pass
	func bear_beaten():victories+=1
	func all_pets():
		var out:=extra_pets.duplicate()
		for s in players:
			if not out.has(s.pet):out.append(s.pet)
		return out
	func player(slot:int):
		for s in players:
			if s.slot==slot:return s
		return null
	func free_slot():
		for slot in range(1,6):
			if player(slot)==null:return slot
		return -1
	func make_pet(n:String,slot:int):
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").named(n),"p%d_"%slot)
		add_child(p)
		p.global_position=Vector3(-7.0,.04,.25) if n=="Cheeks" else Vector3(80.,.04,8.)
		p.set_physics_process(false)
		return p
	func join(slot:int,device:=0):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300
		s.pet=make_pet("Stiffles" if slot==1 else "Cheeks",slot)
		s.cam=Cam.new();add_child(s.view);add_child(s.tag);players.append(s)
		if slot==1:stiffles=s.pet
		if s.pet.who=="cheeks":folk.set_played("Cheeks",true)
		return s
	func leave(s):
		s.pet.controlled=false
		if s.pet.who=="cheeks":folk.set_played("Cheeks",false)
		players.erase(s);s.pet.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(n,1)
		p.puppet=true;extra_pets.append(p)
		if n=="Cheeks":folk.set_played(n,true)
		return p
	func become_guest(n):
		guest=true
		var old=player(1).pet
		var p=puppet_pet(n)
		if p!=old:
			old.controlled=false
			extra_pets.append(old)
			player(1).pet=p
		for pet in all_pets():pet.puppet=true
	func stop_being_guest():guest=false
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:failed+=1;push_error("FAIL "+what)
	else:print("PASS "+what)
func mark(s:String):
	var file=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE)
	file.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=14.)->bool:
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:
		await process_frame
	return c.call()
func ticks(n:int)->void:
	for i in n:await physics_frame

func make_board():
	board=Board.new();board.name="Main";root.add_child(board);board.add_to_group("stiffles_graphics_host")
	board.level=Level.new();board.add_child(board.level)
	var ground:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(260.,2.,260.);shape.shape=box;ground.position.y=-1.;ground.add_child(shape);board.add_child(ground)
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new();board.folk.name="Folk";board.folk.main=board;board.add_child(board.folk);board.folk.set_process(false)
	var bear=board.folk._add({"name":"The Bear","role":"bear","model":"bear","height":3.0,"at":Vector3(60.,0.,0.),"voice":"bear","vary":false})
	var chick=board.folk._add({"name":"Cheeks","role":"cheeks","model":"cheeks","height":1.05,"at":Vector3(65.,0.,0.),"voice":"chick","vary":false})
	chick.set_physics_process(false)
	var fire=load("res://scripts/props/campfire.gd").new().build(Vector3.ZERO,2.6)
	fire.set_meta("checkpoint_site","east_terraces")
	fire.seat_pads=PackedVector3Array([Vector3(0,.04,2),Vector3(-1,.04,2),Vector3(1,.04,2),Vector3(-1,.04,-2),Vector3(1,.04,-2)])
	board.level.add_child(fire);board.level.campfires.append(fire)
	var old=load("res://scripts/props/campfire.gd").new().build(Vector3(-14,0,0),2.3)
	old.set_meta("checkpoint_site","lantern_town")
	old.seat_pads=PackedVector3Array([Vector3(-14,.04,2),Vector3(-15,.04,2),Vector3(-13,.04,2),Vector3(-15,.04,-2),Vector3(-13,.04,-2)])
	board.level.add_child(old);board.level.campfires.append(old)
	var next=load("res://scripts/props/campfire.gd").new().build(Vector3(12,0,0),2.3)
	next.set_meta("checkpoint_site","plaza_steps")
	next.seat_pads=PackedVector3Array([Vector3(12,.04,2),Vector3(11,.04,2),Vector3(13,.04,2),Vector3(11,.04,-2),Vector3(13,.04,-2)])
	board.level.add_child(next);board.level.campfires.append(next)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.build();board.story.set_process(false)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)

func remote_step(p):
	var inp: Dictionary=p._read_input()
	p.power_t+=1./60.
	powers.steer(p,inp,1./60.)
	var mv:Vector3=inp.get("move",Vector3.ZERO)
	p.velocity=mv*5.0+Vector3.DOWN*.25
	p.move_and_slide()

func run():
	role=OS.get_environment("BEAR_LAN_ROLE");sync_dir=OS.get_environment("BEAR_LAN_SYNC")
	powers=load("res://scripts/powers.gd")
	make_board();await ticks(4)
	var d=board.story.checkpoint_bear
	var g=root.get_node("Game")
	check(not board.story.honey_gate_unlocked(),"initial gate closed")
	if role=="host":
		for key in d.required_ids():
			if key not in ["east_terraces","plaza_steps","lantern_town"] and d.receipts.size()<PRIOR_WINS:d.receipts[key]=true
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"remote seat authenticated")
		if not board.player(2):quit(1);return
		var p=board.player(2).pet
		var prior:Vector3=board.level.campfires[1].checkpoint_position()
		g.set_checkpoint(prior,2)
		check(await wait_for(func():return net.snow_remote_ready(2)),"remote input live")
		check(await wait_for(func():return exists("ready")),"guest has initial host projection")
		await ticks(30)
		mark("walk")
		for i in 300:
			remote_step(p)
			await physics_frame
			if d.site=="east_terraces":break
		check(d.site=="east_terraces" and d.pending.has("east_terraces"),"remote directional input physically entered actual campfire, starts authentic Bear")
		if d.site.is_empty():print("DEBUG p=",p.global_position," input=",p.forced," last=",d.last);quit(2);return
		mark("fight")
		check(await wait_for(func():return exists("fightseen")),"guest sees relocated normal Bear actor")
		check(await wait_for(func():return d.landed),"actual Bear lands")
		check(g.checkpoint_for(2).is_equal_approx(prior) and not board.level.campfires[0].lit,"remote proposed kettle cannot save before victory")
		var b=board.story.bear
		p.global_position=b.global_position+Vector3(0,0,2.05);p.velocity=Vector3.ZERO
		d.cooldown=0.
		check(await wait_for(func():return d.tell>=0. and not d.strike_pending and b.cur_anim=="bear_boxing_guard"),"host actual progressed guard")
		check(absf(b.anim.speed_scale-d.fight_cadence)<.01 and d.fight_cadence>1.0,"host guard playback matches faster cadence")
		mark("pacedguard")
		check(await wait_for(func():return exists("guardseen")),"real guest received scaled guard playback")
		check(await wait_for(func():return not d.strike_pending and d.tell<0.),"host actual telegraph resolves")
		d.cooldown=30.
		p.global_position=Vector3(12,.04,5.5)
		p.velocity=Vector3.ZERO
		await ticks(35)
		mark("blocked_walk")
		for i in 300:
			remote_step(p)
			await physics_frame
			if board.level.campfires[2].overlaps_body(p):break
		print("BLOCK_DEBUG overlap=",board.level.campfires[2].overlaps_body(p)," p=",p.global_position," save=",g.checkpoint_for(2)," prior=",prior," pending=",d.pending)
		check(board.level.campfires[2].overlaps_body(p) and g.checkpoint_for(2).is_equal_approx(prior) and d.pending.has("east_terraces") and not d.pending.has("plaza_steps"),"authenticated guest cannot advance next kettle while Bear unresolved")
		mark("blocked_seen")
		for i in range(5):
			p.global_position=b.global_position+Vector3(0,0,2.05)
			p.velocity=Vector3.ZERO
			await ticks(41)
			mark("hit%d"%i)
			var hit_before:int=d.hp
			for j in 90:
				remote_step(p)
				await physics_frame
				if d.hp<hit_before:break
			check(d.hp==hit_before-1,"authenticated guest action edge hits actual Bear %d"%(i+1))
		check(d.receipts.size()==PRIOR_WINS+1 and d.receipts.has("east_terraces") and g.checkpoint_for(2).is_equal_approx(board.level.campfires[0].checkpoint_position()),"exact one authoritative checkpoint receipt and saved original kettle after victory")
		check(not board.story.honey_gate_unlocked(),"partial collection cannot unlock")
		mark("won")
		check(await wait_for(func():return exists("wonseen")),"guest receipt projected without local authority")
		check(await wait_for(func():return d.departure.is_empty()),"owner leaves through cloud before accepting next encounter")
		check(d.receipts.size()==PRIOR_WINS+1 and b.visible and b.global_position.distance_to(Vector3(60.,0.,0.))<1.0,"host authentic Bear back at original site, receipt unchanged")
		check(await wait_for(func():return exists("escapeseen")),"guest observed concealed departure and return")
		for id in g.finite_pot_ids():g.record_finite_pot(id)
		d.restore({"rewarded":d.required_ids().filter(func(id):return id!="east_terraces")})
		check(not board.story.honey_gate_unlocked(),"missing last checkpoint remains locked with all ordinary")
		d.restore({"rewarded":d.required_ids()})
		check(board.story.honey_gate_unlocked(),"all ordinary plus all checkpoint receipts authoritative gate")
		mark("all")
		check(await wait_for(func():return exists("allseen")),"guest receives full receipt lists and open-gate state")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1"),"real ENet guest loopback")
		check(await wait_for(func():return net.is_guest() and board.story._guest_bear_initialized),"guest initial projection")
		var p=board.player(1).pet
		check(p.puppet and not board.story._authority() and not g.record_finite_pot("pot:740:-11850"),"local guest award rejected")
		mark("ready")
		check(await wait_for(func():return exists("walk")),"walk requested")
		Input.action_press("p1_right")
		check(await wait_for(func():return exists("fight")),"host physical checkpoint encounter started")
		Input.action_release("p1_right")
		var b=board.story.bear
		check(await wait_for(func():return b.puppet and b.net_pos!=Vector3.INF and b.net_pos.length()<20.0),"same original Bear NPC projected near checkpoint")
		mark("fightseen")
		check(await wait_for(func():return exists("pacedguard") and b.net_anim=="bear_boxing_guard" and b.extra.has("checkpoint_bear_net_rate")),"guest received native guard and bounded rate")
		var expected:=1.0+.32*float(PRIOR_WINS)/float(d.required_ids().size()-1)
		await ticks(2)
		print("GUEST PACE expected=",expected," metadata=",b.extra.get("checkpoint_bear_net_rate",-1.)," actual=",b.anim.speed_scale," clip=",b.cur_anim)
		check(absf(float(b.extra.get("checkpoint_bear_net_rate",1.0))-expected)<.01 and absf(b.anim.speed_scale-expected)<.02,"guest native guard playback matches host progression")
		mark("guardseen")
		check(await wait_for(func():return exists("blocked_walk")),"host prompts next-kettle test")
		Input.action_press("p1_up")
		check(await wait_for(func():return exists("blocked_seen")),"host rejected subsequent kettle")
		Input.action_release("p1_up")
		for i in range(5):
			check(await wait_for(func():return exists("hit%d"%i)),"host ready for attack %d"%(i+1))
			Input.action_press("p1_action");await ticks(4);Input.action_release("p1_action")
		check(await wait_for(func():return exists("won") and d.receipts.has("east_terraces")),"shared exact checkpoint receipt delivered")
		check(d.receipts.size()==PRIOR_WINS+1 and not board.story.honey_gate_unlocked(),"no duplicate and partial gate closed")
		var parent=b.get_parent()
		check(await wait_for(func():return is_instance_valid(parent.get_node_or_null("CheckpointBearDepartureCloud")) and b.net_pos.y>2.0),"guest actor rises with replicated authored cloud")
		var effect=parent.get_node_or_null("CheckpointBearDepartureCloud")
		check(is_instance_valid(effect) and is_instance_valid(effect.cloud) and effect.cloud.mesh!=null,"guest uses actual sculpted cloud mesh")
		mark("wonseen")
		check(await wait_for(func():return not b.visible),"guest hides Bear in cloud before return")
		check(await wait_for(func():return b.net_pos.distance_to(Vector3(60.,0.,0.))<1.0 and b.visible),"guest sees same actual actor after hidden return")
		mark("escapeseen")
		check(await wait_for(func():return exists("all") and board.story.honey_gate_unlocked()),"host all-pot gate opens guest projection")
		check(d.receipts.size()==d.required_ids().size() and g.finite_pot_receipts_to_save().size()==29,"guest has every kettle's and every pot's receipt, once")
		mark("allseen")
		check(await wait_for(func():return exists("done")),"both finish")
	print("CHECKPOINT BEAR LAN ",role," checks=",checks," failures=",failed)
	net.stop();quit(1 if failed else 0)
