extends SceneTree
## Run at 60 Hz in an isolated save. Both clocks run the entire two minutes.
var game
var world
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		printerr("BUBBLE FAIL ",why)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func quiet(n: Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children():
		quiet(child)


func jump(p: CharacterBody3D) -> void:
	p.forced = {"jump":true,"hold":true}
	await frames(60)
	p.forced = {"move":Vector3.ZERO}


func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(1,0)
	await frames(10)
	world = game.bubble_world
	check(is_equal_approx(world.DURATION, 120.0),"duration must be exactly 120 seconds")
	var first = game.player(1)
	var second = game.player(2)
	var a: CharacterBody3D = first.pet
	var b: CharacterBody3D = second.pet
	var saves = root.get_node("Game")
	quiet(game)
	for pet in [a,b]:
		pet.set_physics_process(true)
		pet.velocity = Vector3.ZERO
		pet.forced = {"move":Vector3.ZERO}
	var fire: Node3D = game.level.campfires[0]
	var other: Node3D = game.level.campfires[1]
	a.global_position = fire.global_position+Vector3(0,.62,0)      # (up on the bowl: it's solid)
	a.facing = Vector3.LEFT
	b.global_position = other.global_position+Vector3(.6,.12,0)
	b.facing = Vector3.LEFT
	await frames(30)
	check(world.armed.is_empty() and world.visits.is_empty(),"walk-by counted")
	check(saves.checkpoint_for(2).is_equal_approx(other.checkpoint_position()),"ordinary save")
	await jump(a)
	check(world.armed.get(1)==fire and not a.bubble_visit,"one jump")
	a.global_position = other.global_position+Vector3(0,.62,0)
	await frames(12)
	await jump(a)
	check(not a.bubble_visit and world.armed.get(1)==other,"other checkpoint must reset sequence")
	a.global_position = fire.global_position+Vector3(0,.62,0)
	await frames(14)
	await jump(a)
	var origin := a.global_position
	var direction: Vector3 = a.facing
	check(world.armed.get(1)==fire and world.visits.is_empty(),"one contact only")
	await jump(a)
	print("Double jump test ",origin," -> ",a.global_position," seat 2 ",b.global_position)
	if not a.bubble_visit or b.bubble_visit or failed:
		quit(1)
		return
	var s: Dictionary = world.visits[a]
	check(not game.play_as(first,"Larry"),"swap while away")
	check(s.origin.distance_to(origin)<.04,"safe departure")
	check(s.facing.is_equal_approx(direction),"facing captured")
	check(saves.checkpoint_for(1).is_equal_approx(fire.checkpoint_position()),"sky save")
	var start := world.garden.orbs[1].position as Vector3
	var compressed := false
	var launched := false
	for i in 110:
		await physics_frame
		compressed = compressed or world.garden.pillows[0].scale.y < 2.68
		launched = launched or a.velocity.y>16.
	check(compressed and launched and s.bounces>=1,"pillow bounce")
	check(start.distance_to(world.garden.orbs[1].position)>.3,"orbit")
	var orb: Node3D = world.garden.orbs[1]
	a.global_position = orb.global_position-Vector3.UP*.6
	a.velocity = Vector3.ZERO
	var pops: int = s.pops
	await frames(2)
	check(not orb.visible and s.pops>pops and a.velocity.y>10.,"pop and launch")
	b.forced = {"action":true,"action_held":true}
	await frames(3)
	check(world.armed.get(2)==other and not b.bubble_visit,"first strike")
	await frames(18)
	check(b.global_position.distance_to(other.global_position)<1.4 and not b.bubble_visit,"hold also launched Larry")
	b.forced = {"move":Vector3.ZERO}
	await frames(6)
	var b_origin := b.global_position
	b.forced = {"action":true}
	await frames(2)
	if not b.bubble_visit:
		printerr("Second strike failed ",b.global_position)
		quit(1)
		return
	var t: Dictionary = world.visits[b]
	check(t.remaining>119.9 and t.remaining<=120.0 and t.timer.text.contains("2:00") and t.timer.text.contains("Jump to dash"),"fresh 2:00 countdown and first-six-second prompt")
	check(t.remaining>s.remaining and t.timer.get_parent()==second.view and s.timer.get_parent()==first.view,"local clocks")
	print("Two visits ",s.remaining," / ",t.remaining)
	var garden = world.garden
	check(garden.orbs.size()==42 and garden.pearl_shapes.size()==110 and garden.pillows.size()==15,"arena population")
	var tiny: Vector3 = garden.pearls.transform*garden.pearl_shapes[0].origin
	check(garden.pop_near(tiny).is_finite() and garden.missing.has(0),"small orbit contact")
	var ticks := 0
	var worst := 0.
	while a.bubble_visit and ticks<7210:
		if ticks%93==0:
			a.forced = {"move":Vector3(sin(ticks*.07),0,cos(ticks*.07)),"jump":true}
		if ticks%73==0:
			b.forced = {"move":Vector3(cos(ticks*.11),0,sin(ticks*.11)),"action":true}
		for p: CharacterBody3D in [a,b]:
			worst = maxf(worst,(p.global_position-world.CENTER+Vector3.UP*.6).length())
		ticks += 1
		await physics_frame
	check(not garden.missing.has(0),"small bubble did not return")
	check(worst<23.003 and ticks>6800 and ticks<7200,"bounds or 120 s duration")
	check(b.bubble_visit!=null and world.visits.size()==1,"independent exit")
	check(a.global_position.distance_to(s.origin)<.01 and a.facing.is_equal_approx(direction),"P1 restore")
	check(saves.checkpoint_for(2).is_equal_approx(other.checkpoint_position()),"P2 save held")
	a.forced = {"move":Vector3.ZERO}
	b.forced = {"move":Vector3.ZERO}
	while b.bubble_visit and ticks<7300:
		ticks += 1
		await physics_frame
	check(abs(ticks-7200)<4 and b.global_position.distance_to(b_origin)<.01 and b.facing.is_equal_approx(Vector3.LEFT),"P2 restore")
	check(world.visits.is_empty() and world.garden==null and world.armed.is_empty(),"clean release")
	print("Ticks ",ticks,"  radius ",worst,"  pops ",s.pops,"/",t.pops,"  bounces ",s.bounces,"/",t.bounces)
	print("BUBBLE WORLD ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
