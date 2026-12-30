extends "res://tests/farm_terraces_qa.gd"
## Two Falls Camp in the whole game (docs/two-falls-camp.md): from the canyon's back door over both bridges to the trail up to Three Lantern City, there and back, by each of them; up the stairs to
## the top of the pillar; what goes over the edge comes back at the fire and gets counted; the watchers, the expedition, the forts and the icicles; the checkpoint; and no hole or step where the land's set in.
## -- part=ways|more|gags|medusa|edge|rest
var CAMP; var place_: Node3D

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/falls_land.gd"); PLACE = load("res://scripts/world/falls_place.gd"); CAMP = load("res://scripts/world/falls_camp.gd"); high = 36.0; low = 11.0
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; place_ = lv.falls; space = lv.get_world_3d().direct_space_state
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)
	for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	for d in get_nodes_in_group("snow_enemy_encounter_director"): d.process_mode = Node.PROCESS_MODE_DISABLED      # (the snow creatures and the Bear have tests of their own)
	if main.get("story"): for id in main.story.checkpoint_bear.required_ids(): main.story.checkpoint_bear.receipts[id] = true
	if part in ["ways", "more"]: for n in main.folk.all: n.set_played(true)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "more"]: await more()
	if part in ["all", "gags"]: await gags()
	if part in ["all", "medusa"]: await medusa()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	print("TWO FALLS %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

## (The trail up to the city is the high mountain's already, so it's the ground you see that's asked, not the old terrain.)
func line(points: Array) -> Array:
	var way := []
	for i in points.size():
		var a: Vector2 = points[i]; var b: Vector2 = points[mini(i + 1, points.size() - 1)]; var n := maxi(1, ceili(a.distance_to(b) / 2.0)) if i < points.size() - 1 else 1
		for k in n: var p := a.lerp(b, float(k) / n); var g: float = lv.drawn_ground_y(p.x, p.y); way.append(Vector3(p.x, maxf(g, floor_at(Vector3(p.x, g, p.y), 1.5, 2.0)), p.y))
	return way

func over() -> Array: return [PLACE.TRESTLE[0], PLACE.TRESTLE[0].lerp(PLACE.TRESTLE[1], 0.5), PLACE.TRESTLE[1]]
func ledge() -> Array: return line([Vector2(51.4, -249.7)] + LAND.round_line().slice(1, -1) + [Vector2(68.4, -248.8)])
func covered() -> Array: return [PLACE.COVERED[0], PLACE.COVERED[0].lerp(PLACE.COVERED[1], 0.5), PLACE.COVERED[1]]

func ways() -> void:
	var up := line(LAND._flat(LAND.MAIN)); var on := line(LAND._flat(LAND.ONWARD) + [Vector2(113.0, -281.6), Vector2(118.0, -283.6)])
	var s = main.stiffles
	await both(s, "from the canyon up to the brink", up); await both(s, "over the trestle, round the ledge and under the roof", over() + ledge() + covered()); await both(s, "on to the trail up to the city", on)
	check(main.exploration_map.to_save().has("summit_camp"), "who's walked through has it on their map")
	s.global_position = CAMP.LOOKOUT + Vector3.UP * 0.4      # (left standing about he'd fart, and Larry would keel over in the middle of his walk)
	if main.get("larry"): main.larry.controlled = true; main.larry.forced = {"move": Vector3.ZERO}; await both(main.larry, "Larry, all of it", up + over() + ledge() + covered() + on)

func more() -> void:
	var s = main.stiffles; var top: Vector3 = Vector3(LAND.PILLAR.x, LAND.TOP, LAND.PILLAR.y)
	await both(s, "round the back of the pillar to the top of it", [Vector3(68.6, LAND.BANK, -248.8)] + PLACE.winding() + [top + Vector3(-2.9, 0, -0.9)])
	await both(s, "to the lookout", line(LAND.LOOK) + [Vector3(35.4, 15.76, -207.4), Vector3(35.4, 15.76, -205.0)])
	await both(s, "into the shelter", line([Vector2(3.0, -173.6), Vector2(-2.4, -171.6)]) + [Vector3(-4.9, 13.14, -172.9)])
	await both(s, "round the camp", line([Vector2(5.6, -178.0), Vector2(0.0, -177.8), Vector2(-4.6, -179.2), Vector2(-7.4, -181.8), Vector2(-3.0, -185.4), Vector2(-0.6, -189.4), Vector2(4.0, -188.6), Vector2(10.0, -186.4), Vector2(12.6, -193.0), Vector2(20.0, -194.0), Vector2(22.6, -199.0), Vector2(26.6, -200.0)]))
	# what goes over the edge comes back
	var were: int = place_.made.FallCount.others
	for at: Vector3 in [Vector3(44.0, 24.0, -239.0), Vector3(48.0, 20.0, -205.0)]:
		s.global_position = at; s.velocity = Vector3.ZERO; s.forced = {"move": Vector3.ZERO}; var back := false
		for i in 900: await physics_frame; if s.is_on_floor() and not LAND.lost(s.global_position): back = true; break
		check(back, "fallen into the gorge at %s, and back on their feet at %s" % [at.snappedf(0.1), s.global_position.snappedf(0.1)])
		for i in 90: await physics_frame
	check(place_.made.FallCount.others == were + 2 and place_.made.Count2.text == str(were + 2), "and it's on the board: %s" % place_.made.Count2.text)

## Behind the water: her counter, whoever's waiting at it, and what's in the jars.
func medusa() -> void:
	var s = main.stiffles; var h = lv.hollow; var folk = main.folk.by_name; var game = root.get_node("Game"); var med = folk["Medusa"]; var third = folk["The Third in Line"]; s.controlled = true; s.forced = {"move": Vector3.ZERO}
	check(med.home.distance_to(h.home) < 0.06 and LAND.HOLLOW.size() > 3 and h.statues.size() == 3, "she's at home, and so are they"); check(not lv.hollow.find_child("MedusaHut", true, false) == null and lv.find_child("OldHut", true, false) != null, "a house here, and the old one's boarded up")
	for n in 3: check(h.QUEUE[n].distance_to(h.home) > 1.5 and absf(LAND.floor_y(Vector2(h.QUEUE[n].x, h.QUEUE[n].z)) - h.QUEUE[n].y) < 0.12, "number %d in the queue has a floor to stand on" % (n + 1))
	var sky = load("res://scripts/weather.gd"); check(sky.underground(h.FIRE + Vector3.UP) and sky.underground(h.home) and not sky.underground(Vector3(84.0, 28.0, -258.0)) and not sky.underground(Vector3(52.0, 48.0, -295.0)), "it doesn't snow in there, only outside and on top")
	check(sky.gloom(h.home) < 0.6 and sky.gloom(Vector3(0, -170, 0)) == 1.0, "and it isn't as dark as the mine")
	# what the rock hides isn't drawn while you're in there, and it's all back when you're out
	var rock = h.made.Rock; s.global_position = h.FIRE + Vector3(-1.5, 0.3, -1.6)
	for i in 60 * 12: await process_frame; if rock._in and rock._todo.is_empty(): break
	check(rock._in and rock.away.size() > 2000, "in the cave %d things behind the rock aren't drawn" % rock.away.size())
	check(rock.away.all(func(m): return not is_instance_valid(m) or not (main.stiffles.is_ancestor_of(m) or main.larry.is_ancestor_of(m) or main.folk.all.any(func(n): return is_instance_valid(n) and n.is_ancestor_of(m)))), "but anybody who could walk in after you still is"); s.global_position = Vector3(84.0, 27.4, -258.0)
	for i in 120: await process_frame
	check(not rock._in and rock.away.is_empty() and rock.flat.is_empty(), "and out on the road they're all there again")
	# paying her
	s.global_position = Vector3(47.2, 23.9, -296.2); var was: String = main.weather.kind; game.add_gold(6, 1); var had: int = game.gold_for(1)
	for i in 90: await physics_frame
	check(s.global_position.distance_to(med.global_position) < 3.4, "you can get to the counter (%.2f m)" % s.global_position.distance_to(med.global_position)); s.forced = {"move": Vector3.ZERO, "interact": true}
	for i in 20: await physics_frame
	s.forced = {"move": Vector3.ZERO}; check(med.extra.get("casts", 0) == 1 and game.gold_for(1) == had - 3, "three gold, and the sky turns (%d cast, %d gold, was %s)" % [med.extra.get("casts", 0), game.gold_for(1), was])
	for i in 60 * 14: await physics_frame; if third.grumbles + third.pushed >= 2: break
	check(third.pushed > 0 and third.grumbles > 0, "and the one behind has something to say about it (%d, %d)" % [third.pushed, third.grumbles])
	# what's in the jars
	var OWN = load("res://scripts/props/own_weather.gd")
	for i in 5:
		var jar = h.made["Jar%d" % i]; s.global_position = jar.global_position + Vector3(0, 0.3, -1.5); s.velocity = Vector3.ZERO
		for k in 20: await physics_frame
		s.forced = {"move": Vector3(0, 0, 1), "action": true, "action_held": true}
		for k in 32: await physics_frame
		s.forced = {"move": Vector3(0, 0, 1)}
		for k in 50: await physics_frame; if jar.gone > 0.0: break
		s.forced = {"move": Vector3.ZERO}; var mine := get_nodes_in_group("own_weather").filter(func(o): return o.who == s and o.kind == jar.kind)
		check(jar.gone > 0.0 and mine.size() == (0 if jar.kind == "WIND" else 1), "%s: broken, and %s" % [jar.kind, "it wasn't empty" if jar.kind == "WIND" else "it's following him"])
		for k in 150: await physics_frame
		if not mine.is_empty() and is_instance_valid(mine[0]): var d: Vector3 = mine[0].global_position - s.global_position; check(Vector2(d.x, d.z).length() < 0.8 and d.y > 1.0 and d.y < 3.0, "%s, right over his head (%.1f m up)" % [jar.kind, d.y])
	s.global_position = h.FIRE + Vector3(-1.5, 0.3, -1.6); var jar0 = h.made.Jar0; jar0.gone = 0.2
	for i in 60: await physics_frame
	check(jar0.gone <= 0.0 and jar0._jar.visible and not jar0._shape.disabled, "there's always another jar")
	for i in 60 * 16: await physics_frame; if get_nodes_in_group("own_weather").is_empty(): break
	check(get_nodes_in_group("own_weather").is_empty(), "and it does stop, in the end")
	# do not knock
	var cat = h.made.Cat; s.global_position = cat.global_position + Vector3(0, 0.3, 0) + cat.global_basis.z * 1.7; var before: int = s.whiffs
	for i in 30: await physics_frame
	for k in 3: cat.get_hit(Vector3.FORWARD, 1.0, s); for i in 30: await physics_frame
	for i in 150: await physics_frame
	check(s.whiffs == before + 1, "do not knock three times (%d)" % s.whiffs)


func gags() -> void:
	var s = main.stiffles; var folk = main.folk.by_name; s.controlled = true; s.forced = {"move": Vector3.ZERO}; s.global_position = Vector3(35.2, 16.0, -204.6); var water: int = place_.made.FallCount.water; var said := {}
	for i in 60 * 40:
		await physics_frame; for n in ["First Fall Watcher", "Second Fall Watcher"]: if folk[n].speech.speaking(): said[n] = true
		if said.size() == 2: break
	check(said.size() == 2, "both of them have something to say about it"); check(place_.made.FallCount.water > water, "the running one's still at it: %s" % place_.made.Count0.text); check(place_.made.Count1.text == "0", "the frozen one isn't")
	for n in ["First Fall Watcher", "Second Fall Watcher"]: folk[n].get_hit(Vector3.RIGHT, 1.0, s); check(folk[n].hits > 0 and folk[n].global_position.distance_to(CAMP.LOOKOUT) < 1.6, "%s doesn't get up for anybody" % n)
	# off they go
	var lead = place_.made.Expedition; s.global_position = Vector3(5.0, 13.6, -186.0); var far := 0.0; var from: Vector3 = lead.party[0].global_position
	for i in 60 * 100: await physics_frame; far = maxf(far, lead.party[0].global_position.distance_to(from)); if lead.marches > 0 and lead.phase == 0: break
	check(lead.marches > 0 and far > 4.0 and far < 12.0, "the expedition's left (%.1f m)" % far); check(lead.party[0].global_position.distance_to(from) < 1.4, "and it's back (%.1f m off)" % lead.party[0].global_position.distance_to(from))
	# between the lines
	s.global_position = Vector3(21.6, 14.0, -191.4); var most := 0
	for i in 60 * 14: await physics_frame; most = maxi(most, get_nodes_in_group("snowball").size())
	check(folk["Left Fort"].thrown + folk["Right Fort"].thrown > 3 and most > 0, "both forts fire on whoever walks in between (%d)" % (folk["Left Fort"].thrown + folk["Right Fort"].thrown))
	# a tune
	var chimes = place_.made.Chimes; var heard := [0]; chimes.tune.connect(func(_w): heard[0] += 1); s.global_position = chimes.ice[3].global_position + chimes.global_basis.z * 1.3 - Vector3.UP * 1.4; for i in 20: await physics_frame
	for i in chimes.many: chimes.strike(i, -chimes.global_basis.z, false); await create_timer(0.16).timeout
	check(heard[0] == 1, "seven icicles, played down to the smallest"); chimes.strike(2, Vector3.FORWARD, true); check(chimes.gone[2] < 0.1, "a hard knock and it's gone"); await create_timer(0.2).timeout; check(chimes.gone[2] > 0.0, "and it's growing again")
	s.global_position = chimes.ice[0].global_position + chimes.global_basis.z * 1.5 - Vector3.UP * 1.9; for i in 10: await physics_frame
	var rung: int = chimes.rung; var way: Vector3 = (chimes.ice[0].global_position - s.global_position).slide(Vector3.UP).normalized()
	for i in 40: s.forced = {"move": way, "action": i % 20 < 3, "action_held": i % 20 < 3}; await physics_frame
	s.forced = {"move": Vector3.ZERO}; check(chimes.rung > rung, "a butt rings them")

func rest() -> void:
	var fires: Array = lv.campfires.filter(func(f): return is_instance_valid(f) and Vector2(f.global_position.x, f.global_position.z).distance_to(Vector2(2.28, -181.5)) < 1.6); check(fires.size() == 1 and fires[0].seat_pads.size() == 5, "the fire, with room for five")
	for n in ["First Fall Watcher", "Second Fall Watcher", "The Expedition Leader", "The Expedition Porter", "The Expedition Cook", "The Cocoa Goat", "Left Fort", "Right Fort"]:
		var who = main.folk.by_name.get(n); check(who != null, "%s is about" % n)
		if who == null: continue
		var g := floor_at(who.global_position, 0.5, 1.6); check(absf(g - who.global_position.y) < 0.35, "%s has their feet on something at %s (%.2f)" % [n, who.global_position.snappedf(0.1), who.global_position.y - g])
	for p in lv.find_children("*", "HoneyPot", true, false): if LAND.covers(p.global_position.x, p.global_position.z): var g := floor_at(p.global_position, 0.4, 1.5); check(absf(g - p.global_position.y) < 0.4, "a pot on its feet at %s (%.2f)" % [p.global_position.snappedf(0.1), p.global_position.y - g])
	check(get_nodes_in_group("land_things").any(func(n): return place_.is_ancestor_of(n)), "its snow takes prints")
	for b in main.jui_bushes if main.get("jui_bushes") else []: if LAND.covers(b.global_position.x, b.global_position.z): var g := floor_at(b.global_position, 0.6, 1.5); check(absf(g - b.global_position.y) < 0.4, "a bush rooted at %s" % b.global_position.snappedf(0.1))
	# nothing that was there before is left standing in the air, or in the way
	var odd := []
	for n in lv.find_children("*", "Node3D", true, false):
		if place_.is_ancestor_of(n) or n == place_ or not n.is_inside_tree() or not (n is StaticBody3D) or n.name.begins_with("Ground"): continue
		var p: Vector3 = n.global_position; if not LAND.covers(p.x, p.z) or absf(p.y - LAND.ground_y(p.x, p.z)) < 0.8: continue
		odd.append("%s %s" % [lv.get_path_to(n), p.snappedf(0.1)])
	for o in odd: print("     left over: ", o)
