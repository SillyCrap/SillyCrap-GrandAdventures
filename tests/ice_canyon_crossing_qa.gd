extends SceneTree
## Walk the authored Ice Canyon in Main with both controlled pets. No jumps.
const NORTH := Vector3.FORWARD
const SOUTH := Vector3.BACK
const APPROACH := -74.6
const RAVINE_LEDGE := -102.0
const LEGACY_CENTER := Vector3(.325, 8.915, -86.437)

var game: Node
var level
var capture_dir := ""
var camera: Camera3D
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func frames(n: int) -> void:
	for _i in n:
		await physics_frame


func place(pet, z: float, face: Vector3) -> void:
	pet.global_position = Vector3(0.0, 8.4 + .06, z)
	pet.velocity = Vector3.ZERO
	pet.facing = face
	pet.forced = {"move": Vector3.ZERO}


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", message)


func walk(pet, face: Vector3, end_z: float) -> bool:
	pet.forced = {"move": face}
	var off_floor := 0
	var worst := 0
	var low := INF
	var high := -INF
	var gap_begin := Vector3.ZERO
	var longest_started := Vector3.ZERO
	for i in 650:
		await physics_frame
		off_floor = 0 if pet.is_on_floor() else off_floor + 1
		low = minf(low, pet.global_position.y)
		high = maxf(high, pet.global_position.y)
		if off_floor == 1:
			gap_begin = pet.global_position
		if off_floor > worst:
			worst = off_floor
			longest_started = gap_begin
		if pet.global_position.y < 8.4 - .25 or absf(pet.global_position.x) > 2.80:
			break
		if (pet.global_position.z - end_z) * face.z >= 0:
			pet.forced = {"move": Vector3.ZERO}
			print("WALK ", pet.char_name, " ", face, " ", i + 1, " frames; feet ", pet.global_position, "; floor range ", low, " to ", high, "; worst air gap ", worst, " from ", longest_started)
			return high < 9.5 and low > 8.15 and pet.is_on_floor() and not pet.has_meta("passing")
	pet.forced = {"move": Vector3.ZERO}
	print("STOP ", pet.char_name, " ", pet.global_position, " floor=", pet.is_on_floor())
	for i in pet.get_slide_collision_count():
		print("BLOCKING CONTACT ", pet.get_slide_collision(i).get_collider().get_path())
	return false


func practice_captures(pet, closed: bool) -> void:
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	# Native world assembled by the shipping entry point, framed at goat height.
	RenderingServer.render_loop_enabled = true
	game.get("screens").hide()
	game.get("hud").hide()
	if not is_instance_valid(camera):
		camera = Camera3D.new()
		camera.fov = 64
		camera.far = 160
		game.add_child(camera)
		camera.make_current()
	var p := Vector3(-.62, 10.14, -82.2 if closed else -94.1)
	var t := Vector3(.10, 9.58, -87.9 if closed else -88.4)
	place(pet, -84.4 if closed else -91.6, NORTH if closed else SOUTH)
	await frames(3)
	camera.look_at_from_position(p, t)
	for _i in 3:
		await RenderingServer.frame_post_draw
	var name_ := "Ice Canyon - Lantern Town Approach.png" if closed else "Ice Canyon - Chasm Approach.png"
	check(root.get_texture().get_image().save_png(capture_dir.path_join(name_)) == OK, "captured " + name_)
	RenderingServer.render_loop_enabled = false


func check_reward(goat, pot) -> void:
	if not is_instance_valid(pot) or pot.is_queued_for_deletion():
		check(false, "the through-walk did not consume the optional reward")
		return
	check(not pot.broken, "straight traversals leave the optional pot intact")
	place(goat, -94.0, Vector3.LEFT)
	goat.global_position.x = -0.73
	await frames(10)
	var reward_game := root.get_node("Game")
	var jar_at: Vector3 = pot.global_position
	var honey_before: int = reward_game.honey
	goat.forced = {"move": Vector3.LEFT, "action": true}
	for _i in 55:
		await physics_frame
		if not is_instance_valid(pot) or pot.broken:
			break
	goat.forced = {"move":Vector3.ZERO}
	await frames(2)
	var honey_save = load("res://scripts/honey_collectible_save.gd")
	var snapshot: Dictionary = honey_save.capture(game)
	var dropped: Variant = snapshot[honey_save.KEY].get("pot:0:-9400")
	print("OPTIONAL JAR at ", jar_at, " player ", goat.global_position, " saved ", dropped, " honey ", honey_before, " -> ", reward_game.honey)
	var persists: bool = (dropped is Array and dropped.size() == 3) or (dropped == "taken" and reward_game.honey > honey_before)
	check(persists, "optional shoulder jar breaks normally and its reward keeps the same save ID")


func verify_legacy_seats(fire, world_game) -> void:
	var center := [LEGACY_CENTER.x, LEGACY_CENTER.y, LEGACY_CENTER.z]
	var prior := {"2":center,"3":center,"4":center,"5":center}
	world_game.restore_checkpoints(center, prior)
	for slot in range(3, 6):
		game.join(slot, 100 + slot)
	await frames(4)
	for slot in range(1, 6):
		var expected: Vector3 = fire.seat_pads[slot - 1]
		var spawn: Vector3 = world_game.checkpoint_spawn_for(slot)
		check(spawn.is_equal_approx(expected), "legacy positional save P%d uses this seat's new pad" % slot)
		game.player(slot).pet.respawn()
	await frames(26)
	for slot in range(1, 6):
		var pet = game.player(slot).pet
		var expected: Vector3 = fire.seat_pads[slot - 1]
		check(pet.is_on_floor() and pet.global_position.distance_to(expected) < 1.05, "legacy P%d respawn lands clear of the shoulder bowl on canyon entry floor" % slot)


func run() -> void:
	capture_dir = OS.get_environment("ICE_CANYON_QA_SHOTS")
	var shove := OS.get_cmdline_user_args().has("--shove")
	seed(42)
	game = load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget", true)
	root.add_child(game)
	current_scene = game
	for _i in 2400:
		if game.get("pause") != null and game.is_processing():
			break
		await process_frame
	if game.get("pause") == null or not game.is_processing():
		push_error("Main boot did not finish")
		quit(3)
		return
	game.start(true)
	await frames(20)
	level = game.get("level")
	var fire = level.get_node_or_null("IceCanyonApproachFire")
	var world_game := root.get_node("Game")
	var pot
	for member: Node in get_nodes_in_group("honeypot"):
		if member.get("collectible_id") == "pot:0:-9400":
			pot = member
			break
	var honey_save = load("res://scripts/honey_collectible_save.gd")
	var captured: Dictionary = honey_save.capture(game)
	var legacy_keys: Array = captured[honey_save.LEGACY_KEY]
	check(pot != null and pot.global_position.x < -1.5
		and captured[honey_save.KEY].get("pot:0:-9400") == "pot"
		and legacy_keys.has([0.0, -94.0]), "moved reward retains the old collectible and legacy location keys")
	honey_save.restore(game, {honey_save.LEGACY_KEY: legacy_keys})
	check(pot != null and not pot.is_queued_for_deletion(), "old-format honey save restores the moved pot")
	check(fire != null and fire.seat_pads.size() == 5 and fire.global_position.x > 1.5, "brazier moved off-center with five safe approach pads")
	var goat = game.player(1).pet
	var llama = game.player(2).pet
	var breaker = llama if shove else goat
	var partner = goat if shove else llama
	RenderingServer.render_loop_enabled = false
	await practice_captures(breaker, true)
	place(breaker, APPROACH, NORTH)
	await frames(8)
	breaker.forced = {"move": NORTH}
	var first_crack := false
	for _i in 400:
		await physics_frame
		if is_instance_valid(level.ice) and level.ice.cracks > 0:
			first_crack = true
			break
	breaker.forced = {"move": Vector3.ZERO}
	if not first_crack:
		for i in breaker.get_slide_collision_count():
			print("BLOCKING CONTACT ", breaker.get_slide_collision(i).get_collider().get_path())
	print("CONTACT ", breaker.char_name, " @ ", breaker.global_position, " floor ", breaker.is_on_floor(), " input ", breaker.controlled, " gate ", level.ice.cracks if is_instance_valid(level.ice) else -1)
	check(first_crack and is_instance_valid(level.ice) and level.ice.cracks == 1
		and breaker.global_position.z > -88.0, "closed gate stops a real pet; first shove cracks but does not bypass ice")
	if is_instance_valid(level.ice):
		breaker.forced = {"move": NORTH, "action": not shove}
		for _i in 430:
			await physics_frame
			if not is_instance_valid(level.ice):
				break
	breaker.forced = {"move": Vector3.ZERO}
	check(not is_instance_valid(level.ice), "the closed gate opens via " + ("repeated Larry shoves" if shove else "Stiffles head-butt"))
	check(await walk(breaker, NORTH, RAVINE_LEDGE), "breaker walks north from the ice onto chasm ledge")
	check(await walk(breaker, SOUTH, APPROACH), "breaker returns south through the full canyon")
	place(breaker, -70.9, Vector3.RIGHT)
	place(partner, APPROACH, NORTH)
	await frames(8)
	check(await walk(partner, NORTH, RAVINE_LEDGE), "other pet walks north without jump, dash, or teleport")
	check(await walk(partner, SOUTH, APPROACH), "other pet returns south without jump, dash, or teleport")
	if fire and fire.seat_pads.size() == 5:
		for p in [breaker, partner]:
			var slot: int = world_game.input_slot(p.prefix)
			var same: bool = world_game.checkpoint_for(slot).is_equal_approx(fire.checkpoint_position())
			check(same, "%s banks the shoulder checkpoint on the primary walking line" % p.char_name)
			if same:
				p.respawn()
				await frames(26)
				var pad: Vector3 = fire.seat_pads[slot - 1]
				check(p.global_position.distance_to(pad) < 1.05 and p.is_on_floor(), "%s lands safely at its surveyed return pad" % p.char_name)
	check(game.exploration_map.to_save().has("ice_canyon"), "the native Ice Canyon pin records actual entry on foot")
	await practice_captures(breaker, false)
	await check_reward(goat, pot)
	if fire and OS.get_cmdline_user_args().has("--legacy"):
		await verify_legacy_seats(fire, world_game)
	print("ICE CANYON QA failures=", failures)
	game.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
