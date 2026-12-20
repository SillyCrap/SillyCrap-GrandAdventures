extends SceneTree
## godot --headless --rendering-method gl_compatibility --fixed-fps 60 --script tests/regional_power_haptics_qa.gd

func _initialize() -> void:
	run.call_deferred()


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
	game.start(0, 9)
	game.join(2, 10)
	for j in 6:
		await physics_frame
	var pods := get_nodes_in_group("regional_powerup")
	var required := ["HoneyBog", "CloudDock", "WestSpires", "AlfsPlateau", "Frostbite",
		"JadeiteExchange", "GoldenHoneyChasm", "GloomWharf", "BearSummit"]
	for pu in pods:
		required.erase(str(pu.name).trim_prefix("RegionalBerry"))
		print("POWER PAD ",pu.name," ",pu.fixed_kind," ",pu.global_position)
	if not check(required.is_empty(),"Regional floors not found: %s" % [required]):
		return
	var p1: CharacterBody3D = game.player(1).pet
	var p2: CharacterBody3D = game.player(2).pet
	var berry = game.get_node("RegionalBerryWestSpires")
	for j in 2:
		await process_frame
	var slot1 = game.player(1)
	var slot2 = game.player(2)
	var saves = load("res://scripts/save_game.gd")
	saves.set_setting("rumble", true)
	var powers = load("res://scripts/powers.gd")
	var npc = game.folk.all[0]
	p1.global_position = npc.global_position + Vector3.RIGHT * 0.50
	var count: int = game.felt
	game.folk.footstep(npc)
	if not check(game.felt == count,"An ordinary NPC footstep still invokes shared haptics"):
		return
	Input.stop_joy_vibration(slot1.device)
	Input.stop_joy_vibration(slot2.device)
	p1.global_position = p2.global_position + Vector3.RIGHT * 4.0
	powers.stomp(p2) # Defensive: unauthorized direct calls can't cause walking vibration.
	if not check(Input.get_joy_vibration_strength(slot2.device) == Vector2.ZERO, "Unpowered actor could trigger foot haptics"):
		return
	powers.grant(p2, "giant", game)
	powers.stomp(p2)
	var own := Input.get_joy_vibration_strength(slot2.device)
	if not check(own.x > 0.0 and Input.get_joy_vibration_strength(slot1.device) == Vector2.ZERO, "Giant step wasn't routed exclusively to the owner: %s" % own):
		return
	saves.set_setting("rumble", false)
	Input.stop_joy_vibration(slot2.device)
	powers.stomp(p2)
	if not check(Input.get_joy_vibration_strength(slot2.device) == Vector2.ZERO, "Rumble-off setting didn't suppress a giant step"):
		return
	saves.set_setting("rumble", true)
	p2.global_position = Vector3(-11.0,104.30,-574.0)
	p1.global_position = Vector3(-11.0,104.30,-581.0)
	p2.set("forced", {"move": Vector3.ZERO})
	for j in 25:
		await physics_frame
	p2.set("forced", {"move": Vector3.RIGHT})
	var walked_from := p2.global_position
	var routed := false
	for j in 65:
		await physics_frame
		if Input.get_joy_vibration_strength(slot2.device).x > 0.0:
			routed = true
			break
	if not check(routed and p2.global_position.distance_to(walked_from) > 0.08 and
		Input.get_joy_vibration_strength(slot1.device) == Vector2.ZERO, "A real giant stride did not route to its owner only"):
		return
	powers.end(p2)
	berry.take(npc)
	if not check(berry.visible and berry.taken == 0, "NPC took a reserved player power"):
		return
	var at: Vector3 = berry.global_position
	p2.global_position = at + Vector3.UP*0.25
	p2.set("forced", {"move": Vector3.ZERO})
	for j in 25:
		await physics_frame
	if not check(p2.get("power") == "gloves" and p1.get("power") != "gloves" and berry.taken == 1, "Real regional pickup didn't grant only to the player who touched it"):
		return
	berry.blow_in()
	for j in 170:
		await process_frame
	if not check(berry.kind == "gloves" and berry.falling < 0.0 and berry.global_position.distance_to(at) < 0.20,
		"Regional respawn left its pad or changed power"):
		return
	print("POWER QA PASS: supported sites; real P2 overlap and same-kind respawn; powered P2-only haptics; ordinary walking silent")
	game.queue_free()
	await process_frame
	quit()
