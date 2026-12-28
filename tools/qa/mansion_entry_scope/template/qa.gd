extends Node
const MANOR=preload("res://scripts/scary_mansion.gd")
const STATE=preload("res://scripts/story/mansion_entry_state.gd")
const HERO=preload("res://scripts/pet.gd")
const MAIN=preload("res://fixture_main.gd")
const GROUND=preload("res://fixture_ground.gd")
const GUIDE=preload("res://scripts/rider_waite_guide_plan.gd")
class Seat extends Node:
	var slot:=1
	var pet:Node3D
	var remote:=false
	var leaving:=false
	var cam=null
	var vp=null
class Folk extends Node:
	var by_name:Dictionary={}
class AuthorityProbe extends Node:
	var mode=1
	var verified=false
	func quest_remote_owner(_slot,_p):return verified
	func snow_remote_ready(_slot):return verified
var count:=0
var failures:=0
var manor:Node3D
var m:Node3D
var entry:Node3D
var pet:Node3D
func _ready():run.call_deferred()
func check(v:bool,label:String)->void:
	count+=1
	if v:print("PASS ",label)
	else:failures+=1;push_error(label)
func frames(n:int)->void:
	for i in n:await get_tree().physics_frame
func hit_at(x:float,z1:=20.,z2:=16.):
	var a:=manor.to_global(Vector3(x,1.1,z1));var b:=manor.to_global(Vector3(x,1.1,z2))
	var r:=PhysicsRayQueryParameters3D.create(a,b,1,[pet.get_rid()])
	return manor.get_world_3d().direct_space_state.intersect_ray(r)
func live(epoch:int,kind:="charge"):
	pet.snow_ram_epoch=epoch;pet.snow_ram_kind=kind;pet.charging=.7
func run():
	Game.mansion_entry.reset()
	m=MAIN.new();m.name="Main";get_tree().root.add_child(m)
	m.level=Node3D.new();m.add_child(m.level)
	var terrain=GROUND.new();m.level.add_child(terrain)
	manor=MANOR.install(m.level,terrain)
	entry=manor.get_node_or_null("MansionEntry")
	if not is_instance_valid(entry):push_error("actual mansion entrance missing");get_tree().quit(2);return
	var seat=Seat.new();m.add_child(seat)
	pet=HERO.new();m.add_child(pet);seat.pet=pet;m.players.append(seat);Game.owners[pet]=1
	pet.position=manor.to_global(Vector3(-2.1,.02,19.15))
	await frames(4)
	check(entry.leaves.size()==6,"six real paired hinged AnimatableBody3D leaves")
	for leaf in entry.leaves:
		check(leaf is AnimatableBody3D and leaf.get_child(0) is CollisionShape3D and leaf.get_child(0).shape is BoxShape3D and leaf.get_child_count()>20,"actual textured panel and physical collider "+str(leaf.name))
	for x:float in [-12.,-.7,.7,10.4,11.2]:
		var h:Dictionary=hit_at(x)
		check(not h.is_empty() and entry.leaves.has(h.collider),"initial physical aperture closed "+str(x))
	var left=entry.leaves[0]
	check(left.central and left.side==-1. and absf(left.global_position.x-manor.global_position.x-2.1)<.03,"actual right leaf center/hinge correct")
	# Strike left-side wood panel from its authentic front landing.
	left=entry.leaves[1]
	left.get_hit(Vector3.FORWARD,1.4,pet)
	check(Game.mansion_entry.hits==0,"passive collision cannot breach")
	check(not left.accept_player_ram(pet,Vector3.FORWARD,1.4,0),"zero/non-action epoch rejected")
	live(1)
	var auth=AuthorityProbe.new();m.add_child(auth);m.net=auth;seat.remote=true
	check(not left.accept_player_ram(pet,Vector3.FORWARD,1.4,1),"unverified remote owner rejected")
	auth.verified=true
	check(entry._seat_owner(m,pet)==1,"verified host remote owner admitted")
	seat.remote=false;m.net=null
	check(not entry.leaves[2].accept_player_ram(pet,Vector3.FORWARD,1.4,1),"side door cannot shortcut central breach")
	check(not left.accept_player_ram(pet,Vector3.BACK,1.4,1),"wrong direction rejected")
	check(left.accept_player_ram(pet,Vector3.FORWARD,1.4,1),"first authenticated physical front ram")
	check(not left.accept_player_ram(pet,Vector3.FORWARD,1.4,1),"same action epoch cannot count twice")
	await frames(46)
	check(Game.mansion_entry.hits==1 and absf(rad_to_deg(left.angle)-8.)<.15,"first leaf creaks to eight degrees")
	for x:float in [-12.,-.7,.7,10.4,11.2]:
		var h:Dictionary=hit_at(x)
		check(not h.is_empty() and entry.leaves.has(h.collider),"first step leaves physical doorway blocked "+str(x))
	live(2)
	check(left.accept_player_ram(pet,Vector3.FORWARD,.9,2),"second distinct native ram")
	await frames(46)
	check(Game.mansion_entry.hits==2 and absf(rad_to_deg(left.angle)-16.)<.15,"second leaf creaks further to sixteen degrees")
	pet.position=manor.to_global(Vector3(0,.02,19.5))
	await frames(2)
	var movement=pet.move_and_collide(Vector3(0,0,-2.8))
	check(movement!=null and pet.global_position.z>manor.global_position.z+17.2,"actual player-size capsule cannot slip partially open seam")
	for shape_width:float in [.9,1.1]:
		var collider:CollisionShape3D=pet.get_child(0)
		var b:=BoxShape3D.new();b.size=Vector3(shape_width,1.1,shape_width);collider.shape=b;collider.position.y=.55
		pet.position=manor.to_global(Vector3(0,.02,19.5));await frames(2)
		check(pet.move_and_collide(Vector3(0,0,-2.8))!=null,"native Pet source-width box blocked before breach "+str(shape_width))
	pet.position=manor.to_global(Vector3(-2.1,.02,19.15));await frames(2)
	live(3)
	check(left.accept_player_ram(pet,Vector3.FORWARD,1.4,3),"third authenticated strike commits shared breach")
	await frames(100)
	check(Game.mansion_entry.broken() and entry.leaves.all(func(l):return absf(rad_to_deg(l.angle)-100.)<.15),"final physical central and side hinges swing open")
	for x:float in [-12.,0.,10.8]:
		var h:Dictionary=hit_at(x)
		check(h.is_empty() or not entry.leaves.has(h.collider),"breached leaf clears actual aperture "+str(x))
	pet.position=manor.to_global(Vector3(0,.02,19.5));await frames(2)
	var pass_move=pet.move_and_collide(Vector3(0,0,-3.7))
	check(pass_move==null and manor.to_local(pet.global_position).z<16.,"physical body traverses central open doors")
	for shape_width:float in [.9,1.1]:
		var collider:CollisionShape3D=pet.get_child(0)
		var b:=BoxShape3D.new();b.size=Vector3(shape_width,1.1,shape_width);collider.shape=b;collider.position.y=.55
		pet.position=manor.to_global(Vector3(0,.02,19.5));await frames(2)
		check(pet.move_and_collide(Vector3(0,0,-3.7))==null,"native Pet source-width box passes after breach "+str(shape_width))
	check(not left.accept_player_ram(pet,Vector3.FORWARD,1.4,4) and Game.mansion_entry.hits==3,"breach cannot duplicate")
	# Actual original four-storey geometry is mounted. Place unrendered
	# collision-only probes at exact guide positions to validate lens rays,
	# never represent these probes as the real actor or assert visual staging.
	var g1=HERO.new();m.add_child(g1);g1.position=manor.to_global(GUIDE.SPECS[0].local)
	var g2=HERO.new();m.add_child(g2);g2.position=manor.to_global(GUIDE.SPECS[1].local)
	m.folk=Folk.new();m.add_child(m.folk)
	m.folk.by_name[GUIDE.SPECS[0].name]=g1;m.folk.by_name[GUIDE.SPECS[1].name]=g2
	await frames(4)
	check(entry._guide_pair(m).is_empty(),"fixture probes cannot counterfeit authentic Doc/Marty")
	var poses:Array=entry._find_poses(pet,[g1,g2])
	check(poses.size()==4,"real assembled mansion overhead camera ray and sweep clearance")
	if poses.size()==4:
		print("CAMERA GEOMETRY POSES ",poses)
		var cam:=Camera3D.new();m.add_child(cam);cam.global_transform=poses[2];cam.fov=66.;cam.make_current()
		check(cam.is_position_in_frustum(g1.global_position+Vector3.UP*.96) and cam.is_position_in_frustum(g2.global_position+Vector3.UP*.96),"actual camera frustum contains both planned guide positions")
		cam.queue_free()
	check(entry.work.bench_points.size()==2 and entry.work.get_child_count()==2,"real independent physical instrument benches")
	var space:=manor.get_world_3d().direct_space_state
	var r:=PhysicsRayQueryParameters3D.create(manor.to_global(Vector3(0,1.,15.)),manor.to_global(Vector3(0,1.,-10.)),1,[pet.get_rid(),g1.get_rid(),g2.get_rid()])
	check(space.intersect_ray(r).is_empty(),"central route to actual Tarot position unobstructed by benches")
	var partial=STATE.new();partial.restore({"version":1,"hits":2,"intro_seen":false})
	check(partial.hits==2 and partial.strike(101,1) and partial.broken(),"saved partial breach resumes with only one distinct hit")
	check(not pet.frozen and entry._scene_token==0,"missing authentic guide cannot freeze player or fake cinematic")
	var data=Game.mansion_entry.save_state()
	var restored=STATE.new();restored.restore(data)
	check(restored.broken() and not restored.intro_seen,"breach survives save, unplayed intro remains pending")
	check(restored.finish_intro() and not restored.finish_intro(),"one-shot intro completion")
	var again=STATE.new();again.restore(restored.save_state())
	check(again.broken() and again.intro_seen,"completed entrance persists")
	var old=STATE.new();old.restore(null,STATE.inside_checkpoint(Vector3(-20.5,159.,-690.)))
	check(old.broken() and old.intro_seen,"legacy authenticated inside kettle cannot be trapped")
	var fresh=STATE.new();fresh.restore(null,false)
	check(fresh.hits==0 and not fresh.intro_seen,"ordinary legacy outside save remains closed")
	# Native guest receives host state projection only; no guest hit mutation.
	m.guest=true
	Game.mansion_entry.reset();entry.clear_remote();await frames(2)
	pet.position=manor.to_global(Vector3(-2.1,.02,19.15));live(4);await frames(2)
	check(not left.accept_player_ram(pet,Vector3.FORWARD,1.4,4) and Game.mansion_entry.hits==0,"guest cannot author breach from own collider")
	check(entry.apply_remote([2,false,[]]) and entry.remote_ready and entry.shown_hits==2,"host-projected partial gate applied")
	check(not entry.apply_remote([2,true,[]]),"malformed host state rejected")
	check(entry.apply_remote([3,true,[]]),"host-projected full breach/intro received")
	await frames(90)
	check(entry.leaves.all(func(l):return absf(rad_to_deg(l.angle)-100.)<.15),"guest physical leaves follow host authority")
	entry.clear_remote()
	check(not entry.remote_ready and entry.shown_hits==0,"guest disconnect clears projected state")
	await lan_roundtrip()
	print("MANSION ENTRY NATIVE SCOPE ",count-failures,"/",count)
	get_tree().quit(1 if failures else 0)

func lan_roundtrip():
	var host_root:=Node.new();host_root.name="HostWire";get_tree().root.add_child(host_root)
	var guest_root:=Node.new();guest_root.name="GuestWire";get_tree().root.add_child(guest_root)
	var net_script=load("res://fixture_net.gd")
	var hm=MAIN.new();host_root.add_child(hm);hm.level=m.level
	var hn=net_script.new();hn.name="Net";host_root.add_child(hn);hn.main=hm;hn.mode=hn.Mode.HOST
	var gn=net_script.new();gn.name="Net";guest_root.add_child(gn);gn.main=m;gn.mode=gn.Mode.CLIENT
	var host_api:=SceneMultiplayer.new();var guest_api:=SceneMultiplayer.new()
	get_tree().set_multiplayer(host_api,host_root.get_path());get_tree().set_multiplayer(guest_api,guest_root.get_path())
	var server:=ENetMultiplayerPeer.new();var client:=ENetMultiplayerPeer.new()
	check(server.create_server(29764,1)==OK,"real ENet host")
	host_api.multiplayer_peer=server
	check(client.create_client("127.0.0.1",29764)==OK,"real ENet guest")
	guest_api.multiplayer_peer=client
	for i in 500:
		if host_api.get_peers().size()==1:break
		await get_tree().process_frame
	check(host_api.get_peers().size()==1,"real connected ENet guest")
	if host_api.get_peers().size()==1:
		var id:int=host_api.get_peers()[0];hn.guests[id]={"slot":1}
		Game.mansion_entry.restore({"version":1,"hits":2,"intro_seen":false})
		hn._sync_mansion_entry()
		for i in 500:
			if gn._mansion_entry_revision>=0:break
			await get_tree().process_frame
		check(entry.remote_ready and entry.shown_hits==2 and gn._mansion_entry_revision>0,"actual NetCoop authority RPC partial breach")
		Game.mansion_entry.strike(100,1);Game.mansion_entry.finish_intro()
		hn._sync_mansion_entry()
		for i in 500:
			if entry.remote_seen:break
			await get_tree().process_frame
		check(entry.remote_seen and entry.shown_hits==3,"actual NetCoop authority RPC full gate and intro")
		gn._mansion_entry_state(1,[0,false,[]])
		check(entry.remote_seen and entry.shown_hits==3,"stale packet cannot relock")
		gn._clear_mansion_entry_guest()
		check(not entry.remote_ready and gn._mansion_entry_revision==-1,"actual NetCoop disconnect resets projection")
	server.close();client.close()
