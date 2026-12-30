extends "res://tests/three_lantern_city_qa.gd"
## The monks' forest in the whole game (docs/monk-forest.md): the road over the moon bridge, the stairs, both paths from the city, the bamboo, the gallery, the bath and the gorge, walked there and
## back by each of them; what makes a noise and what it says; eight goats and eight llamas in robes, and what they're up to; the one big Stiffles under the trees; the fire with room for five; and
## no hole or step where the land's set in.
## -- part=ways|more|things|folk|edge|rest [only=…]
var GROVE; var FOLK                                                         # (loaded when the game is: a test that names them up here gets them without the game round them)

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="): part = a.trim_prefix("part=")
		if a.begins_with("only="): only = a.trim_prefix("only=").split("|")
	LAND = load("res://scripts/world/monk_land.gd"); PLACE = load("res://scripts/world/monk_place.gd"); GROVE = load("res://scripts/world/monk_grove.gd"); FOLK = load("res://scripts/world/monk_folk.gd"); high = 96.0; low = 50.0
	check(load(LAND.FILE).notes.get("made of", "") == LAND.made_of(), "the ground is what's written (tools/land/bake_monk.gd, then tools/land/open_mountain.gd)")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 40 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; city = lv.high.get_node_or_null("MonkForest"); space = lv.get_world_3d().direct_space_state; check(city != null and city.made.size() > 30, "it's there, with %d things in it" % (city.made.size() if city else 0))
	if city == null: quit(1); return
	off()
	for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	for d in get_nodes_in_group("snow_enemy_encounter_director"): d.process_mode = Node.PROCESS_MODE_DISABLED
	if main.get("story"): for id in main.story.checkpoint_bear.required_ids(): main.story.checkpoint_bear.receipts[id] = true
	if part in ["ways", "more"]: for n in main.folk.all: n.set_played(true)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "more"]: await more()
	if part in ["all", "things"]: await things()
	if part in ["all", "folk"]: await folk()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	print("MONK FOREST %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

func off() -> void: if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)

## The road, end to end, with the bridge in the middle of it.
func road() -> Array:
	var out := on(LAND.ROAD); var a: Vector3 = LAND.BRIDGE[0]; var b: Vector3 = LAND.BRIDGE[1]
	for k in range(1, 12): var p := a.lerp(b, k / 12.0); p.y = FOLK._over(p); out.append(p)
	return out + on(LAND.ROAD_ON)

func ways() -> void:
	var all := [["the road, over the bridge", road()], ["up to the hall", on(LAND.STAIRS + LAND.STAIRS_2.slice(1))], ["up to the pagoda on the west", on(LAND.UP_WEST)], ["up to the library on the east", on(LAND.UP_EAST)], ["into the gorge and along the water", on(LAND.DOWN + LAND.DOWN_2.slice(1) + LAND.BESIDE.slice(1))]]
	for who in [main.stiffles, main.get("larry")]:
		if who == null: continue
		off(); if who != main.stiffles: main.stiffles.global_position = on([LAND.HALL_WAY[1]])[0] + Vector3.UP * 0.4
		who.controlled = true; for q in all: await both(who, ("Larry, " if who != main.stiffles else "") + q[0], q[1])
	if only.is_empty(): check(main.narrator.said.has("monk_forest"), "the narrator's noticed where they are")

func more() -> void:
	var s = main.stiffles; off(); var yard: Vector3 = LAND.ROAD[4]
	await both(s, "from the city, through the trees", on(LAND.FROM_CITY)); await both(s, "from the park", on(LAND.FROM_PARK)); await both(s, "through the bamboo to the bell", on(LAND.THROUGH_BAMBOO)); await both(s, "along the gallery", on(LAND.GALLERY)); await both(s, "from the trees to the yard", on(LAND.TO_YARD))
	await both(s, "to the bath", on(LAND.TO_BATH)); await both(s, "the bath to the bridge, on the west side", on(LAND.BATH_WEST)); await both(s, "round the hall's court", on([Vector3(-73.0, 79.0, -453.4), Vector3(-66.0, 79.0, -453.4), Vector3(-50.0, 79.0, -453.4), Vector3(-37.0, 79.0, -454.6)])); await both(s, "along the top", on([Vector3(-72.0, 84.5, -482.4), Vector3(-68.0, 84.5, -481.6), Vector3(-37.0, 84.5, -481.6), Vector3(-34.0, 84.5, -482.4)]))
	await both(s, "up to the big one", on([LAND.QUIET_WAY[0], Vector3(-22.0, 73.0, -431.6), Vector3(-19.27, 73.0, -428.6)])); await both(s, "from the fire to the old turtle", on([Vector3(yard.x - 2.0, yard.y, yard.z), Vector3(-84.6, 70.2, -421.4)]))
	var stones: Array = city.made.Stepping.map(func(n): return n.global_position); var bank := on([Vector3(-104.0, 59.3, -421.2)]); await both(s, "over the stepping stones to the big goat", bank + stones + on([Vector3(-110.2, 58.3, -418.8)]))

## What makes a noise when it's hit, what's said about it, and what gives.
func things() -> void:
	var s = main.stiffles; off(); s.global_position = on([LAND.ROAD[4]])[0] + Vector3.UP * 0.4; for i in 30: await physics_frame
	var gong = city.made.QuietGong; var heard := [0]; gong.gone.connect(func(_h): heard[0] += 1); var shush = city.made.Shush; gong.get_hit(Vector3(0, 0, -1).rotated(Vector3.UP, gong.rotation.y), 3.0, s); for i in 60 * 5: await physics_frame
	check(heard[0] > 0 and shush.times > 0, "the sign goes over into the gong (%d) and they all say shhh (%d)" % [heard[0], shush.times])
	var bell = city.made.EveningBell; var rang := [0]; bell.rung.connect(func(_h, _by): rang[0] += 1); s.global_position = on([LAND.BELL_WAY[0]])[0] + Vector3.UP * 0.4; for i in 20: await physics_frame
	bell.tug(Vector3(0, 0, 3.0), s); for i in 60 * 5: await physics_frame; if rang[0] > 0: break
	check(rang[0] > 0, "the evening bell rings (%d)" % rang[0])
	var g = city.made.Giggles; s.global_position = city.made.Censer.global_position + Vector3(1.9, 0.4, 0.9); s.velocity = Vector3.ZERO; s.forced = {"move": Vector3.ZERO}; for i in 60 * 6: await physics_frame; if g.laughs > 0: break
	check(g.laughs > 0, "stand by the censer for a bit and it's all rather funny (%d)" % g.laughs); var hives := 0; for i in GROVE.HIVES.size(): if city.made.has("Hive%d" % i): hives += 1
	check(hives == GROVE.HIVES.size() and city.made.Hive0.smash_at(false, city.made.Hive0.global_position, Vector3.FORWARD), "%d wild hives, and they take a knock" % hives)
	# down with the water: the last stones hold you
	for x in [-114.2, -113.0, -115.2]:
		s.global_position = Vector3(x, 58.6, -414.6); s.velocity = Vector3.ZERO; s.controlled = true; s.forced = {"move": Vector3(-0.65, 0, 0.76)}; for i in 60 * 5: await physics_frame
		check(s.global_position.y > 55.0, "whoever wades to the edge at x %.1f stays up here (at %s)" % [x, s.global_position.snappedf(0.1)])
	s.forced = {"move": Vector3.ZERO}

func folk() -> void:
	var by: Dictionary = main.folk.by_name; var s = main.stiffles; off(); s.global_position = on([LAND.HALL_WAY[1]])[0] + Vector3.UP * 0.4; for i in 60 * 6: await physics_frame
	var goats := 0; var llamas := 0
	for n: String in FOLK.WEARS:
		var who = by.get(n); check(who != null, "%s is about" % n); if who == null: continue
		who.ensure_visual(); for i in 180: if not who.has_visual(): await physics_frame
		var it: Node3D = who.model; var kind: String = FOLK.WEAR.kind_of(it) if it else ""; goats += int(kind == "goat"); llamas += int(kind == "llama")
		check(it != null and it.find_children("*", "MeshInstance3D", true, false).any(func(m): return m.has_meta("monk") and m.mesh.surface_get_name(m.mesh.get_surface_count() - 1) != "" and range(m.mesh.get_surface_count()).any(func(k): return m.mesh.surface_get_name(k) == "Robe")), "%s wears a robe" % n)
		if who.get_script() != FOLK.Bather and n != "Brother Jun": var g := floor_at(who.global_position + Vector3.UP * 0.2, 0.6, 1.6); check(absf(g - who.global_position.y) < 0.4, "%s has their feet on something at %s (%.2f)" % [n, who.global_position.snappedf(0.1), who.global_position.y - g])
	check(goats == 8 and llamas == 8, "%d goats and %d llamas" % [goats, llamas]); check(by.has("The Towel Monk"), "and a rat with the towels")
	var jun = by["Brother Jun"]; var up := 0.0; for i in 60 * 8: await physics_frame; up = maxf(up, jun.up)
	check(up > 0.3, "Brother Jun floats (%.2f m)" % up); jun.get_hit(Vector3.RIGHT, 1.0, s); for i in 60: await physics_frame
	check(jun.up < 0.05 and jun.fell > 0, "till he's poked"); s.global_position = on([LAND.TO_YARD[2]])[0] + Vector3.UP * 0.4; s.velocity = Vector3.ZERO; for i in 120: await physics_frame        # (nobody goes anywhere while there's nobody near to see it)
	var was: Vector3 = by["The Pilgrim"].global_position; var cloud: Vector3 = by["Novice Cloud"].global_position; var far := [0.0, 0.0]
	for i in 60 * 50: await physics_frame; if i % 30 == 0: far = [maxf(far[0], by["The Pilgrim"].global_position.distance_to(was)), maxf(far[1], by["Novice Cloud"].global_position.distance_to(cloud))]
	check(far[0] > 12.0 and far[1] > 6.0, "the Pilgrim gets on (%.0f m), and Novice Cloud up the stairs (%.0f m)" % far); check(city.made.Leaves.blown > 0 or city.made.Leaves.much > 0.5, "the leaves come to something, or go")

func rest() -> void:
	var f = lv.get_node_or_null("MonkForestFire"); check(f != null and f.global_position.distance_to(Vector3(-78.4, 70.27, -429.2)) < 0.6 and f.seat_pads.size() == 5, "the monks' fire, with room for five")
	var him: Array = lv.find_children("MeditatingStiffles", "StaticBody3D", true, false); check(him.size() == 1 and city.is_ancestor_of(him[0]) and him[0].global_position.distance_to(Vector3(-19.5, 73.0, -425.0)) < 0.5, "one big Stiffles under the trees, and only one")
	for p in lv.find_children("*", "HoneyPot", true, false): if LAND.covers(p.global_position.x, p.global_position.z): var g := floor_at(p.global_position, 0.4, 1.5); check(absf(g - p.global_position.y) < 0.4, "a pot on its feet at %s (%.2f)" % [p.global_position.snappedf(0.1), p.global_position.y - g])
	for b: Vector3 in lv.jui.bushes: if LAND.covers(b.x, b.z): var g := floor_at(b, 0.6, 1.5); check(absf(g - b.y) < 0.4, "a bush rooted at %s (%.2f)" % [b.snappedf(0.1), b.y - g])
	check(get_nodes_in_group("land_things").any(func(n): return city.is_ancestor_of(n)), "its snow takes prints")
	var way := road(); var none := 0; for p: Vector3 in way: if floor_at(p + Vector3.UP * 0.3, 0.6, 1.2) == -INF: none += 1
	check(none == 0, "the road's there all the way (%d gaps)" % none)
	var odd := []
	for n in lv.find_children("*", "Node3D", true, false):
		if city.is_ancestor_of(n) or n == city or not n.is_inside_tree() or not (n is StaticBody3D) or n.name.begins_with("Ground"): continue
		var p: Vector3 = n.global_position; if not LAND.covers(p.x, p.z) or absf(p.y - LAND.ground_y(p.x, p.z)) < 0.8: continue
		odd.append("%s %s" % [lv.get_path_to(n), p.snappedf(0.1)])
	for o in odd: print("     left over: ", o)
