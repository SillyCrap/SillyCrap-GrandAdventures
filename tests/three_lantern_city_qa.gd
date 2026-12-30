extends "res://tests/farm_terraces_qa.gd"
## Three Lantern City in the whole game (docs/three-lantern-city.md): in by the East Gate and out by the west one, every street and stair there and back, over both bridges; out to the pirates, to
## Cheeks's camp and to the monks; in at the doors of what's open; everybody who lives there on their feet; the two tea fires; Fengxi's corner under the wall; and no hole or step round the edge.
## Whether what's baked is what's written is looked at first: if it isn't, run what it says.
## -- part=ways|more|doors|edge|rest
var city; var TOWN

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/city_land.gd"); TOWN = load("res://scripts/world/city_town.gd"); PLACE = load("res://scripts/world/city_place.gd"); high = 90.0; low = 20.0
	check(load(LAND.FILE).notes.get("made of", "") == LAND.made_of(), "the ground is what's written (tools/land/bake_big_city.gd, then tools/land/open_mountain.gd)")
	check(load(TOWN.FAR).from == TOWN.made_of(), "and so is what you see of it from far off (tools/land/bake_city_far.gd)")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; city = lv.high.get_node("Three Lantern City"); space = lv.get_world_3d().direct_space_state
	for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	for d in get_nodes_in_group("snow_enemy_encounter_director"): d.process_mode = Node.PROCESS_MODE_DISABLED      # (the snow creatures and the Bear have tests of their own)
	if main.get("story"): for id in main.story.checkpoint_bear.required_ids(): main.story.checkpoint_bear.receipts[id] = true
	if part in ["ways", "more", "doors"]:
		for n in main.folk.all: n.set_played(true)
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)
	check(city.is_resident() and city.get_node_or_null("StifflesMonkForest") != null, "it's all there, the monks' forest too")
	if part in ["all", "ways"]: await ways()
	if part in ["all", "more"]: await more()
	if part in ["all", "doors"]: await doors()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	if part == "fun": await fun()                                       # (joins "all" once the brewery and Barrel Alley are in the city: scripts/world/city_place.gd)
	print("THREE LANTERN CITY %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

## Along a street, on whatever's underfoot there: paving, a bridge, a step.
func on(points: Array) -> Array:
	var way := []
	for i in points.size():
		var a: Vector3 = points[i]; var b: Vector3 = points[mini(i + 1, points.size() - 1)]; var n := maxi(1, ceili(a.distance_to(b) / 2.0)) if i < points.size() - 1 else 1
		for k in n: var p := a.lerp(b, float(k) / n); var y := floor_at(p, 1.6, 2.4); way.append(Vector3(p.x, y if y > -INF else p.y, p.z))
	return way

func through() -> Array: return LAND.ROAD.slice(0, -1) + LAND.MAIN.slice(0, 7) + TOWN.STONE_BRIDGE + LAND.MAIN.slice(10)
func spring() -> Array: return LAND.SPRING.slice(0, 5) + TOWN.SPRING_BRIDGE + LAND.SPRING.slice(7)

func ways() -> void:
	var s = main.stiffles
	await both(s, "in by the East Gate, over the bridge, up the hill and out to the pass", on(through() + [Vector3(-60.0, 67.2, -405.4), Vector3(-66.0, 67.6, -406.4)]))
	await both(s, "Paper Street", on(LAND.PAPER)); await both(s, "round by the spring", on(spring()))
	check(main.exploration_map.to_save().has("three_lantern_city"), "who's walked through has it on their map")
	s.global_position = on([LAND.MAIN[3] + Vector3(0, 0, 6)])[0] + Vector3.UP * 0.4
	if main.get("larry"): main.larry.controlled = true; await both(main.larry, "Larry, gate to gate", on(through())); await both(main.larry, "Larry, round by the spring", on(spring()))

func more() -> void:
	var s = main.stiffles
	for q in [["the steps up from Paper Street", LAND.STEPS], ["the cliff lane", LAND.CLIFF], ["the lane to the lookout", LAND.LANE], ["the upper street", LAND.UPPER], ["the brewers' yard", LAND.BREW], ["the back stairs", LAND.BACK_STAIRS], ["up to the temple", LAND.TEMPLE_STAIRS + [Vector3(-28.0, 67.0, -341.2)]],
			["out to the cat docks", LAND.PIRATES.slice(0, 3) + load("res://scripts/pirate_cat_docks.gd").SWITCHBACK.slice(3)], ["out to Cheeks's camp", LAND.CHEEKS + load("res://scripts/chick_camp_landform.gd").ROUTE.slice(4)],
			["to the monks", LAND.FOREST[0] + [Vector3(-48.0, 67.7, -411.0)]], ["to the monks from the other side", LAND.FOREST[1] + [Vector3(-7.0, 70.8, -418.0)]]]:
		await both(s, q[0], on(q[1]))

func doors() -> void:
	for n in city.made:
		var house = city.made[n]
		if not house is Node3D or not house.has_meta("order") or not house.get_meta("order").get("walk_in", false): continue
		var so: Dictionary = house.get_meta("sockets"); var out: Vector3 = house.global_transform * (so.steps + Vector3(0, 0, 1.6)); var at: Vector3 = house.global_transform * so.door; var in_: Vector3 = at - house.global_basis.z * 1.3
		out.y = floor_at(out, 1.8, 3.0); at.y = floor_at(at + house.global_basis.z * 0.3, 1.2, 1.6); in_.y = floor_at(in_, 1.0, 1.4)
		await both(main.stiffles, "in at %s" % n, [out, at + house.global_basis.z * 0.3, in_])

func edge() -> void:
	var holes := 0; var steps := 0; var seams := 0; var worst := 0.0; var where := Vector3.ZERO; var line_: Array = LAND.EDGE; var middle: Vector2 = LAND.BOX.get_center()
	for i in line_.size():
		var a: Vector2 = line_[i]; var b: Vector2 = line_[(i + 1) % line_.size()]; var along := (b - a).normalized(); var out := Vector2(along.y, -along.x); if out.dot(middle - (a + b) * 0.5) > 0.0: out = -out
		for j in int(a.distance_to(b) / 0.7):
			var prev := {}
			for k in 44:
				var p: Vector2 = a + along * (0.7 * j + 0.017) + out * (3.313 - k * 0.15); var near: float = lv.drawn_ground_y(p.x, p.y); var skip: Array[RID] = []; var hit := {}; var past := []
				for tries in 8:                                                    # (through whatever's standing there, down to the ground)
					var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, near + 3.0, p.y), Vector3(p.x, near - 4.0, p.y), 1); ray.exclude = skip; hit = space.intersect_ray(ray)
					if hit.is_empty() or hit.collider.name == &"Ground": break
					skip.append(hit.rid); past.append(str(main.get_path_to(hit.collider)).right(50))
				if hit.is_empty():
					var lean := 0.0; for w: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: lean = maxf(lean, absf(lv.drawn_ground_y(p.x + w.x, p.y + w.y) - near))
					prev = {}; if lean > 2.6: continue                                  # (down a cliff, half a metre to the side it's somewhere else)
					holes += 1; if holes < 16: print("  hole at ", p.snappedf(0.1), " ground ", snappedf(near, 0.1), " past ", past)
				elif not prev.is_empty() and prev.collider != hit.collider:
					seams += 1; var up := absf(hit.position.y - prev.position.y)
					if p.y > -308.0 and p.x > 44.0 and p.x < 58.0: prev = hit; continue            # (over the brink the river goes down by: rock on rock, and nobody walks there)
					if up > 0.35 and hit.normal.y > 0.7 and prev.normal.y > 0.7: steps += 1; if steps < 24: print("  step of %.2f at %s, from %s to %s" % [up, hit.position.snappedf(0.1), prev.collider.get_parent().name, hit.collider.get_parent().name])
					if up > worst and hit.normal.y > 0.7 and prev.normal.y > 0.7: worst = up; where = hit.position
				prev = hit
	var gone := 0
	for i in int(LAND.BOX.size.x): for j in int(LAND.BOX.size.y):
		var x: float = LAND.BOX.position.x + i + 0.37; var z: float = LAND.BOX.position.y + j + 0.41; if not LAND.covers(x, z): continue
		var g: float = LAND.ground_y(x, z); if not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, g + 2.5, z), Vector3(x, g - 3.0, z), 1)).is_empty(): continue
		var lean := 0.0; for w: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: lean = maxf(lean, absf(LAND.ground_y(x + w.x, z + w.y) - g))
		if lean > 2.0 and not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, g + lean + 2.0, z), Vector3(x, g - lean - 3.0, z), 1)).is_empty(): continue
		gone += 1; if gone < 14: print("  nothing underfoot at %s" % Vector3(x, g, z).snappedf(0.1))
	check(gone == 0, "ground everywhere in it (%d)" % gone); check(seams > 100, "went over the join often enough to say (%d)" % seams)
	check(holes == 0, "no hole round the edge (%d)" % holes); check(steps == 0, "no step where the mountain takes over (%d, the worst %.2f m at %s)" % [steps, worst, where.snappedf(0.1)])

## The slide that says it isn't one, the fountain at the end of it, Barrel Alley, and a door with a note on it.
func fun() -> void:
	var s = main.stiffles; var flume = city.made.get("HoneyFlume"); check(flume != null, "the honey flume's there"); if flume == null: return
	var run_: Array = load("res://scripts/world/city_brewery.gd").RUN; var pool: Vector2 = TOWN.FOUNTAIN
	for who in [s, main.larry]:
		if who == null: continue
		var was: int = flume.slid; who.controlled = true; who.global_position = run_[0].lerp(run_[1], 0.35) + Vector3.UP * 0.5; who.velocity = Vector3.ZERO; who.forced = {"move": Vector3.ZERO}; var fast := 0.0; var out := false
		for i in 60 * 25:
			await physics_frame; fast = maxf(fast, who.velocity.length())
			if flume.slid > was: out = true; break
		check(out, "%s goes all the way down it (%.1f m/s at most)" % [who.name, fast])
		for i in 90: await physics_frame
		var p: Vector3 = who.global_position; check(Vector2(p.x, p.z).distance_to(pool) < 4.5, "and lands in the fountain (%s)" % p.snappedf(0.1))
		var stuck: String = await walk(who, [p] + on([Vector3(83.6, TOWN.FIRE.y, -344.6)])); check(stuck == "", "and climbs out again by itself %s" % stuck)
	var deck: Vector3 = load("res://scripts/world/city_brewery.gd").DECK
	await both(s, "up to the vat", [Vector3(33.0, LAND.ground_y(33.0, -372.0), -372.0), Vector3(31.4, LAND.ground_y(31.4, -370.0), -370.0), deck + Vector3(-1.3, 0.05, 1.4)])
	await both(s, "Barrel Alley, from the street to the quay", on(load("res://scripts/world/city_yard.gd").ALLEY.map(func(q): return Vector3(q.x, LAND.ground_y(q.x, q.z), q.z))))
	for k in load("res://scripts/world/city_yard.gd").STALLS: check(city.made.has("Stall_" + k), "a stall that says %s" % k)
	check(city.made.has("MovedUp"), "a note on the door of BOOTS & PANTS")

func rest() -> void:
	for q in [["ThreeLanternCityFire", TOWN.FIRE], ["BootsAndPantsHallFire", Vector3(106.0, 53.75, -383.4)]]:
		var fire = lv.get_node_or_null(NodePath(q[0])); check(fire != null and fire.global_position.distance_to(q[1]) < 0.8 and fire.seat_pads.size() == 5, "a tea fire with room for five: %s" % q[0])
	var game = root.get_node("Game")
	for old: Vector3 in [Vector3(87, 49, -339), Vector3(103.65, 54.65, -382)]:
		var pads := 0; for key in game._checkpoint_site_pads: if Vector3(key).distance_to(old * 10.0) < 25.0: pads += 1
		check(pads > 0, "whoever saved at the old fire (%s) comes back to the new one" % old)
	var locals = main.folk.get_node_or_null("ThreeLanternCityLocals"); check(locals != null and locals.residents.size() > 45, "people live here (%d)" % (locals.residents.size() if locals else 0))
	if locals:
		check(locals.vendors.size() >= 11 and main.folk.by_name.has("Mountain Paper & Ink Keeper") and locals.meditators.size() == 4, "keepers in their shops, the map shop's too, and four by the spring")
		main.stiffles.global_position = on([LAND.MAIN[5]])[0] + Vector3.UP * 0.4; main.stiffles.forced = {"move": Vector3.ZERO}; main.stiffles.controlled = true
		for i in 60: await physics_frame
		check(locals.awake, "awake when somebody comes")
		for n in locals.residents:
			for stop in n.routine:
				var at: Vector3 = stop[0]; var g := floor_at(at, 0.7, 1.6); if absf(g - at.y) > 0.45: check(false, "%s has a floor at %s (%.2f)" % [n.char_name, at.snappedf(0.1), at.y - g])
		var counter = main.folk.by_name.get("The Lantern Counter"); check(counter != null and counter.count > 3000, "somebody's counting the lanterns (%d)" % (counter.count if counter else 0))
		if counter:
			main.stiffles.global_position = counter.global_position + Vector3(1.6, 0.4, 0.6)
			for i in 90: await physics_frame
			check(counter.count < 5, "and loses count when you come near (%d)" % counter.count)
		var door = main.folk.by_name.get("The Doorman"); check(door != null and absf(floor_at(door.global_position, 0.7, 1.6) - door.global_position.y) < 0.45, "and somebody's on the door of a club that isn't there")
	var seen: Dictionary = load("res://scripts/world/lanterncity_capture_site_survey.gd").inspect_eastern_review(lv, main.exploration_map); check(seen.get("placement_ready", false) and seen.get("public_approach", {}).get("approach_ready", false), "Fengxi's corner is free: %s" % seen.get("reason", ""))
	var sign_ = lv.find_child("*three_lantern_city_shop*", true, false); print("  (the shop's sign: %s)" % (lv.get_path_to(sign_) if sign_ else "none"))
	# nothing that was there before is left standing in the air, or in the way
	var odd := []
	for n in lv.find_children("*", "Node3D", true, false):
		if city.is_ancestor_of(n) or n == city or not n.is_inside_tree() or not (n is StaticBody3D) or n.name.begins_with("Ground"): continue
		var p: Vector3 = n.global_position; if not LAND.covers(p.x, p.z): continue
		odd.append("%s %s (%.1f over the ground)" % [lv.get_path_to(n), p.snappedf(0.1), p.y - LAND.ground_y(p.x, p.z)])
	for o in odd: print("     also here: ", o)
