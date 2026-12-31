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
	var vp:=SubViewport.new()
class Cam:
	var yaw:=0.
	var cam:Camera3D
	var active:=true
	var target
	var menu_input_blocked:=false
	func follow(_p):pass
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
class World extends Node3D:
	var mine
	var jui
	var snow_ground
	var campfires: Array=[]
class Host extends Node3D:
	const HONEY_SWAP=Swap
	var level:Node3D
	var world_stream_decision:={}
	var world_stream_host
	var dungeon_campaign
	var _spawn_region_interest:={}
	func land_face_y(_x,_z):return 0.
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
		s.vp.size=Vector2i(640,360);add_child(s.vp)
		s.cam.cam=Camera3D.new();s.vp.add_child(s.cam.cam);s.cam.cam.current=true
		s.cam.target=s.pet
		s.cam.cam.look_at_from_position(Vector3(0,1.5,4),Vector3(0,1.5,4)+Vector3(0,.28,-1))
		if slot==1:stiffles=s.pet
		return s
	func leave(s):
		players.erase(s);s.pet.queue_free();s.view.queue_free();s.vp.queue_free();s.tag.queue_free()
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
		p.puppet=true;p.set_physics_process(true);s.cam.target=p
	func stop_being_guest():guest=false

var host:Host
var net
var director
var enemy
var role:String
var sync_dir:String
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	passed+=int(ok);failed+=int(not ok)
	print("SPICY LAN ", "PASS " if ok else "FAIL ",label)
func mark(name_:String):
	var f=FileAccess.open(sync_dir.path_join(name_),FileAccess.WRITE);f.store_string(name_)
func exists(name_:String)->bool:return FileAccess.file_exists(sync_dir.path_join(name_))
func wait_for(c:Callable,seconds:=15.)->bool:
	var until=Time.get_ticks_msec()+int(seconds*1000)
	while not c.call() and Time.get_ticks_msec()<until:await process_frame
	return bool(c.call())
func solid(at:Vector3,size:Vector3)->StaticBody3D:
	var b=StaticBody3D.new();var cs=CollisionShape3D.new();var sh=BoxShape3D.new()
	sh.size=size;cs.shape=sh;b.add_child(cs);b.position=at;host.level.add_child(b);return b
func setup():
	host=Host.new();host.name="Main";root.add_child(host)
	host.level=World.new();host.add_child(host.level)
	solid(Vector3(0,-.5,0),Vector3(40,1,40))
	host.folk=load("res://scripts/folk.gd").new();host.folk.main=host
	host.join(1)
	host.stiffles.revive(Vector3(14,.04,10));host.stiffles.set_physics_process(true)
	net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
	director=load("res://scripts/snow_enemy_encounters.gd").new()
	director.name="SnowEnemyEncounters";host.add_child(director);director.set_physics_process(false)
	director.main=host;director.high=host
func berry_at(at:Vector3):
	var fruit=load("res://scripts/props/power_up.gd").new().build(at,host,"spicy")
	host.add_child(fruit);host.powerups.append(fruit);fruit.drop_here(at,"spicy");return fruit
func projected_berry()->bool:
	if net._jui_view==null:return false
	for b in net._jui_view._replicas.values():
		if is_instance_valid(b) and b.kind=="spicy" and b.visible and b.lan_replica and not b.monitoring:return true
	return false
func run():
	role=OS.get_environment("SPICY_LAN_ROLE");sync_dir=OS.get_environment("SPICY_LAN_SYNC")
	root.get_node("Game").reset();setup();await physics_frame;await physics_frame
	var wire=load("res://scripts/spicy_jui_lan.gd")
	check(not wire.valid_row(["Larry",1,.5,2.43,0.,0.,false,true,Vector3.ZERO,Vector3.FORWARD]),"unfired packet cannot create seed visual")
	check(not wire.valid_row(["Larry",1,.5,2.43,INF,0.,false,false,Vector3.ZERO,Vector3.ZERO]),"nonfinite pose rejected")
	if role=="host":
		check(net.host(),"real ENet host");mark("ready")
		var joined=await wait_for(func():return host.player(2)!=null and net.spicy_remote_ray(host.player(2).pet).is_normalized())
		check(joined,"authenticated resident peer and finite upward camera ray")
		if not joined:quit(2);return
		var p=host.player(2).pet
		p.revive(Vector3(0,.04,0));p.set_physics_process(true);p.facing=Vector3.FORWARD
		check(await wait_for(func():return p.is_on_floor()),"remote actual native grounded body")
		enemy=load("res://scripts/snow_enemy.gd").new().build(director,"stage",Vector3(0,2.65,-8),false,2)
		director.add_child(enemy);enemy.set_physics_process(false);enemy.emerge_left=0.;enemy.collision_layer=1
		director.zones.stage={"active":true,"pack":[enemy],"occupants":{2:p},"max_players":2,"health":{},"hit_after":{},"stretch":{"bounds":Rect2(-15,-15,30,30)}}
		check(await wait_for(func():return net.snow_actor_ready(2,enemy)),"actual remote enemy replica admission")
		var fruit=berry_at(Vector3(2,.02,0));mark("berry")
		check(await wait_for(func():return exists("saw_berry")),"guest saw authoritative orange berry")
		p.global_position=Vector3(2,.04,0);p.velocity=Vector3.ZERO
		await physics_frame;await physics_frame;await physics_frame
		check(await wait_for(func():return p.has_node("SpicyJui") and fruit.taken==1),"actual remote pickup starts one host shot")
		if not p.has_node("SpicyJui"):quit(3);return
		# Target is vertically offset relative to the real posed muzzle.
		enemy.global_position=Vector3(2,2.65,-8)
		var shot=p.get_node("SpicyJui")
		check(not is_instance_valid(shot.sight) and shot.remote_owner and host.stiffles.get_node_or_null("SpicyJui")==null,"host never creates remote crosshair or P1 charge")
		check(not director.accept_player_seed(enemy,shot),"cannot forge contact outside physical sweep")
		mark("aiming")
		var shot_ref=weakref(shot)
		check(await wait_for(func():return not is_instance_valid(shot_ref.get_ref()) or shot_ref.get_ref().fired),"guest action or timeout launches real host cast")
		if is_instance_valid(shot_ref.get_ref()):
			check(shot.direction.y>.20 and shot.direction.is_normalized(),"actual upward seed ray from host mouth")
			check(shot.fire_at<ACTING_FIRE(),"guest action fires before timeout")
		else:check(false,"host shot live");net.stop();quit(4);return
		check(await wait_for(func():return enemy.hits_taken==1),"authoritative swept seed hits elevated real enemy once")
		var pref=weakref(p)
		check(await wait_for(func():return not is_instance_valid(pref.get_ref()) or not pref.get_ref().has_node("SpicyJui")),"real shot and recovery clean up")
		check(enemy.hits_taken==1 and enemy.ram_epochs.is_empty() and fruit.taken==1,"single physical hit and pickup, distinct from melee")
		mark("finished")
		check(await wait_for(func():return exists("guest_done")),"guest confirms cleaned visual state")
	else:
		check(await wait_for(func():return exists("ready")),"host ready")
		check(net.join("127.0.0.1"),"actual ENet join")
		check(await wait_for(func():return net.is_guest() and exists("berry")),"guest authenticated welcome")
		check(await wait_for(func():return projected_berry()),"visible orange berry without local collision authority");mark("saw_berry")
		var ready=await wait_for(func():return exists("aiming") and net.spicy_wire.shown.has(net.my_pet_name))
		check(ready,"real host chewing pose reaches guest")
		if not ready:quit(3);return
		var actor=host.player(1).pet
		check(await wait_for(func():return net.spicy_wire.shown.has(net.my_pet_name) and is_instance_valid(net.spicy_wire.shown[net.my_pet_name].sight)),"guest has private timed aim reticle")
		check(actor.get_node_or_null("SpicyJui")==null and actor.face_pose.action=="spicy","guest only displays actual fruit heat, never creates authority shot")
		Input.action_press("p1_action");await process_frame;await process_frame;Input.action_release("p1_action")
		check(await wait_for(func():return net.spicy_wire.shown.has(net.my_pet_name) and net.spicy_wire.shown[net.my_pet_name].fired),"actual host fire replicated")
		if net.spicy_wire.shown.has(net.my_pet_name):
			var q:Dictionary=net.spicy_wire.shown[net.my_pet_name]
			check(not is_instance_valid(q.sight),"aim overlay removed on fire")
			check(is_instance_valid(q.seed) and q.seed.find_children("*","CollisionObject3D",true,false).is_empty(),"visual seed has no physical collider")
		check(await wait_for(func():return exists("finished") and net.spicy_wire.shown.is_empty()),"all host heat/seed visuals expire")
		check(actor.get_node_or_null("SpicyJui")==null,"no guest projectile authority ever")
		mark("guest_done")
	net.stop();host.folk.free();host.queue_free();await process_frame;await process_frame
	print("SPICY LAN RESULT ",role," ",passed," passed ",failed," failed")
	quit(int(failed>0))
func ACTING_FIRE()->float:return preload("res://scripts/visual/jui_acting.gd").FIRE-.05
