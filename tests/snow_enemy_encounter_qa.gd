extends SceneTree
var DIRECTOR: Script
var PET: Script
const EAST := "snow_east_approach"
const WEST := "snow_west_approach"
var pass_count := 0
var failed := 0
class DummyNet:
	extends RefCounted
	var mode := 0
class DummyLevel:
	extends RefCounted
	var high: Node3D
	var campfires: Array = []
class DummySeat:
	extends RefCounted
	var slot := 1
	var pet: Node3D
	var remote := false
	var leaving := false
class DummyMain:
	extends Node3D
	var state := 1
	var guest := false
	var net := DummyNet.new()
	var level := DummyLevel.new()
	var players: Array = []
	var exploration_map
	func is_playing():return state==1
	func player(slot):
		for e in players:
			if e.slot==slot:return e
		return null
class FlatHigh:
	extends Node3D
	func land_face_y(_x:float,_z:float)->float:return 0.0
class SlugModel:
	extends Node3D
	var swig := 0.0
	func pose(_a,_b,_c,_d):pass

func check(ok: bool, label: String) -> void:
	if ok: pass_count += 1
	else: failed += 1
	print(("PASS " if ok else "FAIL ")+label)

func _initialize() -> void:
	run.call_deferred()

func seat(main,slot: int, at: Vector3) -> Node3D:
	var pet: Node3D = PET.new()
	pet.prefix="p%d_"%slot
	pet.model_root=Node3D.new()
	pet.add_child(pet.model_root)
	pet.model=SlugModel.new()
	pet.model_root.add_child(pet.model)
	pet.col=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(.55,1.0,.65)
	pet.col.shape=box;pet.col.position.y=.5
	pet.add_child(pet.col)
	pet.position=at
	main.add_child(pet)
	pet.set_physics_process(false)
	var s:=DummySeat.new()
	s.slot=slot;s.pet=pet
	main.players.append(s)
	return pet

func step(d, p: Node3D, at: Vector3) -> void:
	p.global_position=at
	await physics_frame
	d._physics_process(1.0/60.0)

func enter(d,p: Node3D) -> void:
	var data:Dictionary=d.selected_stretch(EAST)
	if data.is_empty():
		await outside(d,p)
		data=d.selected_stretch(EAST)
	if data.is_empty():return
	var axis:Vector2=data.axis.normalized()
	var edge:Vector2=d._axis_edge(data,-1.)
	for j in range(9):
		var at:=edge+axis*(-2.+.55*j)
		await step(d,p,Vector3(at.x,.025,at.y))
	await physics_frame

func outside(d,p: Node3D) -> void:
	await step(d,p,Vector3(1000.,.025,1000.))
	if d.zones.values().any(func(g):return g.active):
		for i in 14:d._physics_process(.1)

func staging(d)->Vector3:
	var data:Dictionary=d.selected_stretch(EAST)
	var edge:Vector2=d._axis_edge(data,-1.)
	var at:Vector2=edge+data.axis.normalized()*1.0
	return Vector3(at.x,.025,at.y)

func pause_actors(d) -> void:
	for a in d.pack_for(EAST):a.set_physics_process(false)

# This fixture freezes Pet simulation during controlled contact placement.
# Lethal damage now enters the production timed death lifecycle, instead of
# teleporting on the same call. Run its real physics ticks until the single
# respawn signal, then stop fixture movement again before the next probe.
func await_checkpoint_return(d, pet: Node3D, respawns: Array, index: int) -> bool:
	if not pet.death_active or respawns[index]!=0:return false
	pet.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
	pet.set_physics_process(true)
	for i in 180:
		await physics_frame
		d._physics_process(1./60.)
		if respawns[index]>0:
			pet.set_physics_process(false)
			return not pet.death_active and respawns[index]==1
	pet.set_physics_process(false)
	return false

func place_for_ram(p: Node3D,a: Node3D) -> void:
	p.global_position=a.global_position+Vector3(.85,0,0)
	p.facing=Vector3.LEFT
	await physics_frame

func strike(p: Node3D,a: Node3D,kind := "charge") -> void:
	await place_for_ram(p,a)
	p._snow_ram_begin(kind)
	p.charging=1.0 if kind=="charge" else 0.0
	p.butt=.3 if kind=="butt" else 0.0
	p.scooting=kind=="scoot"
	p.glide=1.0 if kind=="glide" else 0.0
	p._hit_folk(a,8.)

# Real slide-collision contact using the production Pet deliberate-input
# path. This does not synthesize get_hit damage. Scope actors are stationary
# for the roster/gesture table, while baked pursuit is a separate native test.
func real_charge(p: Node3D,a: Node3D) -> bool:
	var was:int=a.life
	var away:=Vector3(1,0,0)
	p.global_position=a.global_position+away*1.55
	p.facing=-away
	p.who="stiffles";p.kit="goat";p.power=""
	p.charging=0.0;p.butt=0.0;p.winding=false;p.scooting=false;p.glide=0.0
	await physics_frame
	p._moves({"action":true,"action_held":true},true,1./60.)
	p._moves({"action":false,"action_held":false},false,.38)
	if p.snow_ram_kind!="charge" or p.charging<=0.0:return false
	for frame_i in 10:
		await physics_frame
		p.velocity=p.facing*12.0+Vector3.DOWN*.1
		p.move_and_slide()
		for j in p.get_slide_collision_count():
			if p.get_slide_collision(j).get_collider()==a:p._hit_folk(a,12.)
		if a.life<was:return true
	return false

func casey_contact(p: Node3D,a: Node3D) -> bool:
	# Actual swept bottle contact. The authentic Booze arc provides a point
	# and Pet._casey_strike runs its real native intersection/LOS checks.
	p.who="casey";p.kit="goat";p.facing=Vector3.LEFT
	p.global_position=a.global_position+Vector3(1.6,0,0)
	p._casey_bottle=load("res://scripts/props/booze.gd").new().build(p)
	p._casey_bottle.scripted=true;p._casey_bottle.saddle_mount=true
	p.add_child(p._casey_bottle)
	p._casey_bottle.begin_strike(p.facing)
	p._snow_ram_begin("bottle");p._casey_arc=.30;p._casey_contacts.clear()
	var at:Vector3=p._casey_bottle.strike_point(.48)
	a.global_position=Vector3(at.x,p.global_position.y,at.z)
	await physics_frame
	var old:int=a.life
	p._casey_strike(at)
	var accepted:bool=a.life==old-1
	p._casey_strike(at)
	accepted=accepted and a.life==old-1
	p._casey_bottle.queue_free();p._casey_bottle=null;p._casey_arc=-1.
	p.who="stiffles"
	return accepted

# Native movement over an isolated graded strip connecting the *actual*
# geographic town anchors. This is an integration contract test, not proof
# the full assembled mountain's intervening road is physically traversable.
func travel_floor(parent:Node3D,a:Vector3,b:Vector3)->Node3D:
	var body:=StaticBody3D.new()
	var basis:=Basis.looking_at((b-a).normalized(),Vector3.UP)
	body.transform=Transform3D(basis,(a+b)*.5-basis.y*.20)
	var cs:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(7.,.4,a.distance_to(b)+5.)
	cs.shape=box;body.add_child(cs);parent.add_child(body)
	return body

func travel_to(d,p:Node3D,target:Vector3)->bool:
	for tick in range(2400):
		var delta:Vector3=(target-p.global_position).slide(Vector3.UP)
		p.forced={"move":delta.normalized() if delta.length()>.4 else Vector3.ZERO,"action":false,"action_held":false,"sprint":true}
		await physics_frame
		d._physics_process(1./60.)
		if delta.length()<.4:
			for j in 84:
				p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
				await physics_frame;d._physics_process(1./60.)
			return true
	return false

func travel_gate(main,d,p,game)->void:
	var map=load("res://scripts/exploration_map.gd").new()
	main.exploration_map=map
	var a:=Vector3(0.,0.,3.)
	var b:=Vector3(-120.,-31.5,-82.)
	var c:=Vector3(-177.,-32.,-90.)
	var one:=travel_floor(main,a,b)
	var two:=travel_floor(main,b,c)
	p.who="stiffles";p.kit="goat";p.scooting=false;p.charging=0.;p.butt=0.;p.glide=0.
	p.global_position=a+Vector3.UP*.1
	p.velocity=Vector3.ZERO;p.set_physics_process(true)
	p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
	for j in 85:
		await physics_frame;d._physics_process(1./60.)
	check(not game.snow_zone_ready(EAST),"clear persists while dwelling in first actual town catchment")
	check(await travel_to(d,p,b),"actual Pet moves continuously to second geographic town")
	check(int(game.snow_encounters.save_state().get(EAST,0))==1,"one distinct town arrival leaves one travel")
	check(await travel_to(d,p,c),"actual Pet moves continuously to third geographic town")
	check(game.snow_zone_ready(EAST),"second distinct arrival rearms previous clear")
	p.set_physics_process(false);p.velocity=Vector3.ZERO
	main.exploration_map=null
	one.queue_free();two.queue_free()
	await outside(d,p);await enter(d,p)
	check(d.pack_for(EAST).size()==3,"rearmed zone spawns only on next actual fresh entry")
	await outside(d,p)
	check(d.pack_for(EAST).is_empty() and game.snow_zone_ready(EAST),"retreat reset after rearm does not award clear")
	await enter(d,p)
	check(d.pack_for(EAST).size()==3,"later entry remains available after retreat")
	main.net=DummyNet.new();main.net.mode=1;d._physics_process(.016)
	check(d.pack_for(EAST).is_empty() and game.snow_zone_ready(EAST),"mid-attempt unsupported fake-host transition removes unsynchronized pack without clearing")
	main.net.mode=0;await outside(d,p)

func scale_trials(main,d,p,game) -> void:
	for n in range(1,6):
		game.reset()
		await outside(d,p)
		var extras:Array=[]
		for slot in range(2,n+1):
			extras.append(seat(main,slot,Vector3(62.+slot,.025,-253.)))
		await physics_frame;d._physics_process(.016)
		await enter(d,p)
		var pack:Array=d.pack_for(EAST).duplicate()
		check(pack.size()==3,"roster %d deterministic complete pack"%n)
		if pack.size()!=3:return
		check(pack[0].life==n+1 and pack[1].life==n+1 and pack[2].life==n+2,"roster %d exact 2/3 plus seats scaling"%n)
		for a in pack:
			a.emerge_left=0.;a.mesh_root.position.y=0.;a.collision_layer=1;a.set_physics_process(false)
		await physics_frame
		var wanted:=3*n+4
		var accepted:=0
		var started:=Time.get_ticks_msec()
		for a in pack:
			var needed:int=a.life
			for j in needed:
				# Casey's first actual sweep counts; all other hits use real
				# goat charge input + physical slide contact.
				var ok:=false
				if n==1 and a==pack[0] and j==0:ok=await casey_contact(p,a)
				else:ok=await real_charge(p,a)
				if ok:accepted+=1
			check(a.life==0,"roster %d actor depleted by deliberate contact"%n)
		check(accepted==wanted and not game.snow_zone_ready(EAST),"roster %d exact %d genuine contacts clears whole pack"%[n,wanted])
		print("SCALED_CONTACTS roster=",n," accepted=",accepted," test_elapsed_ms=",Time.get_ticks_msec()-started)
		for e in extras:
			for k in range(main.players.size()-1,-1,-1):
				if main.players[k].pet==e:main.players.remove_at(k)
			e.queue_free()
		await outside(d,p)
		await physics_frame

func run() -> void:
	DIRECTOR=load("res://scripts/snow_enemy_encounters.gd")
	PET=load("res://scripts/pet.gd")
	var game=root.get_node("Game")
	game.reset()
	var main:=DummyMain.new()
	root.add_child(main)
	var high:=FlatHigh.new()
	high.name="HighMountainFixture"
	main.add_child(high)
	main.level.high=high
	var land:=Node3D.new();land.name="Land";high.add_child(land)
	var ground:=StaticBody3D.new();ground.name="Ground"
	var box:=BoxShape3D.new();box.size=Vector3(64,2,100)
	var shape:=CollisionShape3D.new();shape.shape=box
	ground.add_child(shape);ground.position=Vector3(104,-1,-275)
	land.add_child(ground)
	var p:=seat(main,1,Vector3(100,.025,-276.))
	game.set_checkpoint(Vector3(64.,.025,-250.),1)
	game.set_checkpoint(Vector3(64.,.025,-245.),2)
	var d: Node3D = DIRECTOR.new().setup(main,317,true)
	main.add_child(d);d.set_physics_process(false)
	await physics_frame
	# Already in the volume on load: no synthetic entry.
	d._physics_process(.016)
	check(d.pack_for(EAST).is_empty(),"load/initial observation inside cannot spawn")
	await outside(d,p)
	var fire:=Node3D.new();main.add_child(fire);fire.global_position=staging(d)
	main.level.campfires.append(fire)
	await enter(d,p)
	check(d.pack_for(EAST).is_empty(),"checkpoint buffer prevents trigger")
	main.level.campfires.clear();fire.queue_free()
	await outside(d,p);p.frozen=true
	await enter(d,p)
	check(d.pack_for(EAST).is_empty(),"frozen player cannot trigger")
	p.frozen=false;await outside(d,p)
	main.net.mode=1;await enter(d,p)
	check(d.pack_for(EAST).is_empty(),"unsupported fake host without replica transport remains disabled")
	main.net.mode=0;await outside(d,p)
	var data:Dictionary=d.selected_stretch(EAST)
	var edge:Vector2=d._axis_edge(data,-1.)
	var axis:Vector2=data.axis.normalized()
	var before_edge:=edge-axis*1.8;var past_edge:=edge+axis*2.4
	await step(d,p,Vector3(before_edge.x,.025,before_edge.y))
	await step(d,p,Vector3(past_edge.x,.025,past_edge.y))
	check(d.pack_for(EAST).is_empty(),"short scripted teleport is not a genuine boundary crossing")
	await outside(d,p)
	await enter(d,p)
	check(d.pack_for(EAST).size()==3,"real boundary entry starts exactly one native pack")
	if d.pack_for(EAST).size()!=3:
		quit(1);return
	var one=d.pack_for(EAST)[0];var two=d.pack_for(EAST)[1];var general=d.pack_for(EAST)[2]
	check(not one.commander and not two.commander and general.commander,"authentic two round and one commander")
	check(one.life==2 and two.life==2 and general.life==3,"solo 2/2/3 life")
	var source_rig:=one.mesh_root.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var buried_root:=source_rig.get_bone_pose_position(source_rig.find_bone("root")).y
	var commander_rig:=general.mesh_root.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var commander_root:=commander_rig.get_bone_pose_position(commander_rig.find_bone("root")).y
	var commander_buried:bool=(general.commander_source_emerge and commander_root<-.35) or (not general.commander_source_emerge and general.mesh_root.position.y<-1.9)
	print("SOURCE_BURIED_ROOT ",buried_root," commander root ",commander_root," general offset ",general.mesh_root.position.y)
	check(one.collision_layer==0 and one.eye_source_emerge and one.emerge_left>0. and buried_root<-.35 and commander_buried and general.collision_layer==0,"both authentic source emergence roles start buried and noncolliding")
	check(not one.accept_player_ram(p,Vector3.RIGHT,2.,1) and not d.accept_enemy_strike(one,p,Vector3.RIGHT,.7),"buried source enemy accepts neither ram nor attack")
	check(one.snow_cap.bone_name=="head" and general.snow_cap.bone_name=="head" and one.snow_cap.get_child_count()==5,"fitted crown contact on real head bones")
	check(one.anim.has_animation("hit") and general.anim.has_animation("attack"),"actual native role clips")
	var eye_shed_seen:=false;var general_shed_seen:=false;var safe_emerge:=true;var scrape_seen:=false
	for tick in ceili(maxf(one.emerge_duration,general.emerge_duration)*60.)+8:
		await physics_frame
		eye_shed_seen=eye_shed_seen or one.shed_chunks.size()>0
		general_shed_seen=general_shed_seen or general.shed_chunks.size()>0
		scrape_seen=scrape_seen or one.eye_stroke_index>=2
		if one.emerge_left>0. and one.collision_layer!=0:safe_emerge=false
		if general.emerge_left>0. and general.collision_layer!=0:safe_emerge=false
	check(one.shed_done and general.shed_done and eye_shed_seen and general_shed_seen,"snow visibly detaches from both rising heads")
	check(scrape_seen and one.eye_stroke_index==3 and safe_emerge,"actual two-claw snow sprays and collision lockout across complete role durations")
	check(one.collision_layer==1 and one.mesh_root.position.y==0.0,"collision enabled only after emerge")
	pause_actors(d)
	await place_for_ram(p,one)
	p.snow_ram_kind="";p.charging=0.0;p.butt=0.0;p.scooting=false;p.glide=0.0
	p._hit_folk(one,12.)
	one.get_hit(Vector3.LEFT,2.,p)
	check(one.life==2,"passive collision and non-authoritative generic get_hit ignored")
	await strike(p,one)
	check(one.life==1 and one.hits_taken==1,"actual charge contact accepts one hit")
	p._hit_folk(one,9.)
	check(one.life==1,"same charge epoch cannot farm repeated hit")
	# Another player joining cannot refill damage or lower max by leaving.
	var p2:=seat(main,2,Vector3(80.,.025,-265.))
	await physics_frame;d._physics_process(.016)
	check(one.maximum_life==3 and one.life==2 and general.maximum_life==4,"second active seat increases life while preserving damage")
	await enter(d,p2)
	check(d.pack_for(EAST).size()==3,"second arrival shares original pack")
	p.menu_input_blocked=true;d._physics_process(.016)
	check(d.zones[EAST].occupants.has(1),"local menu retains occupancy and health")
	p.menu_input_blocked=false
	# Deliberate attacks from both seats, no cross-source epoch collision.
	p.global_position=staging(d)
	await physics_frame;d._physics_process(.016)
	await strike(p2,one,"scoot")
	check(one.life==1,"second player's scoot accepted independently")
	p2._hit_folk(one,9.)
	check(one.life==1,"held scoot never repeats same gesture")
	await strike(p2,one,"glide")
	check(one.life==0,"new glide gesture defeats damaged round enemy")
	check(d.zones[EAST].active and game.snow_zone_ready(EAST),"partial defeat not a campaign clear")
	await outside(d,p2)
	check(d.zones[EAST].active and general.maximum_life==4 and one.life==0,"leaving seat never reduces live HP or resurrects defeated member")
	await enter(d,p2)
	# Third hit starts the actual timed death, then the original seat returns.
	await place_for_ram(p,general)
	p.scooting=false;p.glide=0.0;p.charging=0.0;p.butt=0.0
	p2.global_position=staging(d)
	await physics_frame;d._physics_process(.016)
	check(d.accept_enemy_strike(general,p,Vector3.RIGHT,1.0),"first enemy strike")
	check(not d.accept_enemy_strike(general,p,Vector3.RIGHT,1.0),"same-frame double hit rejected")
	check(d.remaining_hits(EAST,1)==2 and d.remaining_hits(EAST,2)==3,"independent health")
	var jump_base:Vector3=p.global_position
	p.global_position=jump_base+Vector3.UP*8.0
	await physics_frame;d._physics_process(.016)
	check(d.remaining_hits(EAST,1)==2 and d.zones[EAST].active and d.zones[EAST].occupants.has(1),"double-jump height inside same horizontal area cannot heal/reset")
	p.global_position=jump_base
	await physics_frame;d._physics_process(.016)
	p.power="giant";d._physics_process(.016)
	check(d.remaining_hits(EAST,1)==2,"powerup does not heal inside zone")
	p.power=""
	d.clock+=1.1
	check(d.accept_enemy_strike(general,p,Vector3.RIGHT,1.0),"second accepted hit")
	d.clock+=1.1
	# P2 takes its own accepted hit before P1 dies.
	p.global_position=staging(d)
	await place_for_ram(p2,general)
	check(d.accept_enemy_strike(general,p2,Vector3.RIGHT,1.0),"P2 has independent accepted-hit timer")
	p2.global_position=staging(d)
	await place_for_ram(p,general)
	await physics_frame;d._physics_process(.016)
	var spawns:=[0,0]
	p.respawned.connect(func():spawns[0]+=1)
	p2.respawned.connect(func():spawns[1]+=1)
	check(d.accept_enemy_strike(general,p,Vector3.RIGHT,1.0),"third accepted hit")
	check(p.death_active and not p2.death_active and spawns==[0,0] and d.remaining_hits(EAST,1)==0,"third hit enters only P1 timed death, no immediate checkpoint warp")
	var return1:=await await_checkpoint_return(d,p,spawns,0)
	check(return1 and p.global_position.is_equal_approx(game.checkpoint_spawn_for(1)) and p.controlled and spawns==[1,0],"actual controlled per-seat checkpoint respawn")
	d._physics_process(.016)
	check(d.zones[EAST].active and d.remaining_hits(EAST,1)==3 and d.remaining_hits(EAST,2)==2,"one player death restores own health but retains other player's pack and damage")
	await place_for_ram(p2,general)
	d.clock+=1.1
	check(d.accept_enemy_strike(general,p2,Vector3.RIGHT,1.0),"second P2 hit")
	d.clock+=1.1
	check(d.accept_enemy_strike(general,p2,Vector3.RIGHT,1.0),"third P2 hit")
	check(p2.death_active and not p.death_active and spawns==[1,0] and d.remaining_hits(EAST,2)==0,"third hit enters only P2 timed death")
	var return2:=await await_checkpoint_return(d,p2,spawns,1)
	check(return2 and p2.global_position.is_equal_approx(game.checkpoint_spawn_for(2)) and spawns==[1,1] and p2.controlled and p.global_position.is_equal_approx(game.checkpoint_spawn_for(1)),"P2 actual independent checkpoint respawn")
	d._physics_process(.016)
	await outside(d,p2)
	check(not d.zones[EAST].active and d.pack_for(EAST).is_empty() and game.snow_zone_ready(EAST),"last genuine far departure resets whole pack after grace")
	# Leave mid attempt never lowers scaling; next attempt uses new roster count.
	main.players.pop_back();p2.queue_free()
	await enter(d,p)
	check(d.pack_for(EAST).size()==3 and d.pack_for(EAST)[2].life==3,"fresh solo reentry resets original pack")
	if d.pack_for(EAST).size()!=3:
		quit(1);return
	for a in d.pack_for(EAST):
		a.emerge_left=0.0;a.mesh_root.position.y=0.0;a.collision_layer=1;a.set_physics_process(false)
	await physics_frame
	var fresh: Array = d.pack_for(EAST).duplicate()
	# Super Slug's encounter-only body-check has no generic damage path.
	p.who="super_slug";p.power="";p.charging=0.;p.butt=0.;p.scooting=false;p.glide=0.
	await place_for_ram(p,fresh[0])
	p._moves({"move":Vector3.ZERO,"action":true,"action_held":false,"signature":false,"interact":false,"jump":false,"hold":false},true,.016)
	check(p.snow_ram_kind=="slug_check","actual Slug action begins encounter-only body-check")
	p._hit_folk(fresh[0],6.)
	check(fresh[0].life==1,"actual Slug deliberate contact accepted")
	p._hit_folk(fresh[0],6.)
	check(fresh[0].life==1,"Slug sustained contact can't repeat")
	p.who="stiffles"
	await strike(p,fresh[0],"butt")
	check(fresh[0].life==0,"new headbutt completes other character's damage")
	for a in [fresh[1],fresh[2]]:
		var hits:int=a.life
		for j in hits:await strike(p,a)
	check(not d.zones[EAST].active and not game.snow_zone_ready(EAST),"full pack clear alone starts persistent cooldown")
	check(d.remaining_hits(EAST,1)==3,"full clear resets personal health")
	await outside(d,p);await enter(d,p)
	check(d.pack_for(EAST).is_empty(),"cleared zone stays clear on immediate reentry")
	await outside(d,p)
	p.who="super_slug";var old_epoch:int=p.snow_ram_epoch
	p._moves({"move":Vector3.ZERO,"action":true,"action_held":false,"signature":false,"interact":false,"jump":false,"hold":false},true,.016)
	check(p.snow_ram_epoch==old_epoch,"Slug normal movement unchanged outside encounters")
	p.who="stiffles"
	await travel_gate(main,d,p,game)
	await scale_trials(main,d,p,game)
	print("SNOW ENCOUNTER QA PASS=%d FAIL=%d"%[pass_count,failed])
	quit(1 if failed else 0)
