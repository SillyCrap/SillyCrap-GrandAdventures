extends "res://tests/farm_terraces_qa.gd"
## The Ice Canyon and the Chasm Settlements in the whole game (docs/ice-canyon.md): every way walked there and back, in at the doors and up to the lookout; the ice, the boulder,
## the log and the chasm, each by whoever can and not by whoever can't; the judges, the rat and the thief; the checkpoints; and no hole or step where its land is set in.
## -- part=ways|more|caves|ice|chasm|gags|edge|rest  (play: caves, ice and chasm)
const NORTH := Vector3.FORWARD
var NEEDLE; var BANKS; var place_: Node3D

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/canyon_land.gd"); NEEDLE = load("res://scripts/world/canyon_needle.gd"); BANKS = load("res://scripts/world/canyon_banks.gd"); high = 15.0; low = -4.0
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; place_ = lv.canyon; space = lv.get_world_3d().direct_space_state
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)
	for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	for d in get_nodes_in_group("snow_enemy_encounter_director"): d.process_mode = Node.PROCESS_MODE_DISABLED      # (the snow creatures and the Bear have tests of their own)
	if main.get("story"): for id in main.story.checkpoint_bear.required_ids(): main.story.checkpoint_bear.receipts[id] = true
	if part in ["ways", "more"]: for n in main.folk.all: n.set_played(true)
	if part in ["ways", "more"] and is_instance_valid(lv.ice): lv.ice.queue_free(); await physics_frame
	if part in ["all", "ways"]: await ways()
	if part in ["all", "more"]: await more()
	if part in ["all", "play", "caves"]: await caves()
	if part in ["all", "play", "ice"]: await ice()
	if part in ["all", "play", "chasm"]: await chasm()
	if part in ["all", "gags"]: await gags()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	print("CANYON %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
func turned(at: Vector3, way: float, far: float) -> Vector3: return at + Vector3(sin(deg_to_rad(way)), 0, cos(deg_to_rad(way))) * far

## The road itself: up out of Lantern Town, through the ice, over both bridges and on up to the camp.
func road() -> Array: return line([Vector2(0.3, -28.3), Vector2(6.0, -33.0), Vector2(14.0, -37.0)] + LAND.PATH.map(func(p): return Vector2(p.x, p.z)) + [Vector2(-8.0, -53.0), Vector2(-1.0, -62.0), Vector2(0.0, -70.0), Vector2(3.6, -78.0), Vector2(3.2, -84.0), Vector2(LAND.GATE.x, LAND.GATE.z), Vector2(-3.0, -92.4), Vector2(-3.2, -100.0)])

func ways() -> void:
	var s = main.stiffles; await both(s, "up from Lantern Town and through the ice", road())
	var over := [v(-4.4, 8.4, -104.0)]
	for deck in place_.over: over.append_array(Array(deck))
	await both(s, "over both bridges, by way of the needle", over + [v(0.0, 8.4, -140.0)])
	var up := line([Vector2(0.0, -140.0), Vector2(1.0, -147.0)] + LAND.CLIMB.slice(1).map(func(p): return Vector2(p.x, p.z)) + [Vector2(3.8, -174.4), Vector2(8.2, -181.4), Vector2(9.4, -190.0)])
	await both(s, "on up to the camp, and out at the top", up)
	if main.get("larry"):
		main.larry.controlled = true; main.larry.forced = {"move": Vector3.ZERO}; for i in 12: await physics_frame
		await both(main.larry, "Larry, through the ice", road()); await both(main.larry, "Larry, over the bridges", over + [v(0.0, 8.4, -140.0)])

func more() -> void:
	var s = main.stiffles
	await both(s, "up to the lookout over the town", line([Vector2(-12.6, -46.0)] + LAND.PERCH.map(func(p): return Vector2(p.x, p.z))))
	await both(s, "round the needle to the landing", [v(-2.8, 8.45, -124.8)] + NEEDLE.ROUND + [v(-6.4, 15.45, -121.6)])
	await both(s, "and on up to the top", [v(-6.4, 15.45, -121.4)] + NEEDLE.ON_UP + [v(-10.2, 22.1, -124.4)])
	await both(s, "along the south bank to the foundry", line([Vector2(-1.0, -103.0), Vector2(4.0, -106.8)] + LAND.YARD.map(func(p): return Vector2(p.x, p.z)) + [Vector2(17.4, -106.9), Vector2(18.6, -108.0), Vector2(22.8, -108.0), Vector2(23.4, -105.0)]) + [v(23.5, 10.02, -102.6)])
	await both(s, "up onto the foundry's roof", [v(17.1, 10.02, -107.4), v(17.1, 14.82, -99.0), v(17.2, 14.82, -97.3), v(19.8, 14.82, -97.2), v(19.9, 14.82, -99.4), v(23.0, 14.82, -101.0)])
	await both(s, "along the north bank to the yurts", line([Vector2(0.4, -142.0), Vector2(-3.0, -143.2), Vector2(-10.0, -143.4), Vector2(-16.0, -142.2)]))
	for q in [["YurtA", 38.0, 5.0], ["YurtB", 62.0, 5.4]]:
		var at: Vector3 = place_.made[q[0]].global_position; await both(s, "into %s" % q[0], [turned(at, q[1], q[2]), turned(at, q[1], 1.5)])
	var b = place_.made.YurtBridge; await both(s, "over the little bridge to the needle", [v(-18.2, 10.3, -138.4)] + range(9).map(func(k): return b.point(k / 8.0)) if b.has_method("point") else line([Vector2(-18.0, -141.0), Vector2(-17.0, -139.0)]))
	await both(s, "to the stage at the end of the bank", line([Vector2(4.0, -138.0), Vector2(9.0, -134.0), Vector2(12.0, -131.4)]))

func put(who, at: Vector3, n := 20) -> void:
	if who.rig and who.rig.ragdolling: who.rig.stop_now()                      # (still limp from a fall: the limp body would drag him back)
	who.global_position = at; who.velocity = Vector3.ZERO; who.controlled = true; who.forced = {"move": Vector3.ZERO}; for i in n: await physics_frame

## The two caves: a boulder in front of one, a log over the other.
func caves() -> void:
	var s = main.stiffles; var l = main.larry; var way: Vector3 = Vector3(LAND.THROUGH.x, 0, LAND.THROUGH.y); l.controlled = true
	# the boulder in front of the east cave: only a goat's head moves it
	var stone = lv.boulder; var pot = place_.find_children("*", "HoneyPot", true, false).filter(func(n): return Vector2(n.global_position.x - 14.2, n.global_position.z + 60.4).length() < 3.0)
	check(is_instance_valid(stone) and not pot.is_empty(), "a boulder in the cave's mouth, and honey behind it"); await put(l, v(1, 1, 5)); var to: Vector3 = Vector3(14.2, 0, -60.4) - Vector3(10.7, 0, -57.3); to = to.normalized()
	await put(s, Vector3(10.7, 8.6, -57.3) - to * 4.6, 30); s.facing = to
	s.forced = {"move": to, "action": true}; for i in 24: await physics_frame
	check(is_instance_valid(stone), "a tap doesn't break it"); await put(s, Vector3(10.7, 8.6, -57.3) - to * 4.6, 30); s.facing = to
	s.forced = {"move": to, "action": true, "action_held": true}; for i in 30: await physics_frame
	s.forced = {"move": to}; for i in 60: await physics_frame
	check(not is_instance_valid(stone) or stone.is_queued_for_deletion(), "Stiffles smashes it with his head")
	# the log over the west cave's: only a llama on his belly gets under it
	var log_: Vector3 = place_.LOG[0]; var in_ := Vector3(-19.4, 0, -58.2) - Vector3(log_.x, 0, log_.z); in_ = in_.normalized(); await put(s, log_ - in_ * 4.0 + Vector3.UP * 0.3); s.forced = {"move": in_}; for i in 150: await physics_frame
	check((s.global_position - log_).dot(in_) < 0.6, "Stiffles doesn't get under the log (%.1f)" % (s.global_position - log_).dot(in_)); await put(s, v(-3, 8.8, -60))
	await put(l, log_ - in_ * 4.6 + Vector3.UP * 0.3); l.facing = in_; for i in 20: l.forced = {"move": in_}; await physics_frame
	var far_ := -INF
	for i in 170:
		var on: float = (l.global_position - log_).dot(in_); far_ = maxf(far_, on); l.forced = {"move": in_ if on < 2.4 else Vector3.ZERO, "action": i == 0, "action_held": on < 2.4}; await physics_frame
		if on >= 2.4 and not l.scooting: break
	check((l.global_position - log_).dot(in_) > 1.6, "Larry scoots under (%.1f, at the most %.1f, %s)" % [(l.global_position - log_).dot(in_), far_, l.global_position.snappedf(0.1)]); l.forced = {"move": Vector3.ZERO}; for i in 20: await physics_frame
	l.facing = -in_
	for i in 200: var on: float = (l.global_position - log_).dot(in_); l.forced = {"move": -in_ if on > -3.0 else Vector3.ZERO, "action": i == 20, "action_held": i >= 20 and on > -2.4}; await physics_frame
	check((l.global_position - log_).dot(in_) < -1.0, "and out again (%.1f)" % (l.global_position - log_).dot(in_))


## The ice across the way: a few shoves from anybody, or one from a goat.
func ice() -> void:
	var s = main.stiffles; var l = main.larry; var way: Vector3 = Vector3(LAND.THROUGH.x, 0, LAND.THROUGH.y); l.controlled = true
	await put(s, v(1, 1, 5)); check(is_instance_valid(lv.ice), "ice across the way"); await put(l, LAND.GATE - way * 4.0 + Vector3.UP * 0.4)
	for i in 60: l.forced = {"move": way}; await physics_frame; if lv.ice.cracks > 0: break
	check(is_instance_valid(lv.ice) and lv.ice.cracks == 1, "one shove: it cracks, but holds"); var thief = main.folk.by_name.get("The Frozen Thief"); check(thief != null and thief.frozen, "with a cat in it, in mid-stride")
	var since := Time.get_ticks_msec()                                          # (the ice counts shoves in real seconds, and a test runs faster than that)
	while is_instance_valid(lv.ice) and Time.get_ticks_msec() - since < 12000: l.forced = {"move": way}; await physics_frame
	check(not is_instance_valid(lv.ice), "a few more and it gives way"); for i in 60: l.forced = {"move": way}; await physics_frame
	check((l.global_position - LAND.GATE).dot(way) > 0.8, "and Larry goes on through (%.1f)" % (l.global_position - LAND.GATE).dot(way)); check(thief != null and not thief.frozen, "the thief's off, after all these years")
	for i in 60 * 26: await physics_frame
	check(thief != null and thief.gone and not thief.visible, "and gone")
	var again = load("res://scripts/props/ice_block.gd").new().build(v(-0.6, 10.2, -96.0), v(5.0, 3.6, 1.4)); lv.add_child(again); await put(l, v(1, 1, 5)); await put(s, v(-0.6, 8.8, -92.6), 30); s.facing = NORTH
	for i in 20: s.forced = {"move": NORTH}; await physics_frame
	s.forced = {"move": NORTH, "action": true}; for i in 40: await physics_frame
	check(not is_instance_valid(again) or again.is_queued_for_deletion(), "and one from a goat's head is enough"); if is_instance_valid(again): again.queue_free()


## Nobody jumps the chasm; a llama glides over it.
func chasm() -> void:
	var s = main.stiffles; var l = main.larry; l.controlled = true
	await put(l, v(1, 1, 5)); await put(s, v(1.4, 8.8, -106.0)); s.forced = {"move": NORTH}
	for i in 200: await physics_frame; if s.global_position.z < LAND.LIP + 0.6: break
	s.forced = {"move": NORTH, "jump": true, "hold": true}; for i in 130: await physics_frame
	check(not (s.global_position.y > 7.5 and s.global_position.z < -114.0), "Stiffles can't jump it (%s)" % s.global_position.snappedf(0.1)); s.forced = {"move": Vector3.ZERO}; for i in 200: await physics_frame
	check(s.is_on_floor() and s.global_position.y > -1.0, "and he's fetched back (%s)" % s.global_position.snappedf(0.1)); await put(s, v(1, 1, 5))
	for q in [["to the needle's deck", v(-0.6, 8.8, -106.0), -121.0], ["to the pillar with the gold on it", v(8.8, 8.8, -106.0), -118.4]]:
		await put(l, q[1], 30); l.forced = {"move": NORTH}
		for i in 200: await physics_frame; if l.global_position.z < LAND.LIP + 0.9: break
		l.forced = {"move": NORTH, "jump": true, "hold": true}
		for i in 240:
			await physics_frame
			if i == 14: l.forced = {"move": NORTH, "action": true, "hold": true}
			if i > 14 and l.forced.get("move") == NORTH and l.global_position.z < q[2] + 1.2: l.forced = {"move": -NORTH}
			elif l.forced.get("move") == -NORTH and l.global_position.z > q[2] - 0.3: l.forced = {}
			if l.forced.is_empty() and l.is_on_floor(): break
		for i in 30: await physics_frame
		check(l.global_position.y > 7.6 and absf(l.global_position.z - q[2]) < 2.6, "Larry glides over %s (%s)" % [q[0], l.global_position.snappedf(0.1)])

func gags() -> void:
	var s = main.stiffles; var game := root.get_node("Game"); var table = place_.made.get("Judges"); check(table != null and table.bench.size() == 3, "three judges on the needle"); if main.get("larry"): await put(main.larry, v(1, 1, 5))
	if table == null: return
	# down the chasm: marks for it, and back at the last tea fire
	await put(s, v(0.5, 8.9, -107.0), 40); for i in 80: s.forced = {"move": (Vector3(-5.6, 0, -104.4) - s.global_position).slide(Vector3.UP).limit_length(1.0)}; await physics_frame
	s.forced = {"move": Vector3.ZERO}; var fire: Vector3 = game.checkpoint_for(1); check(Vector2(fire.x + 7.6, fire.z + 104.4).length() < 1.0, "the tea fire on the south bank is his (%s)" % fire.snappedf(0.1)); var n: int = table.judged; s.global_position = v(5.4, 22.0, -121.6); s.velocity = Vector3.ZERO
	for i in 400: await physics_frame; if table.judged > n: break
	check(table.judged == n + 1, "whoever falls in is judged, once"); check(table.bench.all(func(c): return c.shown != ""), "with three cards up %s" % str(table.bench.map(func(c): return c.shown)))
	for i in 200: await physics_frame
	check(table.judged == n + 1 and s.is_on_floor() and Vector2(s.global_position.x + 5.6, s.global_position.z + 104.4).length() < 5.0, "and he's back at that fire (%s)" % s.global_position.snappedf(0.1))
	for i in 90: await physics_frame
	var slot: int = game.wallet_owner(s); var had: int = game.gold_for(slot); s.global_position = v(8.8, 16.5, -118.4); s.velocity = Vector3.ZERO; for i in 120: await physics_frame
	check(table.bench[0].shown == "10" and game.gold_for(slot) > had, "tens for whoever lands on the pillar (%s), and gold" % str(table.bench.map(func(c): return c.shown)))
	# the rat
	var rat = main.folk.by_name.get("The Stuck Rat"); check(rat != null and rat.stuck, "a rat with his tongue on the ice"); await put(s, v(2.4, 8.7, -80.6), 30)
	if rat:
		var ray := PhysicsRayQueryParameters3D.create(rat.global_position + Vector3(0.0, 0.66, 0.0), rat.ice + (rat.ice - rat.global_position - Vector3(0, 0.66, 0)).normalized() * 1.5, 1); var hit := space.intersect_ray(ray)
		check(not hit.is_empty() and hit.position.distance_to(rat.ice) < 0.25, "and it is on the ice (%s, the ice at %s)" % [rat.ice, hit.get("position")]); check(rat.global_position.distance_to(rat.home) < 0.6 and absf(floor_at(rat.global_position, 0.6, 1.4) - rat.global_position.y) < 0.4, "he's standing where he should %s" % rat.global_position.snappedf(0.1))
		rat.get_hit(Vector3.RIGHT, 4.0, s); check(not rat.stuck, "a shove and he's off")
		for i in 60 * 26: await physics_frame; if rat.stuck: break
		check(rat.stuck and rat.freed == 1, "and back on it before you've turned round (freed %d times, he's at %s, home is %s, %s, against %s)" % [rat.freed, rat.global_position.snappedf(0.1), rat.home.snappedf(0.1), "%s t %.1f clock %.1f extra %s power %s listening %s until %.1f" % [rat.state, rat._t, rat.clock, rat.extra, rat.power, rat.listening_to, rat.state_until], range(rat.get_slide_collision_count()).map(func(i): return rat.get_slide_collision(i).get_collider().name)])
	# the bell and its maker
	var bell = place_.made.get("Bell"); var boss = main.folk.by_name.get("The Bell Founder"); check(bell != null and boss != null, "a bell, and whoever cast it")
	if bell and boss:
		await put(s, bell.global_position + Vector3(1.6, 0.6, 1.2), 30); bell.tug(Vector3(3.2, 0, 0), s)
		for i in 90: await physics_frame; if boss.extra.has("asked"): break
		check(boss.extra.has("asked"), "he felt that in his teeth")

func rest() -> void:
	for q in [["IceCanyonApproachFire", Vector2(-4.2, -73.0)], ["ChasmBellTowerFire", Vector2(0.2, -122.3)], ["SouthBank", Vector2(-7.6, -104.4)], ["NorthBank", Vector2(5.4, -139.6)]]:
		var fires: Array = lv.campfires.filter(func(f): return is_instance_valid(f) and Vector2(f.global_position.x, f.global_position.z).distance_to(q[1]) < 1.6); check(fires.size() == 1 and fires[0].seat_pads.size() == 5, "a checkpoint with room for five: %s" % q[0])
	for n in ["Head Judge", "Second Judge", "Third Judge", "Lookout Chick", "The Bell Founder", "The Rope Seller", "The Stuck Rat", "The Tea Goat", "First Yak", "Second Yak"]:
		var who = main.folk.by_name.get(n); check(who != null, "%s lives here" % n)
		if who == null: continue
		var g := floor_at(who.global_position, 0.5, 1.6); check(absf(g - who.global_position.y) < 0.35, "%s has their feet on the ground at %s (%.2f)" % [n, who.global_position.snappedf(0.1), who.global_position.y - g])
	# every pot can be got at, stands on something, and is known to the save by its old name
	var pots := place_.find_children("*", "HoneyPot", true, false); check(pots.size() == place_.POTS.size(), "%d pots of honey" % pots.size())
	for p in pots: var g := floor_at(p.global_position, 0.4, 1.5); check(absf(g - p.global_position.y) < 0.4, "a pot on its feet at %s (%.2f)" % [p.global_position.snappedf(0.1), p.global_position.y - g])
	# prints: the snow's this land's own
	var lands := get_nodes_in_group("land_things"); check(lands.any(func(n): return place_.is_ancestor_of(n)), "its snow takes prints")
