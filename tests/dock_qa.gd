extends "res://tests/farm_terraces_qa.gd"
## Cloud Dock in the whole game (docs/cloud-dock.md): up from the farm, over every wharf, stair and bridge there and back, along the cliff to the rope bridge; in at the doors;
## no hole or step where its ground is set in; a dolphin's room at the wharf; its checkpoint, its people, and the crane.
## -- part=ways|walk|edge|rest

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/dock_land.gd"); PLACE = load("res://scripts/world/dock_place.gd"); high = 39.0; low = 27.0
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; farm = lv.ridge.place; space = lv.get_world_3d().direct_space_state
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)
	for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	if part in ["ways", "walk"]: for n in main.folk.all: n.set_played(true)          # (it's the roads that are being tried: everybody else steps aside)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "walk"]: await along()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	print("CLOUD DOCK %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)


func ways() -> void:
	var s = main.stiffles; var y := 32.0
	await both(s, "up from the farm, under the old gate", line([Vector2(52.6, -45.0), Vector2(52.6, -49.0), Vector2(53.4, -54.0), Vector2(56.0, -63.0)]))
	await both(s, "over the main wharf and out along its gangway", [Vector3(57.0, y, -66.0), Vector3(57.6, y, -72.0), Vector3(57.8, y, -78.0), Vector3(58.0, y, -84.4), Vector3(58.0, y, -90.0), Vector3(58.0, y, -95.6)])
	await both(s, "up the steps to the hall", [Vector3(49.0, y, -57.8), Vector3(46.8, y, -57.8), Vector3(42.4, 34.5, -57.8), Vector3(38.2, 37.0, -57.8), Vector3(36.6, 37.0, -59.6)])
	await both(s, "over the stone bridge to the lookout", [Vector3(37.0, 37.0, -62.0), Vector3(36.8, 36.9, -65.0), Vector3(36.6, 36.3, -68.6), Vector3(36.4, 35.7, -72.2), Vector3(35.6, 35.6, -75.6), Vector3(35.2, 35.6, -76.6)])
	await both(s, "round the lookout, down its stairs and over the stream to the wharf", [Vector3(35.4, 35.62, -76.4), Vector3(36.0, 35.62, -80.2), Vector3(38.7, 33.8, -81.3), Vector3(41.0, y, -82.2), Vector3(44.0, y, -81.7), Vector3(47.4, y, -81.2), Vector3(51.0, y, -80.6)])
	await both(s, "round behind the crane and down to the rats' wharf", [Vector3(62.0, y, -82.2), Vector3(66.0, y, -81.9), Vector3(72.0, y, -81.5), Vector3(75.7, 30.2, -81.4), Vector3(79.2, 28.4, -81.4), Vector3(86.0, 28.4, -81.6), Vector3(90.6, 28.4, -80.6)])
	await both(s, "along in front of the burrow", [Vector3(86.0, 28.4, -81.0), Vector3(85.0, 28.4, -77.4), Vector3(83.0, 28.5, -76.2), Vector3(78.0, 28.5, -76.2)])
	if main.get("larry"): await both(main.larry, "Larry, down the same stairs", [Vector3(62.0, y, -82.2), Vector3(72.0, y, -81.5), Vector3(75.7, 30.2, -81.4), Vector3(79.2, 28.4, -81.4), Vector3(86.0, 28.4, -81.6)])
	for h in ["Hall", "Chandlery", "RopeShed"]:
		var house: Node3D = farm.made[h]; var so: Dictionary = house.get_meta("sockets", {})
		if not so.has("door"): check(false, "%s has a door" % h); continue
		var door: Vector3 = house.to_global(so.door); var way: Vector3 = house.global_basis.z; var from := door + way * 2.0; from.y = floor_at(from, 1.5, 4.0)
		var got: String = await walk(s, [from, door - way * 0.9]); check(got == "", "in at %s's door %s" % [h, got])


## The boardwalk, from the wharf to the rope bridge, and out onto the Hanging Teapot.
func along() -> void:
	var s = main.stiffles; var way := [Vector3(70.0, 32.0, -75.0)]; way.append_array(LAND.WALK); way.append(Vector3(143.0, 33.3, -72.0)); way.append(Vector3(146.6, 33.33, -72.1))
	await both(s, "along the cliff to the rope bridge", way)
	await both(s, "out to the Hanging Teapot", [Vector3(113.0, 32.56, -81.8), Vector3(112.6, 32.56, -83.8), Vector3(111.0, 32.56, -86.2)])
	s.global_position = Vector3(64.0, 32.6, -75.0)                       # (out of his way: it's a narrow walk, and whoever stands on it gets pushed off or does the pushing)
	if main.get("larry"): await both(main.larry, "Larry, along the cliff", way)


func rest() -> void:
	var s = main.stiffles; var game := root.get_node("Game"); s.controlled = true; s.forced = {"move": Vector3.ZERO}; s.global_position = Vector3(56.0, 32.4, -63.0)
	for i in 60: await physics_frame
	var fire = lv.get_node_or_null(^"CloudDockApproachFire"); check(fire != null and fire.seat_pads.size() == 5, "its checkpoint, with room for five")
	var berth := Transform3D(Basis(Vector3.UP, PI), PLACE.saddle(PLACE.MAIN)); check(load("res://scripts/buildings/harbour.gd").clear(berth, PLACE.ground), "room for a dolphin at the main wharf"); check(farm.made.has("Dolphin"), "and one's lying there")
	for n in ["Dockmaster Wu", "Porter Pak", "Porter Tam", "Porter Min", "Nim", "Ming", "Lookout Lu"]:
		var who = main.folk.by_name.get(n); check(who != null, "%s works here" % n)
		if who == null: continue
		for q in who.routine: var g := floor_at(q[0], 1.2, 2.0); check(absf(g - q[0].y) < 0.35, "%s stands on something at %s (%.2f)" % [n, q[0], q[0].y - g])
	# nothing in the air, nothing half in the ground
	for t in PLACE.THINGS:
		if t.size() > 5: continue
		var g: float = LAND.ground_y(t[3].x, t[3].y); var worst := 0.0; for k in 8: var p: Vector2 = t[3] + Vector2.from_angle(TAU * k / 8.0) * 0.5; worst = maxf(worst, absf(LAND.ground_y(p.x, p.y) - g))
		check(worst < 0.25, "%s stands on level ground (%.2f)" % [t[1], worst])
	for f in PLACE.FENCES: for p in f[0]: var g: float = LAND.ground_y(p.x, p.y); check(g > 31.0, "a fence post at %s has ground under it (%.1f)" % [p, g])
	# the crane
	var crane = farm.made.Crane; var hub: Vector3 = crane.HUB; check(crane.rat != null and crane.rat.is_inside_tree(), "Ballast's at work"); var slot: int = game.wallet_owner(s); var had: int = game.gold_for(slot)
	var into: String = await walk(s, [hub + Vector3(0, -2.24, 4.2), hub + Vector3(0, -2.0, 1.2), hub + Vector3(0, -1.95, 0)], 0.4); check(into == "", "in at the wheel %s" % into)
	for i in 60 * 14: s.forced = {"move": Vector3(1, 0, 0)}; await physics_frame; if crane.held > 0.0: break
	check(crane.trips == 1 and game.gold_for(slot) == had + crane.WAGE, "run all the way up, and paid (%d, then %d)" % [had, game.gold_for(slot)]); check(absf(crane.plate.global_position.y - 32.0) < 0.1, "his platform's level with the boardwalk")
	s.forced = {"move": Vector3.ZERO}; for i in 60 * 16: await physics_frame; if crane.height() <= 0.0: break
	check(crane.height() <= 0.0, "and down again when the running stops")
