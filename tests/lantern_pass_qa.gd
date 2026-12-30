extends "res://tests/three_lantern_city_qa.gd"
## Lantern Pass and Wind-Bell Fortress in the whole game (docs/lantern-pass.md): the road, the lanes, the stairs and the bridges, walked there and back by each of them; in at every door; up to the
## fort by the ramp, round its yard, down to the Quiet Terrace and up on its wall; the wish ferry, ridden up and down; the gully up to the ledge and the way out behind Auntie Ginger's; the four fires
## with room for five; who lives there, and what they're up to; and no hole or step where the land's set in.
## -- part=ways|more|doors|ferry|bells|folk|edge|rest [only=…]
var LIGHTS; var FORT; var FOLK                                             # (loaded when the game is: a test that names them up here gets them without the game round them)

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="): part = a.trim_prefix("part=")
		if a.begins_with("only="): only = a.trim_prefix("only=").split("|")
	LAND = load("res://scripts/world/saddle_land.gd"); PLACE = load("res://scripts/world/saddle_place.gd"); TOWN = load("res://scripts/world/lantern_pass.gd"); LIGHTS = load("res://scripts/world/pass_lights.gd"); FORT = load("res://scripts/world/wind_bell.gd"); FOLK = load("res://scripts/world/saddle_folk.gd"); high = 118.0; low = 88.0
	check(load(LAND.FILE).notes.get("made of", "") == LAND.made_of(), "the ground is what's written (tools/land/bake_saddle.gd, then tools/land/open_mountain.gd)")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 40 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; city = lv.high.get_node_or_null("Saddle"); space = lv.get_world_3d().direct_space_state; check(city != null and city.made.size() > 60, "it's there, with %d things in it" % (city.made.size() if city else 0))
	if city == null: quit(1); return
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)
	for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	for d in get_nodes_in_group("snow_enemy_encounter_director"): d.process_mode = Node.PROCESS_MODE_DISABLED
	if main.get("story"): for id in main.story.checkpoint_bear.required_ids(): main.story.checkpoint_bear.receipts[id] = true
	if part in ["ways", "more", "doors", "ferry"]: for n in main.folk.all: n.set_played(true)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "more"]: await more()
	if part in ["all", "doors"]: await doors()
	if part in ["all", "ferry"]: await ferry()
	if part in ["all", "bells"]: await bells()
	if part in ["all", "folk"]: await folk()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	print("LANTERN PASS %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

func street() -> Array: return on(LAND.ROAD + [Vector3(-56.0, 101.3, -568.0), Vector3(-50.0, 101.9, -570.0)])
func ramp() -> Array: return on(LAND.HOOF)
func off() -> void:                                                          # (whoever isn't walking stands where he's in nobody's way, and isn't near enough to be farted at)
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)

func ways() -> void:
	var s = main.stiffles
	await both(s, "over the pass, gate to gate", street()); await both(s, "the lane over the street", on(LAND.UPPER)); await both(s, "the top one", on(LAND.TOP))
	await both(s, "the stairs from the street", on(LAND.STAIRS)); await both(s, "the stairs to the inn", on(LAND.TOP_STAIRS)); await both(s, "up to the fort", ramp())
	if only.is_empty(): check(main.exploration_map.to_save().has("lantern_pass") and main.exploration_map.to_save().has("wind_bell"), "who's walked through has them both on their map")
	s.global_position = on([LAND.TOP[1]])[0] + Vector3.UP * 0.4
	if main.get("larry"): main.larry.controlled = true; await both(main.larry, "Larry, over the pass, gate to gate", street()); await both(main.larry, "Larry, the stairs from the street", on(LAND.STAIRS)); await both(main.larry, "Larry, the stairs to the inn", on(LAND.TOP_STAIRS)); await both(main.larry, "Larry, up to the fort", ramp())

func more() -> void:
	var s = main.stiffles; off(); var f: Vector3 = FORT.FIRE; var yard: Array = [Vector2(-92.4, -522.2), Vector2(-95.0, -526.0), Vector2(-98.6, -528.0), Vector2(-101.6, -526.8), Vector2(-102.6, -523.6), Vector2(-100.0, -521.0), Vector2(-95.6, -521.2), Vector2(-92.4, -522.2)].map(func(q): return Vector3(q.x, FORT.G, q.y)); var foot: Vector3 = FORT.hoofway()[0]
	await both(s, "in at the fort's gate and round the yard", on([Vector3(-83.0, 112.0, -522.0), Vector3(-86.0, 112.0, -522.0)] + yard)); await both(s, "up on the wall by the cow ramp", on([f + Vector3(-2.0, 0, -1.6), Vector3(foot.x, FORT.G, foot.z)]) + FORT.hoofway())
	await both(s, "down to the Quiet Terrace", on([LAND.HOOF[6], Vector3(-99.6, 107.3, -498.6), Vector3(-99.4, 107.2, -494.6), Vector3(-104.0, 107.2, -494.8)]))
	await both(s, "the way out behind Auntie Ginger's", on(LAND.BEHIND + [Vector3(-72.6, 91.0, -533.9), Vector3(-66.5, 90.9, -533.0)])); await both(s, "up the gully behind the inn", on(LAND.GULLY))
	await both(s, "over the plank into the tea house", on([LAND.UPPER[0].lerp(LAND.UPPER[1], 0.6), Vector3(LIGHTS.PLANK[0].x, 103.0, -573.4)]) + [LIGHTS.PLANK[0], LIGHTS.PLANK[1], LIGHTS.TEA + Vector3(-0.8, 0, -0.6)])
	await both(s, "to Gomez's fire", on([LAND.ROAD[8], Vector3(-73.4, 99.6, -566.6), Vector3(-73.0, 99.9, -568.6)])); await both(s, "to the smoke stall and the square", on([LAND.ROAD[5], Vector3(-100.6, 96.8, -551.0), Vector3(-97.0, 96.9, -548.4), Vector3(-91.2, 97.2, -551.8), LAND.ROAD[6]]))
	if main.get("larry"): s.global_position = on([LAND.TOP[1]])[0] + Vector3.UP * 0.4; main.larry.controlled = true; await both(main.larry, "Larry, up on the wall by the cow ramp", on([f + Vector3(-2.0, 0, -1.6), Vector3(foot.x, FORT.G, foot.z)]) + FORT.hoofway())

## In at one end, a wait, up over the roofs, out on the fort's wall; and back down.
func ferry() -> void:
	var f = city.made.Ferry; var who := [main.stiffles]; if main.get("larry"): who.append(main.larry)
	for s in who:
		off(); main.stiffles.global_position = on([LAND.TOP[1]])[0] + Vector3.UP * 0.4; for i in 20: await physics_frame
		for up in [true, false]:
			if f.at_top == up:                                               # (it's at the other end: it comes for whoever's standing here)
				var here: Vector3 = FORT.landing(-1.0) if up == false else on([Vector3(-101.8, 97.0, -549.4)])[0]; s.global_position = here + Vector3.UP * 0.4; s.velocity = Vector3.ZERO; s.controlled = true; s.forced = {"move": Vector3.ZERO}
				for i in 60 * 24: await physics_frame; if not f.going and f.at_top != up: break
				check(f.at_top != up, "it comes for %s, waiting %s" % [s.pet_name if s.get("pet_name") else s.name, "at the bottom" if up else "at the top"]); for i in 90: await physics_frame
			var start: Vector3 = on([Vector3(-101.8, 97.0, -549.6)])[0] if up else FORT.landing(-1.2); var got: String = await walk(s, [start, f.deck.global_position], 0.5); check(got == "", "in at the %s %s" % ["bottom" if up else "top", got]); var least := INF; var were: int = f.trips
			for i in 60 * 22: await physics_frame; var q: Vector3 = f.deck.global_transform.affine_inverse() * s.global_position; least = minf(least, 1.25 - maxf(absf(q.x), absf(q.z))); if f.trips > were: break
			check(f.trips > were and f.at_top == up and least > 0.0, "%s goes %s with it, and stays in (%.2f m from the edge)" % [s.name, "up" if up else "down", least])
			var end: Vector3 = FORT.landing(-1.2) if up else on([Vector3(-101.8, 97.0, -549.6)])[0]; got = await go(s, end); check(got == "", "and out at the %s %s" % ["top" if up else "bottom", got])
	check(f.trips >= 4, "it's been up and down (%d)" % f.trips)

## Goes to [to] from where he is.
func go(who, to: Vector3) -> String:
	for i in 60 * 8:
		var d: Vector3 = to - who.global_position; if Vector2(d.x, d.z).length() < 0.5: who.forced = {"move": Vector3.ZERO}; return "" if absf(d.y) < 1.2 else "at the wrong height, %s" % who.global_position.snappedf(0.1)
		who.forced = {"move": Vector3(d.x, 0, d.z).normalized() * 0.8}; await physics_frame
	who.forced = {"move": Vector3.ZERO}; return "stuck at %s on the way to %s" % [who.global_position.snappedf(0.1), to.snappedf(0.1)]

## What makes a noise when it's hit, and what they shout about it.
func bells() -> void:
	var s = main.stiffles; off(); var bell = city.made.Fort.bell; var rang := [0]; bell.rung.connect(func(_hard, _by): rang[0] += 1); var were := {}; for n: String in FOLK.DEAF: were[n] = main.folk.by_name[n].spoken if main.folk.by_name.has(n) and main.folk.by_name[n].get("spoken") != null else 0
	s.global_position = FORT.FIRE + Vector3(-1.0, 0.4, -1.0); for i in 20: await physics_frame
	bell.tug(Vector3(0, 0, 3.0), s); for i in 60 * 5: await physics_frame; if rang[0] > 0: break
	check(rang[0] > 0, "the great bell rings (%d)" % rang[0]); var post = city.made.WishPost0; var said := []; post.wished.connect(func(t): said.append(t)); check(post.smash_at(true, post.global_position, Vector3.UP) == false and said.size() == 1 and post.up.size() == 1, "a wish goes up: %s" % [said])
	for i in 60 * 3: await physics_frame
	check(post.up.size() == 1 and post.up[0][0].global_position.y > post.global_position.y + 2.2, "and it's on its way"); var guns: Array = city.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() == load("res://scripts/props/snow_gun.gd")); check(guns.size() >= 2 and guns.all(func(g): return g.fire()), "%d snow guns, and they go off" % guns.size())

func folk() -> void:
	var by: Dictionary = main.folk.by_name; var s = main.stiffles; off(); s.global_position = on([LAND.TOP[1]])[0] + Vector3.UP * 0.4
	for i in 60 * 6: await physics_frame
	var names: Array = FOLK.PASS.keys() + FOLK.COWS.map(func(q): return q[0]) + ["The Wish Clerk", "The Front of the Queue", "The Tea Keeper", "The Wish Critic", "The First Slider", "The Second Slider", "The Gate Guard"]
	for n in names:
		var who = by.get(n); check(who != null, "%s is about" % n); if who == null: continue
		var g := floor_at(who.global_position + Vector3.UP * 0.2, 0.6, 1.6); check(absf(g - who.global_position.y) < 0.35 and LAND.covers(who.global_position.x, who.global_position.z), "%s has their feet on something at %s (%.2f)" % [n, who.global_position.snappedf(0.1), who.global_position.y - g])
	# and they get where they're going
	s.global_position = FORT.FIRE + Vector3(1.0, 0.4, 1.0); var was := {}; for n in names: if by.has(n): was[n] = [by[n].global_position, 0.0]
	for i in 60 * 45: await physics_frame; if i % 30 == 0: for n in was: was[n][1] = maxf(was[n][1], by[n].global_position.distance_to(was[n][0]))
	for n in was: var who = by[n]; var g := floor_at(who.global_position + Vector3.UP * 0.2, 0.6, 1.6); print("     %s got %.1f m, at %s, %.2f over the floor, doing %s" % [n, was[n][1], who.global_position.snappedf(0.1), who.global_position.y - g, who.state]); check(absf(g - who.global_position.y) < 0.4, "%s still has" % n)
	# ten cows, ten looks, a job each; and Carl's still only Carl
	var looks := []; var jobs := 0
	for q in FOLK.COWS:
		var who = by.get(q[0]); if who == null: continue
		who.ensure_visual(); for i in 120: if not who.has_visual(): await physics_frame
		if not who.has_visual(): continue
		var it: Node = who.model; looks.append(it.get_meta("windbell_cow_look", -1)); if it.has_meta("windbell_job_wear") and it.find_child("WindBellJobWear", true, false) is BoneAttachment3D: jobs += 1
	check(looks.size() == FOLK.COWS.size() and not -1 in looks and looks.all(func(k): return looks.count(k) == 1), "the cow folk all look different %s" % [looks])
	check(jobs == FOLK.COWS.size(), "and each wears what their job wants (%d of %d)" % [jobs, FOLK.COWS.size()])
	for n in ["Bellkeeper Baozi", "Auntie Buttercup", "Moss Hoof", "Copper Nose"]: check(by.has(n), "%s moved up too" % n)
	var carl = by.get("Carl"); check(carl != null and carl.role == "carl" and (carl.model == null or not carl.model.has_meta("windbell_cow_look")), "Carl's Carl")


func rest() -> void:
	var fires := {"LanternPassFire": TOWN.FIRE, "WindBellFortressFire": FORT.FIRE, "CarlsQuietTerraceFire": Vector3(-101.6, 107.2, -497.0), "GomezWarmingStopFire": Vector3(-69.9, 100.06, -568.1), "MonkForestFire": Vector3(-78.4, 70.27, -429.2)}
	for n in fires: var f = lv.get_node_or_null(n); check(f != null and f.global_position.distance_to(fires[n]) < 0.6 and f.seat_pads.size() == 5, "%s, with room for five" % n)
	check(load("res://scripts/trail_markets.gd").PASS.distance_to(TOWN.GOMEZ) < 0.1, "Gomez has his roof where his yard is")
	for p in lv.find_children("*", "HoneyPot", true, false): if LAND.covers(p.global_position.x, p.global_position.z): var g := floor_at(p.global_position, 0.4, 1.5); check(absf(g - p.global_position.y) < 0.4, "a pot on its feet at %s (%.2f)" % [p.global_position.snappedf(0.1), p.global_position.y - g])
	check(get_nodes_in_group("land_things").any(func(n): return city.is_ancestor_of(n)), "its snow takes prints")
	for b: Vector3 in lv.jui.bushes: if LAND.covers(b.x, b.z): var g := floor_at(b, 0.6, 1.5); check(absf(g - b.y) < 0.4, "a bush rooted at %s (%.2f)" % [b.snappedf(0.1), b.y - g])
	# the lanterns over the roofs: none of them in the rock, or in somebody's attic
	var homes: Array = LIGHTS.homes(LAND.ground_y, city.made, 330); var low_ := 0; var under := 0
	for p: Vector3 in homes:
		if p.y < LAND.ground_y(p.x, p.z) + 1.6: low_ += 1
		if floor_at(p + Vector3.UP * 8.0, 0.0, 7.4) > -INF: under += 1
	check(homes.size() == 330 and low_ == 0 and under < 8 and city.made.Sky.many > 200, "%d lanterns in the sky, %d of them in the ground, %d under a roof" % [homes.size(), low_, under])
	var odd := []
	for n in lv.find_children("*", "Node3D", true, false):
		if city.is_ancestor_of(n) or n == city or not n.is_inside_tree() or not (n is StaticBody3D) or n.name.begins_with("Ground"): continue
		var p: Vector3 = n.global_position; if not LAND.covers(p.x, p.z) or absf(p.y - LAND.ground_y(p.x, p.z)) < 0.8: continue
		odd.append("%s %s" % [lv.get_path_to(n), p.snappedf(0.1)])
	for o in odd: print("     left over: ", o)
	# and nobody's left on the shelves they moved off
	var old := []; for n in lv.find_children("*", "StaticBody3D", true, false): var p: Vector3 = n.global_position; if p.x > -112.0 and p.x < -50.0 and ((p.z > -440.0 and p.z < -394.0) or (p.z > -508.0 and p.z < -466.0 and p.x > -94.0)) and p.y > 60.0 and not city.is_ancestor_of(n): old.append("%s %s" % [String(lv.get_path_to(n)).right(70), p.snappedf(0.1)])
	print("     on the old shelves: ", old.size()); for o in old.slice(0, 30): print("       ", o)
