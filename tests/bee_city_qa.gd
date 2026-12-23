extends SceneTree
## The city of Bee-lantis by itself (no game round it), a part at a time so that they can run side by side: -- part=place | walk | bells | bees | honey
## place  what's there and that it's all of the new kind; nobody in it from the mine; one Queen, and she's not here
## walk   a goat and a llama each up one side to the palace and down the other, and out along the bridges to the far islands
## bells  they hang still till something moves them, ring because the clapper meets the bronze, louder the harder, and three make the tune
## honey  a fall parts round whoever's under it, a stream takes you along, a fountain lands on your head, stretches after you, and lets go
## bees   lines that don't fly through houses; a bee that's run into goes head over heels and is back at work after; one sits on the head of whoever stands still
const FOLK := "res://scripts/world/bee_folk.gd"
var city: Node3D; var bad := 0; var world: Node3D

func _initialize() -> void: _run.call_deferred()
func ok(good: bool, what: String) -> void:
	if not good: bad += 1
	print(("ok   " if good else "BAD  ") + what)


func pet(who: String, at: Vector3) -> Node3D:
	var p = load("res://scripts/pet.gd").new(); p.setup(who, "p1_"); world.add_child(p); p.controlled = true; p.forced = {"move": Vector3.ZERO}; p.global_position = city.to_global(at); p.set_meta(&"bee_lantis_came_in", true); return p


func _run() -> void:
	var part := "place"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	world = Node3D.new(); root.add_child(world); current_scene = world; city = load("res://scripts/bee_latis_arrival.gd").new(); city.name = "GrandBeeLatis"; world.add_child(city)
	for k in 4: await physics_frame
	await call("_" + part); print("BEE CITY QA %s: %s" % [part, "PASS" if bad == 0 else "%d BAD" % bad]); quit(1 if bad else 0)


# ------------------------------------------------------------------

func _place() -> void:
	var town := city.get_node("BeeCity"); var plan: Dictionary = load("res://scripts/world/bee_city.gd").plan(); var space := city.get_world_3d().direct_space_state
	for name in ["CityGate", "Palace", "PalaceTower", "HiveWest", "HiveEast", "CombWest", "CombEast", "WindHive", "HoneyShop", "Teahouse", "FarWestPagoda", "FarEastPagoda", "BackPagoda", "SidePagoda", "WestBellCourt", "EastBellCourt", "Lookout", "ArrivalSpan", "FarWestBridge", "FarEastBridge", "BeeFolk"]: ok(town.has_node(name), name + " stands")
	ok(town.find_children("Basin*", "Node3D", false, false).size() == 3 and town.find_children("HoneyStream*", "Node3D", false, false).size() == 2, "three basins of honey, two streams over the rim")
	for q in [[Vector2(2.44, -44.0), 0], [Vector2(-9.0, -47.6), 0], [Vector2(5.0, -60.0), 1], [Vector2(-5.0, -60.0), 1], [Vector2(5.4, -73.0), 2], [Vector2(-5.4, -73.0), 2]]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(city.to_global(Vector3(q[0].x, 9.0, q[0].y)), city.to_global(Vector3(q[0].x, -12.0, q[0].y)))); var y: float = city.to_local(hit.position).y if hit else -99.0
		ok(absf(y - plan.levels[q[1]]) < 0.16, "floor %d at %s: %.2f" % [q[1], q[0], y])
	var names := []
	for n in city.find_children("*", "", true, false): var s: Script = n.get_script(); if s: names.append(s.resource_path)
	ok(not names.any(func(p): return p.contains("mine_bee")), "no stinky bees out of the mine"); ok(not names.any(func(p): return p.ends_with("npc.gd")), "and no second Queen")
	for n: GeometryInstance3D in city.find_children("*", "GeometryInstance3D", true, false): if n.layers != 1 << 19 and n.layers != 1 << 9: ok(false, "to be seen from outside: %s" % n.get_path())
	var folk := town.get_node("BeeFolk"); ok(folk.bees.size() >= 30, "%d bees at work" % folk.bees.size()); ok(folk.get_node("Traffic").multimesh.instance_count >= 80, "%d in the air" % folk.get_node("Traffic").multimesh.instance_count)


# ------------------------------------------------------------------

func _walk() -> void:
	var span: Array = load("res://scripts/grand_bee_latis_arrival.gd").ROUTE; var in_: Array = span.slice(0).map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z)); in_.append(Vector2(2.44, -44.0)); var ways := []
	for e in [1.0, -1.0]:
		var up := [Vector2(3.6 * e, -44.5), Vector2(5.55 * e, -46.45), Vector2(7.1 * e, -48.2), Vector2(7.0 * e, -51.0), Vector2(7.0 * e, -59.4), Vector2(7.0 * e, -62.6), Vector2(7.0 * e, -71.2), Vector2(4.93 * e, -75.6)]; var down := [Vector2(-7.0 * e, -59.4), Vector2(-7.0 * e, -51.0), Vector2(-7.1 * e, -48.2)]
		ways.append(["palace " + ("east" if e > 0 else "west"), up + [Vector2(4.4 * e, -73.4), Vector2(7.0 * e, -70.4), Vector2(7.0 * e, -62.6), Vector2(6.4 * e, -59.8), Vector2(3.7 * e, -59.5), Vector2(3.6 * e, -56.35), Vector2(-3.6 * e, -56.35), Vector2(-3.7 * e, -59.5), Vector2(-6.4 * e, -59.8), Vector2(-7.0 * e, -62.6), Vector2(-7.0 * e, -70.4), Vector2(-7.0 * e, -62.6)] + down])
		ways.append(["far island " + ("east" if e > 0 else "west"), [Vector2(3.6 * e, -44.5), Vector2(5.55 * e, -46.45), Vector2(7.1 * e, -48.2), Vector2(15.6 * e, -49.0), Vector2(17.0 * e, -53.0), Vector2(19.6 * e, -59.0), Vector2(22.2 * e, -65.0), Vector2(23.6 * e, -68.0), Vector2(38.0 * e, (-77.0 if e < 0 else -79.0)), Vector2(23.6 * e, -68.0), Vector2(22.2 * e, -65.0)]])
	var walkers := []
	for w in ways: for who in ["stiffles", "larry"]: var way: Array = w[1]; var from := Vector2(way[0].x, way[0].y + (0.0 if who == "stiffles" else 1.6)); var p := pet(who, Vector3(from.x, -5.4, from.y)); p.set_collision_mask_value(2, false); walkers.append({"p": p, "name": who + ", " + w[0], "way": way, "i": 0, "stuck": 0.0, "best": INF, "low": 0.0})
	# (each of them has the place to itself: this is about the ways, not about who gives way)
	for a in walkers: for b in walkers: if a.p != b.p: a.p.add_collision_exception_with(b.p)
	for t in 60 * 100:
		await physics_frame; var busy := 0
		for w in walkers:
			if w.i >= w.way.size(): w.p.forced = {"move": Vector3.ZERO}; continue
			busy += 1; var at := city.to_local(w.p.global_position); var to: Vector2 = w.way[w.i]; var off := to - Vector2(at.x, at.z); var d := off.length(); w.low = minf(w.low, at.y)
			if d < 0.55: w.i += 1; w.best = INF; w.stuck = 0.0; continue
			if d < w.best - 0.05: w.best = d; w.stuck = 0.0
			else: w.stuck += 1.0 / 60.0
			if w.stuck > 4.0: ok(false, "%s stuck at %s on the way to %s (%d)" % [w.name, at, to, w.i]); w.i = 999; continue
			w.p.forced = {"move": city.global_basis * Vector3(off.x, 0, off.y).normalized() * minf(1.0, 0.45 + d * 0.3)}
		if busy == 0: break
	for w in walkers: ok(w.i == w.way.size() and w.low > -8.0, "%s: %d of %d, never lower than %.1f" % [w.name, mini(w.i, w.way.size()), w.way.size(), w.low])


# ------------------------------------------------------------------

func _bells() -> void:
	var bells: Array = city.bells; ok(bells.size() == 3, "three bells"); var rung := [[], [], []]
	for i in 3: bells[i].rung.connect(func(hard, _by): rung[i].append(hard))
	var stander := pet("larry", Vector3(12, -5.4, -44.0)); for k in 60: await physics_frame
	ok(rung == [[], [], []], "quiet while nobody's near")
	bells[1].tug(Vector3(0.25, 0, 0)); for k in 180: await physics_frame
	ok(rung[1].is_empty() and bells[1].fast.length() < 1.0, "a nudge swings it (%.2f) without a sound" % bells[1].lean.length())
	bells[1].tug(Vector3(1.4, 0, 0)); for k in 240: await physics_frame
	var soft: float = rung[1].max() if rung[1] else 0.0; ok(rung[1].size() >= 1, "a push rings it, %d times, %.2f" % [rung[1].size(), soft])
	bells[2].tug(Vector3(2.8, 0, 0)); var far := 0.0; var gap := 0.0
	for k in 240: await physics_frame; far = maxf(far, bells[2].lean.length()); gap = maxf(gap, (bells[2].swing - bells[2].lean).length())
	var loud: float = rung[2].max() if rung[2] else 0.0; ok(loud > soft + 0.1, "harder is louder: %.2f" % loud); ok(far < 0.87 and gap < 0.26, "it never swings out of its house (%.2f), nor the clapper out through the side (%.3f)" % [far, gap])
	ok(city.notes == 0, "nobody's been given credit for those")
	for k in 60 * 9: await physics_frame
	ok(bells[2].lean.length() < 0.12, "and it comes to rest again (%.3f)" % bells[2].lean.length()); rung[0].clear()
	# a goat butts the one in the square
	var goat := pet("stiffles", Vector3(0.0, -5.5, -42.6)); goat.rotation.y = 0.0
	for k in 40: await physics_frame
	for k in 150: goat.forced = {"move": city.global_basis * Vector3(0, 0, -1), "action": k % 40 == 30}; await physics_frame
	ok(rung[0].size() > 0, "the goat rings the big one: %d times, %.2f" % [rung[0].size(), rung[0].max() if rung[0] else 0.0]); ok(city.notes == 1, "that counts for its note"); var at := city.to_local(goat.global_position); ok(at.y > -7.0, "and he hasn't gone through the floor %s" % at)
	for i in [1, 2]: goat.forced = {"move": Vector3.ZERO}; goat.global_position = bells[i].to_global(Vector3(0, 0.4, 1.7)); goat.velocity = Vector3.ZERO; for k in 200: await physics_frame
	ok(city.notes == 7, "all three: %d" % city.notes); stander.queue_free()


# ------------------------------------------------------------------

func _bees() -> void:
	var folk := city.get_node("BeeCity/BeeFolk"); var F = load(FOLK); var r := RandomNumberGenerator.new(); r.seed = 23; var lanes: Array = F.lanes(F.LANES, r); ok(lanes.size() == F.LANES, "%d ways through the air" % lanes.size())
	var space := city.get_world_3d().direct_space_state; var through := 0; var steps := 0
	for q in lanes:
		var last := Vector3.INF
		for k in 25:
			var t := 0.12 + 0.76 * k / 24.0; var p: Vector3 = (q[0] as Vector3).lerp(q[1], t); p.y += q[2] * pow(sin(PI * t), 0.8)
			if last != Vector3.INF: steps += 1; through += int(not space.intersect_ray(PhysicsRayQueryParameters3D.create(city.to_global(last), city.to_global(p))).is_empty())
			last = p
	ok(through <= steps * 0.03, "%d of %d stretches go through something" % [through, steps])
	var inside := 0
	for b in folk.bees: var ball := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = 0.16; ball.shape = s; ball.transform.origin = city.to_global(b.home); if not space.intersect_shape(ball, 1).is_empty(): inside += 1; print("     in the wall: ", b.job, " ", b.home)
	ok(inside == 0, "nobody works inside a wall (%d)" % inside)
	var goat := pet("stiffles", Vector3(-6.0, -5.4, -45.0)); for k in 30: await physics_frame
	var bee = folk.bees.filter(func(b): return b.job == "chat")[0]; bee.with_ = null; bee.bored = 99.0; goat.global_position = city.to_global(Vector3(bee.at.x + 2.2, -5.4, bee.at.z)); var most := 0.0
	for k in 60: goat.forced = {"move": (city.to_global(bee.at) - goat.global_position) * Vector3(1, 0, 1) * 4.0, "sprint": true}; await process_frame; most = maxf(most, absf(bee.roll)); if bee.dizzy > 0.0: goat.forced = {"move": Vector3.ZERO}
	ok(most > 1.0, "run into, it goes head over heels (%.1f rad)" % most); goat.global_position = city.to_global(Vector3(8.0, -5.4, -44.4)); goat.velocity = Vector3.ZERO; goat.forced = {"move": Vector3.ZERO}
	for k in 60 * 5: await process_frame
	ok(bee.at.distance_to(bee.home) < 0.6 and absf(bee.roll) < 0.2, "and is back at work after (%.2f m off)" % bee.at.distance_to(bee.home)); var sat := false; var follows := 0
	goat.global_position = city.to_global(Vector3(-2.9, -5.4, -47.2)); for b in folk.bees: b.bored = 0.0
	for k in 60 * 14: await process_frame; follows = maxi(follows, folk._tagging(goat)); sat = folk._sitting(goat) != null; if sat and k > 240: break
	var lights := func() -> int: return goat.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.layers & (1 << 19) and g.layers & 1).size()
	ok(lights.call() > 0, "the city's light is on him")
	ok(follows in [1, 2, 3], "%d of them tag along" % follows); ok(sat, "stand still, and one sits on your head")
	var on = folk._sitting(goat); if on: for k in 100: await process_frame
	if on: ok(on.at.distance_to(city.to_local(goat.global_position) + Vector3.UP * (goat.body_h + 0.1)) < 0.35, "right on top (%.2f)" % on.at.distance_to(city.to_local(goat.global_position) + Vector3.UP * (goat.body_h + 0.1)))
	for k in 60: goat.forced = {"move": Vector3(1, 0, 0)}; await process_frame
	ok(folk._sitting(goat) == null, "and it's off when you go")
	goat.frozen = true; goat.global_position = city.to_global(Vector3(0, 90, 60)); for k in 5: await process_frame
	ok(lights.call() == 0, "outside, it isn't on him any more")


# ------------------------------------------------------------------

func _honey() -> void:
	var town := city.get_node("BeeCity"); var ways: Node3D = town.get_node("HoneyWays"); var L = load("res://scripts/liquid/liquid.gd"); var taps := town.get_children().filter(func(n): return String(n.name).begins_with("HoneyTap"))
	ok(taps.size() == 4 and ways.falls.size() == 2, "%d fountains, %d falls" % [taps.size(), ways.falls.size()])
	# under the fall into the middle basin
	var foot: Vector3 = ways.falls[0][1]; var goat := pet("stiffles", foot + Vector3(0, 0.6, 0.1)); for k in 50: await physics_frame
	var paint: ShaderMaterial = ways.falls[0][0]; var on: Array = paint.get_shader_parameter(&"shoulders"); ok(paint.get_shader_parameter(&"under") == 1, "the fall knows there's somebody under it")
	ok(absf(on[0].y - goat.global_position.y - goat.body_h) < 0.05, "and how tall he is"); ok(L.one()._runs.has(goat), "it's all over him"); ok(not L.under(goat.global_position).is_empty(), "he's standing in the basin")
	goat.global_position = city.to_global(Vector3(0, -5.4, -44.0)); goat.velocity = Vector3.ZERO; for k in 10: await physics_frame
	ok(paint.get_shader_parameter(&"under") == 0, "and closes up again when he's gone")
	# in the east stream, doing nothing
	goat.global_position = city.to_global(Vector3(2.3, -5.7, -48.9)); goat.velocity = Vector3.ZERO; for k in 25: await physics_frame
	var was := city.to_local(goat.global_position); var in_: Array = L.under(goat.global_position); ok(not in_.is_empty() and in_[0] == "honey", "the stream's honey: %s" % [in_]); for k in 90: await physics_frame
	var at := city.to_local(goat.global_position); ok(at.z > was.z + 0.5, "it takes him along: %s to %s" % [was.snapped(Vector3.ONE * 0.01), at.snapped(Vector3.ONE * 0.01)])
	# he can walk out of it, any time
	for k in 120: goat.forced = {"move": city.global_basis * Vector3(-0.58, 0, 0.81), "jump": k == 5}; await physics_frame
	at = city.to_local(goat.global_position); ok(ways.along(at) == Vector2.ZERO and at.y > -6.2, "and he can get out: %s" % at.snapped(Vector3.ONE * 0.01)); goat.forced = {"move": Vector3.ZERO}
	# a fountain, on somebody's head
	for who in ["stiffles", "larry"]:
		var tap: Node3D = taps[0 if who == "stiffles" else 3]; var rope: Node3D = tap.get_node("HoneyPour"); var p := goat if who == "stiffles" else pet(who, Vector3(0, -5.4, -44.0)); p.global_position = tap.to_global(Vector3(0, 0.3, 0.25)); p.velocity = Vector3.ZERO; p.rotation.y = tap.global_rotation.y; var hit := false; var low := 0.0
		for k in 60: await physics_frame; hit = hit or rope.on == p; low = maxf(low, rope.fall - rope.ends)
		ok(hit and low > 0.5, "%s has it on the head, %.2f m up" % [who, low]); ok(L.one()._runs.has(p), "and running off"); var far := 0.0; var gone := -1
		for k in 150:
			p.forced = {"move": tap.global_basis * Vector3(0, 0, 1)}; await physics_frame; far = maxf(far, rope.lean.length()); if rope.on == null and rope.ends >= rope.fall and gone < 0: gone = k
		ok(far > 0.2 and far < 1.2, "it stretches after %s, %.2f m" % [who, far]); ok(gone > 0, "and lets go, and falls the rest of the way (%d frames)" % gone); at = tap.to_local(p.global_position); ok(at.z > 1.3, "%s climbs out of the pan: %s" % [who, at.snapped(Vector3.ONE * 0.01)]); p.forced = {"move": Vector3.ZERO}
		p.global_position = city.to_global(Vector3(3.4, -5.4, -43.6 if who == "stiffles" else -45.0)); p.velocity = Vector3.ZERO
