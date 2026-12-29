extends "res://tests/farm_terraces_qa.gd"
## The pass between Lantern Town and Jade Valley in the whole game (docs/west-pass.md): the road walked by both heroes there and back, the camp, the way to the
## hidden hollow, the tea fire; no hole or step where its ground is set in; the brook runs down all the way; and the weather: snow at the top, none at the bottom,
## and never a hard line, here or anywhere two pieces of land meet.
## -- part=ways|edge|weather

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/pass_land.gd"); high = 6.0; low = -40.0
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; space = lv.get_world_3d().direct_space_state
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)
	for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	for d in get_nodes_in_group("snow_enemy_encounter_director"): d.process_mode = Node.PROCESS_MODE_DISABLED      # (the snow creatures have tests of their own)
	if part == "ways": for n in main.folk.all: n.set_played(true)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "edge"]: edge()
	if part in ["all", "weather"]: weather()
	print("WEST PASS LAND %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)


func on(points: Array) -> Array: return points.map(func(p): var x: float = p.x; var z: float = p.y if p is Vector2 else p.z; return Vector3(x, lv.terrain.ground_y(x, z), z))


func ways() -> void:
	var s = main.stiffles; var down := on([Vector2(-16.5, 1.4), Vector2(-20.6, 1.8)] + LAND.ROAD.slice(1).map(func(p): return Vector2(p.x, p.z)) + [Vector2(-83.6, -48.2), Vector2(-84.2, -52.0)])
	await both(s, "from the West Gate down to Jade Valley", down)
	if main.get("larry"):
		main.larry.controlled = true; main.larry.forced = {"move": Vector3.ZERO}      # (he's come along behind, and a penguin may have him in the air: he's to be put down first)
		for i in 12: await physics_frame
		await both(main.larry, "Larry, the same way", down)
	await both(s, "off the road to Dusty's camp and round it", on([Vector2(-42.0, -3.5), Vector2(-42.0, -8.0), Vector2(-41.0, -11.4), Vector2(-39.8, -14.4)]))
	await both(s, "the little path to the hollow", on(LAND.HOLLOW_PATH + [Vector3(-49.6, 0, -31.4)]))
	await both(s, "to the tea fire at the bottom", on([Vector2(-74.0, -43.7), Vector2(-76.4, -43.4), Vector2(-77.0, -41.2)]))
	var fire = lv.find_child("WestPassTurnoutFire", true, false); check(fire != null and fire.seat_pads.size() == 5, "the tea fire, with room for five")


func weather() -> void:
	var land = LAND.land(); var g = land.g; var snow: PackedFloat32Array = g.layer("snow"); var green: PackedFloat32Array = g.layer("green"); var last := 1.0; var up := 0.0
	for r in land.rivers:
		for i in r.line.y.size() - 1: up = maxf(up, r.line.y[i + 1] - r.line.y[i])
		for i in range(1, r.line.at.size() - 1): var p: Vector2 = r.line.at[i]; if LAND.covers(p.x, p.y) and not r.falls.any(func(f): return p.distance_to(Vector2(f.at.x, f.at.z)) < 2.4) and i > 3: var gap: float = r.line.y[i] - LAND.ground_y(p.x, p.y); check(gap > 0.0, "the brook's bed is under its water at %s (%.2f)" % [p.snappedf(0.1), gap])
	check(up <= 0.001, "and it never runs uphill (%.3f)" % up)
	for q in LAND.ROAD: var c: float = load("res://scripts/land/climate.gd").cold(q.x, q.z, q.y); check(c <= last + 0.02, "it only gets warmer on the way down (%s: %.2f)" % [q, c]); last = c
	check(load("res://scripts/land/climate.gd").cold(-25.0, 0.6, -1.3) > 0.95 and last < 0.05, "winter at the top, green at the bottom")
	for box in [load("res://scripts/lowland_snow_road.gd").CORRIDOR]:                # (Dot's snow creatures come up through the snow here)
		var n := 0; var deep := 0
		for x in range(int(box.position.x) + 1, int(box.end.x), 1): for z in range(int(box.position.y) + 1, int(box.end.y), 1): n += 1; if g.read(snow, x, z) >= 0.18: deep += 1
		check(deep > n * 0.6, "enough snow for the snow creatures on the open stretch (%d of %d)" % [deep, n])
	# the same weather on both sides of every border in the lower world
	var T = load("res://scripts/terrain.gd"); var LOWER = load("res://scripts/world/lower_slopes.gd"); var lower = LOWER.baked().land(); var lies := {}
	for piece in T.SET_IN:
		if piece == LOWER or not piece.get_script_constant_map().has("EDGE"): continue
		var l = piece.land(); var line_: Array = piece.EDGE; var middle: Vector2 = piece.BOX.get_center(); var a_snow: PackedFloat32Array = l.g.layer("snow"); var n := 0; var hard := []
		for i in line_.size():
			var a: Vector2 = line_[i]; var b: Vector2 = line_[(i + 1) % line_.size()]; var along := (b - a).normalized(); var out := Vector2(along.y, -along.x); if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.2, PackedVector2Array(line_)): out = -out
			for j in int(a.distance_to(b) / 3.0):
				var here := a + along * (3.0 * j + 1.5) - out * 3.4; var there := here + out * 3.6
				if not piece.covers(here.x, here.y) or not lower.g.box().has_point(there) or T.SET_IN.any(func(q): return q != LOWER and q.covers(there.x, there.y)): continue
				if absf(l.g.steep(here.x, here.y) - lower.g.steep(there.x, there.y)) > 0.35: continue          # (a cliff has none, next to ground that has)
				n += 1; var d: float = l.g.read(a_snow, here.x, here.y) - lower.g.read(lower.g.layer("snow"), there.x, there.y); if absf(d) > 0.55: hard.append([here.snappedf(0.1), snappedf(d, 0.01)])
		check(hard.size() <= maxi(1, n / 5), "%s: no hard edge of snow along its border (%d of %d: %s)" % [piece.resource_path.get_file(), hard.size(), n, hard.slice(0, 8)])
