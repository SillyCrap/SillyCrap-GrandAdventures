extends SceneTree
## Native local heightmap + real imported Stiffles and Larry; no full Main.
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
class Peer extends Node:
	var ready_seats={2:true}
	func snow_remote_ready(slot:int)->bool:return bool(ready_seats.get(slot,false))
class Host extends Node3D:
	var guest:=false;var net:Peer;var players:Array=[];var level=null
	func _ready():net=Peer.new();add_child(net)
	func is_playing()->bool:return true
	func local_split_menu_mode()->bool:return false
class Seat extends RefCounted:
	var pet:Node3D;var remote:=true;var leaving:=false;var slot:=2
var checks:=0
var fails:=0
func check(v:bool,label:String)->void:
	checks+=1
	if not v:fails+=1;printerr("FAIL ",label)
func _initialize():run.call_deferred()
func run():
	var host:=Host.new();host.add_to_group("stiffles_graphics_host");root.add_child(host)
	var high:=LocalMountain.new();host.add_child(high);high.source=load("res://scripts/high_mountain.gd").new();high.make_floor()
	var site=load("res://scripts/snowy_ridge_outpost.gd").new().build(high);high.add_child(site)
	var lane=site.get_node("RidgeSnowPatrolLoop");var yard=site.get_node("RidgeSnowYard");var counter=site.get_node("RidgeHoneyCounterService")
	lane.set_physics_process(false);yard.set_process(false);counter.set_physics_process(false)
	var p=load("res://scripts/pet.gd").new();p.setup(load("res://scripts/characters.gd").of(1),"p2_");p.controlled=true;host.add_child(p)
	var pl:=Seat.new();pl.pet=p;host.players=[pl]
	p.revive(counter.counter_point()+Vector3.UP*.13)
	p.forced={"move":Vector3.ZERO}
	for j in 12:await physics_frame
	check(p.is_on_floor(),"actual remote-owned host Pet stands at real counter")
	yard._process(.3);lane._physics_process(.3)
	check(lane.active and is_instance_valid(lane.wagon_root) and is_instance_valid(yard.snowman) and yard._kids.size()==2,"remote-only seat wakes original wagon/yard/crew")
	var game=root.get_node("Game");game.restore_wallets({});game.add_gold(2,1);game.add_gold(2,2)
	var before:Vector3=p.global_position
	# Same forced edge shape as production NetCoop._input_from. Real
	# Pet physics consumes this once and stamps its host interaction time.
	p.forced={"move":Vector3.ZERO,"interact":true}
	for j in 2:await physics_frame
	check(p.power_t-p.last_interact_t<=.2 and not p.forced.has("interact"),"actual Pet consumes authoritative interaction")
	counter._physics_process(.016)
	check(counter.paid_count==1 and p.frozen and p.has_meta(counter.META) and game.gold_for(1)==2 and game.gold_for(2)==1,"actual remote bribe pays only guest wallet")
	check(p.global_position.is_equal_approx(lane.wagon_root.to_global(Vector3(.55,.8,0))),"actual remote Pet placed in original cart")
	var paid_row:Array=counter.police_network_state()
	var parked:Array=lane.police_network_state()
	var yard_row:Array=yard.police_network_state()
	var park_world:Vector3=lane.wagon_root.global_position
	for j in 120:counter._physics_process(1./60.+.0001)
	check(not p.frozen and not p.has_meta(counter.META) and p.global_position.distance_to(before)<.15,"authoritative two-second release to actual origin")
	p.forced={"move":Vector3.ZERO,"interact":true}
	host.net.ready_seats[2]=false
	for j in 2:await physics_frame
	counter._physics_process(.7)
	check(game.gold_for(2)==1 and counter.paid_count==1 and not p.frozen,"stale network action cannot pay")
	# Emulate a second native scene's replica lifecycle without running a
	# second heavyweight mountain process. Same actual render actors.
	lane._sleep();yard._sleep()
	host.guest=true
	counter.apply_police_network_state(paid_row)
	check(counter.dialogue.visible and counter.dialogue.text==paid_row[0] and not p.frozen and game.gold_for(2)==1,"guest receives dialogue only")
	lane.apply_police_network_state(parked);yard.apply_police_network_state(yard_row)
	check(lane.active and lane.wagon_root.global_position.is_equal_approx(park_world),"guest wakes actual wagon at host park")
	check(is_instance_valid(yard.snowman) and is_equal_approx(yard.snowman.progress,yard_row[1]) and yard._kids.size()==2,"guest reuses real yard actors")
	var wagon_id:int=lane.wagon_root.get_instance_id()
	var yard_id:int=yard.snowman.get_instance_id()
	lane.apply_police_network_state(parked);yard.apply_police_network_state(yard_row)
	check(wagon_id==lane.wagon_root.get_instance_id() and yard_id==yard.snowman.get_instance_id(),"repeated snapshots do not duplicate any actors")
	var old_s:float=lane.s
	var old_loops:int=lane.loops
	var old_refills:int=lane.refills
	for j in 600:lane._physics_process(1./60.);yard._process(1./60.)
	check(not lane.running and is_equal_approx(old_s,lane.s) and lane.loops==old_loops and lane.refills==old_refills,"guest cannot independently run patrol timer or refill")
	check(is_equal_approx(yard.snowman.progress,yard_row[1]),"guest yard cannot independently perform gameplay")
	lane.apply_police_network_state([true,2.4,true,0.])
	for j in 60:lane._physics_process(1./60.)
	check(lane.running and absf(lane.s-2.4)<.01 and lane.wagon_root.global_position.distance_to(lane.at(2.4))<.02,"guest tracks host's moving original cart")
	lane.apply_police_network_state([true,INF,true,0.])
	check(absf(lane.s-2.4)<.01,"invalid visual state rejected")
	counter.clear_police_network_state();lane.clear_police_network_state();yard.clear_police_network_state()
	check(not counter.dialogue.visible and not lane.active and yard.snowman==null,"departing remote visual interest releases actors")
	# Named hub Honey Patrol does not think for itself on guests either.
	host.guest=false
	var hub=load("res://scripts/props/honey_patrol.gd").new();host.add_child(hub);hub.build(host,null,null);hub.set_physics_process(false)
	host.guest=true
	hub.apply_police_network_state([6.0,"patrol"])
	check(hub.wagon.visible and hub.s==6.0,"guest original hub wagon follows host phase")
	hub.apply_police_network_state([7.0,"patrol"])
	for j in 60:hub._physics_process(1./60.)
	check(absf(hub.s-7.)<.01 and hub.phase=="patrol","guest hub smooths actual host position without advancing clock")
	var timer:float=hub.clock
	for j in 120:hub._physics_process(1./60.)
	check(hub.clock==timer and hub.loops==0,"guest named hub schedule does not double simulate")
	hub.clear_police_network_state()
	check(not hub.wagon.visible,"hub leaves remote visual interest")
	print("POLICE ACTOR QA ",checks-fails,"/",checks)
	host.queue_free();await process_frame;quit(0 if fails==0 else 1)
