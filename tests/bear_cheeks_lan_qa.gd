extends SceneTree
## Two real ENet processes with actual Pet, Npc, shared Story and the authored
## BearGymGate. Flat isolated support rather than building two entire mountains.
const ORIGIN=Vector3.ZERO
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
		p.global_position=Vector3(-4.4,.04,.25) if n=="Cheeks" else Vector3(20.,.04,8.)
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
	board=Board.new();board.name="Board";root.add_child(board);board.add_to_group("stiffles_graphics_host")
	board.level=Level.new();board.add_child(board.level)
	var ground:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(260.,2.,260.);shape.shape=box;ground.position.y=-1.;ground.add_child(shape);board.add_child(ground)
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new();board.folk.name="Folk";board.folk.main=board;board.add_child(board.folk);board.folk.set_process(false)
	var gate_root:=Node3D.new();board.add_child(gate_root);gate_root.position=Vector3(50.,0.,0.)
	var dress=load("res://scripts/bear_summit_dressing.gd")
	dress._look()
	board.folk.bear_gate=dress.gate(gate_root)
	var boss=board.folk._add({"name":"Cheeks","role":"cheeks","model":"cheeks","height":1.05,"at":Vector3(-6.,0.,2.),"voice":"chick","vary":false})
	boss.set_physics_process(false)
	boss.extra["chick_drill_origin"]=ORIGIN
	for i in 10:
		var chick=board.folk._add({"name":"Chick %d"%(i+1),"role":"chick","model":"chick","height":.42,"at":Vector3(-5.15+.85*(i%5),0.,1.28+floorf(i*.2)*1.15),"voice":"chick","gait":"waddle","speed":1.6})
		chick.leader=boss;chick.extra["drill_slot"]=i;chick.extra["slot"]=i*TAU/10.;chick.extra["row"]=.35*(i%2)
		chick.add_collision_exception_with(boss)
		for j in i:
			var mate=board.folk.by_name["Chick %d"%(j+1)]
			chick.add_collision_exception_with(mate);mate.add_collision_exception_with(chick)
		chick.set_physics_process(false)
	var bear=board.folk._add({"name":"The Bear","role":"bear","model":"bear","height":2.6,"at":Vector3(60.,0.,0.),"voice":"bear","vary":false})
	bear.set_physics_process(false)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.build();board.story.set_process(false)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
func squad()->Array:return board.folk.all.filter(func(n):return n.role=="chick")
func gate_blocked()->bool:
	var gate:StaticBody3D=board.folk.bear_gate
	var q:=PhysicsRayQueryParameters3D.create(gate.to_global(Vector3(0.,1.,1.)),gate.to_global(Vector3(0.,1.,-1.)),1)
	return root.get_world_3d().direct_space_state.intersect_ray(q).get("collider")==gate
func touch_floor(p)->void:
	p.global_position.y=.02
	for i in 3:
		p.velocity=Vector3.DOWN*6.
		p.move_and_slide()
	p.velocity=Vector3.ZERO
func run():
	role=OS.get_environment("BEAR_LAN_ROLE");sync_dir=OS.get_environment("BEAR_LAN_SYNC")
	specials=load("res://scripts/specials.gd");powers=load("res://scripts/powers.gd")
	make_board();await ticks(4)
	check(gate_blocked(),"real original gate blocks physical ray")
	if role=="host":
		check(net.host(),"real LAN host bound");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"guest joins actual remote authority seat")
		if not board.player(2):quit(1);return
		var p=board.player(2).pet
		check(await wait_for(func():return net.snow_remote_ready(2)),"remote input live")
		check(specials.authoritative_player(p,board) and board.folk.bear_gym_available(),"remote real Cheeks and host gym admitted")
		check(await wait_for(func():return exists("ready")),"guest receives initial closed gate")
		check(not specials.player_chick_drill(board.player(1).pet,board,true),"wrong character cannot order squad")
		check(squad().size()==10 and board.folk.by_name["Cheeks"].hidden_for_player,"one native ten-chick squad, hidden wandering leader")
		touch_floor(p)
		check(p.is_on_floor(),"actual Cheeks grounded")
		mark("rally")
		check(await wait_for(func():return p.forced.get("action",false)),"actual guest X control arrives")
		var inp=powers.steer(p,p._read_input(),1./60.)
		p._moves(inp,p.is_on_floor(),1./60.);p._animate(1./60.)
		check(squad().all(func(n):return n.extra.get("player_drill",{}).get("caller")==p) and p.cur_anim=="chick_rally" and not p.winding,"native remote X orders original ten and plays real call")
		var ready:float=p.get_meta("drill_ready_at",-1.)
		check(specials.player_chick_drill(p,board,true) and ready==float(p.get_meta("drill_ready_at",-2.)),"cooldown consumes duplicate request")
		var originals: Array=squad().map(func(n): return n.global_position)
		for chick in squad():
			chick.set_physics_process(true)
		check(await wait_for(func():return squad().filter(func(n):return n.extra.get("player_drill",{}).get("saluted",false)).size()>=8,5.),"at least eight native chicks physically move to formation and salute")
		var moved:=0
		for i in squad().size():
			var chick=squad()[i]
			if chick.global_position.distance_to(originals[i])>.4:moved+=1
			chick.set_physics_process(false)
		check(moved>=8,"native host squad traversed actual flat floor without teleport")
		mark("saluted")
		check(await wait_for(func():return exists("rallyseen")),"guest observes rally and original squad formation")
		p.power_t+=8.
		for chick in squad():chick._chick(1./60.)
		check(squad().all(func(n):return not n.extra.has("player_drill")),"command expires without extra birds")
		# Real authenticated RB action and native pose, no duplicate rally or charge.
		mark("honk")
		check(await wait_for(func():return p.forced.get("signature",false)),"actual guest RB control arrives")
		p._cheeks_honk(p._read_input(),true)
		check(p.has_meta("cheeks_honk_pose_until") and p._cheeks_honk_fire<INF,"host remote signature enters native honk")
		p.power_t+=.21;p._cheeks_honk({"action":false},true)
		check(p._cheeks_honk_fire==INF,"host fires signature contact once")
		# Actual map pickup callback is host-owned; real remote Pet enters
		# every piece's local position and receives existing shared progress.
		for piece in board.story.pieces.duplicate():
			p.global_position=piece.global_position
			await ticks(3)
			if is_instance_valid(piece) and not piece.is_queued_for_deletion():
				board.story._take(piece,p)
		await ticks(5)
		check(board.story.found==3 and board.folk.bear_gate_is_open() and not gate_blocked(),"complete shared real map opens host collision")
		mark("open")
		check(await wait_for(func():return exists("openseen")),"guest gate open and shared mask observed")
		p.global_position=board.folk.bear_gate.to_global(Vector3(0.,.2,-3.))
		await ticks(4)
		board.story.reset()
		await ticks(4)
		print("GATE_HOLD_DEBUG ",board.story.found," open=",board.folk.bear_gate_is_open()," blocked=",gate_blocked()," local=",board.folk.bear_gate.to_local(p.global_position)," visible=",p.visible," requested=",board.folk._bear_gate_requested)
		check(board.story.found==0 and board.folk.bear_gate_is_open() and not gate_blocked(),"host waits while remote occupies gym during map reset")
		mark("hold")
		check(await wait_for(func():return exists("holdseen")),"guest follows actual host gate even with incomplete map")
		p.global_position=Vector3(20.,.1,12.)
		check(await wait_for(func():return not board.folk.bear_gate_is_open()),"remote clears and host safely closes")
		await ticks(4)
		check(gate_blocked(),"closing restores actual physical obstacle")
		mark("closed")
		check(await wait_for(func():return exists("closedseen")),"guest same closed gate and map props restored")
		board.story.restore_map(7)
		await ticks(3)
		var game=root.get_node("Game");game.add_honey(2,5)
		check(board.story.at_summit() and board.story.fight,"actual host starts original Bear fight")
		p.global_position=board.story.bear.global_position+Vector3(1.,0.,0.)
		mark("fight")
		check(await wait_for(func():return exists("fightseen")),"guest sees fight and cannot spend")
		for i in 5:
			board.story.fed_t=0.
			check(board.story.bonk(p),"host real remote honey contact %d"%(i+1))
		check(game.honey_for(2)==0 and game.honey_for(1)==0 and board.story.beaten and board.victories==1,"actual host spends exact seat wallet and completes once")
		mark("beaten")
		check(await wait_for(func():return exists("beatenseen")),"guest receives victory exactly once")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1"),"real ENet loopback connects")
		check(await wait_for(func():return net.is_guest() and board.story._guest_bear_initialized),"guest authoritative state initial")
		var p=board.player(1).pet
		check(p.who=="cheeks" and p.puppet and not specials.authoritative_player(p,board) and not board.folk.bear_gym_available(),"guest puppet cannot directly command or open gym")
		check(not specials.player_chick_drill(p,board,true) and not board.story.at_summit(),"guest cannot trigger local special or fight")
		check(not board.folk.bear_gate_is_open() and gate_blocked(),"guest initially solid gate")
		mark("ready")
		check(await wait_for(func():return exists("rally")),"host camp ready")
		Input.action_press("p1_action");await ticks(4);Input.action_release("p1_action")
		check(await wait_for(func():return exists("saluted") and p.net_anim=="chick_rally" and squad().all(func(n):return n.puppet and n.net_pos!=Vector3.INF)),"guest sees authoritative call animation and ten native actor states")
		p._puppet_step(1./60.)
		check(p.cur_anim=="chick_rally" and p.anim.current_animation=="chick_rally","guest actual imported puppet plays rally clip")
		for chick in squad():chick._physics_process(1./60.)
		check(squad().size()==10 and squad().all(func(n):return not n.extra.has("player_drill") and n.net_pos!=Vector3.INF),"guest has no duplicate squad or AI command")
		mark("rallyseen")
		check(await wait_for(func():return exists("honk")),"host signature ready")
		Input.action_press("p1_signature");await ticks(4);Input.action_release("p1_signature")
		check(await wait_for(func():return exists("open") and board.folk.bear_gate_is_open() and board.story.found==3),"shared host mask and open transition received")
		await ticks(4)
		check(not gate_blocked() and board.story.pieces.all(func(n):return not n.visible and not n.monitoring),"guest collision and three consumed map props mirror host")
		mark("openseen")
		check(await wait_for(func():return exists("hold") and board.story.found==0),"host map reset projection reached guest")
		check(board.folk.bear_gate_is_open() and not gate_blocked(),"guest keeps open physical gate while host holds safe closure")
		mark("holdseen")
		check(await wait_for(func():return exists("closed") and not board.folk.bear_gate_is_open()),"guest receives delayed safe closure")
		await ticks(4)
		check(gate_blocked() and board.story.pieces.all(func(n):return n.visible and not n.monitoring),"guest restored map visuals, no local collection authority")
		mark("closedseen")
		check(await wait_for(func():return exists("fight") and board.story.fight),"guest observes real host Bear arena start")
		var game=root.get_node("Game");var before:int=game.honey_for(net.my_slot)
		check(not board.story.bonk(p) and game.honey_for(net.my_slot)==before and not board.story.at_summit(),"guest cannot locally bonk, spend or start fight")
		mark("fightseen")
		check(await wait_for(func():return exists("beaten") and board.story.beaten and board.victories==1),"one live authoritative victory callback")
		await ticks(15)
		check(board.victories==1 and board.story.hunger==0 and not board.story.fight,"no replay or guest fight simulation")
		mark("beatenseen")
		check(await wait_for(func():return exists("done")),"both finished")
	print("BEAR CHEEKS LAN ",role," checks=",checks," failures=",failed)
	net.stop();quit(1 if failed else 0)
