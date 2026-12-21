extends SceneTree
## Use a fresh XDG_DATA_HOME with the normal project and headless Godot.
var hits := {1: 0, 2: 0, 3: 0}


func _initialize() -> void:
	call_deferred("run")


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func insist(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		quit(1)
	return ok


func place(p, x: float) -> void:
	p.global_position = Vector3(x, 0.52, 9.2)
	p.velocity = Vector3.ZERO


func honk() -> void:
	Input.action_press("p2_signature")
	await ticks(2)
	Input.action_release("p2_signature")


func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	game.force_touch = true
	root.add_child(game)
	current_scene = game
	await process_frame
	game.start(0, 0)
	var p1 = game.player(1)
	var p2 = game.join(2, 1)
	var p3 = game.join(3, 2)
	if not insist(p2 != null and p3 != null and game.play_as(p2, "Cheeks"), "Could not seat Cheeks in real three-player co-op."):
		return
	var caller = p2.pet
	var target = p1.pet
	var behind = p3.pet
	target.squished.connect(func(): hits[1] += 1)
	caller.squished.connect(func(): hits[2] += 1)
	behind.squished.connect(func(): hits[3] += 1)
	var face := caller.model.find_children("Meshy_AI_Cheeks*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mouth := face.find_blend_shape_by_name(&"CheeksShout")
	place(caller, 0.0)
	place(target, 3.1)
	place(behind, -2.65)
	await ticks(23)
	if not insist(caller.is_on_floor() and target.is_on_floor() and behind.is_on_floor() and mouth >= 0, "Action fixture isn't grounded or lacks the repaired beak."):
		return
	caller.facing = Vector3.RIGHT
	var target_start: float = target.global_position.x
	var honey: int = root.get_node("Game").honey
	var gold: int = root.get_node("Game").gold
	await honk()
	if not insist(caller.cur_anim == "chick_rally" and hits[1] == 0, "Signature should animate first, not hit in the first frame."):
		return
	var peak := 0.0
	for i in 35:
		await ticks(1)
		peak = maxf(peak, face.get_blend_shape_value(mouth))
	if not insist(peak > 0.45 and hits == {1: 1, 2: 0, 3: 0} and target.global_position.x - target_start > 0.12,
			"The visible shout should nudge just the player in front. Peak %s, hits %s, travel %s." % [peak, hits, target.global_position.x - target_start]):
		return
	if not insist(root.get_node("Game").honey == honey and root.get_node("Game").gold == gold, "Co-op shout must not change loot."):
		return
	await honk()
	await ticks(16)
	if not insist(hits[1] == 1 and caller.cur_anim != "chick_rally" and absf(face.get_blend_shape_value(mouth)) < 0.04,
			"The mouth must settle and an early repeat must not restart the signature."):
		return

	place(caller, 0.0)
	place(target, 3.1)
	var wall := StaticBody3D.new()
	game.add_child(wall)
	wall.global_position = Vector3(1.60, 1.1, 9.2)
	var box := BoxShape3D.new()
	box.size = Vector3(0.18, 2.4, 2.5)
	var collider := CollisionShape3D.new()
	collider.shape = box
	wall.add_child(collider)
	await ticks(180)
	caller.facing = Vector3.RIGHT
	await honk()
	await ticks(35)
	if not insist(hits[1] == 1, "The airhorn reached a player behind a wall."):
		return
	wall.queue_free()
	await ticks(180)

	caller.facing = Vector3.RIGHT
	await honk()
	caller.velocity.y = 4.3
	await ticks(30)
	if not insist(hits[1] == 1 and not is_finite(caller._cheeks_honk_fire),
			"Jumping out of the windup should cancel the pulse."):
		return
	if not insist(game.play_as(p1, "Cheeks"), "Host could not mirror Cheeks for touch QA."):
		return
	await ticks(4)
	if not insist(game.touch.buttons.get("signature", []).size() >= 3 and game.touch.buttons.signature[2] == "Honk",
			"Touch layout didn't expose the host's signature."):
		return
	await ticks(20)
	var press := InputEventScreenTouch.new()
	press.index = 6
	press.position = game.touch.buttons.signature[0]
	press.pressed = true
	root.push_input(press, true)
	await ticks(2)
	press.pressed = false
	root.push_input(press, true)
	if not insist(p1.pet.has_meta("cheeks_honk_pose_until"), "The visible touch signature did not start a shout."):
		return
	print("CHEEKS CO-OP HONK PASS: three seats, targeted shove, beak animation/recovery, cooldown, no loot change, wall and jump cancellation, touch label.")
	quit()
