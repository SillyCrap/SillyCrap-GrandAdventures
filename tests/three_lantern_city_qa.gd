extends "res://tests/farm_terraces_qa.gd"
## Three Lantern City in the whole game (docs/three-lantern-city.md): in by the East Gate and out by the west one, every street and stair there and back, over both bridges; out to the pirates, to
## Cheeks's camp and to the monks; in at the doors of what's open; everybody who lives there on their feet; the two tea fires; Fengxi's corner under the wall; and no hole or step round the edge.
## Whether what's baked is what's written is looked at first: if it isn't, run what it says.
## -- part=ways|more|doors|edge|rest|fun|life|high|pool|lift|over|chain     and with ways or doors: only=spring,Pies walks only what's called that
var city; var TOWN; var only := PackedStringArray()

## (it's all walked, unless somebody's asked for a few)
func both(who, what: String, way: Array) -> void:
	if only.is_empty() or Array(only).any(func(w): return w in what): await super(who, what, way)

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="): part = a.trim_prefix("part=")
		if a.begins_with("only="): only = a.trim_prefix("only=").split(",")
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
	check(city.is_resident() and lv.high.get_node_or_null("MonkForest") != null, "it's all there, and the monks' forest behind it")
	if part in ["all", "ways"]: await ways()
	if part in ["all", "more"]: await more()
	if part in ["all", "doors"]: await doors()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	if part in ["all", "fun"]: await fun()
	if part in ["all", "life"]: await life()
	if part in ["all", "high"]: await high_up()
	if part in ["all", "pool"]: await pool()
	if part in ["all", "lift"]: await lift()
	if part in ["all", "over"]: await over()
	if part in ["all", "chain"]: await chain()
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
	await both(s, "in by the East Gate, over the bridge, up the hill and out to the pass", on(through() + [Vector3(-61.0, 67.8, -406.6), Vector3(-67.0, 68.6, -410.6)]))
	await both(s, "Paper Street", on(LAND.PAPER)); await both(s, "round by the spring", on(spring()))
	if only.is_empty(): check(main.exploration_map.to_save().has("three_lantern_city"), "who's walked through has it on their map")
	s.global_position = on([LAND.MAIN[3] + Vector3(0, 0, 6)])[0] + Vector3.UP * 0.4
	if main.get("larry"): main.larry.controlled = true; await both(main.larry, "Larry, gate to gate", on(through())); await both(main.larry, "Larry, round by the spring", on(spring()))

func more() -> void:
	var s = main.stiffles
	for q in [["the steps up from Paper Street", LAND.STEPS], ["the cliff lane", LAND.CLIFF], ["the lane to the lookout", LAND.LANE], ["the upper street", LAND.UPPER], ["the brewers' yard", LAND.BREW], ["the back stairs", LAND.BACK_STAIRS], ["up to the temple", LAND.TEMPLE_STAIRS + [Vector3(-28.0, 67.0, -341.2)]],
			["out to the cat docks", LAND.PIRATES.slice(0, 3) + load("res://scripts/pirate_cat_docks.gd").SWITCHBACK.slice(3)], ["out to Cheeks's camp", LAND.CHEEKS + load("res://scripts/chick_camp_landform.gd").ROUTE.slice(4)],
			["to the monks", LAND.FOREST[0] + [Vector3(-48.0, 67.7, -411.0)]], ["to the monks from the other side", LAND.FOREST[1] + [Vector3(-7.0, 70.8, -418.0)]]]:
		await both(s, q[0], on(q[1]))

## Over the high bridge, round the balconies it lands on, and down to the river to do the washing (scripts/world/city_sights.gd).
func high_up() -> void:
	var SIGHTS = load("res://scripts/world/city_sights.gd"); var b = city.made.get("HighBridge"); var wash = city.made.get("WashSteps"); check(b != null and wash != null and city.made.get("SpringHead") != null, "the high bridge, the spring and the laundry steps are there")
	if b == null or wash == null: return
	var over := []; for i in 9: over.append(b.point((i + 0.5) / 9.0))
	var way: Array = on(SIGHTS.TO_HIGH[0]) + over + on([Vector3(47.2, 62.0, -377.6), Vector3(45.2, 61.9, -377.1), Vector3(42.2, 61.9, -377.9)]) + on(SIGHTS.TO_HIGH[1])
	for who in [main.stiffles, main.larry]: await both(who, "%s over the high bridge" % who.char_name, way)
	for q in [["Hung1", [Vector2(0, -5.4), Vector2(0, -3.35), Vector2(4.5, -3.35), Vector2(4.5, 3.35), Vector2(-4.2, 3.35), Vector2(-4.7, 0.0), Vector2(-4.7, -5.4)]], ["Hung2", [Vector2(4.9, -5.4), Vector2(4.9, 0.0), Vector2(4.8, 3.5), Vector2(0, 3.5), Vector2(-4.0, 3.5), Vector2(-4.9, 2.0), Vector2(-4.9, 0.0), Vector2(-4.8, -3.5), Vector2(0, -3.5), Vector2(0, -5.4)]],
			["Hung3", [Vector2(0, -5.4), Vector2(0, -3.3), Vector2(4.4, -3.3), Vector2(4.4, 3.3), Vector2(-4.4, 3.3), Vector2(-4.4, -3.3), Vector2(-1.0, -3.3)]]]:
		var h: Node3D = city.made[q[0]]; var round_ := []; for p: Vector2 in q[1]: round_.append(h.global_transform * Vector3(p.x, 10.72, p.y))
		await both(main.stiffles, "round the balconies of %s" % q[0], on(round_))
	var down := []; for p in [Vector3(0.3, 0, -1.6), Vector3(0, 0, -0.2), Vector3(0, -1.33, 2.0), Vector3(0, -2.6, 4.2), Vector3(0, -2.6, 5.0)]: down.append(wash.global_transform * p)
	for who in [main.stiffles, main.larry]: await both(who, "%s down the laundry steps" % who.char_name, on(down))

## Whoever goes over the fall, or off the bridge, comes down among the rocks at the foot of it, and has to get out again: down the river to the laundry steps.
func pool() -> void:
	var wash: Node3D = city.made.get("WashSteps"); var home := [Vector3(56.2, 0, -384.0), Vector3(53.6, 0, -375.0), Vector3(52.4, 0, -366.0)].map(func(p): return Vector3(p.x, LAND.ground_y(p.x, p.z) + 0.1, p.z))
	var gap := [Vector2(58.8, -390.6), Vector2(58.8, -387.0)].map(func(p): return Vector3(p.x, LAND.ground_y(p.x, p.y) + 0.1, p.y))      # (between the boulders)
	home[-1].z = -364.6; var up: float = (wash.global_transform * Vector3(0, -2.6, 5.0)).y - home[-1].y; check(up < 1.2, "and it's no more than a hop up onto the steps (%.2f)" % up)
	for spot: Vector2 in [Vector2(58.4, -391.3), Vector2(61.0, -390.4), Vector2(55.0, -391.6), Vector2(54.4, -387.8), Vector2(60.9, -387.0)]:
		for who in [main.stiffles, main.larry]:
			var out: String = await walk(who, [Vector3(spot.x, LAND.ground_y(spot.x, spot.y) + 1.2, spot.y)] + (gap if spot.y < -389.0 else []) + home); check(out == "", "%s out of the pool from %s %s" % [who.char_name, spot, out])

## The water lift: walk in, stand in the middle, and it takes you up; and down again; and comes when it's called.
func lift() -> void:
	var SIGHTS = load("res://scripts/world/city_sights.gd"); var it = city.made.get("WaterLift"); check(it != null, "there's a lift that runs on water"); if it == null: return
	var down_: Array = SIGHTS.TO_LIFT[0].duplicate(); down_.reverse(); var L: Vector3 = SIGHTS.LIFT; var up: Vector3 = Vector3.UP * SIGHTS.LIFT_UP
	for who in [main.stiffles, main.larry]:
		var other = main.larry if who == main.stiffles else main.stiffles; other.global_position = on([LAND.MAIN[2]])[0] + Vector3.UP * 0.3; other.forced = {"move": Vector3.ZERO}
		for way in 2:
			var here: Vector3 = L + (up if way == 1 else Vector3.ZERO); var there: Vector3 = L + (up if way == 0 else Vector3.ZERO); var z := -1.0 if way == 1 else 1.0
			var in_ := on([SIGHTS.TO_LIFT[way][0] if way == 0 else SIGHTS.TO_LIFT[1][2]] + (SIGHTS.TO_LIFT[0].slice(1) if way == 0 else [SIGHTS.TO_LIFT[1][1], SIGHTS.TO_LIFT[1][0]])) + [here + Vector3(0, 0, 2.6 * z), here + Vector3(0, 0, 0.1 * z)]
			if it.at_top != (way == 1): for i in 60 * 25: await physics_frame; if i == 0: who.controlled = true; who.forced = {"move": Vector3.ZERO}; who.global_position = here + Vector3(0, 0.2, 2.75 * z)
			check(it.at_top == (way == 1), "it's %s when somebody wants it there" % ["down", "up"][way])
			var got: String = await walk(who, in_); check(got == "", "%s gets in, %s %s" % [who.char_name, ["at the bottom", "at the top"][way], got])
			who.forced = {"move": Vector3.ZERO}; var low := INF
			for i in 60 * 18: await physics_frame; low = minf(low, who.global_position.y - it.deck.global_position.y); if it.at_top == (way == 0): break
			for i in 20: await physics_frame
			check(absf(who.global_position.y - there.y) < 0.25 and low > -0.15, "and it takes %s %s (%.2f)" % [who.char_name, ["up", "down"][way], who.global_position.y - there.y])
			var out := [who.global_position, there + Vector3(0, 0, -2.7 * z)] + on(SIGHTS.TO_LIFT[1] if way == 0 else down_)
			got = await walk(who, out); check(got == "", "and %s walks off %s" % [who.char_name, got])

func doors() -> void:
	for n in city.made:
		var house = city.made[n]
		if not house is Node3D or not house.has_meta("order") or not house.get_meta("order").get("walk_in", false): continue
		var so: Dictionary = house.get_meta("sockets"); var out: Vector3 = house.global_transform * (so.steps + Vector3(0, 0, 1.6)); var at: Vector3 = house.global_transform * so.door; var in_: Vector3 = at - house.global_basis.z * 1.3
		out.y = floor_at(out, 1.8, 3.0); at.y = floor_at(at + house.global_basis.z * 0.3, 1.2, 1.6); in_.y = floor_at(in_, 1.0, 1.4)
		await both(main.stiffles, "in at %s" % n, [out, at + house.global_basis.z * 0.3, in_])
	for n in city.made:                                                       # and the stairs outside: from the ground, up to the back door
		var house = city.made[n]; if not house is Node3D or not house.has_meta("sockets") or not house.get_meta("sockets").has("stairs"): continue
		var so: Dictionary = house.get_meta("sockets"); var way := []
		for q: Vector3 in [so.stairs, (so.stairs as Vector3).lerp(so.stairs_top, 0.5), so.stairs_top]: var g: Vector3 = house.global_transform * q; g.y = floor_at(g, 2.6, 2.6); way.append(g)
		await both(main.stiffles, "up the back of %s" % n, way)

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
	await both(s, "up to the vat", [Vector3(33.0, LAND.ground_y(33.0, -372.0), -372.0), Vector3(32.15, LAND.ground_y(32.15, -369.6), -369.6), deck + Vector3(0.75, 0.05, -1.3), deck + Vector3(0.6, 0.05, 1.3)])
	await both(s, "Barrel Alley, from the street to the quay", on(load("res://scripts/world/city_yard.gd").ALLEY.map(func(q): return Vector3(q.x, LAND.ground_y(q.x, q.z), q.z))))
	for k in load("res://scripts/world/city_yard.gd").STALLS: check(city.made.has("Stall_" + k), "a stall that says %s" % k)
	check(city.made.has("MovedUp"), "a note on the door of BOOTS & PANTS")

## What goes on there by itself (scripts/world/city_life.gd).
func life() -> void:
	var s = main.stiffles; var band = city.made.get("BalconyBand"); var angler = city.made.get("Angler"); var hill = city.made.get("BarrelHill"); check(band != null and angler != null and hill != null, "a band, an angler and a barrel")
	if band == null or angler == null or hill == null: return
	s.controlled = true; s.forced = {"move": Vector3.ZERO}; s.global_position = on([Vector3(66.0, 50.0, -340.0)])[0] + Vector3.UP * 0.4; if main.larry: main.larry.global_position = s.global_position + Vector3(0, 0, 6); main.larry.forced = {"move": Vector3.ZERO}
	angler.cats[0]._slip = 3.0; band._left = 24; var low := INF; var high := -INF; var top := -INF
	for i in 60 * 40:
		await physics_frame; var x: float = angler.bait(); low = minf(low, x); high = maxf(high, x)
	check(band.played > 60 and band.boots >= 1 and band._kept.size() >= 1, "the band plays (%d) till somebody throws a boot (%d), and keeps it" % [band.played, band.boots])
	check(low < -1.2 and high > 1.2 and angler.swings > 5, "a honeycomb goes to and fro over a roof (%.1f to %.1f)" % [low, high]); check(angler.cats[0].slips > 0, "and a cat slips off after it (%d)" % angler.cats[0].slips)
	for c in angler.cats: var p: Vector3 = c.global_position; check(angler.roof.to_local(p).y > 6.0, "still on the roof: %s" % c.char_name)
	s.global_position = on([LAND.CLIFF[1]])[0] + Vector3.UP * 0.4; hill.d = hill.long - 6.0; hill.man.global_position = hill.at(hill.d - 1.0) + Vector3.UP * 0.1
	for i in 60 * 30: await physics_frame; top = maxf(top, hill.v)
	check(hill.rounds > 0 and top > 3.0, "a barrel goes up the hill, and down it by itself (%.1f m/s)" % top); check((hill.man.global_position - hill.at(hill.d)).length() < 30.0, "and somebody runs after it")
	# hold it, right at the top
	hill.phase = 1; hill._t = 0.8; hill.d = hill.long - 0.6; hill.v = 0.0; hill._said = 0; hill.man.global_position = hill.at(hill.d - 1.0) + Vector3.UP * 0.1; s.global_position = hill.at(hill.d - 2.3) + Vector3.UP * 0.4; s.velocity = Vector3.ZERO; var was: int = hill.saved
	for i in 60 * 6: await physics_frame
	check(hill.saved == was + 1, "unless you stand in its way")
	s.global_position = on([LAND.CLIFF[1]])[0] + Vector3.UP * 0.4
	for i in 60 * 16: await physics_frame
	check(hill.phase != 4, "and then he lets go of it himself")
	# somebody's thrown out of THE TIPSY GOAT
	var out = city.made.get("Brawler"); check(out != null, "there's a fight on in there"); if out == null: return
	s.global_position = out.inn.global_transform * (out.down + Vector3(4.0, 0.4, 1.0)); s.velocity = Vector3.ZERO; for i in 60: await physics_frame
	out.part = 0; out._t = 0.4; out._at = out._spot(); var many: int = out.thrown; for i in 60 * 3: await physics_frame
	var lies: Vector3 = out.inn.global_transform * out.down; check(out.thrown == many + 1 and out.global_position.distance_to(lies) < 0.5, "out through the door, over the steps, into the snow (%.1f m off)" % out.global_position.distance_to(lies))
	check(absf(floor_at(lies, 1.0, 1.0) - lies.y) < 0.2, "and it's snow he lies in"); for i in 60 * 16: await physics_frame
	check(out.part == 0 and out.global_position.distance_to(out.inn.global_transform * out._spot()) < 0.5, "and back in he goes")
	s.global_position = lies + Vector3.UP * 0.3 - out.inn.global_basis.z * 0.5; out._t = 0.4; var was_: int = out.bowled; for i in 60 * 3: await physics_frame
	check(out.bowled == was_ + 1, "whoever's standing there goes over with him")
	# the one with the barrels, up there
	var d = city.made.get("PackDolphin"); check(d != null and d.visible, "a dolphin carries barrels over the town"); if d == null: return
	var least := INF; for i in 48:
		var q: Vector3 = d.where(TAU * i / 48.0); var hit: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.DOWN * 6.0, q + Vector3.DOWN * 160.0, 1)); if not hit.is_empty(): least = minf(least, q.y - hit.position.y)
	check(least > 26.0 and least < 1000.0, "well over everybody's roof (%.0f m at the least, net and all)" % least)
	var p0: Vector3 = d.beast.global_position; for i in 60: await physics_frame
	check(p0.distance_to(d.beast.global_position) > 3.0, "and it gets somewhere"); d.a = 0.9; d._t = 0.0; var had: int = d.lands; for i in 60 * 14: await physics_frame
	check(d.lands > had, "and something in that net leaks")

func rest() -> void:
	for q in [["ThreeLanternCityFire", TOWN.FIRE], ["BootsAndPantsHallFire", Vector3(106.0, 53.75, -383.4)]]:
		var fire = lv.get_node_or_null(NodePath(q[0])); check(fire != null and fire.global_position.distance_to(q[1]) < 0.8 and fire.seat_pads.size() == 5, "a tea fire with room for five: %s" % q[0])
	var game = root.get_node("Game")
	for old: Vector3 in [Vector3(87, 49, -339), Vector3(103.65, 54.65, -382)]:
		var pads := 0; for key in game._checkpoint_site_pads: if Vector3(key).distance_to(old * 10.0) < 25.0: pads += 1
		check(pads > 0, "whoever saved at the old fire (%s) comes back to the new one" % old)
	var locals = main.folk.get_node_or_null("ThreeLanternCityLocals"); check(locals != null and locals.residents.size() > 62, "people live here (%d)" % (locals.residents.size() if locals else 0))
	if locals:
		check(locals.vendors.size() >= 11 and main.folk.by_name.has("Mountain Paper & Ink Keeper") and locals.meditators.size() == 4, "keepers in their shops, the map shop's too, and four by the spring")
		main.stiffles.global_position = on([LAND.MAIN[5]])[0] + Vector3.UP * 0.4; main.stiffles.forced = {"move": Vector3.ZERO}; main.stiffles.controlled = true
		for i in 60: await physics_frame
		check(locals.awake, "awake when somebody comes")
		for n in locals.residents:
			for stop in n.routine:
				var at: Vector3 = stop[0]; var g := floor_at(at, 0.7, 1.6); if absf(g - at.y) > (0.8 if n.extra.has("perch") else 0.45): check(false, "%s has a floor at %s (%.2f)" % [n.char_name, at.snappedf(0.1), at.y - g])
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

## Upstairs: from the street into THE TIPSY GOAT, up to the top, over the square, down through SNOWDROP NOODLES and along the balconies to the gate. (And the back way out, onto Paper Street.)
func over() -> void:
	for q in TOWN.OVER: check(city.made.has(q[0]), "a bridge: %s" % q[0])
	check(city.made.has("BackDoor") and city.made.has("Dancers"), "the back door and the dancers"); if not city.made.has("DancingBridge"): return
	var over_ := func(n: String, back := false) -> Array: var e: PackedVector3Array = city.made[n].get_meta("ends"); return [0.9, 0.5, 0.1].map(func(u): return e[0].lerp(e[1], u)) if back else [0.1, 0.5, 0.9].map(func(u): return e[0].lerp(e[1], u))
	# round the balconies, down the middle of them: x and z are -1 to 1, or how many metres along if there's a second number
	var deck := func(n: String, floor_: int, stops: Array) -> Array:
		var b: Node3D = city.made[n]; var l: Dictionary = b.get_meta("levels").filter(func(q): return q.floor == floor_ and q.part == 0)[0]; var wide: float = b.get_meta("order").balcony_wide; var room := Vector2(l.half.x, l.half.y) - Vector2.ONE * (wide * 0.5 + 0.02)
		return stops.map(func(q): return b.global_transform * (l.at * Vector3(room.x * q[0] if absf(q[0]) == 1.0 else q[0], 0.0, room.y * q[1] if absf(q[1]) == 1.0 else q[1])))
	var inside := func(n: String, points: Array) -> Array: return points.map(func(v): return city.made[n].global_transform * v)
	if city.made.get("Brawler"): city.made.Brawler._t = INF                     # (nobody comes flying out of that door for now, and no boots from over it)
	if city.made.get("BalconyBand"): city.made.BalconyBand._left = 1 << 30
	var apart := func(who) -> void: var them = main.larry if who == main.stiffles else main.stiffles; them.global_position = Vector3(97.0, floor_at(Vector3(97.0, 49.2, -342.0), 2.0, 3.0) + 0.1, -342.0)      # (or one starts where the other one's standing)
	var goat: Node3D = city.made.TipsyGoat; var rope = city.made.DancingBridge; var up: Array = Array(goat.get_meta("route")); var ropes := []; for i in 9: ropes.append(rope.point((i + 0.5) / 9.0))
	up[0].y = goat.to_local(Vector3(0, floor_at(goat.global_transform * up[0], 1.8, 3.0), 0)).y; up.insert(6, Vector3(3.80, up[5].y, -0.6)); up.insert(7, Vector3(3.70, up[5].y, 0.35))                 # (right to the top of the stairs before he turns)
	var down: Array = Array(city.made.Snowdrop.get_meta("route")).slice(5); down.reverse()
	var way: Array = inside.call("TipsyGoat", up) + deck.call("TipsyGoat", 2, [[-1.0, 0.98], [-1.0, 1.0], [2.4, 1.0]]) + ropes + deck.call("Snowdrop", 2, [[0.2, 1.0], [-1.0, 1.0], [-1.0, 1.08]]) + inside.call("Snowdrop", down.slice(0, 3))
	var dancers: Array = city.made.Dancers; var times := func() -> int: return dancers.map(func(d): return d.led_times).reduce(func(x, y): return x + y)
	for who in [main.stiffles, main.larry] if only.is_empty() or "square" in only else []:
		var was: int = times.call(); apart.call(who); await both(who, "%s up through the inn, over the square and down through the noodles" % who.char_name, way); var many: int = times.call() - was; check(many >= 3, "and three dancers fall in behind (%d)" % many)
	if only.is_empty() or "square" in only: for i in 60 * 14: await physics_frame
	for d in dancers: check(absf(d.at - d.place) < 0.3 and d.led == null, "%s is back where they were" % d.char_name)
	var east: Array = deck.call("Snowdrop", 1, [[1.0, -1.16], [1.0, 1.0], [-1.0, 1.0], [-1.0, 0.0]]) + over_.call("BunBridge", true) + deck.call("HoneyBuns", 1, [[1.0, 0.0], [1.0, 1.0], [-1.0, 1.0], [-1.0, 0.0]]) + over_.call("AlleyBridge", true) + deck.call("FirstRound", 1, [[1.0, 0.0], [1.0, 1.0], [0.0, 1.0]]) + over_.call("GateBridge") + deck.call("GateHats", 1, [[0.0, 1.0], [1.0, 1.0], [1.0, -1.0], [0.0, -1.0]])
	for who in [main.stiffles, main.larry] if only.is_empty() or "gate" in only else []: apart.call(who); await both(who, "%s along the balconies to the gate" % who.char_name, east)
	for who in [main.stiffles, main.larry] if only.is_empty() or "wool" in only else []: apart.call(who); await both(who, "%s from the noodles to the wool" % who.char_name, deck.call("Snowdrop", 1, [[1.0, -1.16], [1.0, 0.0]]) + over_.call("WoolBridge") + deck.call("WarmWool", 1, [[-1.0, 0.0], [-1.0, -1.0], [0.0, -1.0]]))
	for who in [main.stiffles, main.larry] if only.is_empty() or "back" in only else []: apart.call(who); await both(who, "%s out the back of the inn, onto Paper Street" % who.char_name, deck.call("TipsyGoat", 1, [[1.0, -0.6], [1.0, -1.0], [-TOWN.BACK_DOOR, -1.0]]) + over_.call("BackDoor") + on(TOWN.BACK_WAY))

## The barrel chain: get in at the bottom, get out at the top. Or don't.
func chain() -> void:
	var it = city.made.get("BarrelChain"); check(it != null and city.made.get("Treader") != null, "the barrel chain, and somebody to turn it"); if it == null: return
	var flume = city.made.HoneyFlume; var near := on([it.global_position + Vector3(0, 0, 6.0)]); var pool: Vector2 = TOWN.FOUNTAIN
	for who in [main.stiffles, main.larry]:
		for stay in [false, true]:
			who.controlled = true; who.forced = {"move": Vector3.ZERO}; who.velocity = Vector3.ZERO; who.global_position = near[0] + Vector3.UP * 0.4; for i in 30: await physics_frame
			for i in 60 * 30: await physics_frame; if not it.going and it._t > 3.9: break
			var in_: String = await walk(who, near + [it.to_global(Vector3(0, 0, 3.2)), it.to_global(Vector3(0, 0, 1.6)), it.to_global(Vector3.ZERO)]); check(in_ == "", "%s gets into a barrel %s" % [who.char_name, in_]); who.forced = {"move": Vector3.ZERO}
			var was: int = flume.slid; var flung: int = it.flung; var top := false; var high := -INF
			for i in 60 * 40:
				await physics_frame; var q: Vector3 = it.to_local(who.global_position); high = maxf(high, q.y); if not stay and not it.going and q.y > it.rise - 0.2: top = true; break
				if stay and flume.slid > was: break
			if not stay: check(top, "and is up on the cliff (%.1f m)" % high); var out: String = await walk(who, [it.to_global(Vector3(-1.5, it.rise, 0)), it.to_global(Vector3(-3.7, it.rise, 0)), it.to_global(Vector3(-3.7, it.rise, -3.0))] + on([Vector3(24.2, 62.0, -364.2)])); check(out == "", "and gets out %s" % out); continue
			check(it.flung == flung + 1, "stays in, and goes over the top (%.1f m)" % high); check(flume.slid == was + 1, "into the honey, and all the way down"); for i in 90: await physics_frame
			var p: Vector3 = who.global_position; check(Vector2(p.x, p.z).distance_to(pool) < 4.5, "to the fountain (%s)" % p.snappedf(0.1))
