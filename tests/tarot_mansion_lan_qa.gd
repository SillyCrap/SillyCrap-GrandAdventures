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
class Mountain extends Node3D:
	var source
	func land_face_y(x:float,z:float)->float:
		var lo:=Vector2(floorf(x/4.)*4.,floorf(z/4.)*4.)
		var u:=(x-lo.x)/4.;var v:=(z-lo.y)/4.
		var a:float=source.height_at(lo.x,lo.y);var b:float=source.height_at(lo.x+4.,lo.y)
		var c:float=source.height_at(lo.x,lo.y+4.);var d:float=source.height_at(lo.x+4.,lo.y+4.)
		return a+(b-a)*u+(c-a)*v if u+v<=1. else d+(c-d)*(1.-u)+(b-d)*(1.-v)
	func build()->void:
		source=load("res://scripts/high_mountain.gd").new()
		var width:=33;var depth:=50
		var values:=PackedFloat32Array()
		for z in depth:
			for x in width:values.append(source.height_at(-80.+4.*x,-760.+4.*z))
		var body:=StaticBody3D.new();body.name="NativeMansionGround"
		body.position=Vector3(-80.+float(width-1)*2.,0.,-760.+float(depth-1)*2.)
		var shape:=HeightMapShape3D.new();shape.map_width=width;shape.map_depth=depth;shape.map_data=values
		var collider:=CollisionShape3D.new();collider.shape=shape;collider.scale=Vector3(4.,1.,4.);body.add_child(collider);add_child(body)
	func _exit_tree()->void:source.free()


var host:Host
var net
var manor:Node3D
var pickup
var game
var role:String
var sync_dir:String
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	if ok:passed+=1
	else:failed+=1
	print("TAROT LAN ","PASS " if ok else "FAIL ",what)
func mark(s:String):
	var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=14.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
	return c.call()
func setup():
	host=Host.new();host.name="Main";root.add_child(host)
	host.level=World.new();host.add_child(host.level)
	var mountain:=Mountain.new();host.level.add_child(mountain);mountain.build()
	manor=load("res://scripts/scary_mansion.gd").install(host.level,mountain);pickup=manor.get_node("SporeRotAlchemistTarot")
	host.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
func place(p,local:Vector3):
	p.global_position=manor.to_global(local);p.velocity=Vector3.ZERO
func contact(boss,p,from:=Vector3.FORWARD)->bool:
	p.global_position=boss.global_position+from*4.+Vector3.UP*.01
	p.facing=-from;p._snow_ram_begin("butt");p.butt=1.2
	var collision=p.move_and_collide(-from*4.)
	if collision==null or collision.get_collider()!=boss:return false
	var before:float=boss.battle.snapshot().health
	p._hit_folk(boss,12.)
	return boss.battle.snapshot().health<before
func run():
	role=OS.get_environment("TAROT_LAN_ROLE");sync_dir=OS.get_environment("TAROT_LAN_SYNC")
	game=root.get_node("Game");game.reset();setup();await physics_frame
	if role=="host":
		var hosted:bool=net.host()
		check(hosted,"real current ENet protocol %d host"%net.PROTO)
		if not hosted:quit(1);return
		mark("server")
		var ready:bool=await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2))
		check(ready,"real remote seat authorized")
		if not ready:quit(1);return
		var p=host.player(2).pet
		var checkpoint:Vector3=manor.to_global(Vector3(0,.1,24));game.set_checkpoint(checkpoint,2)
		place(p,Vector3(0,.08,-10))
		check(await wait_for(func():return is_instance_valid(pickup.active_boss)),"host actual remote-body overlap collects first card")
		var boss=pickup.active_boss
		if not is_instance_valid(boss):quit(2);return
		check(game.tarot_for(1).is_empty() and game.tarot_for(2)==[1],"only authoritative remote seat owns #1")
		mark("spawned")
		check(await wait_for(func():return net.tarot_actor_ready(2,boss) and exists("seen")),"authentic remote visual admission ACK")
		check(await wait_for(func():return boss.emerge_left<=0. and boss.collision_layer==1),"host waits before gameplay until visible")
		mark("attack_now")
		check(await wait_for(func():return p.forced.get("action",false)),"real guest action edge arrived")
		check(contact(boss,p) and boss.battle.snapshot().health==90.,"real remote Pet physical contact reduces boss HP")
		p._hit_folk(boss,12.);check(boss.battle.snapshot().health==90.,"same remote gesture cannot repeat")
		place(p,Vector3(0,.08,-.8));boss.set_physics_process(false)
		# Drive actual authoritative live actor at bounded physics intervals.
		for i in 155:
			if p.death_active:break
			boss._physics_process(.15)
			await process_frame
		check(p.death_active and game.tarot_for(2).is_empty() and game.tarot_progression.state(2).phase=="dropped","remote real death drops card in authoritative game")
		mark("dead")
		check(await wait_for(func():return exists("drop_seen")),"guest sees own dropped card and death")
		p.death_age=10.;p._death_step(.02)
		check(p.global_position.distance_to(game.checkpoint_spawn_for(2))<.2,"actual remote Pet restored to own checkpoint")
		var old_id:int=boss.wire_id if is_instance_valid(boss) else 1
		var area:Area3D=pickup._drops[2];p.global_position=area.global_position-Vector3.UP
		check(await wait_for(func():return is_instance_valid(pickup.active_boss)),"remote real physical reclaim starts another encounter")
		boss=pickup.active_boss
		check(is_instance_valid(boss) and boss.wire_id!=old_id and boss.battle.snapshot().health==100.,"fresh identity and full health")
		check(await wait_for(func():return net.tarot_actor_ready(2,boss) and boss.emerge_left<=0.),"new identity re-ACKed")
		boss.set_physics_process(false)
		var strikes:=0;var saw_guard:=false;var saw_spores:=false
		for i in 70:
			if boss.defeated:break
			if boss.guard_age<0. and contact(boss,p):strikes+=1
			if boss.defeated:break
			place(p,Vector3(8,.07,10))
			for j in 2:
				boss._physics_process(.15)
				if boss.guard_age>=0.:saw_guard=true
				if boss.markers.any(func(m):return is_instance_valid(m) and m.get_node_or_null("LiveSporeCloud")!=null):saw_spores=true
				await create_timer(.06).timeout
		check(strikes==10 and boss.defeated and game.tarot_for(2)==[1,2] and game.tarot_for(1).is_empty(),"remote ten contacts seal exactly one #2, only rightful owner")
		check(saw_guard and saw_spores,"actual host combat guard and physical cloud")
		mark("won")
		check(await wait_for(func():return exists("reward_seen")),"guest private inventory and reward popup confirmed")
		boss._physics_process(boss.ASCENT.DURATION+.1);await physics_frame
		check(await wait_for(func():return exists("removed")),"guest reliable actor removal")
		check(await wait_for(func():return host.player(2)==null),"disconnect clears old remote seat")
		mark("rejoin_now")
		check(await wait_for(func():return host.player(2)!=null),"reconnect new peer same seat")
		check(await wait_for(func():return exists("rejoin_seen")),"reconnect syncs inventory but no repeated reward")
		p=host.player(2).pet
		p.global_position=manor.to_global(Vector3(0,.1,100))
		place(host.player(1).pet,Vector3(0,.08,-10))
		check(await wait_for(func():return is_instance_valid(pickup.active_boss)),"host-local owner can start with guest connected")
		boss=pickup.active_boss;mark("spectator_far")
		check(await wait_for(func():return exists("far_seen")),"far spectator receives no model lease")
		place(p,Vector3(8,.07,12));mark("spectator_near")
		check(await wait_for(func():return exists("near_seen")),"near spectator receives visual, no private owner health")
		p.global_position=manor.to_global(Vector3(0,.1,100));mark("spectator_out")
		check(await wait_for(func():return exists("out_seen")) and is_instance_valid(pickup.active_boss),"far spectator releases rig without ending host-local boss")
		place(host.player(1).pet,Vector3(0,.1,24));mark("done")
	else:
		check(await wait_for(func():return exists("server")),"server ready")
		# Known incompatible discovery beacons fail cleanly without attempting a false-full connection.
		net.incompatible_builds["127.0.0.1"]=Time.get_ticks_msec()
		check(not net.join("127.0.0.1") and net.status.contains("Different game build"),"known old build receives version mismatch, not full")
		net.incompatible_builds.erase("127.0.0.1")
		var joined:bool=net.join("127.0.0.1")
		check(joined,"guest joins actual current ENet protocol %d"%net.PROTO)
		if not joined:quit(1);return
		check(await wait_for(func():return net.is_guest()),"guest welcome")
		check(not is_instance_valid(net.tarot_replica()),"no distant Moldfang model at join")
		check(await wait_for(func():return exists("spawned") and is_instance_valid(net.tarot_replica()) and net.guest_tarot_cards==[1]),"guest receives actual #1 and nearby visual")
		var replica=net.tarot_replica()
		print("REPLICA ",replica.model.scene_file_path," collision ",replica.collision_layer,"/",replica.collision_mask," physics ",replica.is_physics_processing())
		check(replica.model.scene_file_path.ends_with("tarot_01_spore_rot_moldfang.gltf") and replica.collision_layer==0 and replica.collision_mask==0 and not replica.is_physics_processing(),"authentic visual-only rig, no guest collision/damage")
		var first_id:int=replica.wire_id
		mark("seen")
		check(await wait_for(func():return exists("attack_now")),"host admitted visible fight")
		Input.action_press("p1_action");await create_timer(.15).timeout;Input.action_release("p1_action")
		check(await wait_for(func():return exists("dead") and net.guest_tarot_entry.get("phase")=="dropped" and net.guest_tarot_cards.is_empty()),"guest receives physical loss and private inventory removal")
		check(await wait_for(func():return pickup._drops.has(2)),"guest sees its actual dropped card")
		check(not is_instance_valid(net.tarot_replica()) and game.tarot_for(2).is_empty(),"replica removed and guest local save stays untouched")
		mark("drop_seen")
		check(await wait_for(func():return is_instance_valid(net.tarot_replica()) and net.tarot_replica().wire_id!=first_id and net.guest_tarot_cards==[1]),"fresh remote encounter ID and private reclaimed card")
		var saw_guard:=false;var saw_spores:=false
		var cutoff:=Time.get_ticks_msec()+18000
		while not exists("won") and Time.get_ticks_msec()<cutoff:
			replica=net.tarot_replica()
			if is_instance_valid(replica):
				saw_guard=saw_guard or is_instance_valid(replica.guard_mesh)
				saw_spores=saw_spores or replica.remote_markers.values().any(func(m):return is_instance_valid(m) and m.get_node_or_null("LiveSporeCloud")!=null)
			await process_frame
		check(saw_guard and saw_spores,"guest mirrors authentic guard and smoke hazard without collision")
		check(await wait_for(func():return net.guest_tarot_cards==[1,2] and host.player(1).view.get_node_or_null("TarotRewardPopup")!=null),"genuine seat-private reward popup and ownership")
		var menu=load("res://scripts/pause_menu.gd").new();menu.main=host;menu.by_slot=1
		menu.tarot_album=load("res://scripts/tarot_inventory.gd").new()
		menu._refresh_tarot()
		check(menu.tarot_album.obtained_ids==[1,2],"actual pause inventory exposes earned cards")
		menu.tarot_album.free();menu.free()
		var journal=load("res://scripts/pause_adventure.gd").snapshot(host,1)
		check(journal.tarot.status=="Visit Medusa" and journal.tarot.detail.contains("not open yet"),"actual guest quest journal holds next battle")
		check(game.tarot_for(1).is_empty() and game.tarot_for(2).is_empty(),"guest's local save does not gain host-owned card")
		mark("reward_seen")
		check(await wait_for(func():return not is_instance_valid(net.tarot_replica())),"reliable remove clears replica");mark("removed")
		net.stop()
		# Simulate normal scene reload for the second peer without retaining popup.
		var reward=host.player(1).view.get_node_or_null("TarotRewardPopup")
		if is_instance_valid(reward):reward.queue_free()
		check(await wait_for(func():return exists("rejoin_now")),"host ready for reconnect")
		check(net.join("127.0.0.1"),"guest reconnect")
		check(await wait_for(func():return net.is_guest() and net.guest_tarot_cards==[1,2]),"existing host seat inventory resynced")
		await create_timer(.25).timeout
		check(host.player(1).view.get_node_or_null("TarotRewardPopup")==null and not net._tarot_reward_pending,"no repeated #2 popup on reconnect")
		mark("rejoin_seen")
		check(await wait_for(func():return exists("spectator_far")),"new host-owned fight starts")
		await create_timer(.2).timeout
		check(not is_instance_valid(net.tarot_replica()),"far spectator does not load boss rig");mark("far_seen")
		check(await wait_for(func():return exists("spectator_near") and is_instance_valid(net.tarot_replica())),"near spectator gets temporary visual lease")
		check(not net.tarot_replica().label.text.contains("♥") and net.guest_tarot_cards==[1,2],"spectator does not see other owner's life/ownership state");mark("near_seen")
		check(await wait_for(func():return exists("spectator_out") and not is_instance_valid(net.tarot_replica())),"leaving spectator distance releases actual rig");mark("out_seen")
		check(await wait_for(func():return exists("done")),"host complete")
	net.stop();print("TAROT LAN SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
