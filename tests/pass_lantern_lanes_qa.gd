extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(22791)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	while not game.is_processing() or game.pause == null:
		await process_frame
	var towns: Node = game.find_child("ClimbTowns", true, false)
	assert(towns != null)
	var high: Node = game.level.high
	var sunlit = towns.rising
	var hover = towns.sky
	var old = load("res://scripts/props/sky_lanterns.gd").new()
	seed(1703)
	old.build(sunlit.origin+Vector3(-5.5,0,4),20,24.0*.42,false)
	root.add_child(old)
	var old_hover = load("res://scripts/props/sky_lanterns.gd").new().build(hover.origin,60,24.0*.73,true)
	root.add_child(old_hover)
	for n in [sunlit, hover, old, old_hover]:
		n.set_process(false)
	assert(sunlit.lanterns.size() == 20 and sunlit._batches.size() == 1 and sunlit._wicks.instance_count == 20)
	assert(hover.lanterns.size() == 60 and hover._batches.size() == 4)
	assert(sunlit._launch_lanes.size() == 5 and hover._launch_lanes.is_empty())
	assert(hover._hover_homes.size() == 60 and old_hover._hover_homes.is_empty())
	var coverage := {}
	for i in 20:
		sunlit._launch(i)
		var p: Vector3 = sunlit.lanterns[i][0].position
		var lane: Vector3 = sunlit._launch_lanes[i % 5]
		var offset: Vector3 = p - (sunlit.origin + lane)
		assert(Vector2(offset.x,offset.z).length() <= 2.28)
		assert(p.y - high.ground_y(p.x,p.z) > 4.0)
		coverage[lane] = coverage.get(lane,0) + 1
	for lane: Vector3 in coverage:
		assert(coverage[lane] == 4)
		print("LANTERN PASS launch court ",lane,": four lights, adequate terrain clearance")
	# Use distributed starting phases again; otherwise all would be near ground
	# at the same time solely because this test forced every light to relaunch.
	for i in 20:
		sunlit._launch(i, fposmod(i*.618034,1.0))
	var time := 0.0
	var wind: Node = root.get_node("Wind")
	wind.set_process(false)
	var relaunches := 0
	var buried := 0
	var hover_buried := 0
	var old_rising_sum := 0.0
	var rising_sum := 0.0
	const STEP := 0.05
	for frame in 1801:
		time += STEP
		wind._step(STEP)
		for n in [sunlit, hover, old, old_hover]:
			n._clock = time
			for i in n.lanterns.size():
				var lamp: Node3D = n.lanterns[i][0]
				var p := lamp.global_position
				n._step_flyer(i,STEP,wind.at(p))
				var after := lamp.global_position
				if n == sunlit and after.y < p.y - 3.0:
					relaunches += 1
					var lane: Vector3 = sunlit._launch_lanes[i%5]
					assert(Vector2(after.x-lane.x-sunlit.origin.x,after.z-lane.z-sunlit.origin.z).length() < 2.28)
				if n == sunlit and frame%5 == 0 and after.y < high.ground_y(after.x,after.z) + 0.3:
					buried += 1
				if n == hover and frame%5 == 0 and after.y < high.ground_y(after.x,after.z) + 0.3:
					hover_buried += 1
		if frame in [0,100,300,600,900,1200,1800]:
			rising_sum += spread(sunlit)
			old_rising_sum += spread(old)
			print("LANTERN PASS t=%.1f txz RMS current %.1f, original %.1f, hover %.1f vs %.1f"%[time,spread(sunlit),spread(old),spread(hover),spread(old_hover)])
	assert(relaunches >= 16)
	assert(spread(old_hover) < 3.0 and spread(hover) > 15.0)
	assert(rising_sum > old_rising_sum * 1.5)
	assert(buried <= 20 and hover_buried == 0)
	print("PASS relaunches=",relaunches," rising terrain penetrations=",buried," hover=",hover_buried)
	quit()

func spread(set) -> float:
	var center := Vector2.ZERO
	for data in set.lanterns:
		var p: Vector3 = data[0].position
		center += Vector2(p.x,p.z)
	center /= set.lanterns.size()
	var squares := 0.0
	for data in set.lanterns:
		var p: Vector3 = data[0].position
		squares += center.distance_squared_to(Vector2(p.x,p.z))
	return sqrt(squares / set.lanterns.size())
