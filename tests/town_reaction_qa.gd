extends SceneTree
## Drive the actual Npc animation controller and imported rigs on a flat
## collision floor. Sample the output during the SkeletonModifier callback.
const SLIDE := preload("res://scripts/visual/chick_slide.gd")
const RESIDENTS := [
	["rat", "keeper", "Noodles"], ["ratkid", "ratkid", "Pip"],
	["yak", "yak", "Moo Shu"], ["badger", "local", "The Front of the Queue"],
	["badger", "cop", "Officer Brock"], ["chick", "chick", "Chick 1"],
	["walter", "penguin", "Penguin 1"],
]
var passed := 0
var failed := 0
var result := Vector3.ZERO
var sk: Skeleton3D
var head: int
var before: Basis
var held := {}
var stable := true
var original_tail := Vector3.ZERO
var tail_shift := 0.0
var dt := 1.0 / 60.0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok:passed += 1
	else:
		failed += 1
		printerr("FAIL ", label)

func _sample() -> void:
	var pose := sk.get_bone_global_pose(head).basis.orthonormalized()
	result = (pose * before.inverse()).get_euler()
	for id in held:
		if not sk.get_bone_global_pose(id).is_equal_approx(held[id]):stable = false
	var tail := sk.find_bone("tail.tip")
	if tail >= 0:
		var tip := sk.get_bone_global_pose(tail).origin
		tail_shift = maxf(tail_shift, tip.distance_to(original_tail))
		if absf(tip.y - original_tail.y) > .00001:stable = false

func _step(n, seconds: float, turn := 0.0) -> void:
	for i in maxi(1, roundi(seconds / dt)):
		n.facing = wrapf(n.facing + turn * dt, -PI, PI)
		n.clock += dt
		n._animate(dt)
		n.anim.advance(dt)
		before = sk.get_bone_global_pose(head).basis.orthonormalized()
		for id in held:held[id] = sk.get_bone_global_pose(id)
		var tail := sk.find_bone("tail.tip")
		if tail >= 0:original_tail = sk.get_bone_global_pose(tail).origin
		result = Vector3.ZERO
		sk.advance(dt)
		await process_frame

func _resident(row: Array, hz: int) -> void:
	dt = 1.0 / hz
	var n = load("res://scripts/npc.gd").new()
	n.setup({"model": row[0], "role": row[1], "name": row[2], "vary": false,
		"height": 1.0, "face": PI - .12, "at": Vector3.ZERO}, null)
	root.add_child(n)
	n.set_physics_process(false)
	n.next_fidget = INF
	var label := "%s %d Hz " % [row[2], hz]
	await physics_frame
	n.position.y = .003
	n.velocity = Vector3.DOWN * 3.0
	n.move_and_slide()
	check(n.is_on_floor() and is_instance_valid(n._town_reaction), label + "grounded and mounted")
	sk = n.face_pose.get_parent()
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	n.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	n._town_reaction.modification_processed.connect(_sample)
	head = sk.find_bone("head")
	held.clear()
	stable = true
	tail_shift = 0.0
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).get_slice(".", 0) in ["root","hips","chest","wrist","paw_digits","foot","frontfetlock","backfetlock","toe_pad","toe_fan"]:
			held[i] = Transform3D.IDENTITY
	var at: Vector3 = n.position
	n.state = "walk"
	n.velocity = Vector3.BACK * n.speed
	await _step(n, dt)
	check(not n._town_reaction.active, label + "no spawn impulse")
	await _step(n, .30, 3.2)
	var lead := result.y
	check(lead > .08 and lead < .39, label + "positive turn through PI")
	await _step(n, .30, -3.2)
	check(result.y < -.06 and result.y > -.39, label + "turn reversal")
	if row[0] in ["rat", "ratkid"]:check(tail_shift > .018, label + "tail follows")
	check(n.position == at and n.velocity == Vector3.BACK * n.speed, label + "no motion writes")
	n.velocity = Vector3.ZERO
	n.state = "idle"
	await _step(n, .13)
	var dip := result.x
	check(dip > .028 and dip < .25, label + "brake dip")
	await _step(n, 1.6)
	check(result.length() < .002, label + "settles")
	var visitor := Node3D.new()
	root.add_child(visitor)
	visitor.position = at + Vector3(.9,0,2).rotated(Vector3.UP, n.facing)
	n.state = "listen"
	n.listening_to = visitor
	await _step(n, .32)
	check(result.y > .28 and result.y < .51, label + "listens on target")
	n.state = "idle"
	n.listening_to = null
	visitor.position = at + Vector3(-.9,0,2).rotated(Vector3.UP, n.facing)
	if row[1] == "keeper":n._town_reaction.greet(visitor)
	else:n.extra["talking_to"] = visitor
	await _step(n, .4)
	check(result.y < -.27, label + "customer or conversation")
	n.extra.erase("talking_to")
	visitor.free()
	await _step(n, dt)
	n.play_act()
	await _step(n, dt)
	check(not n._town_reaction.active and n.cur_anim == "act", label + "action owns pose")
	n.act_until = 0.0
	await _step(n, .14, 4.0)
	n.state = "flung"
	await _step(n, dt)
	check(not n._town_reaction.active, label + "flung owns pose")
	check(stable, label + "root, paw, foot chains and tail height unchanged")
	n.state = "idle"
	n.stream_visual = true
	var old_layer: WeakRef = weakref(n._town_reaction)
	n.release_visual()
	check(old_layer.get_ref() == null and n._town_reaction == null, label + "release")
	n.mount_visual(load(n.visual_path()))
	check(is_instance_valid(n._town_reaction) and not n._town_reaction.active, label + "fresh remount")
	print(label, "lead=", lead, " brake=", dip, " tail=", tail_shift)
	n.free()

func _slide() -> void:
	var scene := load("res://assets/models/folk/chick.glb") as PackedScene
	var m := scene.instantiate()
	var other := scene.instantiate()
	root.add_child(m)
	var player: AnimationPlayer = m.find_children("*","AnimationPlayer",true,false)[0]
	var peer: AnimationPlayer = other.find_children("*","AnimationPlayer",true,false)[0]
	var rig: Skeleton3D = m.find_children("*","Skeleton3D",true,false)[0]
	check(SLIDE.install(player, rig), "chick crouch installed")
	check(not SLIDE.install(player, rig) and not peer.has_animation("crouch"), "clip stays private")
	player.play("crouch")
	var drift := 0.0
	var tuck := 0.0
	var wing := 0.0
	var hip := rig.find_bone("hips")
	var arm := rig.find_bone("upperarm.L")
	for frame in 121:
		player.seek(.73 * frame / 120.0, true)
		tuck = maxf(tuck, rig.get_bone_global_rest(hip).origin.y - rig.get_bone_global_pose(hip).origin.y)
		wing = maxf(wing, rig.get_bone_pose_rotation(arm).angle_to(rig.get_bone_rest(arm).basis.get_rotation_quaternion()))
		for name in ["foot.L","foot.R","toe_fan.L","toe_fan.R"]:
			var id := rig.find_bone(name)
			drift = maxf(drift, rig.get_bone_global_pose(id).origin.distance_to(rig.get_bone_global_rest(id).origin))
	check(tuck > .046 and wing > .55, "visible tuck and balance")
	check(drift < .0005, "both feet and toe fans remain planted")
	print("Slide tuck=", tuck, " max foot drift=", drift)
	m.free()
	other.free()

func _run() -> void:
	var ground := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10,1,10)
	col.shape = box
	ground.add_child(col)
	ground.position.y = -.5
	root.add_child(ground)
	_slide()
	for hz in [30,60,120]:
		for row in RESIDENTS:await _resident(row,hz)
	ground.free()
	print("TOWN REACTION SUMMARY ", passed, "/", passed + failed)
	quit(1 if failed else 0)
