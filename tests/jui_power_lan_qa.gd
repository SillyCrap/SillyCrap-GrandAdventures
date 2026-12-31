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
	print("JUI LAN ","PASS " if ok else "FAIL ",what)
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
	# Current Lantern Pass authored grove points extend more than 4m
	# east of approach; the old 12m shifted fixture stopped short of the
	# two real bush positions. Supply the complete native test shelf.
	floor_at(row[1],Vector3(20,1,20))
	grove=load("res://scripts/props/jui_jui.gd").new();grove.name="JuiGrove";host.level.add_child(grove);host.level.jui=grove
	grove.regions[row[0]]={"legacy":false,"center":row[1],"approach":row[1],"spec":row[2],"berry_at":row[3],"guard":row[4],"points":[],"bodies":[],"landed":false,"visual":false,"retry":0.0,"wind":Vector3.ZERO,"berry":null,"berry_state":{}}
	host.folk=load("res://scripts/folk.gd").new();host.folk.main=host
	hermit=load("res://scripts/npc.gd").new().setup({"name":"Ja-Wu","role":"herder","model":"jui_herder","height":1.15,"at":row[4],"voice":"ram","pitch":1.35,"speed":1.5,"roam":2.0,"stream_visual":true},host.folk)
	host.add_child(hermit);hermit.ensure_visual();hermit.set_physics_process(false)
	host.folk.all.append(hermit);host.folk.by_name["Ja-Wu"]=hermit
	hermit.extra["grove"]=grove;hermit.extra["grove_region"]=row[0]
	host.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net;host.add_child(net)
	grove.activate(host)
	if role=="guest":
		# Real obsolete initial guest area exists before welcome; it must
		# be hidden, purged, and unable to grant client-local powers.
		var obsolete=load("res://scripts/props/power_up.gd").new().build(row[3],host,"giant")
		host.add_child(obsolete);host.powerups.append(obsolete)
func view_berry(key:String):
	return net._jui_view._replicas.get(key) if net._jui_view!=null else null
func run():
	role=OS.get_environment("JUI_LAN_ROLE");sync_dir=OS.get_environment("JUI_LAN_SYNC")
	root.get_node("Game").reset();setup();await physics_frame;await physics_frame
	var id:String=row[0];var key:="grove:"+id
	var g:Dictionary=grove.regions[id]
	if role=="host":
		check(net.host(),"actual ENet host");mark("ready")
		var joined:bool=await wait_for(func():return host.player(2)!=null and net.snow_remote_ready(2))
		check(joined,"authenticated remote join")
		if not joined:quit(2);return
		var p=host.player(2).pet
		p.revive(row[1]+Vector3.UP*.1);p.set_physics_process(true)
		check(await wait_for(func():return g.visual and is_instance_valid(g.berry)),"remote-only seat native floor survey mounts original two bushes and berry")
		if not is_instance_valid(g.berry):quit(3);return
		var berry=g.berry
		# Wait for guest's real imported grove to finish loading before
		# starting this short presentation event; do not change travel time.
		mark("mounted")
		if not await wait_for(func():return exists("saw_mount")):print("JUI LAN FAIL guest failed initial native mount");quit(4);return
		# Start the actual host wind drop; no direct guest collect message.
		berry.blow_in();mark("falling")
		check(await wait_for(func():return exists("saw_fall")),"guest sees real tumbling berry mid-flight")
		check(await wait_for(func():return berry.falling<0. and berry.visible),"actual host berry lands")
		berry.drop_here(g.berry_at,"giant")
		mark("landed")
		check(await wait_for(func():return exists("saw_landed")),"guest sees landed original kind")
		p.global_position=g.berry_at+Vector3.UP*.1;p.velocity=Vector3.ZERO
		check(await wait_for(func():return berry.taken==1 and p.power=="giant"),"remote actual Pet collision consumes and grants giant")
		check(not berry.visible and berry.taken==1 and p.power_scale==powers.GIANT and host.stiffles.power=="", "one host grant to correct seat")
		mark("picked")
		check(await wait_for(func():return exists("saw_pick")),"guest sees disappearance and same giant scale")
		# Advance genuine host respawn time, preserving selected origin.
		powers.end(p);p.global_position=g.approach+Vector3.UP*.1;p.velocity=Vector3.ZERO
		berry.t=berry.gone_until+.01;berry._process(.01)
		check(berry.falling>=0. and berry.taken==1,"ordinary respawn begins once")
		mark("respawn")
		check(await wait_for(func():return exists("saw_respawn")),"guest sees same identity reappear on wind")
		# Host exact existing Ja-Wu, native guard and actual ragdoll.
		berry.visible=false;berry.monitoring=false;berry.falling=-1.;berry.gone_until=berry.t+25.
		p.global_position=g.berry_at+Vector3.UP*.1
		hermit.global_position=g.guard+Vector3.UP*.03
		hermit.set_physics_process(true)
		check(await wait_for(func():return hermit.whacks>0 and p.rig.ragdolling),"real guarded Ja-Wu whacks remote native Pet")
		mark("whacked")
		check(await wait_for(func():return exists("saw_whack")),"guest sees host whack without local authority")
		# Remove remote visual interest and ensure actual host leases drop.
		hermit.set_physics_process(false);p.set_physics_process(false);p.global_position=Vector3(200,69,-450)
		check(await wait_for(func():return not g.visual and not is_instance_valid(g.berry)),"actual original grove lease releases when both seats leave")
		mark("depart")
		check(await wait_for(func():return exists("saw_depart")),"guest clears bush and berry visual leases")
		# Fixed regional source cannot initially resolve without real floor;
		# add actual supported shelf, install once with original fixed icon.
		var fixed:Array=regional.SITES[9]
		check(not regional._install_one(host,host.get_world_3d().direct_space_state,fixed),"cold fixed shelf not guessed")
		await regional.install(host)
		check(host.has_node("RegionalBerrySiteRetry") and not host.has_node("RegionalBerry"+fixed[0]),"real missing-site scheduler retained cold source")
		floor_at(fixed[2],Vector3(16,1,16));await physics_frame;await physics_frame
		p.global_position=fixed[2]+Vector3(0,0,4.)
		check(await wait_for(func():return host.has_node("RegionalBerry"+fixed[0]),8.),"fixed berry real nearby retry installs on native floor")
		var pu=host.get_node("RegionalBerry"+fixed[0])
		check(regional._install_one(host,host.get_world_3d().direct_space_state,fixed) and host.powerups.count(pu)==1,"retry cannot duplicate original fixed identity")
		p.revive(pu.spot+Vector3(0,0,2.2));p.set_physics_process(true);powers.end(p);mark("fixed")
		check(await wait_for(func():return exists("saw_fixed")),"guest sees actual fixed gloves icon")
		p.global_position=pu.spot+Vector3.UP*.1
		check(await wait_for(func():return p.power=="gloves" and pu.taken==1),"host fixed pickup actual remote body grants gloves")
		mark("fixed_picked")
		check(await wait_for(func():return exists("saw_fixed_pick")),"guest sees fixed disappearance and actual gloves")
		mark("done")
	else:
		check(await wait_for(func():return exists("ready")),"host ready")
		check(net.join("127.0.0.1"),"actual ENet join")
		check(await wait_for(func():return net.is_guest() and exists("mounted")),"guest welcome")
		if not await wait_for(func():return g.visual and g.bodies.size()==2 and is_instance_valid(view_berry(key))):print("JUI LAN FAIL initial grove admission");quit(4);return
		mark("saw_mount")
		check(await wait_for(func():return exists("falling") and g.visual and g.bodies.size()==2 and is_instance_valid(view_berry(key)) and view_berry(key)._lan_falling),"authentic host bush layout and moving berry")
		var b=view_berry(key)
		check(is_instance_valid(b) and b.lan_replica and not b.monitoring and b.collision_layer==0 and b.find_children("*","CollisionShape3D",true,false).is_empty() and host.powerups.is_empty(),"only visual replica, stale original area purged")
		check(g.bodies.all(func(x):return x.has_node("JuiBushArt") and x.collision_layer==0),"exact original art without guest regional collision")
		mark("saw_fall")
		check(await wait_for(func():return exists("landed") and is_instance_valid(view_berry(key)) and not view_berry(key)._lan_falling and view_berry(key).kind=="giant"),"guest shows authentic land/kind")
		mark("saw_landed")
		check(await wait_for(func():return exists("picked") and not is_instance_valid(view_berry(key)) and host.player(1).pet.power=="giant"),"host consumption removes guest berry and projects giant")
		var p=host.player(1).pet
		check(p.power_scale==powers.GIANT and is_equal_approx(p.model_root.scale.y,powers.GIANT),"giant only visual scale follows existing host kind")
		mark("saw_pick")
		check(await wait_for(func():return exists("respawn") and is_instance_valid(view_berry(key)) and view_berry(key)._lan_falling),"guest sees same site reappear, no duplicate")
		mark("saw_respawn")
		check(await wait_for(func():return exists("whacked") and host.reactions>0),"guest receives real Ja-Wu whack cosmetic event")
		check(is_instance_valid(hermit.extra.get("stick_node")) and hermit.puppet,"single real Ja-Wu puppet has original stick, no local whack")
		mark("saw_whack")
		check(await wait_for(func():return exists("depart") and not g.visual and g.bodies.is_empty() and not is_instance_valid(view_berry(key))),"guest offscreen region and berry hidden/freed")
		mark("saw_depart")
		var fixed_key:="fixed:RegionalBerry"+String(regional.SITES[9][0])
		check(await wait_for(func():return exists("fixed") and is_instance_valid(view_berry(fixed_key)) and view_berry(fixed_key).icon.visible),"authentic fixed item icon appears from host")
		mark("saw_fixed")
		check(await wait_for(func():return exists("fixed_picked") and not is_instance_valid(view_berry(fixed_key)) and p.power=="gloves"),"actual fixed pickup removes replica and projects correct power")
		mark("saw_fixed_pick")
		check(await wait_for(func():return exists("done")),"host finishes")
	net.stop();host.folk.free();host.queue_free();await process_frame
	print("JUI LAN RESULT ",role," ",passed," passed ",failed," failed")
	quit(0 if failed==0 else 1)
