extends SceneTree
## The Ralphs who live on the honey bog (scripts/world/frogs.gd), in the whole game: everybody's somewhere they can be, they fall in and
## come out again, they're rude (one at a time), they say bless you, the shop sells, and they rest when there's nobody to see them.
var main; var lv; var bog; var them; var FROGS; var space: PhysicsDirectSpaceState3D
var bad := 0; var done := 0

func _initialize() -> void: create_timer(900.0).timeout.connect(quit.bind(2)); run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok: bad += 1
	print(("ok   " if ok else "BAD  ") + what)

func floor_at(p: Vector3) -> float: var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 2.0, 1)); return h.position.y if not h.is_empty() else -INF
func put(who, at: Vector3) -> void: who.global_position = at; who.velocity = Vector3.ZERO; who.controlled = true; who.forced = {"move": Vector3.ZERO}

func run() -> void:
	FROGS = load("res://scripts/world/frogs.gd"); main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0); lv = main.level; bog = lv.valley.bog; bog.cold.set_physics_process(false); space = lv.get_world_3d().direct_space_state; them = bog.get_node_or_null("BogFrogs")
	check(them != null, "there are frogs"); if them == null: quit(1); return
	var s = main.stiffles; put(s, Vector3(-181.0, FROGS.TOP + 1.4, -100.5))
	for i in 400: await process_frame; if them._to_make.is_empty(): break
	for i in 60: await physics_frame
	var lite: bool = load("res://scripts/visual/how_fine.gd").lite; check(them.frogs.size() == (10 if lite else 29), "%d of them moved in" % them.frogs.size())
	check(not them.frogs.any(func(n): return n in main.folk.all) and main.folk.all.filter(func(n): return n.role == "frog").size() == 6, "and the six everybody knows are still the same six")
	var by := {}
	for n in them.frogs:
		by[n.char_name] = n; var off := PackedStringArray(); if not n.visible: off.append("can't be seen")
		for d in n.day:
			var at: Vector3 = d[2]
			if d[0] in ["float", "topple", "swim"] and FROGS.deep(at) < 0.33: off.append("%s where the honey's only %.2f deep" % [d[0], FROGS.deep(at)])
			if d[0] in ["perch", "fish"]: var in_: Vector3 = at - Vector3(sin(d[3]), 0, cos(d[3])) * 0.35; if absf(floor_at(in_) - at.y) > 0.12: off.append("sat %.2f off the boards" % (at.y - floor_at(in_)))
			if d[0] in ["stand", "sell", "tend", "hop"] and absf(floor_at(at) - at.y) > 0.16: off.append("%s %.2f off the floor" % [d[0], at.y - floor_at(at)])
			if d[0] in ["loll", "strum", "sling"] and not (at.y - floor_at(at) > -0.05 and at.y - floor_at(at) < 1.1): off.append("%s %.2f over the floor" % [d[0], at.y - floor_at(at)])
		if not n.anim.has_animation(n._pose_of()) and not n.doing() in ["stand", "sell", "tend", "hop", "leap", ""]: off.append("no pose for " + n.doing())
		check(off.is_empty(), "%s is all right where they are (%s) %s" % [n.char_name, n.doing(), "; ".join(off)])
	# Round and round: over backwards, up again
	var w = by["Whoopsie"]; var home_: Vector3 = w.day[0][2]; var seen := {}; var jump := 0.0; var last: Vector3 = w.global_position; w.step = 0; w.t = 7.5
	for i in 60 * 45:
		await physics_frame; seen[w.doing()] = true; jump = maxf(jump, w.global_position.distance_to(last)); last = w.global_position
		if seen.has("hop") and w.doing() == "stand": break
	check(w.fell >= 1 and seen.keys().size() == 6 and w.global_position.distance_to(home_) < 0.05, "Whoopsie goes in backwards, floats, swims round, climbs out and hops back (%s)" % ", ".join(seen.keys())); check(jump < 0.2, "and never jumps from one place to another (%.2f m in a frame at most)" % jump)
	# Rude, one at a time
	var c = by["Chuckles"]; var h = by["Hiccup"]; put(s, c.global_position - Vector3(sin(c.day[0][3]), 0, cos(c.day[0][3])) * 1.6 + Vector3.UP * 0.5); c.next_rude = 0.0; h.next_rude = 0.0; them._quiet = 0.0; var both := 0
	for i in 60 * 14: await physics_frame; if c.extra.get("flips", 0) + h.extra.get("flips", 0) == 1 and both == 0: both = i
	check(c.extra.get("flips", 0) == 1 and h.extra.get("flips", 0) == 1, "walk up to two of them, and you get the finger twice (%d, %d)" % [c.extra.get("flips", 0), h.extra.get("flips", 0)])
	# Butt one, and in they go; and back up
	var seat: Vector3 = c.day[0][2]; var fell: int = c.fell; c.get_hit(Vector3(sin(c.day[0][3]), 0, cos(c.day[0][3])), 0.9, s); var wet := false
	for i in 60 * 12: await physics_frame; wet = wet or c.doing() == "float"; if wet and c.detour.is_empty(): break
	check(c.fell == fell + 1 and wet and c.global_position.distance_to(seat) < 0.05, "butted off the boardwalk, into the honey, and a leap back up")
	var f = by["Moored Ralph"]; var was: Vector3 = f.global_position; f.get_hit(Vector3(0, 0, 1), 1.0, s); for i in 40: await physics_frame
	check(f.global_position.distance_to(was) > 0.5, "one who's floating gets shoved along (%.1f m)" % f.global_position.distance_to(was)); check(f.tie == null or f.tie.is_visible_in_tree(), "still tied up by the toe")
	# Bless you
	var laughs := 0; them.bless(bog.cold.LIP); for i in 60 * 4: await physics_frame      # (the third of them says it after 3.2 s)
	for n in them.frogs: if n.fell > 0 and n != w or n.speech.speaking(): laughs += 1
	check(laughs >= 3, "the cave sneezes: some are in the lake, some say bless you (%d)" % laughs)
	# The shop
	var shop = by["Mr. Sticky Fingers"]; put(s, them.spot("HoneyPotExchange", "customer") + Vector3.UP * 0.5); for i in 40: await physics_frame
	var sold: int = main.folk.sales; var G = root.get_node("Game"); G.set("gold", 50); if G.has_method("add_gold"): G.add_gold(20)
	for i in 6: s.last_interact_t = s.power_t; await physics_frame
	for i in 20: await physics_frame
	check(shop.extra.get("greeted", false) and main.folk.sales > sold, "Mr. Sticky Fingers has sold something (%d)" % (main.folk.sales - sold))
	# And nobody about
	put(s, Vector3(20, 3, -10)); for q in main.players: if q.cam: q.cam.global_position = Vector3(20, 6, -10)
	for p in main.folk.pets(): if p != s: put(p, Vector3(22, 3, -10))
	for i in 90: await physics_frame
	check(not them.awake and them.frogs.all(func(n): return not n.visible and n.process_mode == Node.PROCESS_MODE_DISABLED), "with nobody there to see it, they're all having a rest")
	print("BOG FROGS %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)
