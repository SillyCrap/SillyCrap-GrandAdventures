extends SceneTree
## Disposable profile only. Walk both seats with native Pet movement and
## world collision. Neither the city nor its bridge is instanced by the test.
const ROUTE := preload("res://scripts/bee_latis_path.gd")
const SPAN := preload("res://scripts/grand_bee_latis_arrival.gd")
var game
var gate
var heroes: Array = []
var routes: Array = [[],[]]

func _initialize() -> void:
	run.call_deferred()

func stop(msg: String) -> void:
	push_error(msg)
	quit(1)

func run() -> void:
	var save = load("res://scripts/save_game.gd")
	if OS.get_environment("GRAND_ADVENTURE_TEST_SAVE") != "isolated" or save.exists():
		stop("Use a fresh disposable save and GRAND_ADVENTURE_TEST_SAVE=isolated")
		return
	RenderingServer.render_loop_enabled = false
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while not game.is_processing():
		await process_frame
	game.start(1,-1)
	for i in 8:
		await physics_frame
	gate = game.level.valley.cave_chamber.get_node("GrandBeeLatisGate")
	heroes = [game.player(1).pet,game.player(2).pet]
	var seal = gate.get_node("RoyalSeal")
	var other: Vector3 = heroes[1].global_position
	heroes[0].global_position = ROUTE.ORIGIN+Vector3.UP*0.06
	heroes[0].velocity = Vector3.ZERO
	heroes[0].forced = {"move":gate.global_basis*Vector3.FORWARD}
	for i in 56:
		await physics_frame
	heroes[0].forced = {"move":Vector3.ZERO}
	if is_instance_valid(gate.road) or gate.to_local(heroes[0].global_position).z < -2.13 or seal.collision_layer == 0:
		stop("Unfinished game passed seal")
		return
	game.win()
	for i in 4:
		await physics_frame
	if is_instance_valid(gate.road) or seal.collision_layer == 0:
		stop("Summit photo opened seal")
		return
	for who in game.all_pets():
		who.frozen = false
		who.celebrating = false
	game.win_box.visible = false
	game.state = game.State.PLAYING
	save.wipe()
	var f := FileAccess.open(save.SAVE,FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":1,"story_map_scraps":7,"honey":8,"gold":13}))
	f.close()
	if not save.load_into(game) or game.story.beaten or not game.story.at_summit():
		stop("Legacy adventure was not playable")
		return
	for k in game.story.BEAR_HUNGER:
		game.story.fed_t = 0.0
		if not game.story.bonk(heroes[0]):
			stop("Bear feed failed")
			return
	game._continue_after_bear()
	for i in 5:
		await physics_frame
	if not is_instance_valid(gate.road) or seal.collision_layer != 0 or other.distance_to(heroes[1].global_position)>1.2:
		stop("Gate or independent seat after win: %s vs %s" % [other,heroes[1].global_position])
		return
	game.story.restore_bear_ending(false)
	for i in 3:
		await physics_frame
	if is_instance_valid(gate.road) or not save.load_into(game):
		stop("Could not reload bear save")
		return
	for i in 5:
		await physics_frame
	if not is_instance_valid(gate.road) or seal.collision_layer != 0:
		stop("Ending save did not unlock gate")
		return
	print("BEE GATE PASS closed, summit, legacy save, bear ending, independent seat, reload")
	var city = gate.road.get_node("GrandBeeLatis")
	for slot in 2:
		var pet = heroes[slot]
		var offset := Vector3.RIGHT*(-0.78 if slot == 0 else 0.78)
		pet.global_position = gate.to_global(offset+Vector3.UP*0.13)
		pet.velocity = Vector3.ZERO
		pet.forced = {"move":Vector3.ZERO}
		var row: Array = routes[slot]
		for s in [0,5,17,25,45,65,88,110,128,ROUTE.CREST-1,ROUTE.CREST+3,ROUTE.CREST+5]:
			row.append(gate.to_global(ROUTE.point(s)+offset))
		for p: Vector3 in SPAN.ROUTE:
			row.append(city.to_global(p+offset))
		var side := -1.0 if slot == 0 else 1.0
		row.append(city.to_global(city.PLAZA+Vector3.RIGHT*(2.44+offset.x)))
		if slot == 0:
			row.append(city.to_global(city.PLAZA))
		row.append(city.to_global(city.PLAZA+Vector3.RIGHT*10*side))
		row.append(city.to_global(city.BALCONIES[slot]-Vector3.RIGHT*side*4))
		row.append(city.to_global(city.BALCONIES[slot]))
	for i in 6:
		await physics_frame
	if not await walk():
		return
	if city.notes != 7:
		stop("Missed a district chime: %d" % city.notes)
		return
	for row in routes:
		row.reverse()
	if not await walk():
		return
	game.story.reset()
	for i in 5:
		await physics_frame
	if is_instance_valid(gate.road) or seal.collision_layer == 0:
		stop("Reset left the gate open")
		return
	save.wipe()
	print("BEE ROUTE PASS Stiffles and Larry, two separate balconies, three chimes, both back to Old Hive, reset closed")
	game.queue_free()
	await process_frame
	quit(0)

func walk() -> bool:
	var index := [0,0]
	var stuck := [0,0]
	var best := [INF,INF]
	for tick in 6000:
		await physics_frame
		var done := 0
		for i in 2:
			if index[i] == routes[i].size():
				done += 1
				continue
			var pet = heroes[i]
			var target: Vector3 = routes[i][index[i]]
			var delta: Vector3 = (target-pet.global_position).slide(Vector3.UP)
			var gap := delta.length()
			if gap < 0.23:
				# Pet's box rests on its uphill edge on the 1:2 grade.
				if absf(target.y-pet.global_position.y)>0.65 or not pet.is_on_floor():
					stop("Lost support at %s near %s" % [pet.global_position,target])
					return false
				pet.forced = {"move":Vector3.ZERO}
				index[i] += 1
				best[i] = INF
				stuck[i] = 0
				if index[i]%5 == 0:
					print(pet.who," reached ",target)
				continue
			pet.forced = {"move":delta.normalized()*clampf(gap*0.84,0.31,1.0)}
			if gap < best[i]-0.04:
				best[i] = gap
				stuck[i] = 0
			stuck[i] += 1
			if stuck[i] > 74:
				for j in pet.get_slide_collision_count():
					print(pet.get_slide_collision(j).get_collider().get_path())
				stop("%s stuck %s aiming at %s" % [pet.who,pet.global_position,target])
				return false
		if done == 2:
			return true
	stop("Return walk timed out")
	return false
