extends SceneTree
class Seat extends RefCounted:
	var slot:=1
	var pet:Node3D
	var remote:=false
	var leaving:=false
	var map_notice
	var view:Control
class Host extends Node3D:
	var level:Node3D
	var players:Array=[]
	var folk
	var net
	var guest:=false
	var state:=1
	var notices:Array=[]
	func is_playing()->bool:return true
	func player(slot:int):
		for seat in players:
			if seat.slot==slot:return seat
		return null
	func menu_for(_slot:int):return null
	func _flash(t:String):notices.append(t)
	func all_pets():return players.map(func(s):return s.pet)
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

var passed:=0
var failed:=0
var host:Host
var manor:Node3D
var pickup
var p:Node3D
var p2:Node3D
var game
func _initialize():run.call_deferred()
func check(ok:bool,what:String)->void:
	if ok:passed+=1
	else:failed+=1
	print("MOLDFANG ","PASS " if ok else "FAIL ",what)
func ticks(n:int):
	for i in n:await physics_frame
func actor(slot:int)->Node3D:
	var a=load("res://scripts/pet.gd").new();a.setup(load("res://scripts/characters.gd").of(slot),"p%d_"%slot);a.controlled=true
	host.add_child(a);a.set_physics_process(false)
	var seat:=Seat.new();seat.slot=slot;seat.pet=a;host.players.append(seat)
	seat.view=Control.new();seat.view.size=Vector2(640,360);host.add_child(seat.view)
	a.global_position=manor.to_global(Vector3(0,.05,26))
	return a
func place(a:Node3D,point:Vector3)->void:
	a.global_position=manor.to_global(point);a.velocity=Vector3.ZERO
func hit(boss:Node,a:Node3D=null,from:=Vector3.FORWARD)->bool:
	if a==null:a=p
	a.global_position=boss.global_position+from.normalized()*4.+Vector3.UP*.01
	a.facing=-from.normalized();a._snow_ram_begin("butt" if a==p2 else "charge")
	if a==p2:a.butt=1.2
	else:a.charging=1.3
	var collision=a.move_and_collide(-from.normalized()*4.)
	if collision==null or collision.get_collider()!=boss:
		print("contact error ",collision.get_collider() if collision else "none"," boss ",boss.global_position," pet ",a.global_position," radii ",boss.body_radius);return false
	var before:float=boss.battle.snapshot().health
	a._hit_folk(boss,12.)
	if boss.battle.snapshot().health>=before:print("no scripted damage ",boss.battle.snapshot()," pet ",a.global_position," boss ",boss.global_position," sight ",boss._clear_sight()," valid ",boss._valid_player()," authority ",boss._authority_context()," attack ",boss._deliberate_attack()," epoch ",a.snow_ram_epoch," previous ",boss.last_ram," blocked ",a.menu_input_blocked)
	return boss.battle.snapshot().health<before
func run():
	game=root.get_node("Game");game.reset()
	host=Host.new();host.name="Main";root.add_child(host)
	host.level=Node3D.new();host.add_child(host.level)
	var mountain:=Mountain.new();host.level.add_child(mountain);mountain.build()
	manor=load("res://scripts/scary_mansion.gd").install(host.level,mountain)
	pickup=manor.get_node("SporeRotAlchemistTarot")
	p=actor(1);p2=actor(2)
	var checkpoint:Vector3=manor.to_global(Vector3(0,.1,24))
	game.set_checkpoint(checkpoint,1)
	await ticks(5)
	check(game.tarot_for(1).is_empty() and not is_instance_valid(pickup.active_boss),"no eager encounter or card")
	host.players[1].remote=true
	place(p2,Vector3(0,.08,-10));await ticks(4)
	check(not is_instance_valid(pickup.active_boss) and game.tarot_for(2).is_empty(),"unmapped remote seat cannot acquire")
	place(p2,Vector3(8,.06,14));host.players[1].remote=false
	place(p,Vector3(0,.08,-10));await ticks(5)
	var boss=pickup.active_boss
	check(is_instance_valid(boss) and game.tarot_for(1)==[1] and game.tarot_for(2).is_empty(),"real LowerCourt collision grants #1 and starts exact boss")
	if not is_instance_valid(boss):quit(2);return
	check(boss.model.scene_file_path.ends_with("tarot_01_spore_rot_moldfang.gltf") and boss.anim.has_animation("Toxic_Brew_Preview") and boss.anim.has_animation("Caustic_Fumigation_Preview"),"authentic source rig and both attacks")
	check(game.tarot_progression.active_encounter_card(1)==1 and boss.collision_layer==0,"actual active dimension and non-damaging emergence")
	await ticks(90)
	check(boss.emerge_left==0. and boss.collision_layer==1,"rift finishes and installs real hit capsule")
	var before:float=boss.battle.snapshot().health
	check(hit(boss) and boss.battle.snapshot().health<before,"real Pet swept contact dispatch damages boss")
	var after:float=boss.battle.snapshot().health;p._hit_folk(boss,12.)
	check(boss.battle.snapshot().health==after,"same attack epoch cannot damage twice")
	place(p,Vector3(0,.06,25));await ticks(4)
	check(not is_instance_valid(pickup.active_boss) and game.tarot_for(1)==[1] and game.tarot_progression.active_encounter_card(1)==0,"leave restores future battle, retains card, no invisible collider")
	place(p,Vector3(0,.08,-10));await ticks(5);boss=pickup.active_boss
	check(is_instance_valid(boss) and boss.battle.snapshot().health==100. and boss.player_hits==3,"return automatically creates full-health boss")
	if not is_instance_valid(boss):quit(3);return
	await ticks(80)
	place(p,Vector3(0,.08,-1.4))
	await ticks(3)
	# Deterministically exercise actual attacks without waiting 15 s:
	# step production live actor while standing in native radius.
	boss.set_physics_process(false)
	for i in 180:
		if not is_instance_valid(boss) or p.death_active:break
		boss._physics_process(.15)
	check(p.death_active and game.tarot_for(1).is_empty() and game.tarot_progression.state(1).phase=="dropped" and pickup._drops.has(1),"three real boss attack requests cause real death and physical card loss")
	if not p.death_active:
		print("live boss state ",boss.battle.snapshot()," hits ",boss.player_hits);quit(4);return
	var saved=game.tarot_progression.save_state()
	game.tarot_progression.restore(saved,game)
	check(game.tarot_progression.state(1).phase=="dropped" and game.tarot_for(1).is_empty(),"dropped state survives save/load without phantom card")
	# Actual death recovery on existing Pet, using the admitted native checkpoint.
	p.death_age=10.;p._death_step(.02);await ticks(3)
	check(not p.death_active and p.global_position.distance_to(game.checkpoint_spawn_for(1))<.2,"actual Pet death completes at last seat checkpoint")
	var drop:Area3D=pickup._drops[1]
	p2.global_position=drop.global_position-Vector3.UP*1.;await ticks(3)
	check(game.tarot_for(2).is_empty(),"another seat cannot steal dropped Tarot")
	place(p2,Vector3(8,.06,14))
	p.global_position=drop.global_position-Vector3.UP;await ticks(6)
	boss=pickup.active_boss
	check(is_instance_valid(boss) and game.tarot_for(1)==[1] and boss.battle.snapshot().health==100.,"owner reclaims physical card and restarts full health")
	if not is_instance_valid(boss):quit(5);return
	await ticks(85)
	boss.set_physics_process(false)
	var strikes:=0
	var saw_guard:=false
	var saw_block:=false
	var saw_cloud:=false
	var guard_tested:=false
	for i in 55:
		if boss.defeated:break
		if boss.guard_age>=boss.GUARD_TELL and boss.guard_age<boss.GUARD_TELL+boss.GUARD_ACTIVE and not guard_tested:
			var before_guard:float=boss.battle.snapshot().health
			var front:Vector3=boss.guard_axis
			var before_epoch:int=boss.last_ram
			hit(boss,p,front)
			saw_block=before_guard==boss.battle.snapshot().health and boss.last_ram>before_epoch
			guard_tested=true
		elif boss.guard_age<0.:
			if hit(boss):strikes+=1
		if boss.defeated:break
		place(p,Vector3(8,.06,10))
		for j in 2:
			boss._physics_process(.15)
			if boss.guard_age>=0.:saw_guard=true
			if boss.markers.any(func(m):return is_instance_valid(m) and m.get_node_or_null("LiveSporeCloud")!=null):saw_cloud=true
		await physics_frame
	check(saw_guard and saw_block,"real timed guard visibly opens and blocks a verified frontal contact")
	check(saw_cloud,"ranged Brew creates physical spore contact pool and original smoke presentation")
	check(strikes==10 and boss.defeated,"ten clean ordinary deliberate contacts can defeat")
	check(game.tarot_for(1)==[1,2] and game.tarot_for(2).is_empty() and game.tarot_progression.state(1).card==2 and game.tarot_progression.state(1).sealed==[1],"defeat immediately awards actual next card only to owner")
	var reveal=host.player(1).view.get_node_or_null("TarotRewardPopup")
	check(is_instance_valid(reveal) and reveal.card_id==2 and host.player(2).view.get_node_or_null("TarotRewardPopup")==null,"actual victory shows true #2 reward only to owner")
	boss._physics_process(.05);check(game.tarot_for(1)==[1,2],"repeat victory callback cannot award duplicate")
	check(boss.anim.assigned_animation=="Duel/Ascension" and is_instance_valid(boss.ascent),"sealed boss proceeds into a non-damaging ascension")
	boss._physics_process(1.5);await ticks(4)
	check(is_instance_valid(pickup.active_boss) and boss.collision_layer==0,"world presentation survives the old cleanup point without collision")
	boss._physics_process(boss.ASCENT.DURATION-1.5);await ticks(4)
	check(not is_instance_valid(pickup.active_boss) and game.tarot_progression.active_encounter_card(1)==0,"defeated boss removed and no further #1 respawn")
	place(p,Vector3(0,.08,-10));await ticks(4)
	check(not is_instance_valid(pickup.active_boss),"sealed owner's return cannot reactivate Moldfang")
	place(p,Vector3(8,.07,14))
	place(p2,Vector3(0,.08,-10));await ticks(5)
	boss=pickup.active_boss
	check(is_instance_valid(boss) and boss.player==p2 and game.tarot_for(2)==[1],"Larry independently enrolls after Stiffles")
	if not is_instance_valid(boss):quit(6);return
	await ticks(85);boss.set_physics_process(false)
	var larry_strikes:=0
	for i in 55:
		if boss.defeated:break
		if boss.guard_age<0. and hit(boss,p2):larry_strikes+=1
		if boss.defeated:break
		place(p2,Vector3(8,.06,10))
		for j in 2:boss._physics_process(.15)
		await physics_frame
	check(larry_strikes==10 and boss.defeated and game.tarot_for(2)==[1,2],"Larry's ten real butt rams can defeat and earn its own Tarot #2")
	check(game.tarot_progression.state(1).sealed==[1] and game.tarot_progression.state(2).sealed==[1],"local seats earn isolated seals")
	var reveal2=host.player(2).view.get_node_or_null("TarotRewardPopup")
	check(is_instance_valid(reveal2) and reveal2.card_id==2 and reveal2!=reveal,"Larry victory shows its own true #2 reward")
	print("MOLDFANG SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
