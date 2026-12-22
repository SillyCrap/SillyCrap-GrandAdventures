extends SceneTree
## godot --headless --fixed-fps 60 --script tests/pit_recovery_qa.gd
## Real Pet and checkpoint in the main scene; synthetic fallback pockets.
const BASE := Vector3(3000.0, 200.0, 3000.0)

func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, issue: String) -> bool:
	if not ok:
		push_error(issue)
		quit(1)
	return ok

func solid(p: Vector3, size: Vector3) -> StaticBody3D:
	var part := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	part.add_child(shape)
	part.position = p
	root.add_child(part)
	return part

func pit(at: Vector3, mode: int) -> void:
	solid(at - Vector3.UP*.4, Vector3(11,.8,11))
	if mode == 0: # four tall walls
		for dir: Vector3 in [Vector3.LEFT,Vector3.RIGHT]:
			solid(at + dir*3.7 + Vector3.UP*2.8, Vector3(.6,5.6,8))
		for dir: Vector3 in [Vector3.FORWARD,Vector3.BACK]:
			solid(at + dir*3.7 + Vector3.UP*2.8, Vector3(8,5.6,.6))
	elif mode == 1: # open bank with only a single tall retaining wall
		solid(at + Vector3.RIGHT*3.7 + Vector3.UP*2.8, Vector3(.6,5.6,8))

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func drop(hero, at: Vector3) -> bool:
	var ledge := solid(at + Vector3.UP*7.7, Vector3(3,.6,3))
	hero.global_position = at + Vector3.UP*8.15
	hero.velocity = Vector3.ZERO
	hero.forced = {"move":Vector3.ZERO}
	await frames(24)
	if not hero.is_on_floor():
		require(false, "Missing takeoff ledge")
		return false
	ledge.queue_free()
	return true

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,0)
	var p1 = game.player(1)
	var p2 = game.join(2,101)
	var observed := [0,0]
	p1.pet.respawned.connect(func(): observed[0] += 1)
	p2.pet.respawned.connect(func(): observed[1] += 1)
	var outside := BASE + Vector3.RIGHT*22
	pit(BASE,0)
	pit(outside,1)
	if not await drop(p1.pet, BASE):
		return
	var saw_bottom := false
	for i in 520:
		await physics_frame
		if absf(p1.pet.global_position.y-BASE.y) < .6:
			saw_bottom = true
		if observed[0]:
			break
	if not require(saw_bottom and observed == [1,0] and p1.pet.global_position.distance_to(root.get_node("Game").checkpoint) < 4.0,
			"Pit did not respawn only the trapped character: %s bottom=%s pos=%s" % [str(observed),saw_bottom,p1.pet.global_position]):
		return
	if not await drop(p2.pet,outside):
		return
	await frames(450)
	if not require(observed == [1,0] and p2.pet.global_position.distance_to(outside) < 5.0, "Open landing should not be lethal"):
		return
	p2.pet.set_meta("jade_cart_ride",true)
	if not require(not p2.pet.can_return_to_checkpoint(), "Checkpoint reset allowed during a cart ride"):
		return
	p2.pet.remove_meta("jade_cart_ride")
	game.open_menu(2)
	var menu = game.menu_for(2)
	menu._show("main")
	menu.checkpoint_button.pressed.emit()
	if not require(observed == [1,1] and p2.pet.global_position.distance_to(root.get_node("Game").checkpoint) < 4.0
			and game.menu_for(2) == null, "Manual checkpoint recovery should affect only the requesting seat"):
		return
	print("PIT RECOVERY PASS: solid dead-end returns only its occupant; open ledge survives; manual seat reset; ride guard")
	game.queue_free()
	await process_frame
	quit()
