extends SceneTree
## Final roster sweep through real Main / Play As, on a temporary flat test pad.
## For the same swaps, inputs and duplicate seats on the small Main fixture:
## godot --headless --fixed-fps 60 -s tests/playable_roster_animation_qa.gd -- --fixture
## Per-character tests are separate; this is not a Windows/Android or all-map run.
func _initialize() -> void:
	call_deferred("run")
func step(n: int) -> void:
	for j in n: await physics_frame

func check(ok: bool, why: String) -> bool:
	if not ok:
		printerr("ROSTER ANIMATION FAIL: ",why)
		quit(1)
	return ok

func run() -> void:
	var fixture := "--fixture" in OS.get_cmdline_user_args()
	var game
	var p1
	var p2
	if fixture:
		game=load("res://tests/rosterall_actual_fixture_main.gd").new()
		root.add_child(game)
		current_scene=game
		await step(35)
		p1=game.player(1)
		p2=game.player(2)
	else:
		game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
		game.force_mobile_budget=true
		root.add_child(game)
		current_scene=game
		for i in 500:
			if game.pause!=null and game.is_processing():break
			await process_frame
		if not check(game.pause!=null,"Main did not initialize"):return
		game.start(0,0)
		p1=game.player(1)
		p2=game.join(2,1)
	if not check(p1!=null and p2!=null,"two local seats did not initialize"):return
	var floor:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var pad:=BoxShape3D.new()
	pad.size=Vector3(86,1,86)
	shape.shape=pad
	floor.add_child(shape)
	var origin:=Vector3(75,1000.5,65)
	floor.position=origin-Vector3.UP*.5
	game.add_child(floor)
	for def in Characters.ALL:
		var label: String=def.name
		if p1.pet.char_name!=label and not check(game.play_as(p1,label),label+" P1 selection"):return
		if p2.pet.char_name!=label and not check(game.play_as(p2,label),label+" P2 duplicate selection"):return
		var hero=p1.pet
		var buddy=p2.pet
		if not check(hero!=buddy and hero.anim!=buddy.anim and hero.anim!=null and buddy.anim!=null,label+" shared animator"):return
		hero.global_position=origin+Vector3(-9,.10,0)
		buddy.global_position=origin+Vector3(-9,.10,11)
		for pet in [hero,buddy]:
			pet.velocity=Vector3.ZERO
			pet.forced={"move":Vector3.ZERO}
			pet.facing=Vector3.RIGHT
			pet.model_root.rotation.y=PI*.5
			pet.prev_yaw=PI*.5
		await step(20)
		if not check(hero.is_on_floor() and buddy.is_on_floor(),label+" floor and neutral settle"):return
		var collider: Transform3D=hero.col.transform
		var buddy_pos: Vector3=buddy.global_position
		hero.forced={"move":Vector3.RIGHT*.24}
		await step(24)
		if not check(hero.cur_anim=="walk" and buddy.cur_anim=="idle",label+" walk input isolation"):return
		hero.forced={"move":Vector3.RIGHT*.89}
		await step(28)
		if not check(hero.cur_anim=="run" and buddy.cur_anim=="idle",label+" run input isolation"):return
		hero.forced={"move":Vector3.BACK*.28}
		await step(28)
		if not check(hero.is_on_floor() and hero.velocity.z>.8 and hero.model_root.rotation.y<.5,label+" ground turn"):return
		hero.forced={"move":Vector3.ZERO}
		await step(27)
		if not check(hero.cur_anim=="idle",label+" stop and idle"):return
		var base: float=hero.global_position.y
		hero.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
		await step(8)
		hero.forced.jump=true
		await step(5)
		var highest:=0.0
		hero.forced={"move":Vector3.ZERO,"hold":true}
		for k in 145:
			await physics_frame
			highest=maxf(highest,hero.global_position.y-base)
		if not check(highest>2.15 and hero.is_on_floor() and hero.col.transform.is_equal_approx(collider)
				and buddy.global_position.distance_to(buddy_pos)<.10 and buddy.is_on_floor(),label+" jump/landing/collider or P2 bleed: %.2f" % highest):return
		print("ROSTER ",label," neutral/walk/run/turn/idle/double jump OK ",highest)
	if fixture:
		# The fixture keeps NetCoop outside the tree so it cannot listen.
		var detached = game.net
		game.queue_free()
		await step(4)
		if is_instance_valid(detached) and not detached.is_inside_tree():detached.free()
	print("ROSTER ANIMATION PASS: ",Characters.ALL.size()," playable characters / two local seats"," (fixture)" if fixture else " (world)")
	quit(0)
