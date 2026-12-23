extends SceneTree
## Does the land behave? Water runs down, roads can be walked, caves can be got through; and it notices who's on it: prints that fill in,
## mud that holds on, loose snow that gives way and comes back, trees that shed.
##   godot --headless --path . --script res://tests/land_qa.gd

class Walker extends CharacterBody3D:
	var body_h := 1.2
	var go := Vector3.ZERO
	var steps := false
	func _physics_process(dt: float) -> void:
		velocity.x = go.x * get_meta(&"underfoot", 1.0); velocity.z = go.z * get_meta(&"underfoot", 1.0); velocity.y -= 25.0 * dt; move_and_slide()
		if steps and is_on_floor(): load("res://scripts/step_up.gd").over(self, Vector2(go.x, go.z), 0.3, dt)

var bad := 0

func check(what: String, good: bool, more := "") -> void:
	print("  ok   " if good else "  BAD  ", what, "" if more == "" else "  (%s)" % more); if not good: bad += 1


func _initialize() -> void: _go.call_deferred()


func _go() -> void:
	var maker = load("res://scripts/land/land_maker.gd"); var worst_rise := 0.0; var worst_grade := 0.0; var roads := 0; var rivers := 0; var slowest := 0; var closest := 99.0
	for form in ["peaks", "valley", "pillars", "hills"]:
		for seed_ in [1, 2]:
			var t := Time.get_ticks_msec(); var land = maker.plan({"form": form, "seed": seed_, "high": 70.0, "size": Vector2(180, 180), "place": "snowfield", "with": [{"add": "river"}, {"add": "road", "through": [Vector2(-80, 60), Vector2(70, 50)]}]}); slowest = maxi(slowest, Time.get_ticks_msec() - t)
			for r in land.rivers: rivers += 1; for i in r.line.y.size() - 1: worst_rise = maxf(worst_rise, r.line.y[i + 1] - r.line.y[i])
			for r in land.roads: roads += 1; for i in r.line.y.size() - 1: var grade := absf(r.line.y[i + 1] - r.line.y[i]) / maxf(0.1, r.line.run[i + 1] - r.line.run[i]); if grade > worst_grade: worst_grade = grade; if grade > 0.45: print("       steep: ", form, " ", seed_, " at ", i, " of ", r.line.y.size(), " y ", r.line.y[i], " ", r.line.y[i + 1], " spans ", r.spans)
			for r in land.roads:
				for i in range(0, r.line.at.size(), 2):
					for k in range(i + 12, r.line.at.size(), 2): if r.line.run[k] - r.line.run[i] > 16.0 and absf(r.line.y[k] - r.line.y[i]) > 1.0: closest = minf(closest, r.line.at[k].distance_to(r.line.at[i]))
	check("and never run into themselves", closest > 6.5, "%.1f m at the closest" % closest)
	check("rivers only ever run down", worst_rise < 0.005 and rivers == 8, "%d rivers, worst rise %.3f m" % [rivers, worst_rise]); check("roads can be walked", worst_grade < 0.45 and roads == 8, "%d roads, steepest %.2f" % [roads, worst_grade]); check("quick enough to make while you wait", slowest < 2500, "%d ms at worst" % slowest)
	var one = maker.plan({"seed": 4, "form": "hills"}); var two = maker.plan({"seed": 4, "form": "hills"}); check("the same order makes the same land", one.g.h == two.g.h)

	var world := Node3D.new(); root.add_child(world); var order := {"form": "valley", "seed": 7, "high": 60.0, "size": Vector2(140, 140), "place": ["valley", {"mud": 0.9, "snow": 0.0}], "with": [{"add": "cave", "at": Vector2(45, 10)}]}; var land = maker.plan(order); var made: Node3D = land.build(); world.add_child(made); var things = made.get_node("Things"); var g = land.g
	var life = load("res://scripts/land/life.gd"); var tread = load("res://scripts/land/tread.gd").one(); await _wait(4)
	var kinds := {}; for t in things.list: kinds[t[0].name] = kinds.get(t[0].name, 0) + 1
	check("there are things on it", things.list.size() > 60, str(kinds)); var lawn = made.get_node("Lawn"); lawn.fill(Vector3(0, g.height(0, 0), 0)); check("and grass", lawn.find_children("*", "MultiMeshInstance3D", true, false).size() > 10)

	# mud
	var best := 0; var mud: PackedFloat32Array = g.layer("mud"); var steep: PackedFloat32Array = land.get_meta("maps").steep
	for i in mud.size(): if Rect2(-40, -40, 80, 80).has_point(g.spot(i)) and mud[i] - steep[i] > mud[best] - steep[best]: best = i
	var p := Walker.new(); var c := CollisionShape3D.new(); c.shape = CapsuleShape3D.new(); c.shape.radius = 0.3; c.shape.height = 1.2; c.position.y = 0.6; p.add_child(c); p.add_to_group("pet"); var at: Vector2 = g.spot(best); p.position = Vector3(at.x, g.height(at.x, at.y) + 0.3, at.y); world.add_child(p); await _wait(20)
	check("it stands on the ground", p.is_on_floor(), "%.2f m off" % (p.position.y - g.height(p.position.x, p.position.z))); p.go = Vector3(1.5, 0, 0); await _wait(40)
	check("mud holds on to your feet", p.get_meta(&"underfoot", 1.0) < 0.85, "%.2f, mud %.2f" % [p.get_meta(&"underfoot", 1.0), mud[best]]); var been := p.global_position; check("and takes a print", _most(tread, been, 0.7) > 0.4, "%.2f" % _most(tread, been, 0.7))
	p.go = Vector3.ZERO; p.position.x += 12.0; p.position.y = g.height(p.position.x, p.position.z) + 0.3; tread.now += 225.0; await _wait(10); check("which fills in again", _most(tread, been, 0.5) < 0.1, "%.2f" % _most(tread, been, 0.5))

	# the cave: a yak's width all the way
	var cave = land.caves[0] if not land.caves.is_empty() else null; check("the cave's there", cave != null and land.mouths.size() > 0)
	if cave:
		var line: PackedVector3Array = _middle(cave); var space := made.get_world_3d().direct_space_state; var shut := 0; var ball := SphereShape3D.new(); ball.radius = 0.85
		for q in line: var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = ball; ask.transform.origin = q + Vector3.UP * 1.25; ask.collision_mask = 1; shut += int(not space.intersect_shape(ask, 1).is_empty())
		check("and wide enough for a yak all the way", shut == 0 and line.size() > 4, "%d of %d places shut" % [shut, line.size()])

		var weather = load("res://scripts/weather.gd"); check("it doesn't snow in there, and does outside", weather.underground(line[line.size() / 2] + Vector3.UP) and not weather.underground(Vector3(0, g.height(0, 0) + 1.0, 0)))
	# and the hillside and the rock meet all round the way in: nothing to see through, nothing to fall through
	for m in land.mouths:
		var see := made.get_world_3d().direct_space_state; var gaps := 0; var tried := 0; var side: Vector2 = m.way.orthogonal()
		for i in range(-10, 21): for k in range(-16, 17):
			var q: Vector2 = m.at + m.way * i * 0.35 + side * k * 0.35; var ask := PhysicsRayQueryParameters3D.create(Vector3(q.x, m.y + 60.0, q.y), Vector3(q.x, m.y - 9.0, q.y), 1); ask.hit_back_faces = false; tried += 1; gaps += int(see.intersect_ray(ask).is_empty())
			if absf(k * 0.35) < m.half * 0.7 and i % 4 == 0: ask = PhysicsRayQueryParameters3D.create(Vector3(q.x, m.y + 1.2, q.y), Vector3(q.x, m.y - 9.0, q.y), 1); var hit := see.intersect_ray(ask); gaps += int(hit.is_empty() or absf(hit.position.y - m.y) > 0.45)
		check("no gaps round the cave's mouth", gaps == 0, "%d of %d" % [gaps, tried])
	# what stands beside the roads
	made.queue_free(); await _wait(2); land = maker.plan({"form": "peaks", "seed": 5, "high": 85.0, "with": [{"add": "river", "through": [Vector2(-10, -45), Vector2(20, 20), Vector2(30, 98)]}, {"add": "road", "through": [Vector2(-95, 90), Vector2(95, 70)]}, {"add": "road", "kind": "stairs", "through": [Vector2(-40, 72), Vector2(-20, 10)]}]}); made = land.build(); world.add_child(made); await _wait(2); var beside := {}; var inway := 0
	for n in get_nodes_in_group("wayside"):
		var what: String = n.get_meta("what"); beside[what] = beside.get(what, 0) + 1
		if what in ["Lamp", "Shrine", "Cairn"]: for r in land.roads: for i in r.line.at.size(): inway += int(r.line.at[i].distance_to(Vector2(n.position.x, n.position.z)) < r.half - 0.1)
	check("roads have lamps, a shrine and steps", beside.get("Lamp", 0) > 6 and beside.get("Shrine", 0) > 0 and beside.get("Steps", 0) > 0, str(beside)); check("and none of it's in the way", inway == 0); check("the falls have frozen, and there's mist", made.find_child("FrozenFall", true, false) != null and made.find_child("SeaOfCloud", true, false) != null)

	# up the steps, on foot
	var flight: Node3D = null; var tallest := 0.0
	for n in get_nodes_in_group("wayside"): if n.get_meta("what") == "Steps" and (flight == null or n.get_child_count() > flight.get_child_count()): flight = n
	var blocks := flight.get_children().filter(func(q): return q is CollisionShape3D); if blocks[0].position.y > blocks[-1].position.y: blocks.reverse()
	for i in blocks.size() - 1: tallest = maxf(tallest, blocks[i + 1].position.y - blocks[i].position.y)
	check("no step's too tall for a kid", tallest < 0.33 and blocks.size() > 6, "%.2f m, %d steps" % [tallest, blocks.size()])
	var up := Walker.new(); up.steps = true; var body := CollisionShape3D.new(); body.shape = BoxShape3D.new(); body.shape.size = Vector3(0.6, 1.1, 0.6); body.position.y = 0.55; up.add_child(body); up.position = flight.position + blocks[0].position + Vector3.UP * 0.6; world.add_child(up); var next := 1; var spent := 0
	while next < blocks.size() and spent < 900:
		var to: Vector3 = flight.position + blocks[next].position - up.position; to.y = 0.0
		if to.length() < 0.35: next += 1; continue
		up.go = to.normalized() * 2.6; await physics_frame; spent += 1
	check("and you can walk up them", next == blocks.size(), "%d of %d in %.1f s" % [next, blocks.size(), spent / 60.0]); up.queue_free()
	var blocked := 0
	for t in made.get_node("Things").list:
		if not t[0].has("wide"): continue
		for r in land.roads:
			var q: Vector3 = r.line.near(Vector2(t[4].origin.x, t[4].origin.z)); if q.x != INF and r.how[int(q.y)] == 0 and q.x < r.half * 0.8 + t[0].wide * t[4].basis.x.length() * 0.6: blocked += 1
	check("no big rock stands on a road", blocked == 0, "%d" % blocked)
	# ice afloat
	var ice = made.find_child("IceSheets", true, false); check("there are ice sheets on the river", ice != null and ice.sheets.size() > 0, "%d" % (ice.sheets.size() if ice else 0))
	if ice:
		var began: float = ice.sheets[0].where; var astray := 0; var floe: Dictionary = ice.sheets[0]
		for k in 240:
			ice._awake = 1.0; ice._physics_process(1.0 / 60.0)
			for piece in ice.sheets:
				if piece.gone > 0.0 or piece.drop > 0.0: continue
				var lies: Vector3 = piece.body.position; var bank: Vector3 = piece.v.line.near(Vector2(lies.x, lies.z)); astray += int(bank.x > piece.v.half[int(bank.y)] + 0.3 or absf(lies.y - piece.v.line.level(bank.y)) > 0.6)
		check("they go with the river, on it and between its banks", floe.where > began + 0.5 or floe.gone > 0.0 or floe.where < began, "%.1f to %.1f" % [began, floe.where]); check("none's aground", astray == 0, "%d" % astray)
		floe = ice.sheets[-1]; ice.shatter(floe); check("one can be broken", floe.gone > 0.0 and not floe.body.visible); ice._awake = 1.0; ice._physics_process(13.0); check("and another comes down after it", floe.gone <= 0.0 and floe.body.visible)

	# snow
	made.queue_free(); await _wait(2); order = {"form": "pillars", "seed": 3, "high": 60.0, "size": Vector2(120, 120), "place": "snowfield", "with": [{"add": "road", "through": [Vector2(-50, 40), Vector2(40, 45)]}]}; made = maker.make(order); world.add_child(made); things = made.get_node("Things"); land = things.land; await _wait(4); var loose := -1; var tree := -1
	for i in things.list.size():
		var t: Array = things.list[i]
		if t[0].has("loose") and loose < 0 and Rect2(-45, -45, 90, 90).has_point(Vector2(t[4].origin.x, t[4].origin.z)): loose = i
		if t[0].name == "pine" and tree < 0 and t[5] > 0.3: tree = i
	check("there's loose snow, and snowy pines", loose >= 0 and tree >= 0)
	check("the road's been ploughed", made.find_children("*", "", true, false).filter(func(n): return n.is_in_group("snow_heap")).size() > 1)
	things.shaken(things.to_global(things.list[loose][4].origin), 1.0); await _wait(30); check("a thump brings it down", things.fallen > 0, "%d pieces" % things.fallen); check("and it's gone from the edge", things.list[loose][7] < 0.05)
	things.list[loose][6] = 0.4; await _wait(70); check("then it builds up again", things.list[loose][7] > 0.3)
	var q: Array = things.list[tree]; var where: Vector3 = things.to_global(q[4].origin); check("run flat out into a tree and it doesn't give", not things.smash_at(true, where + Vector3(0.5, 1.0, 0), Vector3.RIGHT)); await _wait(6); check("while it swings", life._me.off[0].length() + life._me.speed[0].length() > 0.05); await _wait(80); check("and its snow's come down", q[8] < 0.1)
	# a swing at what isn't solid
	var bush := -1; for i in things.list.size(): if things.list[i][0].has("bush") and things.list[i][5] > 0.3 and things.list[i][6] <= 0.0: bush = i; break
	check("there's a snowy bush", bush >= 0)
	if bush >= 0: var b: Vector3 = things.to_global(things.list[bush][4].origin); check("a punch finds a bush", life.swipe(self, b + Vector3(-0.8, 0.5, 0), Vector3.RIGHT)); check("and the snow comes off it", things.list[bush][8] < 0.1)
	var bare_ := Vector3.INF; for x in range(-40, 41, 4): for z in range(-40, 41, 4): var spot := Vector3(x, land.g.height(x, z), z); if bare_ == Vector3.INF and things.around(things.to_global(spot), 2.5).is_empty() and land.g.read(land.g.layer("snow"), x, z) > 0.4: bare_ = things.to_global(spot)
	check("a swing over open snow hits nothing, but it does fly up", bare_ != Vector3.INF and not life.swipe(self, bare_ + Vector3.UP * 0.6, Vector3.RIGHT) and life._me.speed[(life._me._next + 7) % 8].length() + life._me.off[(life._me._next + 7) % 8].length() > 0.5)
	print("LAND ", "PASS" if bad == 0 else "%d BAD" % bad); quit(bad)


func _wait(n: int) -> void: for i in n: await physics_frame

func _most(tread, where: Vector3, far: float) -> float:
	var out := 0.0
	for j in 20: for i in 20: out = maxf(out, tread.at(where + Vector3(i / 9.5 - 1.0, 0, j / 9.5 - 1.0) * far))
	return out


func _middle(cave) -> PackedVector3Array:
	var out := PackedVector3Array(); var line = cave.line
	for i in range(2, line.at.size() - 2): out.append(Vector3(line.at[i].x, line.y[i], line.at[i].y))
	return out
