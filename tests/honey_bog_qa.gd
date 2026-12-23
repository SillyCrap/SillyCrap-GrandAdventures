extends SceneTree
## The honey bog in the whole game (docs/WORLD_ROUTE.md, stop 2): every walk, road and swim dock used by a real character, no hole or
## step along the edge where the new land's set into the old, the lake's sticky, and there's a checkpoint. -- part=ways|edge|rest
var LAND; var TOWN; var BOG; var CAVE      # (loaded once the game is there: they lean on its autoloads)
var main; var lv; var space: PhysicsDirectSpaceState3D
var bad := 0; var done := 0

func _initialize() -> void: create_timer(900.0).timeout.connect(quit.bind(2)); run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok: bad += 1
	print(("ok   " if ok else "BAD  ") + what)

func floor_at(p: Vector3, up := 1.0, down := 3.0) -> float:
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.DOWN * down, 1)); return h.position.y if not h.is_empty() else -INF

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/bog_land.gd"); TOWN = load("res://scripts/world/bog_town.gd"); BOG = load("res://scripts/honey_bog.gd"); CAVE = load("res://scripts/bee_cave_passage.gd")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; space = lv.get_world_3d().direct_space_state
	if part in ["all", "ways"]: await ways()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	print("HONEY BOG %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

## Walks [who] along [way]. "" if they got there, or where they stuck.
func walk(who, way: Array) -> String:
	who.global_position = way[0] + Vector3.UP * 0.4; who.velocity = Vector3.ZERO; who.controlled = true
	for i in 12: await physics_frame
	var stuck := 0; var best := INF; var k := 1
	for i in 60 * 90:
		if k >= way.size(): who.forced = {"move": Vector3.ZERO}; return ""
		var to: Vector3 = way[k] - who.global_position; var d := Vector2(to.x, to.z).length()
		if d < 0.55:
			k += 1; best = INF; stuck = 0; continue
		if d < best - 0.03: best = d; stuck = 0
		elif range(who.get_slide_collision_count()).any(func(c): return who.get_slide_collision(c).get_collider() is CharacterBody3D): stuck = mini(stuck, 40)      # (somebody's in the way: they'll move on)
		else: stuck += 1
		if stuck > 100: who.forced = {"move": Vector3.ZERO}; return "stuck at %s on the way to %s" % [who.global_position.snappedf(0.1), way[k].snappedf(0.1)]
		if who.global_position.y < LAND.HONEY - 0.5: return "in the honey at %s" % who.global_position.snappedf(0.1)
		who.forced = {"move": Vector3(to.x, 0, to.z).normalized() * 0.8}; await physics_frame
	return "too slow"

func ways() -> void:
	var s = main.stiffles
	if main.get("larry"): main.larry.global_position = Vector3(0, 1, 6)
	for name in TOWN.WALKS:
		var way: Array = TOWN.way(name, 1.5); var out: String = await walk(s, way); check(out == "", "%s, there %s" % [name, out]); way.reverse(); out = await walk(s, way); check(out == "", "%s, and back %s" % [name, out])
	for r in [["the dry way", LAND.EAST], ["the village street", LAND.LANE]]:
		var way := []; for i in r[1].size() - 1: for t in 4: var p: Vector2 = r[1][i].lerp(r[1][i + 1], t / 4.0); way.append(Vector3(p.x, LAND.ground_y(p.x, p.y), p.y))
		var out: String = await walk(s, way); check(out == "", "%s, there %s" % [r[0], out]); way.reverse(); out = await walk(s, way); check(out == "", "%s, and back %s" % [r[0], out])
	for way in BOG.DRY_TRAILS:
		var line := []; for p: Vector3 in way: line.append(Vector3(p.x, lv.drawn_ground_y(p.x, p.z), p.z))
		var out: String = await walk(s, line); check(out == "", "in from outside at %s %s" % [line[0].snappedf(1.0), out]); line.reverse(); out = await walk(s, line); check(out == "", "and out again %s" % out)
	for h in TOWN.HUTS:                                                    # up to every door
		var hut: Node3D = lv.valley.bog.made[h[0]]; var door: Vector3 = hut.to_global(hut.get_meta("sockets").door); var out_: Vector3 = hut.global_basis.z; var from := door + out_ * 2.2; from.y = floor_at(from, 2.0) + 0.1
		var out: String = await walk(s, [from, door - out_ * 0.9]); check(out == "", "in at %s's door %s" % [h[0], out])
	for d in TOWN.DOCKS:                                                   # out of the honey
		var dock: Node3D = lv.valley.bog.made[d[0]]; var so: Dictionary = dock.get_meta("sockets"); var top: Vector3 = dock.to_global(Vector3(0, 0, -0.6)); var slip: Vector3 = dock.to_global(so.slip) if so.has("slip") else dock.global_position
		slip.y = LAND.HONEY - 0.3; var goal: Vector3 = dock.to_global(so.flop) if so.has("flop") else top; goal.y = LAND.HONEY + 1.2; var out := await swim_up(s, slip, goal); check(out == "", "up out of the honey at %s %s" % [d[0], out])

func swim_up(who, from: Vector3, to: Vector3) -> String:
	who.global_position = from + Vector3.UP * 0.3; who.velocity = Vector3.ZERO
	for i in 60 * 14:
		var v: Vector3 = to - who.global_position
		if Vector2(v.x, v.z).length() < 0.9 and who.global_position.y > LAND.HONEY + 0.3: who.forced = {"move": Vector3.ZERO}; return ""
		who.forced = {"move": Vector3(v.x, 0, v.z).normalized(), "jump": i % 100 == 60}; await physics_frame
	who.forced = {"move": Vector3.ZERO}; return "got no further than %s (from %s to %s)" % [who.global_position.snappedf(0.1), from.snappedf(0.1), to.snappedf(0.1)]

## All the way round where the new land meets the old: something to stand on everywhere, and where one takes over from the other they're level.
func edge() -> void:
	var holes := 0; var steps := 0; var seams := 0; var worst := 0.0; var where := Vector3.ZERO; var b: Rect2 = LAND.BOX
	for side in 4:
		var long := b.size.y if side < 2 else b.size.x
		for i in int(long / 0.7):
			var prev := {}
			for k in 26:
				var o := 4.0 - k * 0.15; var t := 0.7 * i; var p := Vector2(b.position.x + o, b.position.y + t) if side == 0 else Vector2(b.end.x - o, b.position.y + t) if side == 1 else Vector2(b.position.x + t, b.position.y + o) if side == 2 else Vector2(b.position.x + t, b.end.y - o)
				var near: float = lv.terrain.ground_y(p.x, p.y)
				if near > -29.0 or absf(p.x + 181.0) < 6.0 and p.y < -132.0 or p.x < -196.0 and p.y > -56.0: prev = {}; continue      # (up the cliffs nobody walks; the cave has its own floor; the hidden corner's stump_wood_qa's)
				var skip: Array[RID] = []; var hit := {}
				for tries in 6:                                                    # (through whatever's standing there, down to the ground)
					var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, near + 3.0, p.y), Vector3(p.x, near - 4.0, p.y), 1); ray.exclude = skip; hit = space.intersect_ray(ray)
					if hit.is_empty() or hit.collider.is_in_group("land") or lv.terrain.is_ancestor_of(hit.collider): break
					skip.append(hit.rid)
				if hit.is_empty():
					holes += 1; print("  hole at ", p.snappedf(0.1))
				elif not prev.is_empty() and prev.collider != hit.collider:
					seams += 1
					var up := absf(hit.position.y - prev.position.y); if up > 0.35: steps += 1
					if up > worst: worst = up; where = hit.position
				prev = hit
	check(seams > 100, "went over the join often enough to say (%d)" % seams)
	check(holes == 0, "no hole round the edge (%d)" % holes); check(steps == 0, "no step where the old land takes over (%d, the worst %.2f m at %s)" % [steps, worst, where.snappedf(0.1)])

func rest() -> void:
	var fire = null; for c in lv.campfires: if c.get_meta("checkpoint_site", "") == "honey_bog": fire = c
	check(fire != null and fire.seat_pads.size() == 5, "a checkpoint, with room for five")
	check(lv.campfires.any(func(c): return c.get_meta("checkpoint_site", "") == "bee_cave"), "and one at the cave's mouth"); check(lv.campfires.any(func(c): return c.get_meta("checkpoint_site", "") == "two_spoons"), "and by the ice cream")
	var frogs: Array = main.folk.all.filter(func(n): return n.role == "frog"); check(frogs.size() == 6, "the six frogs everybody knows still live here (%d)" % frogs.size())
	var s = main.stiffles; s.global_position = Vector3(-170.0, LAND.HONEY + 0.4, -89.0); s.velocity = Vector3.ZERO; s.controlled = true; s.forced = {"move": Vector3.ZERO}
	for i in 60: await physics_frame
	check(BOG.sticky(s.global_position) and load("res://scripts/specials.gd").effect(s)[0] < 0.5, "it's sticky in the lake (%.2f)" % s.global_position.y)
	check(not BOG.sticky(Vector3(-150, -31, -88)), "and not on the dry way"); check(BOG.vapor_zone(Vector3(-181, -31, -96)) > 0.4 and BOG.vapor_zone(Vector3(-120, -31, -64)) == 0.0, "the haze is in the bog, and not in Jade Valley")
