extends SceneTree
## Live main, two local seats, real movement/Interact into the original courtyard.
func _initialize() -> void:
	run.call_deferred()


func idle(n: int) -> void:
	for i in n:
		await physics_frame


func ensure(ok: bool, issue: String) -> bool:
	if not ok:
		printerr("FROSTBITE BELL FAIL: ",issue)
		quit(1)
	return ok


func arrive(pet, center: Vector3, x: float, z: float) -> void:
	pet.global_position=center+Vector3(x,.55,z)
	pet.velocity=Vector3.ZERO
	pet.forced={"move":Vector3.ZERO}
	await idle(22)


func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(0,0)
	var p=game.player(1).pet
	var q=game.join(2,1).pet
	var bell=game.find_child("TempleBell",true,false)
	if not ensure(bell!=null and bell.has_node("OriginalBellContact"),"authored bell missing"):return
	var towns=bell.get_parent()
	var center:Vector3=bell.global_position
	var collider:=bell.get_node("OriginalBellContact/CollisionShape3D") as CollisionShape3D
	var shape:=collider.shape as CylinderShape3D
	if not ensure(is_equal_approx(collider.position.y,2.4) and is_equal_approx(shape.radius,.8)
			and is_equal_approx(shape.height,1.50) and bell._reach.collision_layer==0,
			"solid route footprint changed"):return
	bell.set_physics_process(false)
	for i in 180:
		bell._step(1./60.,Vector3(11,0,3))
	if not ensure(bell._swing.length()>.008 and bell._swing.length()<.058
			and towns.bell_rings==0 and not bell.voice.playing,"wind should sway lightly without ringing"):return
	bell.set_physics_process(true)
	await arrive(q,center,2.2,0.)
	q.forced={"move":Vector3.ZERO,"interact":true}
	await idle(6)
	q.forced={"move":Vector3.ZERO}
	if not ensure(towns.bell_rings==1 and bell.voice.playing
			and bell.voice.max_polyphony==1 and bell.voice.max_distance<=43.,
			"P2 Interact must ring one nearby voice"):return
	await idle(90)
	await arrive(q,center,5.0,0.)
	await arrive(p,center,2.05,0.)
	if not ensure(towns.bell_rings==1,"approach without contact rang"):return
	p.forced={"move":Vector3.LEFT*.75}
	var armed:=false
	var swing:=0.0
	for i in 100:
		await physics_frame
		if towns.bell_rings==2:
			swing=bell._swing.length()
			armed=true
			break
	if not ensure(armed,"P1 movement did not bump the rope, at "+str(p.global_position-center)):return
	p.forced={"move":Vector3.ZERO}
	for i in 34:
		await physics_frame
		swing=maxf(swing,bell._swing.length())
	if not ensure(swing>.09 and swing<=.28 and bell.clapper.rotation.length()>.008,
			"contact does not swing the shell and lag the clapper"):return
	await idle(260)
	if not ensure(towns.bell_rings==2 and bell._swing.length()<.087,
			"persistent overlap repeated the chime or the bell did not settle"):return
	await arrive(p,center,2.12,.10)
	p.forced={"move":Vector3.LEFT,"action":true}
	var action_hit:=false
	for i in 100:
		await physics_frame
		if towns.bell_rings==3:
			action_hit=true
			break
	p.forced={"move":Vector3.ZERO}
	if not ensure(action_hit and bell.strike_count==3,"charged approach did not ring again"):return
	print("FROSTBITE BELL PASS: live P2 pull, P1 move-and-charge contact, single voice, wind-only sway, settles, original solid shape")
	quit()
