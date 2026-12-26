extends SceneTree
## Actual ordinary player rig. Run headless with --fixed-fps 60.
const SOURCE := preload("res://assets/models/stiffles.glb")
const RUN := preload("res://animations/stiffles_run.tres")
const FEET := ["FL", "FR", "BL", "BR"]
var passed := 0
var failed := 0
var tip_min := INF
var tip_max := -INF
var sampled := 0
var bell_peak := 0.0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error(why)


func seams(node: MeshInstance3D) -> void:
	var arrays := node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var seen := {}
	var split := 0
	for i in points.size():
		var row := {}
		for j in range(i*4, i*4+4):
			if weights[j] > 0:
				row[ids[j]] = weights[j]
		if seen.has(points[i]) and seen[points[i]] != row:
			split += 1
		seen[points[i]] = row
	print(node.name, " | ", points.size(), " rows, ", points.size()-seen.size(), " copies, ", split, " split weights")
	check(points.size() > seen.size() and split == 0, "same-point seam weights")


func feet(model: Node3D) -> void:
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var anim := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var lib := anim.get_animation_library(&"").duplicate() as AnimationLibrary
	lib.add_animation(&"qa", RUN)
	anim.remove_animation_library(&"")
	anim.add_animation_library(&"", lib)
	anim.play(&"qa", 0)
	var tilt := 0.0
	var drift := 0.0
	var flex := 0.0
	var previous := {}
	var max_step := 0.0
	var floor_hits := [0,0,0,0]
	var lift := [0.0,0.0,0.0,0.0]
	for j in 193:
		anim.seek(RUN.length * j / 192.0, true)
		anim.advance(0)
		for k in 4:
			var name_: String = FEET[k]
			var foot := sk.find_bone(name_ + "_hoof")
			var hoof := sk.get_bone_global_pose(foot)
			var diff := hoof.origin - sk.get_bone_global_rest(foot).origin
			var angle := hoof.basis.y.angle_to(Vector3.DOWN)
			tilt = maxf(tilt, angle)
			lift[k] = maxf(lift[k], diff.y)
			if absf(diff.y) < .002 and angle < .04:
				floor_hits[k] += 1
				drift = maxf(drift, absf(diff.x))
			var lower := sk.get_bone_global_pose(sk.find_bone(name_ + "_lower")).origin
			var upper := sk.get_bone_global_pose(sk.find_bone(name_ + "_upper")).origin
			flex = maxf(flex, (lower - upper).angle_to(hoof.origin - lower))
			for suffix in ["_lower","_upper","_hoof"]:
				var id := sk.find_bone(name_ + suffix)
				var q := sk.get_bone_pose_rotation(id)
				if previous.has(id):
					max_step = maxf(max_step, q.angle_to(previous[id]))
				previous[id] = q
	print("Stiffles gallop | peak toe ", rad_to_deg(tilt), " knee ", rad_to_deg(flex),
		" sample step ", rad_to_deg(max_step), " lateral stance ", drift, " contacts ", floor_hits)
	check(floor_hits.min() > 18 and lift.min() > .055, "four distinct loaded hooves and recovery")
	check(drift < .001, "no sideways sway during plant")
	check(tilt < deg_to_rad(62) and flex < deg_to_rad(135), "no inversion or folded knee")
	check(max_step < deg_to_rad(12), "smooth joint velocities across cycle")
	for t in RUN.get_track_count():
		var a: Variant = RUN.track_get_key_value(t, 0)
		var b: Variant = RUN.track_get_key_value(t, RUN.track_get_key_count(t)-1)
		check(a.is_equal_approx(b) or (a is Quaternion and a.angle_to(b) < .001), "loop " + str(RUN.track_get_path(t)))


func measure(sk: Skeleton3D) -> void:
	var t := sk.find_bone("tongue_3")
	var tip := sk.get_bone_pose_rotation(t).angle_to(sk.get_bone_rest(t).basis.orthonormalized().get_rotation_quaternion())
	tip_min = minf(tip_min, tip)
	tip_max = maxf(tip_max, tip)
	var b := sk.find_bone("bell")
	bell_peak = maxf(bell_peak, sk.get_bone_pose_rotation(b).angle_to(sk.get_bone_rest(b).basis.orthonormalized().get_rotation_quaternion()))
	sampled += 1


func run() -> void:
	var model := SOURCE.instantiate() as Node3D
	root.add_child(model)
	seams(model.find_child("Meshy_AI_Goofy*", true, false))
	seams(model.find_child("StifflesArticulatedTongue", true, false))
	feet(model)
	model.free()
	var pet = load("res://scripts/pet.gd").new()
	pet.setup(Characters.named("Stiffles"), "p1_")
	root.add_child(pet)
	pet.set_physics_process(false)
	var sk: Skeleton3D = pet.rig.sk
	var face = sk.get_node("StifflesExpression")
	var springs: SpringBoneSimulator3D = pet.rig.springs
	check(springs.get_joint_count(1) == 3 and springs.get_end_bone_name(1) == &"tongue_3", "free tongue chain")
	check(springs.get_end_bone_direction(2) == SkeletonModifier3D.BONE_DIRECTION_PLUS_Y, "bell axis")
	check(pet.anim.get_animation("idle").loop_mode == Animation.LOOP_LINEAR, "breathing repeats")
	check(pet.anim.get_animation("run") == RUN and pet.anim.has_animation("headbutt"), "live clip selection")
	pet.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	sk.skeleton_updated.connect(measure.bind(sk))
	pet.anim.play("idle", 0)
	pet.rig.look.influence = 0.0
	var min_x := 1.0
	var max_x := -1.0
	var blink := 0.0
	for i in 300:
		# Idle, a real world target, sleep, then his charge face.
		if i == 180:
			pet.rig.look_at_point(sk.to_global(Vector3(1, .2, 2)))
			pet.rig.look.influence = .15
		if i == 208:
			check(face.gaze.x > .1, "looks at a point to his side")
			pet.rig.look.influence = 0.0
			pet.dozing = true
		if i == 249:
			check(face.closure > .99, "fully closed sleep")
			pet.dozing = false
			pet.winding = true
		pet.anim.advance(1.0/60.0)
		sk.advance(1.0/60.0)
		await process_frame
		if i < 180:
			min_x = minf(min_x, face.gaze.x)
			max_x = maxf(max_x, face.gaze.x)
			blink = maxf(blink, face.closure)
	check(max_x - min_x > .22 and blink > .8, "independent idle glances and blink")
	check(face.brow < -.85 and absf(face.gaze.x) < .02 and face.closure < .35, "focused charge")
	print("Stiffles live | samples ", sampled, " tongue tip ", rad_to_deg(tip_min), "..", rad_to_deg(tip_max), " bell peak ", rad_to_deg(bell_peak))
	check(sampled >= 295 and tip_max-tip_min > .025 and bell_peak > .01, "live spring motion")
	pet.winding = false
	await exercise_player(pet, face)
	pet.free()
	print("STIFFLES RIG QA • ", passed, " passed / ", failed, " failed")
	quit(1 if failed else 0)


func exercise_player(pet: Node3D, face: SkeletonModifier3D) -> void:
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(40, 1, 40)
	collision.shape = slab
	floor_body.add_child(collision)
	floor_body.position.y = -.5
	root.add_child(floor_body)
	pet.position = Vector3(0, .08, 0)
	var peer = load("res://scripts/pet.gd").new()
	peer.setup(Characters.named("Stiffles"), "p2_")
	peer.position = Vector3(4, .08, 0)
	root.add_child(peer)
	peer.set_physics_process(false)
	var other = peer.rig.sk.get_node("StifflesExpression")
	check(other != face and other.actor == peer and face.actor == pet, "two independent face controllers")
	for i in 12:
		await physics_frame
		pet.velocity = Vector3.DOWN * 2
		pet.move_and_slide()
	check(pet.is_on_floor(), "player landed on test floor")
	pet.velocity = Vector3(1.45, 0, 0)
	pet._animate(.016)
	check(pet.cur_anim == "walk", "entered walk")
	pet.anim.advance(.42)
	pet.velocity = Vector3(7, 0, 0)
	pet._animate(.016)
	check(pet.cur_anim == "run" and pet.anim.current_animation_position > .1, "kept stride phase")
	pet.velocity = Vector3.ZERO
	pet.winding = true
	pet._animate(.016)
	check(pet.cur_anim == "playbow" and not peer.winding, "paw the ground, isolated")
	pet.winding = false
	pet.charging = .35
	pet._animate(.016)
	check(pet.cur_anim == "run" and pet.anim.speed_scale > 2.0 and peer.charging == 0, "charge gallop")
	pet.charging = 0
	pet.velocity = Vector3.UP * 6
	pet.move_and_slide()
	pet.in_air_t = .3
	pet._animate(.016)
	check(pet.cur_anim == "air", "native jump pose")
	pet.butt = .3
	pet._animate(.016)
	check(pet.cur_anim == "headbutt", "native headbutt")
	peer.free()
	floor_body.free()
