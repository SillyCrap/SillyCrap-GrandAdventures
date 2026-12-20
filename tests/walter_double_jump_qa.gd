extends SceneTree
## Run in Godot with --headless --fixed-fps 60 --script tests/walter_double_jump_qa.gd.
func _initialize() -> void:
	run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0, 0)
	var p1 = game.player(1)
	var p2 = game.join(2,101)
	if not check(p2 != null and game.play_as(p2,"Walter"),"Cannot select actual playable Walter in seat 2"):
		return
	var bird = p2.pet
	var goat = p1.pet
	var slab := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(64,1,64)
	floor_shape.shape=box
	slab.add_child(floor_shape)
	slab.position=Vector3(75,260,65)
	game.add_child(slab)
	bird.global_position=slab.position+Vector3.UP*1.2
	goat.global_position=slab.position+Vector3(16,1.2,0)
	bird.forced={"move":Vector3.ZERO}
	goat.forced={"move":Vector3.ZERO}
	await frames(18)
	if not check(bird.is_on_floor() and goat.is_on_floor() and bird.anim.has_animation("flap"),"Launch pad or real flipper animation is missing"):
		return
	var y0: float =bird.global_position.y
	var other: Vector3 =goat.global_position
	bird.forced={"jump":true,"hold":true}
	await frames(1)
	bird.forced={"hold":true}
	await frames(16)
	if not check(bird.global_position.y-y0>.35 and bird.global_position.y-y0<.72 and bird.tilt>.17 and bird.walter_flight==0.0,"First press did not produce the low nose-down belly flop"):
		return
	var start: Vector3 =bird.global_position
	bird.forced={"jump":true,"hold":true,"move":Vector3.RIGHT}
	await frames(1)
	bird.forced={"hold":true,"move":Vector3.RIGHT}
	await frames(9)
	var early_gain: float = bird.global_position.y-start.y
	if not check(bird.walter_flight>0.9 and bird.cur_anim=="flap" and early_gain>0.05 and early_gain<.45,
		"Second jump did not start actual powered rise and flipper animation"):
		return
	var wing_rig: Skeleton3D = bird._find_skeleton(bird.model)
	if not check(is_instance_valid(wing_rig), "Walter's animated skeleton wasn't found"):
		return
	var left: int = wing_rig.find_bone("upperarm.L")
	var right: int = wing_rig.find_bone("upperarm.R")
	if not check(left >= 0 and right >= 0, "Walter did not expose both flipper pivots"):
		return
	var initial_left: Quaternion = wing_rig.get_bone_pose_rotation(left)
	var initial_right: Quaternion = wing_rig.get_bone_pose_rotation(right)
	var max_left := 0.0
	var max_right := 0.0
	for frame in 13:
		await physics_frame
		max_left = maxf(max_left, initial_left.angle_to(wing_rig.get_bone_pose_rotation(left)))
		max_right = maxf(max_right, initial_right.angle_to(wing_rig.get_bone_pose_rotation(right)))
	if not check(max_left > 0.15 and max_right > 0.15 and bird.cur_anim == "flap",
		"Flap clip selected but a flipper did not actually animate"):
		return
	print("WALTER FLIPPERS: left %.1f°, right %.1f° rotation while steering" % [rad_to_deg(max_left),rad_to_deg(max_right)])
	if not check(bird.global_position.y>start.y+early_gain+.45,"Flapping did not build more height after the opening beat"):
		return
	var remaining: float =bird.walter_flight
	bird.forced={"jump":true,"hold":true,"move":Vector3.RIGHT}
	await frames(2)
	bird.forced={"move":Vector3.RIGHT}
	await frames(38)
	if not check(bird.walter_flight<remaining-.55 and bird.global_position.x>start.x+3.0 and goat.global_position.distance_to(other)<.25,
		"Third tap refreshed flight, steering failed, or the other seat moved"):
		return
	bird.forced={"move":Vector3.ZERO}
	await frames(112)
	if not check(bird.is_on_floor() and bird.walter_flight==0.0 and bird.jumps==1,"Landing did not end/reset the flutter"):
		return
	bird.forced={"jump":true,"hold":true}
	await frames(1)
	bird.forced={"hold":true}
	await frames(14)
	bird.forced={"jump":true,"hold":true}
	await frames(2)
	if not check(bird.walter_flight>0.0,"Second flight was blocked after landing"):
		return
	bird.forced={"move":Vector3.ZERO}
	bird.set_meta("passing",true)
	bird.frozen=true
	await frames(2)
	if not check(bird.walter_flight==0.0,"Transport did not cancel flight"):
		return
	print("WALTER DOUBLE JUMP PASS: ground jump, real flap rise, steering, no third jump, other seat unaffected, land/reset and transport guard")
	game.queue_free()
	await process_frame
	quit()
