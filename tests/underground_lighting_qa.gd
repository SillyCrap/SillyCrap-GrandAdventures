extends SceneTree
func _initialize() -> void: run.call_deferred()

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget", true)
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 8: await physics_frame
	if not game.player(2): game.join(2,101)
	for i in 8: await physics_frame
	var base: Environment = game.player(1).cam.cam.get_world_3d().environment
	var energy := base.ambient_light_energy
	var p1 = game.player(1)
	var p2 = game.player(2)
	var original_p2: Environment = p2.cam.cam.environment
	p1.pet.revive(Vector3(-181,-58.3,-199))
	p1.cam._local_view(1.0,0.0)
	var cavern: Environment = p1.cam.cam.environment
	var old := energy*.46*.54
	if cavern==null or cavern==base or cavern==p2.cam.cam.environment or cavern.ambient_light_energy >= old*.5:
		printerr("CAVE PROFILE failed: ",old, cavern); quit(1); return
	if not is_equal_approx(base.ambient_light_energy,energy) or p2.cam.cam.environment != original_p2:
		printerr("Outdoor world or P2 changed");quit(2);return
	print("Bee chamber ambient ",old," → ",cavern.ambient_light_energy, "; outdoor P2 ambient unchanged ",energy)
	p1.pet.revive(Vector3(-180.45,-35.1,-149.0))
	p1.cam._local_view(1.0,0.0)
	if not is_equal_approx(p1.cam.cam.environment.ambient_light_energy,energy*.46):
		printerr("Skylight not preserved");quit(3);return
	p1.pet.revive(Vector3(0,0.25,0))
	p1.cam._local_view(0.0,0.0)
	if p1.cam.cam.environment!=null or not is_equal_approx(base.ambient_light_energy,energy):
		printerr("P1 did not release override");quit(4);return
	print("BEE LIGHTING PILOT PASS: deeper fade, outside seat independent, skylight unchanged, camera releases override on exit")
	quit(0)
