extends SceneTree
## godot --headless --fixed-fps 60 -s tests/spicy_jui_qa.gd
## Live Pet rigs, actual power pickups, seat view and real swept collisions.
const Acting := preload("res://scripts/visual/jui_acting.gd")
const STATE := preload("res://scripts/jui_conversion_state.gd")
class Stage extends Node3D:
	var guest:=false
	var net
	var players:=[]
	var in_cutscene:=false
	var state:=1
	var level:={"campfires":[]}
	var exploration_map
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func is_playing():return state==1
	func all_pets():return players.map(func(s):return s.pet)
	func local_split_menu_mode():return false
	func land_face_y(_x,_z):return 0.

class Seat:
	var slot:=1
	var leaving:=false
	var remote:=false
	var pet
	var cam
	var view:=preload("res://scripts/player_view_panel.gd").new()
	var vp:=SubViewport.new()

class Save:
	var jui_conversions
	func wallet_owner(_p):return 1

var m:=Stage.new()
var s:=Seat.new()
var other:=Control.new()
var p
var cam:Camera3D
var fruit
var spicy:Script
var checks:=0
var failures:=0
var sampled:=[]
var game

func _initialize():run.call_deferred()

func verify(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",p.who," ",label)

func frames(n:int):
	for i in n:await physics_frame

func box(at:Vector3,size:Vector3) -> StaticBody3D:
	var solid:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	col.shape=shape
	solid.add_child(col)
	solid.position=at
	m.add_child(solid)
	return solid

func spawn(spec):
	cam.position=Vector3(0.,1.2,4.)
	cam.rotation=Vector3.ZERO
	p=load("res://scripts/pet.gd").new()
	p.setup(spec,"p1_")
	p.forced={"move":Vector3.ZERO}
	p.position=Vector3(0,.03,0)
	m.add_child(p)
	s.pet=p
	s.cam.target=p
	await frames(9)
	verify(p.is_on_floor(),"live grounded pet")

func sample_feet():
	var f=p.face_pose
	if f.action!="spicy" or absf(f.foot_beat)<.78:return
	var sk:Skeleton3D=f.get_skeleton()
	var row:=[f.foot_beat]
	for leg in f.dancing_feet:
		var ankle:Transform3D=sk.get_bone_global_pose(leg.z if leg.z>=0 else leg.y)
		row.append((ankle.origin if leg.z>=0 else ankle*Vector3.DOWN*.17).y)
	sampled.append(row)

func roster():
	var f=p.face_pose
	var sk:Skeleton3D=f.get_skeleton()
	p.idle_t=p.next_fidget-.01
	p.chew(true)
	await frames(13)
	verify(p.fidget.is_empty(),"no idle interruption")
	verify(f.snack.visible and f.snack.berry.visible and f.mouth_amount>.5,"actual berry and opening bite")
	if p.who=="cheeks":verify(f.bill!=null and f.bill.get_blend_shape_value(0)>.5,"Cheeks opens beak for catch")
	verify(f.jaw>=0 or f.muzzle!=null or f.bill!=null or p.who=="walter","physical mouth control")
	await frames(17)
	verify(not f.snack.berry.visible and f.snack.last_lip.is_finite(),"bite disappears at muzzle")
	await frames(60)
	verify(not f.snack.visible and f.mouth_amount<.01,"swallow and relax")
	var start:Vector3=p.position
	sampled.clear()
	sk.skeleton_updated.connect(sample_feet)
	verify(spicy.start(p,m),"start")
	await frames(47)
	var shot=p.get_node_or_null("SpicyJui")
	if not shot:
		verify(false,"aim still live")
		return
	verify(not s.cam._can_recenter(1./60.),"no camera recenter")
	verify(shot.sight.visible and shot.sight.get_parent()==s.view and other.get_child_count()==0,"only owner's view")
	verify(f.snack.hot and f.snack.eyes.size()==2 and f.snack.tears[0].is_visible_in_tree() and f.snack.clouds[0].scale.y>.001,"red eyes, tears and steam")
	verify(f.dancing_feet.size()==(4 if p.who in ["stiffles","larry","carl","casey","alf"] else 2),"number of feet")
	await frames(43)
	verify(p.position.distance_to(start)<.012 and p.is_on_floor(),"no ground drift")
	var deltas:=[]
	for index in f.dancing_feet.size():
		var lo:=0.
		var hi:=0.
		var n:=0
		var j:=0
		for row in sampled:
			if (row[0]>0.)==(index%2==0):hi+=row[index+1];n+=1
			else:lo+=row[index+1];j+=1
		var lift:=hi/maxi(1,n)-lo/maxi(1,j)
		deltas.append(snappedf(lift,.001))
		verify(n>2 and j>2 and lift>.011,"alternating actual lift "+str(index))
	print("FOOT ",p.who," ",deltas," mouth ",f.snack.last_lip," samples ",sampled.size())
	sk.skeleton_updated.disconnect(sample_feet)
	p.forced={"move":Vector3.ZERO,"action":true}
	await frames(1)
	p.forced={"move":Vector3.ZERO}
	await frames(8)
	verify(shot.fired and is_instance_valid(shot.seed) and shot.direction.is_normalized(),"early release live")
	verify(not is_instance_valid(shot.sight) and is_zero_approx(f.foot_beat),"stops dancing on spit")
	await frames(72)
	verify(not p.has_node("SpicyJui") and not f.snack.visible and f.mouth_amount<.01,"clean recovery")

func inventory():
	fruit=load("res://scripts/props/power_up.gd").new().build(Vector3(3.,.02,3.),m)
	m.add_child(fruit)
	var flavors:={}
	for i in 500:
		fruit._pick_kind()
		flavors[fruit.kind]=true
	verify(flavors.size()==5 and flavors.has("spicy"),"random wild flavors")
	m.net={"mode":1}
	fruit.drop_here(fruit.spot,"spicy")
	fruit.take(p)
	verify(fruit.visible and not p.has_node("SpicyJui"),"online preflight")
	var safe:=true
	for i in 250:
		fruit._pick_kind()
		safe=safe and fruit.kind!="spicy"
	verify(safe,"no unsupported LAN roll")
	m.net=null
	fruit.drop_here(fruit.spot,"")
	var stock:int=game.jui_conversions.berries(1)
	fruit.take(p)
	verify(game.jui_conversions.berries(1)==stock+1 and not fruit.visible and not p.face_pose.snack.visible,"ordinary berries stay in pouch")
	fruit.drop_here(fruit.spot,"spicy")
	s.remote=true
	fruit.take(p)
	s.remote=false
	p.power="gloves"
	fruit.take(p)
	p.power=""
	verify(fruit.visible and not p.has_node("SpicyJui"),"busy and remote seat leave pickup")
	# Trigger an actual Area3D body_entered instead of calling take a second time.
	fruit.drop_here(p.position,"spicy")
	await frames(4)
	verify(not fruit.visible and p.has_node("SpicyJui") and game.jui_conversions.berries(1)==stock+1 and game.jui_conversions.row(1).converted.is_empty(),"wild spent immediately")
	fruit.drop_here(Vector3(3.,.02,3.),"giant")
	fruit.take(p)
	verify(fruit.visible and p.power=="","cannot stack")
	await frames(48)
	m.in_cutscene=true
	await frames(2)
	m.in_cutscene=false
	verify(not p.has_node("SpicyJui") and not s.view.has_node("SpicyAim") and not p.face_pose.snack.visible,"cutscene cancels")
	var save:=Save.new()
	var runtime=load("res://scripts/jui_conversion_runtime.gd")
	var state=STATE.new({"hall_optical_tool":"spicy"})
	save.jui_conversions=state
	for i in 10:state.store_berry(1)
	verify(not state.award_part(1,"legacy","spicy") and not state.convert(1,"spicy"),"no legacy unlock")
	state.collect_dungeon_tool(1,"hall_of_mirrors","hall_mirror_optical_tool_preview")
	state.deliver_tool(1,"hall_optical_tool")
	verify(state.convert(1,"spicy") and state.berries(1)==0 and state.equip(1,"spicy"),"fixture-only approved recipe")
	var data:Dictionary=state.row(1)
	state.restore_row(1,data)
	verify(state.row(1)==data,"earned fixture round trip")
	s.cam.target=null
	verify(runtime.request(m,save,1,"","use")=="busy" and state.row(1)==data,"camera loss preserves charge")
	s.cam.target=p
	verify(runtime.request(m,save,1,"","use")=="ok" and state.row(1).converted.is_empty(),"one converted use")
	await frames(52)
	paused=true
	await process_frame
	paused=false
	await frames(2)
	verify(not p.has_node("SpicyJui") and not s.view.has_node("SpicyAim"),"pause cleanup")
	fruit.queue_free()

func combat():
	var d=load("res://scripts/snow_enemy_encounters.gd").new()
	m.add_child(d)
	d.set_physics_process(false)
	d.main=m
	d.high=m
	var actor=load("res://scripts/snow_enemy.gd").new().build(d,"stage",Vector3(0.,0.,-9.),false,1)
	m.add_child(actor)
	actor.set_physics_process(false)
	actor.emerge_left=0.
	actor.collision_layer=1
	d.zones.stage={"active":true,"pack":[actor],"occupants":{1:p},"max_players":1,"health":{},"hit_after":{},"stretch":{"bounds":Rect2(-15.,-15.,30.,30.)}}
	var wall:=box(Vector3(0.,.93,-2.),Vector3(5.,1.86,.18))
	cam.position=Vector3(0.,3.7,4.)
	cam.look_at(actor.position+Vector3.UP*.53)
	await frames(3)
	verify(spicy.start(p,m),"start obstructed shot")
	var shot=p.get_node("SpicyJui")
	verify(not d.accept_player_seed(actor,shot),"reject fabricated contact")
	await frames(184)
	verify(shot==null and actor.hits_taken==0,"wall intercepts mouth trajectory")
	wall.queue_free()
	await frames(2)
	# Keep the actual target in range but outside the reticle.
	cam.look_at(actor.position+Vector3(1.7,.55,0.))
	verify(spicy.start(p,m),"deliberate miss")
	await frames(219)
	verify(actor.hits_taken==0 and not p.has_node("SpicyJui"),"no magnet and bounded miss")
	actor.velocity=Vector3.DOWN
	actor.move_and_slide()
	verify(actor.is_on_floor(),"guard on physical floor")
	actor.guard_face=Vector3.BACK
	actor.guard_started=actor.clock-.2
	actor.guard_until=actor.clock+.2
	cam.look_at(actor.position+Vector3.UP*.53)
	verify(spicy.start(p,m),"guarded shot")
	await frames(180)
	verify(actor.hits_taken==0 and actor.guard_block_count==1,"raised frontal guard blocked one seed")
	for high in [false,true]:
		actor.position.y=4.5 if high else 0.
		cam.look_at(actor.position+Vector3.UP*.53)
		await frames(3)
		verify(spicy.start(p,m),"start actual shot")
		shot=p.get_node("SpicyJui")
		await frames(148)
		verify(shot.fired and is_instance_valid(shot.seed),"timeout launches")
		verify((shot.direction.y>.24)==high,"vertical aim")
		await frames(42)
		print("SEED high=",high," hits=",actor.hits_taken," life=",actor.life)
		verify(actor.hits_taken==(2 if high else 1) and actor.ram_epochs.is_empty(),"actual hit once, separate from ram")
	verify(actor.life==0 and not d.zones.stage.active and d.zones.stage.pack.is_empty(),"defeat handled by director")
	actor.queue_free()
	d.queue_free()
	await frames(3)
	var room=load("res://scripts/dungeons/dungeon_enemy_encounter.gd").new()
	m.add_child(room)
	room.set_physics_process(false)
	room.authority=true
	room.active=true
	room.room=m
	room.seats={1:p}
	room.visit_key="spicy_test"
	room.arenas.append({"bounds":Rect2(-15.,-15.,30.,30.)})
	room.spawn_slots.append({"arena":0})
	actor=load("res://scripts/snow_enemy.gd").new().build(room,room.visit_key,Vector3(0.,3.,-8.),false,1)
	room.actors[0]=actor
	m.add_child(actor)
	actor.set_physics_process(false)
	actor.emerge_left=0.
	actor.collision_layer=1
	cam.look_at(actor.position+Vector3.UP*.53)
	await frames(3)
	verify(spicy.start(p,m),"room shot")
	await frames(180)
	verify(actor.hits_taken==1 and room.defeated.is_empty(),"room member took a real hit")
	room.queue_free()
	actor.queue_free()

func split_screen():
	var two:=Seat.new()
	two.slot=2
	two.view.setup(two.vp,false)
	other.add_child(two.view)
	two.view.size=Vector2(460,270)
	two.cam=load("res://scripts/pet_camera.gd").new()
	two.cam.cam=Camera3D.new()
	two.vp.add_child(two.cam.cam)
	two.cam.cam.current=true
	two.pet=load("res://scripts/pet.gd").new()
	two.pet.setup(Characters.SLUG,"p2_")
	two.pet.position=Vector3(7.,.05,0.)
	two.pet.forced={"move":Vector3.ZERO}
	m.add_child(two.pet)
	two.cam.target=two.pet
	two.cam.cam.position=Vector3(3.,1.2,0.)
	two.cam.cam.rotation.y=-PI*.5
	m.players.append(two)
	await frames(8)
	verify(spicy.start(p,m) and spicy.start(two.pet,m),"simultaneous local activations")
	await frames(65)
	var a=p.get_node("SpicyJui")
	var b=two.pet.get_node("SpicyJui")
	verify(a.sight!=b.sight and a.sight.get_parent()==s.view and b.sight.get_parent()==two.view,"different viewports")
	verify(absf(p.facing.dot(two.pet.facing))<.05,"independent headings")
	two.pet.forced={"move":Vector3.ZERO,"action":true}
	await frames(9)
	verify(b.fired and b.direction.x>.96 and not a.fired and a.sight.visible,"independent input and release")
	p.menu_input_blocked=true
	await frames(2)
	p.menu_input_blocked=false
	verify(not p.has_node("SpicyJui") and is_instance_valid(b.seed),"menu cancels only one seat")
	m.players.erase(two)
	two.pet.queue_free()
	two.view.queue_free()
	two.cam.free()
	await frames(3)

func flight():
	cam.rotation.y=PI*.5
	p.forced={"jump":true,"hold":true}
	await frames(1)
	p.forced={"hold":true}
	await frames(25)
	verify(spicy.start(p,m),"can eat mid-flight")
	await frames(65)
	verify(p.model._flight>.99 and p.velocity.y>5. and p.get_node("SpicyJui").sight.visible and is_zero_approx(p.face_pose.foot_beat),"fly and aim without stomping midair")
	verify(p.model_root.global_basis.z.normalized().dot(Vector3.LEFT)>.90,"airborne aim follows view")
	s.pet=null
	await frames(2)
	verify(not p.has_node("SpicyJui") and not s.view.has_node("SpicyAim"),"seat swap cleanup")
	s.pet=p

func setup_stage():
	game=root.get_node("Game")
	spicy=load("res://scripts/spicy_jui.gd")
	root.add_child(m)
	box(Vector3(0.,-.5,0.),Vector3(90.,1.,90.))
	s.view.setup(s.vp,false)
	m.add_child(s.view)
	m.add_child(other)
	s.view.size=Vector2(640,360)
	s.vp.size=Vector2i(640,360)
	s.cam=load("res://scripts/pet_camera.gd").new()
	s.cam.active=true
	s.cam.cam=Camera3D.new()
	cam=s.cam.cam
	s.vp.add_child(cam)
	cam.current=true
	cam.position=Vector3(0.,1.2,4.)
	m.players.append(s)

func run():
	setup_stage()
	for spec in Characters.STARTERS+[Characters.SLUG]:
		if not OS.get_cmdline_user_args().is_empty() and spec.model not in OS.get_cmdline_user_args():continue
		await spawn(spec)
		await roster()
		if p.who=="stiffles":
			await inventory()
			await split_screen()
			await combat()
		if p.who=="super_slug":await flight()
		p.queue_free()
		await frames(2)
	s.cam.free()
	m.queue_free()
	await frames(3)
	print("SPICY JUI QA ",checks-failures,"/",checks)
	quit(1 if failures or checks==0 else 0)
