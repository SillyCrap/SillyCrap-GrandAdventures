extends SceneTree
## Real Main and per-seat jump controls. Headless with a disposable save profile.


func _initialize() -> void:
	call_deferred("run")


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok


func tap(action: StringName, hold_ticks := 1) -> void:
	Input.action_press(action)
	await ticks(hold_ticks)
	Input.action_release(action)


func place(p, x: float) -> void:
	p.global_position = Vector3(x, 263.0, 64.0)
	p.velocity = Vector3.ZERO


func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	await process_frame
	game.start(0, 0)
	var p1 = game.player(1)
	var p2 = game.join(2, 1)
	if not check(p2 and game.play_as(p1, "Cheeks") and game.play_as(p2, "Cheeks"), "Could not seat two Cheeks."):
		return
	var a = p1.pet
	var b = p2.pet
	var pad := StaticBody3D.new()
	pad.position = Vector3(79, 261, 64)
	var box := BoxShape3D.new()
	box.size = Vector3(24, 1, 18)
	var shape := CollisionShape3D.new()
	shape.shape = box
	pad.add_child(shape)
	game.add_child(pad)
	place(a, 76)
	place(b, 81)
	await ticks(30)
	var floor_y: float = a.global_position.y
	if not check(a.is_on_floor() and b.is_on_floor() and a.jumps == 1 and b.jumps == 1, "Players never stood on the test deck."):
		return
	var squad := int(game.folk.all.filter(func(n): return n.role == "chick").size())
	Input.action_press("p1_jump")
	Input.action_press("p2_jump")
	await ticks(12)
	Input.action_release("p1_jump")
	Input.action_release("p2_jump")
	await ticks(1)
	var first: float = a.global_position.y - floor_y
	if not check(first > .43 and first < .76 and not is_instance_valid(a._baby_cheeks) and not is_instance_valid(b._baby_cheeks), "First hop must be small and independent."):
		return
	await tap(&"p1_jump")
	await ticks(2)
	var helper = a._baby_cheeks
	if not check(is_instance_valid(helper) and helper.model.visible and helper.marks[0].visible and helper.position.length() > .80
			and a.jumps == 0 and b.jumps == 1 and not is_instance_valid(b._baby_cheeks),
			"Only P1 should have a visible runner and anime streaks before contact."):
		return
	await tap(&"p2_jump")
	await ticks(3)
	var other = b._baby_cheeks
	if not check(is_instance_valid(other) and helper != other and not helper.popped and a.velocity.y < 2.0,
			"Both seats should own their own helper, with the hop timed before the boost."):
		return
	for i in 12:
		if helper.popped:
			break
		await ticks(1)
	if not check(helper.popped and not helper.model.visible and helper.feathers.size() == 10 and a.velocity.y > 11.0,
			"The helper did not turn into feathers on cap contact and launch P1."):
		return
	for i in 12:
		if other.popped:
			break
		await ticks(1)
	if not check(other.popped and other.feathers.size() == 10 and b.velocity.y > 9.0,
			"P2's separate runner did not complete its own boost."):
		return
	var vy: float = a.velocity.y
	await tap(&"p1_jump")
	await ticks(4)
	if not check(a.jumps == 0 and vy > a.velocity.y and a._baby_cheeks == helper,
			"A third press gave another jump or replaced the helper."):
		return
	var peak := 0.0
	for k in 38:
		await ticks(1)
		peak = maxf(peak, a.global_position.y - floor_y)
	if not check(peak > 2.64 and not is_instance_valid(a._baby_cheeks) and not is_instance_valid(b._baby_cheeks),
			"Boost was too low with a quick release, or its temporary visuals leaked."):
		return
	await ticks(36)
	if not check(a.is_on_floor() and b.is_on_floor() and a.jumps == 1 and b.jumps == 1
			and game.folk.all.filter(func(n): return n.role == "chick").size() == squad,
			"Landing must recharge the two jumps and leave the real NPC chicks intact."):
		return
	# Repeat with actual horizontal steering and the standard 2.3m ledge.
	var ledge := StaticBody3D.new()
	ledge.position = Vector3(85.0, floor_y + 1.15, 64.0)
	var top := BoxShape3D.new()
	top.size = Vector3(12.0, 2.30, 6.4)
	var ledge_shape := CollisionShape3D.new()
	ledge_shape.shape = top
	ledge.add_child(ledge_shape)
	game.add_child(ledge)
	place(a, 76.0)
	b.global_position = Vector3(73.0, 263.0, 59.0)
	b.velocity = Vector3.ZERO
	await ticks(28)
	a.forced = {"jump": true, "hold": true, "move": Vector3.ZERO}
	await ticks(1)
	a.forced = {"hold": true, "move": Vector3.ZERO}
	await ticks(11)
	a.forced = {"jump": true, "hold": true, "move": Vector3.RIGHT}
	await ticks(1)
	a.forced = {"hold": false, "move": Vector3.RIGHT}
	for i in 150:
		if a.global_position.x >= 82.0:
			a.forced = {"move": Vector3.ZERO}
		if a.is_on_floor() and absf(a.global_position.y - floor_y - 2.30) < .13:
			break
		await ticks(1)
	if not check(a.is_on_floor() and absf(a.global_position.y - floor_y - 2.30) < .13,
			"Cheeks did not land on the real 2.30m ledge: %s" % [a.global_position]):
		return
	print("BABY CHEEKS PASS: first hop %.2fm, quick-tap combined peak %.2fm, two independent runners, cap-contact feathers, no third jump, cleanup." % [first, peak])
	game.queue_free()
	await process_frame
	quit()
