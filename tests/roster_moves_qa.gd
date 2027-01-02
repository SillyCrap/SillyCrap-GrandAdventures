extends SceneTree
## Isolated real player rigs and physics. No Main scene, network or save writes.
## godot --headless --path . --fixed-fps 60 -s tests/roster_moves_qa.gd
class Stage extends Node3D:
	var players := []
	var guest := false
	var net
	var folk
	var active := false
	func is_playing(): return true
	func local_split_menu_mode(): return false
	func all_pets(): return players.map(func(row): return row.pet)
	func can_body_check(_p): return active

class Pad extends StaticBody3D:
	var count := 0
	var live := true
	var direction := Vector3.ZERO
	func accept_player_ram(p,dir,_strength,epoch):
		count += 1
		live = live and p.moves.sweep_live and epoch == p.snow_ram_epoch
		direction = dir
		return true

var stage: Stage
var p
var checks := 0
var errors := 0
var actual := {}
var dodges := {}
var hints := {}
var start := Vector3(0,50.02,-12)

func _initialize(): run.call_deferred()

func check(value: bool, label: String):
	checks += 1
	if not value:
		errors += 1
		printerr("FAIL ",p.who if is_instance_valid(p) else "roster"," ",label)

func frames(n: int):
	for k in n:
		await physics_frame

func solid(node: StaticBody3D,at: Vector3,size: Vector3):
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	node.add_child(col)
	node.position = at
	stage.add_child(node)

func reset():
	p.forced = {"move":Vector3.ZERO}
	p.facing = Vector3.BACK
	p.model_root.rotation.y = 0.
	p.position = start
	p.velocity = Vector3.ZERO
	await frames(9)

func run():
	stage = Stage.new()
	root.add_child(stage)
	stage.add_to_group("stiffles_graphics_host")
	stage.add_to_group("snow_enemy_encounter_director")
	solid(StaticBody3D.new(),Vector3(0,49.5,0),Vector3(160,1,160))
	for spec in Characters.STARTERS+[Characters.SLUG]:
		if not OS.get_cmdline_user_args().is_empty() and not spec.model in OS.get_cmdline_user_args(): continue
		p = load("res://scripts/pet.gd").new()
		p.setup(spec,"p1_")
		p.position = start
		p.forced = {"move":Vector3.ZERO}
		stage.add_child(p)
		stage.players = [{"pet":p,"leaving":false,"remote":false,"slot":1}]
		await reset()
		check(p.is_on_floor(),"ground")
		var guide: String = p.moves.hint(p.who,true)
		check("RB" in guide and "X" in guide and not hints.has(guide),"own controls on roster card")
		hints[guide]=true
		check("RB" in p.moves.hint(p.who,false),"network card")
		if p.who not in ["larry","super_slug"]:
			var lib: AnimationLibrary = p.anim.get_animation_library("moves")
			check(lib != null,"private library slot")
			for key in lib.get_animation_list():
				var clip := lib.get_animation(key)
				check(clip.loop_mode == Animation.LOOP_NONE and clip.length >= .3,str(key)+" duration")
				var moving := 0
				for track in clip.get_track_count():
					if clip.track_get_type(track)!=Animation.TYPE_ROTATION_3D: continue
					var path := clip.track_get_path(track)
					var node = p.anim.get_node(p.anim.root_node).get_node_or_null(NodePath(path.get_concatenated_names()))
					check(node == p.rig.sk and node.find_bone(path.get_subname(0)) >= 0,str(path))
					var a: Quaternion = clip.track_get_key_value(track,0)
					var end: Quaternion = clip.track_get_key_value(track,clip.track_get_key_count(track)-1)
					check(a.angle_to(end)<.005,str(key)+" recovery "+str(path))
					for i in clip.track_get_key_count(track):
						var b: Quaternion = clip.track_get_key_value(track,i)
						if a.angle_to(b)>.11:
							moving += 1
							break
				check(moving>=3,str(key)+" articulated")
		p.menu_input_blocked = true
		p.forced = {"action":true,"signature":true,"move":Vector3.RIGHT}
		await frames(2)
		p.menu_input_blocked = false
		await frames(1)
		check(p.moves.clip.is_empty() and p._larry_pose=="" and p._casey_arc<0 and not p.winding,"modal consumed")
		await reset()
		var before: Vector3 = p.position
		p.forced = {"signature":true,"move":Vector3.RIGHT}
		await frames(1)
		p.forced = {"move":Vector3.ZERO}
		await frames(8)
		var dodge: String = p.cur_anim
		check((p.moves.evading and dodge.begins_with("moves/")) or dodge.begins_with("larry_dodge"),"real dodge "+dodge)
		check(not dodges.has(dodge),"distinct evasion")
		dodges[dodge]=true
		check(not p.scooting and p.butt<=0 and p.glide<=0 and not p.winding and p._casey_arc<0,"no borrowed action")
		check(not p.has_meta("special_drink") and not p.has_meta("cheeks_honk_pose_until"),"no two specials")
		await frames(33)
		var delta: Vector3 = p.position-before
		check(delta.length()>.46 and delta.length()<4.0,"controlled distance "+str(delta))
		check(not p.moves.evading,"evade ends")
		if p.who=="super_slug":
			check(p.model.swig==0,"no dodge milk")
		await frames(34)
		await reset()
		p.forced = {"signature":true,"move":Vector3.LEFT}
		await frames(1)
		p.forced = {"move":Vector3.ZERO}
		await frames(9)
		check(p.cur_anim!=dodge,"opposite animation")
		await frames(33)
		var reverse: Vector3 = p.position-before
		check(delta.x*reverse.x<-.008 and absf(delta.x+reverse.x)<.09,"mirror displacement")
		await frames(35)
		await reset()
		await attack()
		print("MOVE ",p.who," ",dodge," ",delta.snapped(Vector3.ONE*.01))
		await specials()
		if p.who in ["carl","belton","alf","cheeks","walter","ram","ralph","gomez","cat_frantic"]:
			await blocked_strike()
		await reset()
		p.forced={"signature":true,"move":Vector3.RIGHT}
		await frames(4)
		check(p.die(Vector3.LEFT),"physical interrupt")
		check(p.moves.clip.is_empty() and p._larry_pose=="" and p._casey_arc<0 and not p.moves.sweep_live,"all actions yielded")
		p.queue_free()
		stage.players=[]
		await frames(4)
	if OS.get_cmdline_user_args().is_empty():
		check(dodges.size()==13 and actual.size()==13 and hints.size()==13,"every playable covered")
	stage.queue_free()
	await frames(3)
	print("ROSTER MOVES QA ",checks-errors,"/",checks)
	quit(1 if errors else 0)

func attack():
	var pad := Pad.new()
	var dir := Vector3.FORWARD if p.who=="carl" else Vector3.BACK
	var dist := {"casey":1.72,"walter":1.8,"ralph":1.32,"belton":1.15}.get(p.who,1.02) as float
	if p.who not in ["larry","stiffles","super_slug"]:
		solid(pad,start+dir*dist+Vector3.UP*.65,Vector3(.3,1.27,.3))
	else:
		pad.free()
	stage.active = true
	p.forced={"action":true,"action_held":true,"move":Vector3.BACK if p.who=="alf" else Vector3.ZERO}
	await frames(2)
	p.forced={"move":Vector3.ZERO,"action_held":p.who=="larry"}
	await frames(6)
	var title: String = p.cur_anim
	match p.who:
		"stiffles": check(p.butt>0 and title=="headbutt","real headbutt")
		"larry": check(p.scooting and title=="scoot","real scoot")
		"super_slug":
			title=p.snow_ram_kind
			check(title=="slug_check" and p._snow_slug_ram_until>p.power_t,"admitted check")
		_:
			if p.who == "belton":
				await frames(4)
				var boxer: Skeleton3D = p.rig.sk
				var guard := boxer.get_bone_global_pose(boxer.find_bone("front_hoof.L")).origin
				var striking := boxer.get_bone_global_pose(boxer.find_bone("front_hoof.R")).origin
				var muzzle := boxer.get_bone_global_pose(boxer.find_bone("jaw")).origin
				check(guard.distance_to(muzzle)>.14 and striking.distance_to(muzzle)>.14,"guard clears muzzle")
				check(striking.z>muzzle.z+.05 and striking.y>guard.y,"rising cross extends forward")
			check(title=="moves/"+p.moves.ATTACK[p.who][0],"own attack "+title)
			check(not p.scooting and not p.winding and p.glide<=0 and p.butt<=0,"no proxy")
	check(not actual.has(title),"distinct strike")
	actual[title]=true
	if p.who=="larry": await frames(10)
	p.forced={"move":Vector3.ZERO}
	await frames(54)
	if is_instance_valid(pad):
		check(pad.count==1,"one real target contact "+str(pad.count))
		if p.who!="casey":
			check(pad.live and pad.direction.dot(dir)>.2,"valid contact window")
		pad.queue_free()
	await frames(22)
	check(p.moves.clip=="" and not p.scooting and not p.winding and p.glide<=0 and p.charging<=0 and p.butt<=0,"recovery")
	stage.active = false

func specials():
	await reset()
	match p.who:
		"alf":
			p.forced={"action":true}
			await frames(42)
			check(p.guitar_visual!=null and p.guitar_visual.pose.rear>.8 and not p.scooting,"standing strum")
			p.forced={"action":true}
			await frames(4)
			check(p.glide<=0 and not p.scooting,"no cooldown glide")
			p.forced={"move":Vector3.BACK}
			await frames(35)
		"casey":
			p.forced={"signature":true}
			await frames(4)
			check(p._casey_bottle.trick=="flip" and p._casey_arc<0,"same bottle to mouth")
			await frames(225)
			check(p._casey_bottle.drinks==1 and p._casey_bottle.trick=="","swig finished once")
			stage.net={"mode":1}
			await frames(2)
			var dummy := Pad.new()
			solid(dummy,start+Vector3(0,.5,1.05),Vector3(.28,.98,.28))
			p.forced={"action":true}
			await frames(14)
			check(p.cur_anim=="moves/farrier_stomp" and not is_instance_valid(p._casey_bottle),"network stance")
			await frames(35)
			check(dummy.count==1 and dummy.live,"stomp hit once on host")
			dummy.queue_free()
			stage.net=null
		"cheeks":
			p.forced={"signature":true}
			await frames(8)
			check(p.cur_anim=="chick_rally" and is_finite(p._cheeks_honk_fire),"horn windup")
			check(p.anim.get_animation("moves/wing_clap").find_track(p.anim.get_animation("chick_rally").track_get_path(p.anim.get_animation("chick_rally").get_track_count()-1),Animation.TYPE_BLEND_SHAPE)>=0,"clap resets beak")
			await frames(10)
			check(not is_finite(p._cheeks_honk_fire),"horn fired once")
			await frames(48)
		"ralph":
			p.forced={"action":true,"action_held":true}
			await frames(64)
			check(p.get_children().any(func(c):return c.get("kind")=="honey haze"),"wind-borne smoke")
		"super_slug":
			p.forced={"action":true}
			await frames(5)
			check(p._snow_slug_ram_until<p.power_t and p.glide<=0,"no check outside encounter")
			p.forced={"jump":true,"hold":true,"signature":true}
			await frames(28)
			check(p.model.swig>0 and p.position.y>52. and not p.moves.evading,"milk with flight")
			p.forced={"move":Vector3.ZERO}
			await frames(146)

func blocked_strike():
	await reset()
	var sign_z := -1.0 if p.who=="carl" else 1.0
	var barrier := StaticBody3D.new()
	var dummy := Pad.new()
	solid(barrier,start+Vector3(0,1,.60*sign_z),Vector3(7,2,.08))
	solid(dummy,start+Vector3(0,.6,1.02*sign_z),Vector3(.30,1.16,.30))
	await frames(3)
	p.forced={"action":true,"move":Vector3.BACK if p.who=="alf" else Vector3.ZERO}
	await frames(1)
	p.forced={"move":Vector3.ZERO}
	await frames(8)
	check(not p.moves.clip.is_empty(),"wall test attack actually launched")
	var flash := false
	for i in 54:
		await physics_frame
		flash = flash or (is_instance_valid(p._strike_flash) and p._strike_flash.visible)
	check(not flash,"wall stops the contact accent")
	check(dummy.count==0 and p.position.z*sign_z<start.z*sign_z+.5,"wall shields target")
	barrier.queue_free()
	dummy.queue_free()
	await frames(20)
