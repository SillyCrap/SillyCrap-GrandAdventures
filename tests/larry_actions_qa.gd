extends SceneTree
## Run with godot --headless --fixed-fps 60 -s tests/larry_actions_qa.gd
## Real animation, input, cloth, smoke, collision and death on an isolated floor.
var checks := 0
var failures := 0
var stage: Node3D
var actor
var sk: Skeleton3D
var wakes := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("LARRY FAIL ",label)
		failures += 1


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func slab(at: Vector3, extent: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = extent
	shape.shape = box
	body.add_child(shape)
	body.position = at
	stage.add_child(body)
	return body


func joint(name_: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(name_)).origin


func plumes(where: Node, kind: String) -> Array:
	return where.get_children().filter(func(c):return c is SmokePlume and c.kind == kind)


func run() -> void:
	stage = Node3D.new()
	root.add_child(stage)
	slab(Vector3(0,49.5,0),Vector3(190,1,190))
	var game = root.get_node("Game")
	game.set_checkpoint(Vector3(0,50.10,0),1)
	actor = load("res://scripts/pet.gd").new()
	actor.setup(Characters.named("Larry"),"p1_")
	actor.position = Vector3(0,50.03,-24)
	actor.facing = Vector3.BACK
	actor.forced = {"move":Vector3.ZERO}
	stage.add_child(actor)
	actor.respawned.connect(func():wakes+=1)
	sk = actor.rig.sk
	await ticks(16)
	check(actor.is_on_floor(),"grounded")
	var player: AnimationPlayer = actor.anim
	for key in ["scoot","leap","larry_jab","larry_dodge_l","larry_dodge_r"]:
		var clip := player.get_animation(key)
		check(clip != null and clip.get_track_count()==20,key+" installed")
		var looping: bool = key in ["scoot","leap"]
		check((clip.loop_mode==Animation.LOOP_LINEAR)==looping,key+" loop policy")
		if looping:
			for track in clip.get_track_count():
				var last := clip.track_get_key_count(track)-1
				var a = clip.track_get_key_value(track,0)
				var b = clip.track_get_key_value(track,last)
				check(a.is_equal_approx(b),key+" seamless "+str(clip.track_get_path(track)))
	var tall: float = actor.col.shape.size.y
	actor.forced = {"action":true,"action_held":true}
	await ticks(26)
	check(actor.cur_anim=="scoot" and actor.scooting and actor.col.shape.size.y < tall,"seated under-log collision")
	var left := false
	var right := false
	var worst := 0.0
	for i in 78:
		await physics_frame
		var l := joint("FL_hoof")
		var r := joint("FR_hoof")
		left = left or l.y-r.y > .05
		right = right or r.y-l.y > .05
		worst = maxf(worst,absf(minf(l.y,r.y)+.65845))
		check(joint("hips").y<-.45 and joint("BL_hoof").z>joint("hips").z+.34,"seated throughout")
	check(left and right and worst<.018,"alternating pull with a low front pad")
	actor.forced = {"move":Vector3.ZERO}
	await ticks(25)
	check(not actor.scooting and is_equal_approx(actor.col.shape.size.y,tall),"standing height restored")
	actor.forced = {"action":true}
	await ticks(13)
	check(actor.cur_anim=="leap" and actor.glide>0 and player.speed_scale>0,"tap launches live animation")
	var wraps := 0
	var clock := player.current_animation_position
	var trail = actor._glide_trail
	check(is_instance_valid(trail) and trail._alive>0 and trail._paint.shader==SmokePlume.SHADER,"billow shader emitting")
	for i in 60:
		await physics_frame
		if player.current_animation_position < clock: wraps += 1
		clock = player.current_animation_position
		for leg: String in ["FL","FR","BL","BR"]:
			var reach := joint(leg+"_hoof")-joint(leg+"_upper")
			check(reach.z>.31 and absf(reach.y)<.10,leg+" forward throughout flight")
		check(joint("FL_hoof").y-joint("BL_hoof").y>.14,"two distinct rows of hooves")
	check(wraps>=1 and actor.glide>0 and plumes(actor,"fart flight").size()==1,"one looping flight and plume")
	check(trail.box.size.z>2. and trail.global_position.distance_to(actor._exhaust())<.46,"moving nozzle, world-space wake")
	actor.forced = {"move":-actor.facing,"signature":true}
	await ticks(2)
	check(actor.glide<=0 and not trail.running and actor._larry_pose.is_empty(),"brake cuts thrust, no air dodge")
	actor.forced = {"move":Vector3.ZERO}
	await ticks(78)
	check(actor.is_on_floor() and not is_instance_valid(trail),"landed, plume reclaimed")
	actor.facing = Vector3.BACK
	actor.menu_input_blocked = true
	actor.forced = {"signature":true}
	await ticks(2)
	actor.menu_input_blocked = false
	await ticks(2)
	check(actor._larry_pose.is_empty(),"no buffered dodge through a modal")
	for side in [1.,-1.]:
		var start: Vector3 = actor.position
		actor.forced = {"move":Vector3.RIGHT*side,"signature":true}
		await ticks(2)
		actor.forced = {"move":Vector3.ZERO}
		check(actor.cur_anim==("larry_dodge_l" if side>0 else "larry_dodge_r"),"sidestep follows input")
		await ticks(24)
		var distance: float = (actor.position.x-start.x)*side
		check(distance>1.1 and distance<1.6 and actor.facing.dot(Vector3.BACK)>.99,"real lateral motion")
		actor.forced = {"signature":true}
		await ticks(4)
		check(actor._larry_pose.is_empty(),"repeat press respects cooldown")
		await ticks(25)
	var wall := slab(actor.position+Vector3(1,.8,0),Vector3(.2,2,5))
	var before: Vector3 = actor.position
	actor.forced = {"move":Vector3.RIGHT,"signature":true}
	await ticks(2)
	actor.forced = {"move":Vector3.ZERO}
	await ticks(26)
	check(actor.position.x-before.x < .45,"dodge respects wall")
	wall.queue_free()
	var powers = load("res://scripts/powers.gd")
	powers.grant(actor,"gloves")
	actor.forced = {"action":true}
	await ticks(6)
	check(actor.cur_anim=="larry_jab" and joint("FR_hoof").z>joint("FR_upper").z+.26,"glove extends with foreleg")
	check(actor.model_root.position.z==0 and not actor.scooting and actor.glide<=0,"no root tween or launch")
	await ticks(23)
	powers.end(actor)
	await effects()
	await deaths()
	stage.free()
	print("LARRY ACTIONS QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)


func effects() -> void:
	actor._idle_fart()
	var bee = load("res://scripts/props/mine_bee.gd").new()
	bee.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(bee)
	bee.position = actor.position+Vector3(2,1,0)
	bee.fart()
	await ticks(14)
	for owner_node in [actor,stage]:
		var clouds := plumes(owner_node,"fart")
		check(clouds.size()==1 and clouds[0]._alive>0 and clouds[0]._paint.shader==SmokePlume.SHADER,"one billowing green burst")
	check(bee.farts==1,"bee effect keeps gameplay counter")
	var story = load("res://scripts/story.gd").new()
	stage.add_child(story)
	var honey := Node3D.new()
	stage.add_child(honey)
	honey.add_to_group("honey")
	honey.position = actor.position+Vector3(5,1,0)
	story.honey_smoke(actor)
	await ticks(5)
	var scent = plumes(actor,"map scent")[0]
	check(scent.global_basis.y.x>.95,"scent points to honey")
	honey.position.x -= 10.
	await ticks(34)
	check(scent.global_basis.y.x<-.95,"scent re-aims")
	honey.queue_free()
	var cloud = load("res://scripts/death_impact_fx.gd").new().setup("smoke",actor.position,Vector3.RIGHT,1.,796)
	stage.add_child(cloud)
	var batch: MultiMesh = cloud.globs.multimesh
	check(batch.use_custom_data and batch.mesh.material.shader==SmokePlume.SHADER,"impact billows")
	await ticks(128)
	check(plumes(stage,"fart").is_empty() and plumes(actor,"fart").is_empty(),"bursts expire")
	check(not is_instance_valid(cloud),"impact expires")
	check(not is_instance_valid(scent),"no lingering scent after pickup")


func deaths() -> void:
	var scarf = actor.find_child("LarryClothSolver",true,false)
	var powers = load("res://scripts/powers.gd")
	for key in ["scoot","leap","larry_jab","larry_dodge_l"]:
		await ticks(29)
		actor.facing = Vector3.BACK
		match key:
			"scoot": actor.forced={"action":true,"action_held":true}
			"leap": actor.forced={"action":true}
			"larry_jab":
				powers.grant(actor,"gloves")
				actor.forced={"action":true}
			_: actor.forced={"signature":true,"move":Vector3.RIGHT}
		await ticks(9)
		check(actor.cur_anim==key,"entered "+key)
		var hard: bool = key=="leap"
		var previous := wakes
		check(actor.die(Vector3(.35,0.,1.),hard),"accepted hit")
		actor.forced={"move":Vector3.ZERO}
		await ticks(2)
		var death = actor.death_rig
		check(not actor.anim.is_playing() and actor._larry_pose.is_empty() and not actor.scooting and actor.glide==0,"animation yields to death")
		check(is_instance_valid(death) and death.bodies.size()>20 and death.joints.size()==death.bodies.size()-1,"connected full-body ragdoll")
		for hinge in death.joints:
			check(hinge.swing_span<1.2 and hinge.twist_span<.65,"bounded physical joint")
		var start: Vector3 = death.anchor()
		await ticks(45)
		check(not actor.death_impact_shown and death.anchor().distance_to(start)>.06,"physics drives most of the collapse")
		scarf._update_anchors()
		var neck: Transform3D = death.attachment_pose(scarf._neck)*scarf._neck_rest_inv
		check((scarf._pose_n.origin*scarf._asset_scale).distance_to(neck.origin)<.002,"neck and scarf stay together")
		await ticks(26)
		check(actor.death_impact_shown==hard,"only severe impact gets late effect")
		await ticks(22)
		check(not actor.death_active and wakes==previous+1 and actor._larry_pose.is_empty() and not actor.col.disabled,"clean single respawn")
		check(is_equal_approx(actor.col.shape.size.y,actor.box_h) and actor.model.visible and actor.cur_anim!=key,"restored standing body")
		powers.end(actor)
