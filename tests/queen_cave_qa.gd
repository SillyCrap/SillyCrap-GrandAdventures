extends SceneTree
## The Queen's cave in the whole game (docs/queen-cave.md): both of them walk every way in it, talk to the Queen from up on the turtle and not from below, wade in the honey and out again.
## godot --headless --path . --fixed-fps 60 --script tests/queen_cave_qa.gd -- part=in|round|rest      (no part: everything)
var main; var lv; var C: Vector3; var bad := 0; var good := 0; var heroes := []


func check(ok: bool, what: String) -> void:
	if ok: good += 1
	else: bad += 1
	print("  ok  " if ok else "  BAD ", what)


func _initialize() -> void: _run.call_deferred()


func frames(n: int) -> void:
	for i in n: await physics_frame


func put(who, at: Vector3) -> void: who.global_position = at; who.velocity = Vector3.ZERO; who.forced = {"move": Vector3.ZERO}


## The two of them along a way, one behind the other, walking: true if both get to the end without a jump, a jolt or getting stuck.
func walk(line: Array, what: String, pace := 0.8) -> void:
	var at := [0, 0]; var was := [heroes[0].global_position, heroes[1].global_position]; var least := [INF, INF]; var since := [0, 0]; var stuck := ""
	put(heroes[0], line[0] + Vector3.UP * 0.12); await frames(28); put(heroes[1], line[0] + Vector3.UP * 0.12); await frames(4); was = [heroes[0].global_position, heroes[1].global_position]
	for i in 60 * 60:
		var done := 0
		for k in 2:
			var who = heroes[k]; var pos: Vector3 = who.global_position
			if at[k] >= line.size() - 1: who.forced = {"move": Vector3.ZERO}; done += 1; continue
			if i > 0 and pos.distance_to(was[k]) > 0.6: stuck += " %s jolted at %s" % [who.name, pos - C]; at[k] = 99; continue
			was[k] = pos; var goal: Vector3 = line[at[k] + 1]; var way := (goal - pos) * Vector3(1, 0, 1)
			if way.length() < 0.6:
				if absf(goal.y - pos.y) > 1.1: stuck += " %s went under or over %s (%.1f)" % [who.name, goal - C, pos.y - goal.y]; at[k] = 99; continue
				at[k] += 1; least[k] = INF; since[k] = i; continue
			if way.length() < least[k] - 0.03: least[k] = way.length(); since[k] = i
			if i - since[k] > 110: stuck += " %s stuck at %s going to %s, against %s" % [who.name, pos - C, goal - C, range(who.get_slide_collision_count()).map(func(q): var o = who.get_slide_collision(q).get_collider(); return "%s/%s" % [o.get_parent().name, o.name] if o else "?")]; at[k] = 99; continue
			who.forced = {"move": way.normalized() * pace}
		if done == 2: break
		await physics_frame
	check(stuck == "", what + stuck)


func _run() -> void:
	var part := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	while not main.is_processing() or main.level == null: await process_frame
	main.start(0); main.join(2, 0); await frames(20); lv = main.level; C = lv.valley.CAVE; heroes = [main.player(1).pet, main.player(2).pet]
	var cave = lv.valley.cave_chamber; var ways: Dictionary = cave.spots.get_meta("ways"); var rel := func(line) -> Array: return Array(line).map(func(p): return C + p)
	var passage = load("res://scripts/bee_cave_passage.gd"); var hall = load("res://scripts/world/queen_cave.gd"); var down: Array = Array(passage.ROUTE)
	var up: Array = [C + Vector3(0.6, 9.1, 20.6), C + Vector3(1.2, 9.0, 17.0), C + Vector3(1.2, 7.6, 8.7), C + Vector3(1.2, 7.9, -1.9), C + Vector3(0.0, hall.belly(0.0, -4.6), -4.6)]
	var talk: Vector3 = C + Vector3(-1.2, hall.belly(-1.2, -5.2), -5.2)
	if part in ["", "in", "talk"]:
		if part != "talk": await walk(down + up, "in from the bog, down the whole way, and over the long bridge on to the turtle")
		if part != "talk": check(lv.valley.visits >= 1, "somebody noticed you came in")
		put(heroes[1], C + Vector3(-24, 1, 0)); put(heroes[0], C + Vector3(-24, 1, 4)); await frames(20); heroes[0].forced = {"interact": true}; await frames(12)
		check(main.quests.queen_turns == 0, "you can't talk to the Queen from down by the honey"); heroes[0].forced = {}; await frames(4)
		put(heroes[0], talk + Vector3.UP * 0.1); await frames(25); var qb = main.folk.by_name["Queen Bee"]
		check(qb.home.distance_to(lv.valley.nest) < 0.5 and qb.global_position.y - C.y > hall.belly(hall.COURT.SEAT.x, hall.COURT.SEAT.y), "she's at home, over her seat")
		check(lv.valley.queen_prompt.visible, "\"Talk to the Queen\" shows when you're near her (she's %s from you)" % (qb.global_position - heroes[0].global_position).snappedf(0.01)); heroes[0].forced = {"interact": true}; await frames(20)
		check(main.quests.queen_turns == 1 and "bear" in qb.speech.text.to_lower(), "she tells you about the bear"); heroes[0].forced = {}; await frames(42); heroes[0].forced = {"interact": true}; await frames(20)
		check(main.quests.queen_turns == 2 and "map" in qb.speech.text.to_lower(), "and then about the map"); heroes[0].forced = {}
	if part in ["", "round"]:
		var back := up.duplicate(); back.reverse(); await walk(back + rel.call(ways.overlook_west), "back over the bridge and down the west side to the rolling floor")
		await walk(rel.call(ways.gate_west), "up the north-west side to the sealed gate")
		await walk([up[-1], C + Vector3(-3.0, hall.belly(-3.0, -3.2), -3.2), C + Vector3(-5.2, hall.belly(-5.2, -4.6), -4.6), C + Vector3(-6.0, hall.belly(-6.0, -6.4), -6.4), C + Vector3(-6.1, 8.1, -8.9), C + Vector3(-5.1, 8.1, -10.2), C + Vector3(-5.3, 8.1, -11.4), C + Vector3(-6.9, 7.6, -17.6), C + Vector3(-8.3, 8.4, -23.6), C + Vector3(-9.6, 8.4, -25.6)], "across the quilt, round behind the throne and over the short bridge to the gate")
		var fire: Array = rel.call(ways.beach); await walk(fire, "along the honey's west shore")
		await walk(rel.call(ways.pantry.slice(0, -1)), "round the east side, past the pantry")
	if part in ["", "rest"]:
		var specials = load("res://scripts/specials.gd"); put(heroes[0], C + Vector3(-22, 0.6, 5)); put(heroes[1], C + Vector3(-23, 0.6, 2)); await frames(20); var dry := float(specials.effect(heroes[0])[0])
		put(heroes[0], C + Vector3(-9.0, -0.6, 9.0)); await frames(12); var wet := float(specials.effect(heroes[0])[0]); check(dry > 0.97 and wet < 0.62, "honey slows you, the shore doesn't (%.2f, %.2f)" % [dry, wet])
		await walk([heroes[0].global_position, C + Vector3(-12.4, 0, 9.5), C + Vector3(-15.5, 0.3, 8.9), C + Vector3(-18.5, 0.4, 7.4), C + Vector3(-22, 0.5, 5)], "and you can wade out of it")
		var fires: Array = lv.campfires.filter(func(f): return f.get_meta("checkpoint_site", "") == "bee_cave_interior"); check(fires.size() == 1 and fires[0].seat_pads.size() == 5, "a checkpoint on the shore, with room for five")
		put(heroes[0], C + Vector3(-24, 1, 0)); await frames(110); check(not main.players[0].cam.flakes.emitting, "it doesn't snow in here")
		check(main.sun.light_cull_mask & (1 << (lv.valley.CAVE_LAYER - 1)) == 0, "and the sun doesn't shine through the rock")
		var wind = root.get_node("/root/Wind"); check(wind.shelter_at(C + Vector3(-30, 1, -3)) > 0.85 and wind.shelter_at(C + Vector3(36, 9, 0)) > 0.85 and wind.shelter_at(passage.ROUTE[0] + Vector3(0, 0.5, 5)) < 0.1, "sheltered to its edges, and not outside")
		var body: StaticBody3D = cave.find_child("TurtleStandingSurface", true, false); var stood := body.global_transform; var sleeps = lv.valley.turtle.find_child("SleepingTurtleMotion", true, false); var then: float = sleeps.clock
		# the cloth: it hangs where it was hung, stays off the floor of the lake, and gives when somebody walks into it
		var silks: Array = cave.find_child("LiveSilks", true, false).get_children().filter(func(q): return q.has_method("points")); check(silks.size() == 3, "a throw and two drapes, all three real cloth"); put(heroes[0], talk + Vector3.UP * 0.1); put(heroes[1], C + Vector3(-23, 0.6, 2)); await frames(200)
		var hung := func(c) -> Array: return Array(c.points())
		for c in silks:
			var at: Array = hung.call(c); var far := 0.0; var low := INF; for q: Vector3 in at: far = maxf(far, q.distance_to(lv.valley.nest)); low = minf(low, q.y - C.y - hall.belly(q.x - C.x, q.z - C.z))
			check(c.cloth != null and c.cloth.visible and far < 5.5 and low > -0.12 and is_finite(far), "%s is where it was hung (%.1f m off at most) and lies on the quilt, not in it (%.2f m)" % [c.name, far, low])
		var seat := Transform3D(Basis(Vector3.UP, hall.COURT.FACES), C + Vector3(hall.COURT.SEAT.x, 0, hall.COURT.SEAT.y)); var line: Array = [seat * Vector3(3.6, 0, -1.4), seat * Vector3(2.8, 0, 0.9)]; for k in 2: line[k].y = C.y + hall.belly(line[k].x - C.x, line[k].z - C.z) + 0.05
		var calm: Array = hung.call(silks[0]); put(heroes[0], line[0]); await frames(20); var gave := 0.0
		for i in 80:
			heroes[0].forced = {"move": ((line[1] - line[0]) * Vector3(1, 0, 1)).normalized() * 0.8}; await physics_frame
			if i % 5 == 0: var now: Array = hung.call(silks[0]); for k in now.size(): gave = maxf(gave, now[k].distance_to(calm[k]))
		heroes[0].forced = {"move": Vector3.ZERO}; var low := INF; for q: Vector3 in hung.call(silks[0]): low = minf(low, q.y - C.y - hall.belly(q.x - C.x, q.z - C.z))
		check(gave > 0.12 and gave < 1.5 and low > -0.12, "walk over the throw and it rucks up under your feet (%.2f m), and stays on top of the quilt (%.2f m)" % [gave, low])
		check(sleeps.clock > then + 1.0 and body.global_transform.is_equal_approx(stood), "the turtle breathes in his sleep, and where you stand on him keeps still")
		var gate = cave.get_node("GrandBeeLatisGate"); check(gate.global_position.distance_to(load("res://scripts/bee_latis_path.gd").ORIGIN) < 0.05, "the sealed gate's at the start of its road")
		var shelves: Dictionary = cave.made; check(shelves.raided.visible and not shelves.restocked.visible, "the bear's been at the pantry")
		main.story.beaten = true; await frames(150); check(shelves.restocked.visible and not shelves.raided.visible, "and once he's been fed, the shelves fill up again"); main.story.beaten = false
	print("QUEEN CAVE ", "good ", good, " bad ", bad); quit(1 if bad else 0)
