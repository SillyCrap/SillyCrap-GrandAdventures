extends SceneTree
## Actual ENet, remote authenticated controls, physical campfire and ordinary Bear.
const ORIGIN=Vector3.ZERO
const ESCAPE=preload("res://scripts/visual/checkpoint_bear_escape.gd")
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
	var campfires: Array=[]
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
		p.global_position=Vector3(-7.0,.04,.25) if n=="Cheeks" else Vector3(80.,.04,8.)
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
	board=Board.new();board.name="Main";root.add_child(board);board.add_to_group("stiffles_graphics_host")
	board.level=Level.new();board.add_child(board.level)
	var ground:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(260.,2.,260.);shape.shape=box;ground.position.y=-1.;ground.add_child(shape);board.add_child(ground)
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new();board.folk.name="Folk";board.folk.main=board;board.add_child(board.folk);board.folk.set_process(false)
	var bear=board.folk._add({"name":"The Bear","role":"bear","model":"bear","height":3.0,"at":Vector3(60.,0.,0.),"voice":"bear","vary":false})
	var chick=board.folk._add({"name":"Cheeks","role":"cheeks","model":"cheeks","height":1.05,"at":Vector3(65.,0.,0.),"voice":"chick","vary":false})
	chick.set_physics_process(false)
	var fire=load("res://scripts/props/campfire.gd").new().build(Vector3.ZERO,2.6)
	fire.set_meta("checkpoint_site","east_terraces")
	fire.seat_pads=PackedVector3Array([Vector3(0,.04,2),Vector3(-1,.04,2),Vector3(1,.04,2),Vector3(-1,.04,-2),Vector3(1,.04,-2)])
	board.level.add_child(fire);board.level.campfires.append(fire)
	var old=load("res://scripts/props/campfire.gd").new().build(Vector3(-14,0,0),2.3)
	old.set_meta("checkpoint_site","lantern_town")
	old.seat_pads=PackedVector3Array([Vector3(-14,.04,2),Vector3(-15,.04,2),Vector3(-13,.04,2),Vector3(-15,.04,-2),Vector3(-13,.04,-2)])
	board.level.add_child(old);board.level.campfires.append(old)
	var next=load("res://scripts/props/campfire.gd").new().build(Vector3(12,0,0),2.3)
	next.set_meta("checkpoint_site","plaza_steps")
	next.seat_pads=PackedVector3Array([Vector3(12,.04,2),Vector3(11,.04,2),Vector3(13,.04,2),Vector3(11,.04,-2),Vector3(13,.04,-2)])
	board.level.add_child(next);board.level.campfires.append(next)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.build();board.story.set_process(false)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)

func remote_step(p):
	var inp: Dictionary=p._read_input()
	p.power_t+=1./60.
	powers.steer(p,inp,1./60.)
	var mv:Vector3=inp.get("move",Vector3.ZERO)
	p.velocity=mv*5.0+Vector3.DOWN*.25
	p.move_and_slide()

func run():
	make_board();await ticks(5)
	var d=board.story.checkpoint_bear
	var p=board.player(1).pet
	var b=board.story.bear
	var ids:Array=d.required_ids()
	var fire=board.level.campfires[0]
	var id="east_terraces"
	p.global_position=Vector3(0,.04,3.5);p.velocity=Vector3.ZERO
	check(d.combat_profile().is_equal_approx(Vector2(2.6,1.0)),"empty receipt count preserves starting movement/cadence")
	var old:Vector2=d.combat_profile()
	var monotonic:=true
	for key in ids:
		d.receipts[key]=true
		var now:Vector2=d.combat_profile()
		if now.x<old.x or now.y<old.y:monotonic=false
		old=now
	check(monotonic and is_equal_approx(old.x,4.1) and is_equal_approx(old.y,1.32),"all actual unique kettle IDs increase bounded pace monotonically")
	d.receipts.clear()
	d.receipts["unknown_attempt"]=true
	check(d.combat_profile().is_equal_approx(Vector2(2.6,1.0)),"noncanonical IDs cannot accelerate Bear")
	d.receipts.clear()
	check(d._start(id,fire.global_position,p),"actual normal NPC checkpoint start")
	check(await wait_for(func():return d.landed),"real bear lands")
	check(b.anim.has_animation("bear_landing") and b.cur_anim=="bear_landing","authentic landing clip dispatched")
	for clip in ["bear_boxing_guard","bear_boxing_jab","bear_boxing_hook","bear_boxing_block","bear_boxing_dodge","bear_boxing_stagger","bear_escape_jump","bear_boxing_shuffle","bear_gorilla_run"]:
		check(b.anim.has_animation(clip),"real rig has "+clip)
	d.cooldown=30.
	var upright:=false;var gorilla:=false;var loop_advances:=false
	var prior_clip:=""
	var prior_pos:=0.
	for i in range(240):
		var toward:Vector3=Vector3.FORWARD if i<120 else Vector3.BACK
		p.global_position=b.global_position+toward*9.0
		p.velocity=Vector3.ZERO
		await physics_frame
		if b.cur_anim=="bear_boxing_shuffle":upright=true
		if b.cur_anim=="bear_gorilla_run":gorilla=true
		if b.cur_anim==prior_clip and b.cur_anim in ["bear_boxing_shuffle","bear_gorilla_run"] and b.anim.current_animation_position>prior_pos+.001:loop_advances=true
		prior_clip=b.cur_anim;prior_pos=b.anim.current_animation_position
	check(upright and gorilla and loop_advances,"actual chase switches upright and knuckle loops without per-frame resets")
	p.global_position=b.global_position+Vector3(0,0,2.0)
	p.velocity=Vector3.ZERO
	d.cooldown=0.
	check(await wait_for(func():return d.tell>=0. and not d.strike_pending),"actual close guard telegraph")
	check(b.cur_anim=="bear_boxing_guard" and absf(d.tell-.65)<.04,"starting guard timing preserved")
	var guard_hp:int=d.hp
	b.get_hit(Vector3.FORWARD,1.4,p)
	check(d.hp==guard_hp-1 and b.cur_anim=="bear_boxing_guard","actual accepted hit during the tell does not interrupt authored guard")
	check(await wait_for(func():return d.strike_pending),"actual first punch winds up")
	check(b.cur_anim=="bear_boxing_jab" and absf(d.tell-.21)<.04,"actual first jab and .21 contact timing")
	check(await wait_for(func():return not d.strike_pending and d.damage.get(1,0)>0),"actual jab damage event unchanged")
	await ticks(45)
	p.global_position=b.global_position+Vector3(0,0,2.)
	p.velocity=Vector3.ZERO;d.cooldown=0.
	check(await wait_for(func():return d.strike_pending),"actual second punch winds up")
	check(b.cur_anim=="bear_boxing_hook","actual second attack uses hook")
	check(await wait_for(func():return not d.strike_pending and d.damage.get(1,0)==2),"actual hook damage unchanged")
	d.cooldown=30.;await ticks(52)
	p.global_position=b.global_position+Vector3(0,0,3.6)
	var hp:int=d.hp
	b.get_hit(Vector3.FORWARD,1.4,p)
	check(d.hp==hp and b.cur_anim=="bear_boxing_dodge","actual nearby missed attack gets dodge pose without changing hit rule")
	await ticks(40)
	p.global_position=b.global_position+Vector3(0,0,2.)
	b.get_hit(Vector3.FORWARD,1.4,p)
	check(d.hp==hp-1 and b.cur_anim=="bear_boxing_stagger","accepted hit dispatches stagger, exactly one damage")
	await ticks(27)
	b.get_hit(Vector3.FORWARD,1.4,p)
	check(d.hp==hp-1 and b.cur_anim=="bear_boxing_block","repeat-hit rejection remains block and no extra damage")
	d._retire()
	for key in ids:
		if key!=id:d.receipts[key]=true
	p.global_position=Vector3(0,.04,3.5);p.velocity=Vector3.ZERO
	check(d._start(id,fire.global_position,p),"real late fixture starts after unique cleared receipts")
	check(await wait_for(func():return d.landed),"late bear lands")
	check(is_equal_approx(d.fight_move_speed,4.1) and is_equal_approx(d.fight_cadence,1.32),"late physical pace and attack tempo selected at encounter start")
	d.cooldown=30.
	p.global_position=b.global_position+Vector3(0,0,9.)
	await ticks(15)
	var late_speed:float=d.bear_want(b).length()
	check(late_speed>=4.09 and late_speed<=4.51,"late actual chase physical speed bounded and greater than early")
	p.global_position=b.global_position+Vector3(0,0,2.)
	p.velocity=Vector3.ZERO;d.cooldown=0.
	check(await wait_for(func():return d.tell>=0. and not d.strike_pending),"late close guard")
	check(b.cur_anim=="bear_boxing_guard" and absf(d.tell-.65/1.32)<.04 and absf(b.anim.speed_scale-1.32)<.01,"scaled guard retains pose/telegraph alignment")
	check(await wait_for(func():return d.strike_pending),"late actual strike")
	check(b.cur_anim=="bear_boxing_jab" and absf(d.tell-.21/1.32)<.04 and absf(b.anim.speed_scale-1.32)<.01,"late actual jab contact scales with animation")
	check(await wait_for(func():return not d.strike_pending and d.damage.get(1,0)==1),"late damage unchanged")
	check(absf(d.cooldown-2.4/1.32)<.04,"late recovery is quicker, bounded")
	d.cooldown=30.;await ticks(55)
	var before:int=d.receipts.size()
	for i in range(5):
		p.global_position=b.global_position+Vector3(0,0,2.)
		p.velocity=Vector3.ZERO
		b.get_hit(Vector3.FORWARD,1.4,p)
		if i<4:await ticks(42)
	check(d.receipts.size()==before+1 and b.cur_anim=="bear_escape_jump" and not d.departure.is_empty(),"actual fifth hit grants one receipt and uses authored escape jump")
	check(await wait_for(func():return d.departure.is_empty()),"real authored departure completes")
	check(not b.extra.has("checkpoint_bear_locomotion") and d.receipts.size()==before+1,"normal summit behavior and receipts preserved after retreat")
	print("BEAR BOXING DISPATCH QA ",checks-failed,"/",checks)
	quit(1 if failed else 0)
