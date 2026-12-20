extends SceneTree
## Real roster, all characters through Main's existing per-seat input path.
const HEIGHT := 2.30

func _initialize() -> void:
	call_deferred(&"run")

func wait_frames(n: int) -> void:
	for i in n:
		await physics_frame

func ensure(value: bool, reason: String) -> bool:
	if not value:
		printerr("ROSTER LEDGE FAIL: ", reason)
		quit(1)
	return value

func block(parent: Node3D, at: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	body.add_child(col)
	parent.add_child(body)

func place(pet, at: Vector3) -> void:
	pet.global_position = at
	pet.velocity = Vector3.ZERO
	pet.forced = {"move": Vector3.ZERO}

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	for i in 360:
		if game.pause != null and game.is_processing():
			break
		await process_frame
	if not ensure(game.pause != null and game.is_processing(),"Main did not start"): return
	game.start(0,0)
	var p1 = game.player(1)
	var p2 = game.join(2,101)
	if not ensure(p2 != null,"seat 2 not available"): return
	# Single standardized ledge. This bounds the mechanic, not every world route.
	var origin := Vector3(75,260,65)
	block(game,origin,Vector3(72,1,32))
	block(game,origin+Vector3(9,0.5+HEIGHT/2,0),Vector3(12,HEIGHT,7))
	var done := 0
	var first_heights := []
	for spec in Characters.ALL:
		var label: String = spec.name
		var player = p1 if label == "Stiffles" else p2
		var other = p2 if player == p1 else p1
		if player.pet.char_name != label and not ensure(game.play_as(player,label),"cannot select "+label): return
		var pet = player.pet
		var idle = other.pet
		place(pet,origin+Vector3(0,1.2,0))
		place(idle,origin+Vector3(0,1.2,-8))
		await wait_frames(18)
		if not ensure(pet.is_on_floor() and pet.jumps==1 and idle.is_on_floor(), label+" has no second jump on the pad"): return
		var start: Vector3 = pet.global_position
		var idle_start: Vector3 = idle.global_position
		pet.forced = {"jump":true,"hold":true}
		await wait_frames(1)
		pet.forced = {"hold":true}
		var gravity := 18.5 if label == "Walter" else 30.0
		await wait_frames(maxi(5,roundi(float(pet.jump_v)*60.0/gravity)-1))
		var first: float = pet.global_position.y-start.y
		if not ensure(not pet.is_on_floor() and first>.32,label+" first jump failed"): return
		first_heights.append(first)
		if label == "Walter" and not ensure(first<.72 and pet.tilt>.17,"Walter's low belly flop is missing"): return
		pet.forced = {"jump":true,"hold":true,"move":Vector3.RIGHT}
		await wait_frames(1)
		pet.forced = {"hold":true,"move":Vector3.RIGHT}
		await wait_frames(17)
		if not ensure(pet.jumps==0,label+" second jump did not consume its charge"): return
		if not ensure((pet.walter_flight>0.0)==(label=="Walter"), label+" the wrong character was given Walter's flap"): return
		var prev_v: float = pet.velocity.y
		var flight_left: float = pet.walter_flight
		pet.forced = {"jump":true,"hold":true,"move":Vector3.RIGHT}
		await wait_frames(1)
		pet.forced = {"hold":true,"move":Vector3.RIGHT}
		await wait_frames(4)
		if not ensure(pet.jumps==0 and pet.velocity.y<prev_v+1.3 and pet.walter_flight<=flight_left, label+" got an extra jump"): return
		for step in 145:
			if pet.global_position.x >= origin.x+6.0:
				pet.forced = {"move":Vector3.ZERO}
			if pet.is_on_floor() and absf(pet.global_position.y-start.y-HEIGHT)<0.14:
				break
			await physics_frame
		pet.forced = {"move":Vector3.ZERO}
		await wait_frames(12)
		if not ensure(pet.is_on_floor() and absf(pet.global_position.y-start.y-HEIGHT)<0.14 and pet.jumps==1,
			"%s did not land or recharge on the %.2fm ledge at %s" % [label,HEIGHT,pet.global_position]): return
		if not ensure(idle.global_position.distance_to(idle_start)<0.18,label+" changed the other seat"): return
		print("ROSTER LEDGE: %s first hop %.2fm; landed and recharged" % [label,first])
		done += 1
	if not ensure(float(first_heights.max())-float(first_heights.min()) > 1.0,"first hops did not vary meaningfully"): return
	print("ROSTER LEDGE PASS: ",done," of ",Characters.ALL.size())
	game.queue_free()
	await process_frame
	quit(0)
