extends SceneTree
## Dedicated combat camera: actual two-process ENet plus original residency proof.
## Two real ENet peers with production NetCoop, director, enemy models and
## Pet damage entry; isolated surveyed flat floor instead of two full mountains.
const EAST="snow_east_approach"
var role: String
var sync_dir: String
var board
var net
var director
var checks:=0
var failed:=0
class FlatHigh:
	extends Node3D
	func land_face_y(_x:float,_z:float)->float:return 0.
class Level:
	var high:Node3D
	var campfires:Array=[]
	var mine
	func get_node_or_null(_path):return null # scoped fixture has no mansion
class Seat:
	var slot:int
	var pet:Node3D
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
class SlugModel:
	extends Node3D
	var swig:=0.
	func pose(_a,_b,_c,_d):pass
class Board:
	extends Node3D
	const HONEY_SWAP=Swap
	var net
	var stiffles
	var players:Array=[]
	var extra_pets:Array=[]
	var state:=1
	var guest:=false
	var level:=Level.new()
	var exploration_map
	var hud
	var touch
	var weather
	var folk
	var in_cutscene:=false
	func is_playing():return state==1
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
	func _layout(_b):pass
	func _refresh_menu_pause():pass
	func _flash(_s):pass
	func all_pets():return players.map(func(s):return s.pet)+extra_pets
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func free_slot():
		for slot in range(1,6):
			if player(slot)==null:return slot
		return -1
	func make_pet(n:String,at:Vector3):
		var p=load("res://scripts/pet.gd").new()
		p.char_name=n;p.who="stiffles";p.kit="goat";p.controlled=true
		p.model_root=Node3D.new();p.add_child(p.model_root)
		p.model=SlugModel.new();p.model_root.add_child(p.model)
		p.col=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.55,1.,.65)
		p.col.shape=box;p.col.position.y=.5;p.add_child(p.col)
		add_child(p);p.global_position=at;p.set_physics_process(false)
		return p
	func join(slot:int,device:=0):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300
		s.pet=make_pet("Stiffles" if slot==1 else "Larry",Vector3(100.,.025,-276.))
		s.pet.prefix="p%d_"%slot;s.cam=Cam.new()
		add_child(s.view);add_child(s.tag);players.append(s)
		if slot==1:stiffles=s.pet
		return s
	func leave(s):
		players.erase(s);s.pet.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(n,Vector3(100.,.025,-276.));p.puppet=true;extra_pets.append(p);return p
	func become_guest(n):
		guest=true;player(1).pet.char_name=n;player(1).pet.puppet=true
	func stop_being_guest():guest=false
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:failed+=1;push_error("FAIL "+what)
	else:print("PASS "+what)
func mark(s:String):
	var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:
		await process_frame
	return c.call()
func make_board():
	board=Board.new();board.name="Main";root.add_child(board)
	var high:=FlatHigh.new();board.add_child(high);board.level.high=high
	var land:=Node3D.new();land.name="Land";high.add_child(land)
	var ground:=StaticBody3D.new();ground.name="Ground";var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(80.,2.,110.);shape.shape=box;ground.add_child(shape)
	ground.position=Vector3(100.,-1.,-275.);land.add_child(ground)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
	director=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,317,true);board.add_child(director)
	director.set_physics_process(false)
func create_pack():
	var group:Dictionary=director.zones[EAST]
	group.stretch={"bounds":Rect2(83.,-286.,35.,23.),"center":Vector2(100.,-276.),"axis":Vector2(60.,-28.)}
	group.active=true;group.max_players=2
	var seat=board.player(2)
	var p=seat.pet if seat else null
	var at:Vector3=p.global_position if p else Vector3(100.,.025,-276.)
	group.occupants={2:p} if p else {};group.health={2:3} if p else {}
	var script=load("res://scripts/snow_enemy.gd")
	var eye=script.new().build(director,EAST,at+Vector3(1.1,0.,0.),false,2)
	var commander=script.new().build(director,EAST,at+Vector3(-1.5,0.,0.),true,2)
	director.add_child(eye,true);director.add_child(commander,true);group.pack=[eye,commander]
	return group.pack
func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	root.get_node("Game").reset()
	make_board();await physics_frame
	if role=="host":
		check(net.host(),"real host binds ENet");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"guest joins authoritative seat")
		var p=board.player(2).pet
		board.player(1).pet.global_position=Vector3(94.,.025,-279.)
		check(await wait_for(func():return net.snow_remote_ready(2)),"host recognizes fresh remote input")
		var pack=create_pack();var eye=pack[0];var cmd=pack[1]
		eye.set_physics_process(false);cmd.set_physics_process(false)
		mark("spawned")
		check(not director.accept_enemy_strike(eye,p,Vector3.LEFT,.7),"host emergence never damages")
		check(await wait_for(func():return net.snow_actor_ready(2,eye) and net.snow_actor_ready(2,cmd)),"guest ACKs both real visual actors")
		# Pose changes from native attacks, replicated with monotonic stamps.
		for a in pack:a.emerge_left=0.;a.mesh_root.position.y=0.;a._play("idle")
		eye._begin_roll(Vector3.LEFT);eye.clock=eye.roll_started+eye.ROLL_WINDUP+.25;eye._roll_visual()
		cmd._begin_staff_swing(Vector3.RIGHT)
		mark("attack")
		check(await wait_for(func():return exists("attackseen")),"guest receives roll and staff attack visuals")
		# Host-held member ledger is the only source of guest focus admission.
		check(await wait_for(func():return exists("focus_seen")),"guest receives seat-private camera membership")
		var group:Dictionary=director.zones[EAST]
		group.occupants.erase(2);mark("focus_revoked")
		check(await wait_for(func():return exists("focus_revoked_seen")),"revoking membership does not destroy the visual actors")
		group.occupants[2]=p;mark("focus_restored")
		check(await wait_for(func():return exists("focus_restored_seen")),"re-enrolled actual guest receives new camera membership")
		# Original charge contact helper, exact victim/attacker, real host RPC.
		var source=board.player(1).pet
		source.global_position=p.global_position+Vector3(1.,0,0)
		source.facing=Vector3.LEFT
		var prior:int=p.combat_contact_serial
		source._charge_hit(p,9.)
		check(p.combat_contact_serial==prior+1 and p.combat_aggressor()==source,"actual host-contact victim records exact player")
		mark("pvp_contact")
		check(await wait_for(func():return exists("pvp_contact_seen")),"authenticated private guest receives actual attacker focus event")
		source.global_position=Vector3(94.,.025,-279.)
		eye.mesh_root.position=Vector3.ZERO;eye.rotation=Vector3.ZERO
		eye.global_position=p.global_position+Vector3(1.0,0.,0.)
		await physics_frame
		check(director.accept_enemy_strike(eye,p,Vector3.LEFT,.7),"host accepts actual occupied remote seat strike")
		check(director.remaining_hits(EAST,2)==2,"remote seat loses one authoritative hit")
		check(not director.accept_enemy_strike(eye,p,Vector3.LEFT,.7),"host hit cooldown prevents repeat")
		mark("ramready")
		check(await wait_for(func():return p.forced.get("action",false) and p.forced.get("signature_held",false)),"guest X edge plus held Dodge reaches authoritative Pet")
		# Scope the actual Pet contact dispatch, then reject repeat epoch.
		p.facing=Vector3.RIGHT;p._snow_ram_begin("charge");p.charging=1.
		var old:int=eye.life;p._hit_folk(eye,12.)
		check(eye.life==old-1,"remote host-side deliberate contact removes one enemy HP")
		p._hit_folk(eye,12.)
		check(eye.life==old-1,"same remote gesture does not double hit")
		mark("hit")
		check(await wait_for(func():return exists("hitseen")),"guest sees synchronized hit and life")
		# Real guest is the only participating seat and crosses the old
		# narrow boundary in normal metre-sized backsteps.
		var saved_at:Vector3=p.global_position
		var p1=board.player(1).pet
		p1.global_position=Vector3(300.,.025,-260.)
		var edge:float=director.zones[EAST].stretch.bounds.end.x
		var ids:Array=pack.map(func(a):return a.get_instance_id())
		for x in range(int(saved_at.x),int(edge)+20):
			p.global_position=Vector3(float(x),.025,saved_at.z)
			await physics_frame
			director._physics_process(1./60.)
		check(p.global_position.x>edge+14. and director.zones[EAST].active and director.zones[EAST].occupants.has(2),"actual guest backs >14m beyond old rectangle while same pack stays active")
		check(director.pack_for(EAST).map(func(a):return a.get_instance_id())==ids and eye.life==old-1 and director.remaining_hits(EAST,2)==2,"same pack, enemy damage and per-seat injuries persist through backing")
		check(director.closest_target(EAST,eye.global_position)==p,"enemy can acquire retreating guest beyond old rectangle")
		# Native physical chase across the former edge remains admitted
		# only on the actual host floor, not an arbitrary collider.
		eye.global_position=Vector3(edge-.15,.025,saved_at.z)
		cmd.global_position=Vector3(edge-3.,.025,saved_at.z+2.)
		await physics_frame
		check(director.safe_movement(eye,Vector3.RIGHT),"actual supported pursuit crosses previous edge")
		mark("shoulder")
		check(await wait_for(func():return exists("shoulderseen")) and net.snow_actor_ready(2,eye),"guest retains same acknowledged native rig on combat shoulder")
		p.global_position=saved_at
		p1.global_position=Vector3(94.,.025,-279.)
		eye.global_position=p.global_position+Vector3(1.,0.,0.)
		cmd.global_position=p.global_position+Vector3(-1.5,0.,0.)
		await physics_frame
		director._physics_process(1./60.)
		# Lease test keeps host actor identities and damage, while the guest
		# passes out of range and re-enters; only its local visual is recycled.
		var at_before:Vector3=p.global_position
		p.global_position+=Vector3(150.,0.,0.)
		mark("outlease")
		check(await wait_for(func():return exists("leasereleased")) and not net.snow_actor_ready(2,eye),"far remote interest releases its model and ACK")
		p.global_position=at_before
		mark("inlease")
		check(await wait_for(func():return net.snow_actor_ready(2,eye) and exists("leaseback")),"reentry re-admits same actor identity and requires a fresh ACK")
		# Clear through remaining genuine director-validated inputs.
		for a in pack:
			a.global_position=p.global_position+Vector3(1.,0.,0.)
			await physics_frame
			for i in range(5):
				if a.life<=0:break
				p._snow_ram_begin("charge");p.charging=1.;p._hit_folk(a,12.)
		check(not root.get_node("Game").snow_zone_ready(EAST),"host records completed clear only after both deaths")
		mark("clear")
		check(await wait_for(func():return exists("clearseen")),"guest sees both defeated actors")
		# Re-enable native physics after the test-controlled attack timing.
		# The original fall now resolves against actual host land.
		for a in pack:a.set_physics_process(true)
		check(await wait_for(func():return get_nodes_in_group("snow_defeat_splat").size()==2),"host both defeated rigs splat on actual ground")
		var effects=get_nodes_in_group("snow_defeat_splat")
		check(effects.all(func(e):return absf(e.global_position.y-.014)<.05 and e.ground_normal.y>.95 and e.find_children("*","CollisionShape3D",true,false).is_empty()),"grounded transform and no gameplay collision")
		check(await wait_for(func():return exists("splatseen")),"actual LAN guest sees two snow piles independent of actor lifetime")
		check(await wait_for(func():return exists("removed")),"guest reliable remove clears both replicas")
		# Reconnect while existing pack is present.
		check(await wait_for(func():return board.player(2)==null),"disconnect removed authoritative guest seat")
		var next=create_pack()
		for a in next:a.set_physics_process(false)
		mark("late_active")
		check(await wait_for(func():return board.player(2)!=null),"late rejoin established again")
		check(await wait_for(func():return net.snow_actor_ready(2,next[0])),"late rejoin reconstructs actor state")
		check(await wait_for(func():return get_nodes_in_group("snow_defeat_splat").is_empty()),"host snow residue lifetime bounded")
		next[0].begin_retreat(0.);next[0]._physics_process(.25);mark("retreat")
		check(await wait_for(func():return exists("retreatseen")),"guest sees burrow retreat phase")
		for a in next:a.queue_free()
		check(get_nodes_in_group("snow_defeat_splat").is_empty(),"retreat has no defeat snow residue")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"server ready")
		board.remove_child(director) # emulate title guest whose world is still constructing
		check(net.join("127.0.0.1"),"connect via real loopback")
		check(await wait_for(func():return net.is_guest()),"welcome completed")
		check(await wait_for(func():return exists("spawned")),"host spawned while local director absent")
		await create_timer(1.3).timeout
		board.add_child(director);director.set_physics_process(false)
		check(await wait_for(func():return net._snow_replicas.size()==2),"reliable admission retry constructs two genuine guest replicas")
		var actors:Array=net._snow_replicas.values()
		check(actors.all(func(a):return a.network_replica and a.collision_layer==0 and a.collision_mask==0 and a.emerge_left>0.),"guest emergence has zero gameplay collision")
		check(await wait_for(func():return exists("attack") and actors.any(func(a):return a.commander and a.anim.assigned_animation=="attack") and actors.any(func(a):return not a.commander and absf(a.mesh_root.rotation.x)>.2)),"guest sees authored staff clip and rolling transform")
		mark("attackseen")
		check(await wait_for(func():return actors.all(func(a):return a.combat_camera_member)),"authentic actor packets authorize focus only for enrolled guest")
		mark("focus_seen")
		check(await wait_for(func():return exists("focus_revoked") and actors.all(func(a):return not a.combat_camera_member)),"host membership revoke clears focus while visual lease stays")
		mark("focus_revoked_seen")
		check(await wait_for(func():return exists("focus_restored") and actors.all(func(a):return a.combat_camera_member)),"fresh member packet restores guest camera interest")
		mark("focus_restored_seen")
		check(await wait_for(func():return exists("pvp_contact") and is_instance_valid(board.player(1).pet.combat_aggressor())),"real authenticated RPC delivers guest incoming attacker")
		var attacker=board.player(1).pet.combat_aggressor()
		check(attacker.char_name=="Stiffles" and attacker.puppet and board.player(1).pet.combat_contact_serial==1,"guest receives exact other player and no fabricated hits")
		mark("pvp_contact_seen")
		check(await wait_for(func():return exists("ramready")),"host awaited remote action")
		Input.action_press("p1_signature");await create_timer(.12).timeout;Input.action_press("p1_action");await process_frame;await process_frame;Input.action_release("p1_action")
		check(await wait_for(func():return exists("hit") and actors.any(func(a):return a.life==2 and a.anim.assigned_animation=="hit")),"guest sees real damage and stagger clip")
		mark("hitseen");Input.action_release("p1_signature")
		var actor_ids:Array=net._snow_replicas.keys()
		var previous_instance_ids:Array=actors.map(func(a):return a.get_instance_id())
		check(await wait_for(func():return exists("shoulder")),"host crossed former encounter edge")
		check(actor_ids.all(func(id):return net._snow_replicas.has(id)) and net._snow_replicas.values().all(func(a):return previous_instance_ids.has(a.get_instance_id())),"same guest models not recreated during combat backsteps")
		mark("shoulderseen")
		check(await wait_for(func():return exists("outlease") and net._snow_replicas.is_empty()),"far peer actually releases both native rigs")
		mark("leasereleased")
		check(await wait_for(func():return exists("inlease") and net._snow_replicas.size()==2),"near peer reloads both native rigs")
		actors=net._snow_replicas.values()
		check(actor_ids.all(func(id):return net._snow_replicas.has(id)) and actors.all(func(a):return not previous_instance_ids.has(a.get_instance_id())) and actors.any(func(a):return a.life==2),"stable actor ids and life retained across new client visual instances")
		mark("leaseback")
		check(await wait_for(func():return exists("clear") and actors.all(func(a):return a.life==0 and a.anim.assigned_animation=="defeated")),"guest sees actual clear defeat clips")
		mark("clearseen")
		check(await wait_for(func():return get_nodes_in_group("snow_defeat_splat").size()==2),"guest accepts one snow residue per actual defeated enemy")
		var effects=get_nodes_in_group("snow_defeat_splat")
		check(effects.all(func(e):return absf(e.global_position.y-.014)<.05 and e.ground_normal.y>.95 and e.find_children("*","CollisionShape3D",true,false).is_empty()),"guest receives host exact ground point, harmless VFX")
		mark("splatseen")
		check(await wait_for(func():return net._snow_replicas.is_empty()),"removed replicas do not linger")
		check(get_nodes_in_group("snow_defeat_splat").size()==2,"guest residue outlives removed actor rigs")
		check(await wait_for(func():return get_nodes_in_group("snow_defeat_splat").is_empty()),"guest snow residue lifetime bounded")
		mark("removed");net.stop()
		check(await wait_for(func():return exists("late_active")),"existing host pack survives until late join")
		check(net.join("127.0.0.1"),"rejoin after clean stop")
		check(await wait_for(func():return net._snow_replicas.size()==2),"late join gets fresh actor ids")
		check(await wait_for(func():return exists("retreat") and net._snow_replicas.values().any(func(a):return a.burrow_left>0.)),"retreat visible in guest")
		mark("retreatseen")
		check(get_nodes_in_group("snow_defeat_splat").is_empty(),"guest retreat never splats")
		check(await wait_for(func():return exists("done") and net._snow_replicas.is_empty()),"retreated actors removed")
	print("SNOW DEFEAT SPLAT LAN QA ",role," ",checks-failed,"/",checks)
	net.stop()
	quit(0 if failed==0 else 1)
