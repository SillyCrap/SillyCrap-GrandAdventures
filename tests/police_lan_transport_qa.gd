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
		add_child(p);p.set_physics_process(false);p.global_position=Vector3(-140,160,-470)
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
class LocalMountain extends Node3D:
	var source:Node3D
	var cache:Dictionary={}
	func height(x:float,z:float)->float:
		var p:=Vector2(x,z)
		if not cache.has(p):cache[p]=source.height_at(x,z)
		return cache[p]
	func land_face_y(x:float,z:float)->float:
		var x0:float=floor(x/4.)*4.;var z0:float=floor(z/4.)*4.
		var u:float=(x-x0)/4.;var v:float=(z-z0)/4.
		var a:=height(x0,z0);var b:=height(x0+4,z0);var c:=height(x0,z0+4);var d:=height(x0+4,z0+4)
		if u+v<=1.:return a+(b-a)*u+(c-a)*v
		return d+(c-d)*(1.-u)+(b-d)*(1.-v)
	func make_floor()->void:
		var shape:=HeightMapShape3D.new();shape.map_width=13;shape.map_depth=10
		var h:=PackedFloat32Array()
		for j in 10:
			for i in 13:h.append(height(-180.+4.*i,-548.+4.*j))
		shape.map_data=h
		var body:=StaticBody3D.new();body.name="LocalNativeGround";body.position=Vector3(-156,0,-530)
		var cs:=CollisionShape3D.new();cs.shape=shape;cs.scale=Vector3(4,1,4)
		body.add_child(cs);add_child(body)
	func _exit_tree():source.free()

var host:Host
var net
var lane
var yard
var counter
var game
var role:String
var sync_dir:String
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	if ok:passed+=1
	else:failed+=1
	print("POLICE LAN ","PASS " if ok else "FAIL ",what)
func mark(s:String):
	var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=12.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
	return c.call()
func setup():
	host=Host.new();host.name="Main";host.add_to_group("stiffles_graphics_host");root.add_child(host)
	host.level=World.new();host.add_child(host.level)
	var mountain:=LocalMountain.new();host.level.add_child(mountain);mountain.source=load("res://scripts/high_mountain.gd").new();mountain.make_floor()
	var site=load("res://scripts/snowy_ridge_outpost.gd").new().build(mountain);mountain.add_child(site)
	lane=site.get_node("RidgeSnowPatrolLoop");yard=site.get_node("RidgeSnowYard");counter=site.get_node("RidgeHoneyCounterService")
	host.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
func run():
	role=OS.get_environment("POLICE_LAN_ROLE");sync_dir=OS.get_environment("POLICE_LAN_SYNC")
	game=root.get_node("Game");game.reset();setup();await physics_frame
	if role=="host":
		check(net.host(),"real ENet host");mark("server")
		var joined:bool=await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2))
		check(joined,"authenticated remote seat input")
		if not joined:quit(2);return
		var p=host.player(2).pet
		p.revive(counter.counter_point()+Vector3.UP*.13);p.set_physics_process(true)
		game.add_gold(2,1);game.add_gold(2,2)
		check(await wait_for(func():return p.is_on_floor() and lane.active and yard.snowman!=null),"remote-only real seat stands and wakes actual patrol")
		lane.running=false;lane.s=0.;lane.wait=8.;lane._place();lane.set_physics_process(false)
		var origin:Vector3=p.global_position
		mark("buy")
		var paid:bool=await wait_for(func():return p.frozen and counter.paid_count==1)
		check(paid,"real guest B edge authorizes one purchase")
		if not paid:quit(3);return
		check(game.gold_for(1)==2 and game.gold_for(2)==1 and p.global_position.distance_to(lane.wagon_root.to_global(Vector3(.55,.8,0)))<.08,"only host P2 wallet debited, actual cart custody")
		mark("arrested")
		check(await wait_for(func():return exists("extra"),1.8),"guest sends extra input while in custody")
		check(not p.forced.get("action",false) and not p.forced.get("interact",false) and not p.forced.get("jump",false),"custody consumes extra remote edges")
		check(await wait_for(func():return not p.frozen and counter.release_count==1 and not p.has_meta(counter.META),4.),"actual two-second release")
		check(p.global_position.distance_to(origin)<.25 and game.gold_for(2)==1 and counter.paid_count==1,"same origin and no duplicate payment")
		mark("released")
		check(await wait_for(func():return exists("guest_release")),"guest observes release")
		lane.s=2.4;lane.running=true;lane._place();mark("move")
		check(await wait_for(func():return exists("moved")),"guest observes exact host moving wagon")
		p.set_physics_process(false);p.global_position=Vector3(-220,150,-420);mark("depart")
		check(await wait_for(func():return exists("left_view")),"guest clears original police visuals on departure")
		check(game.gold_for(1)==2 and game.gold_for(2)==1,"final host wallets authoritative")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1"),"real ENet join")
		check(await wait_for(func():return net.is_guest() and exists("buy")),"welcome as remote P2")
		check(await wait_for(func():return lane.active and yard.snowman!=null and game.gold_for(2)==2),"guest receives real existing ridge patrol/yard and seat wallet")
		Input.action_press("p1_interact");await create_timer(.10).timeout;Input.action_release("p1_interact")
		var saw:bool=await wait_for(func():return exists("arrested") and game.gold_for(2)==1 and counter.dialogue.visible and "Bribing" in counter.dialogue.text,4.)
		check(saw,"guest sees actual arrest dialogue and own spent gold")
		check(await wait_for(func():return host.player(1).pet.global_position.distance_to(lane.wagon_root.to_global(Vector3(.55,.8,0)))<.35,1.5),"guest Pet visibly seated inside matching original wagon")
		for edge in ["interact","action","jump"]:Input.action_press("p1_"+edge)
		await create_timer(.09).timeout
		for edge in ["interact","action","jump"]:Input.action_release("p1_"+edge)
		mark("extra")
		check(await wait_for(func():return exists("released") and counter.dialogue.visible and counter.dialogue.text=="Time's up!" and host.player(1).pet.global_position.distance_to(counter.counter_point())<.5,5.),"guest sees release and returns with no duplicate charge")
		check(game.gold_for(2)==1 and game.gold_for(1)==0,"guest wallet stays projected, never credits host wallet")
		mark("guest_release")
		check(await wait_for(func():return exists("move") and lane.running and absf(lane.s-2.4)<.08),"guest matches moving host wagon")
		mark("moved")
		check(await wait_for(func():return exists("depart") and not lane.active and yard.snowman==null and not counter.dialogue.visible),"guest unloads police visuals outside interest")
		mark("left_view")
		check(await wait_for(func():return exists("done")),"host confirms final authority")
	net.stop();host.queue_free();await process_frame
	print("POLICE LAN RESULT ",role," ",passed," passed ",failed," failed")
	quit(0 if failed==0 else 1)
