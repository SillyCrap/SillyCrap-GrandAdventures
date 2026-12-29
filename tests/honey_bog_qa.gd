extends SceneTree
## The honey bog in the whole game (docs/WORLD_ROUTE.md, stop 2): every walk, road and swim dock used by a real character, no hole or
## step along the edge where the new land's set into the old, the lake's sticky, and there's a checkpoint. The cave's mouth, and the
## cave sneezing: honey all over the place, whoever's in the way goes flying, and not when nobody's there. -- part=ways|edge|cave|rest
var LIQ; var LAND; var TOWN; var BOG; var CAVE      # (loaded once the game is there: they lean on its autoloads)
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
	LIQ = load("res://scripts/liquid/liquid.gd"); LAND = load("res://scripts/world/bog_land.gd"); TOWN = load("res://scripts/world/bog_town.gd"); BOG = load("res://scripts/honey_bog.gd"); CAVE = load("res://scripts/bee_cave_passage.gd")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; space = lv.get_world_3d().direct_space_state
	lv.valley.bog.cold.set_physics_process(false)                          # (it waits till we ask)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "cave"]: await cave()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	if part in ["all", "pads"]: await pads()
	if part in ["all", "banks"]: await banks()
	print("HONEY BOG %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

## Walks [who] along [way]. "" if they got there, or where they stuck.
func walk(who, way: Array, dry := true) -> String:
	who.global_position = way[0] + Vector3.UP * 0.4; who.velocity = Vector3.ZERO; who.controlled = true
	for i in 12: await physics_frame
	var stuck := 0; var best := INF; var k := 1; var round := 0; var side := 1.0; var tries := 0
	for i in 60 * 90:
		if k >= way.size(): who.forced = {"move": Vector3.ZERO}; return ""
		var to: Vector3 = way[k] - who.global_position; var d := Vector2(to.x, to.z).length()
		if d < 0.55:
			k += 1; best = INF; stuck = 0; tries = 0; continue
		if d < best - 0.03: best = d; stuck = 0
		else:
			stuck += 1
			for c in who.get_slide_collision_count():                           # (somebody's in the way: round them, on the side they're not on, as a player would)
				var them = who.get_slide_collision(c).get_collider(); if not them is CharacterBody3D: continue
				stuck = mini(stuck, 40) if tries < 12 else stuck; if round <= 0: round = 22; tries += 1; side = (-1.0 if to.cross(them.global_position - who.global_position).y > 0.0 else 1.0) * (-1.0 if tries % 4 == 3 else 1.0)
		if stuck == 100: for c in who.get_slide_collision_count(): var hit = who.get_slide_collision(c); print("    against %s/%s at %s, facing %s" % [hit.get_collider().get_parent().name, hit.get_collider().name, hit.get_position().snappedf(0.01), hit.get_normal().snappedf(0.01)])
		if stuck > 100: who.forced = {"move": Vector3.ZERO}; return "stuck at %s on the way to %s" % [who.global_position.snappedf(0.1), way[k].snappedf(0.1)]
		if dry and who.global_position.y < LAND.HONEY - 0.5: return "in the honey at %s" % who.global_position.snappedf(0.1)
		who.forced = {"move": Vector3(to.x, 0, to.z).normalized().rotated(Vector3.UP, 1.15 * side if round > 0 and d > 1.0 else 0.0) * 0.8}; round -= 1; await physics_frame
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

func cave() -> void:
	var s = main.stiffles; var cold = lv.valley.bog.cold; var mouth: Array = CAVE.centerline(); var way := []
	for p in [Vector2(-178.6, -131.0), Vector2(-179.6, -133.0), Vector2(-181, -134.6)]: way.append(Vector3(p.x, floor_at(Vector3(p.x, -29.5, p.y)), p.y))
	for i in [1, 2, 3]: way.append(mouth[i])
	for i in way.size() - 1: check(absf(way[i].y - way[i + 1].y) < 0.9 or i >= 3, "no ledge on the doorstep (%s, %s)" % [way[i].snappedf(0.01), way[i + 1].snappedf(0.01)])
	var got: String = await walk(s, way, false); check(got == "", "off the walk and into the cave %s" % got); way.reverse(); got = await walk(s, way, false); check(got == "", "and out again %s" % got)
	var into := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-187, -28, -118), Vector3(-189, -27, -140), 1)); check(not into.is_empty() and into.position.z < -127.5, "you can see right into the mouth (%s)" % into.get("position", Vector3.ZERO))
	check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-165, -22, -115), Vector3(-167, -24, -150), 1)).is_empty(), "the cliff's solid"); check(not LIQ.under(Vector3(-188.6, LAND.HONEY - 0.2, -130.5)).is_empty(), "the lake goes into it")
	# nobody about: nothing
	for p in main.all_pets(): p.global_position = Vector3(randf_range(-3, 3), 1, 6)
	cold.set_physics_process(true); cold._wait = 0.2
	for i in 150: await physics_frame
	check(cold.t < 0.0, "nobody there to see it: no sneeze")
	var near: Vector3 = TOWN.way("CaveWalk", 1.0)[-9]; s.global_position = near + Vector3.UP * 0.2; s.velocity = Vector3.ZERO; s.forced = {"move": Vector3.ZERO}; var l = main.larry; var far: Vector3 = TOWN.way("SouthWalk", 1.0)[3]
	if l: l.global_position = far + Vector3.UP * 0.2; l.velocity = Vector3.ZERO
	for i in 90: await physics_frame
	check(cold.t >= 0.0, "somebody's there: it breathes in"); var seen := {"lumps": 0, "splash": 0, "runs": false, "knocked": false}; s.event.connect(func(k): if k == "knocked": seen.knocked = true)
	while cold.t >= 0.0 and cold.t < 4.0: await physics_frame
	var tug: Vector3 = s.global_position; check(lv.valley.bog.haze.paint.get_shader_parameter("breath") > 0.8, "the haze is drawn back in"); check(cold._lumps.is_empty() and not seen.knocked, "and nothing's gone off yet")
	while cold.t < 7.0:
		await physics_frame; seen.lumps = maxi(seen.lumps, cold._lumps.size()); seen.runs = seen.runs or LIQ.one()._runs.has(s)
	check(seen.lumps >= 12, "honey flies (%d lumps)" % seen.lumps); check(seen.knocked and seen.runs, "whoever's at the mouth goes flying, covered in it (%.1f m from it, %.1f moved)" % [near.distance_to(cold.LIP), s.global_position.distance_to(tug)])
	check(lv.valley.bog.haze._since < 10.0 and lv.valley.bog.haze.paint.get_shader_parameter("breath") == 0.0, "the haze goes out with it")
	while cold.t >= 0.0: await physics_frame
	check(cold._lumps.is_empty(), "it's all come down"); check(cold._wait > 60.0, "and it's some time till the next (%.0f s)" % cold._wait); check(get_nodes_in_group("honey_puddle").size() > 0, "some of it's still lying about (%d)" % get_nodes_in_group("honey_puddle").size()); cold.set_physics_process(false)
	var was: Array = cold.state(); cold.follow([was[0] + 1, 1.0]); check(cold.t >= 1.0 and cold.count == was[0] + 1, "a guest's cave does what the host's does"); cold.t = -1.0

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
				if near > -29.0 or p.x > -206.0 and p.x < -168.5 and p.y < -131.0 or p.x < -196.0 and p.y > -56.0: prev = {}; continue      # (up the cliffs nobody walks; the cave and the cliff over it are bog_cave.gd's; the hidden corner's stump_wood_qa's)
				var skip: Array[RID] = []; var hit := {}
				for tries in 6:                                                    # (through whatever's standing there, down to the ground)
					var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, near + 3.0, p.y), Vector3(p.x, near - 4.0, p.y), 1); ray.exclude = skip; hit = space.intersect_ray(ray)
					if hit.is_empty() or (hit.collider.is_in_group("land") and not hit.collider.is_in_group("land_things")) or lv.terrain.is_ancestor_of(hit.collider): break      # (the ground, not a stone lying on it)
					skip.append(hit.rid)
				if not hit.is_empty() and hit.collider.name == &"Rock": prev = {}; continue      # (the cliff over the cave)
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
	check(lv.campfires.any(func(c): return c.get_meta("checkpoint_site", "") == "bee_cave" and c.global_position.distance_to(Vector3(-180.6, -30.0, -134.6)) < 4.0 and c.seat_pads.size() == 5), "and one at the cave's mouth"); check(lv.campfires.any(func(c): return c.get_meta("checkpoint_site", "") == "two_spoons"), "and by the ice cream")
	var frogs: Array = main.folk.all.filter(func(n): return n.role == "frog"); check(frogs.size() == 6, "the six frogs everybody knows still live here (%d)" % frogs.size())
	var s = main.stiffles; s.global_position = Vector3(-170.0, LAND.HONEY + 0.4, -89.0); s.velocity = Vector3.ZERO; s.controlled = true; s.forced = {"move": Vector3.ZERO}
	for i in 60: await physics_frame
	check(BOG.sticky(s.global_position) and load("res://scripts/specials.gd").effect(s)[0] < 0.5, "it's sticky in the lake (%.2f)" % s.global_position.y)
	check(not BOG.sticky(Vector3(-150, -31, -88)), "and not on the dry way"); check(BOG.vapor_zone(Vector3(-181, -31, -96)) > 0.4 and BOG.vapor_zone(Vector3(-120, -31, -64)) == 0.0, "the haze is in the bog, and not in Jade Valley")

## A jump from where they are to [to], the way somebody with a stick would do it.
func hop(who, to: Vector3) -> String:
	for i in 40:
		if who.is_on_floor(): break
		await physics_frame
	for i in 110:                                                          # all the way over with the stick till they're nearly there
		var v: Vector3 = to - who.global_position; v.y = 0.0; var left := v.length() - Vector2(who.velocity.x, who.velocity.z).length() * 0.10; who.forced = {"move": v.normalized() * clampf(left / 0.5, 0.0, 1.0), "jump": i == 0, "hold": true}; await physics_frame
		if i > 12 and who.is_on_floor(): break
	who.forced = {"move": Vector3.ZERO}; for i in 6: await physics_frame
	var off := Vector2(to.x - who.global_position.x, to.z - who.global_position.z).length(); return "" if off < (2.0 if to.y > LAND.HONEY + 0.6 else 1.25) and who.global_position.y > LAND.HONEY - 0.25 else "meant for %s, came down at %s" % [to.snappedf(0.1), who.global_position.snappedf(0.1)]

## Lily pads: they're out on the lake, they get out of the way, and you can cross on the big ones if you don't hang about.
func pads() -> void:
	var s = main.stiffles; if main.get("larry"): main.larry.global_position = Vector3(0, 1, 6)
	var P = lv.valley.bog.pads; var dry := 0; var under := 0; var lines := []; for w in TOWN.WALKS: lines.append_array(TOWN.way(w, 0.5))
	for l in P.leaves:
		if LAND.HONEY - LAND.ground_y(l[0].x, l[0].z) < 0.1: dry += 1
		if lines.any(func(q): return Vector2(q.x - l[0].x, q.z - l[0].z).length() < 1.1): under += 1
	check(P.leaves.size() > 60 and dry == 0 and under == 0, "%d pads and flowers on the honey (%d on dry land, %d under a boardwalk)" % [P.leaves.size(), dry, under]); check(P.big.size() == BOG.BIG_PADS.size(), "and %d big ones" % P.big.size())
	var at := func(x: float, z: float, high := 0.0) -> Vector3: var y := floor_at(Vector3(x, LAND.HONEY + 2.6, z), 0.0, 5.0); return Vector3(x, maxf(y, LAND.HONEY - 0.3) + high, z)
	var B: Array = P.big.map(func(b): return b.home); s.controlled = true
	for trip in [["from the road to the pavilion and the south walk", [at.call(-157.3, -78.4), B[0], B[1], at.call(-168.0, -79.6), B[2], at.call(-176.4, -83.2), B[3], at.call(-183.3, -82.4)]], ["from the lily pagoda to the cave walk", [at.call(-168.6, -109.6), B[4], B[7], at.call(-178.6, -110.0)]], ["and to the north bank", [at.call(-166.8, -110.8), B[5], B[6], at.call(-164.5, -118.8)]]]:
		for back in 2:
			var way: Array = trip[1].duplicate(); if back: way.reverse()
			s.global_position = way[0] + Vector3.UP * 0.4; s.velocity = Vector3.ZERO; s.forced = {"move": Vector3.ZERO}; for i in 150: await physics_frame
			var wrong := ""; for to in way.slice(1): if wrong == "": wrong = await hop(s, to)
			check(wrong == "", "hop %s%s %s" % [trip[0], ", and back" if back else "", wrong])
	var b = P.big[1]; for i in 240: await physics_frame
	check(absf(b.top() - LAND.HONEY - 0.10) < 0.03, "let alone, it comes back up"); s.global_position = b.home + Vector3.UP * 0.7; s.velocity = Vector3.ZERO; var low := 0.0; var held := 0
	for i in 60 * 6: await physics_frame; low = minf(low, b.sunk); if b.sunk > -0.15: held = i
	check(held > 100 and held < 330 and low < -0.4, "stand about and it goes under with you, after %.1f s (%.2f m)" % [held / 60.0, low]); check(not LIQ.under(s.global_position).is_empty(), "and you're in the honey")
	var l: Array = P.leaves.filter(func(q): return q[3] == "pad" and LAND.HONEY - LAND.ground_y(q[0].x, q[0].z) > 0.6)[0]; var most := 0.0
	for i in 60 * 4: if i < 70: s.global_position = Vector3(l[0].x - 1.0 + i * 0.03, LAND.HONEY - 0.5, l[0].z + 0.1); s.velocity = Vector3.ZERO; await physics_frame; most = maxf(most, l[1].length())
	check(most > 0.15, "a small one gets shoved aside (%.2f m)" % most); s.global_position = Vector3(-181, LAND.HONEY + 2.0, -99); for i in 60 * 14: await physics_frame
	check(l[1].length() < most * 0.35, "and drifts home (%.2f m left)" % l[1].length())

## Lanterns, stepping stones and roots (world/bog_banks.gd).
func banks() -> void:
	var s = main.stiffles; if main.get("larry"): main.larry.global_position = Vector3(0, 1, 6)
	var made: Dictionary = lv.valley.bog.made; var lines := []; for w in TOWN.WALKS: lines.append_array(TOWN.way(w, 0.5))
	for r in [LAND.EAST, LAND.LANE]: for i in r.size() - 1: for t in 8: var q: Vector2 = r[i].lerp(r[i + 1], t / 8.0); lines.append(Vector3(q.x, 0, q.y))
	for n in made.lanterns:
		var at: Vector3 = n.global_position; var near := INF; for q in lines: near = minf(near, Vector2(q.x - at.x, q.z - at.z).length())
		var shape := SphereShape3D.new(); shape.radius = 0.34; var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = shape; ask.transform.origin = at + Vector3.UP * 1.0; ask.collision_mask = 1; var hits := space.intersect_shape(ask).filter(func(h): return not n.is_ancestor_of(h.collider))
		check(near > 1.2 and hits.is_empty() and at.y > LAND.HONEY - 0.12, "%s stands clear, on dry land (%.1f m from the nearest path%s)" % [n.name, near, "" if hits.is_empty() else ", in the way: " + str(hits.map(func(h): return h.collider.get_parent().name + "/" + h.collider.name))])
	var B = load("res://scripts/world/bog_banks.gd")
	for i in B.STEPS.size():
		var way := []; var line: Array = B.STEPS[i]; var a: Vector2 = line[0] + (line[0] - line[1]).normalized() * 1.3; var b: Vector2 = line[-1] + (line[-1] - line[-2]).normalized() * 1.3
		for q in [a] + line + [b]: way.append(Vector3(q.x, floor_at(Vector3(q.x, LAND.HONEY, q.y), 2.0), q.y))
		var out: String = await walk(s, way); check(out == "", "over the stepping stones %d %s" % [i, out]); way.reverse(); out = await walk(s, way); check(out == "", "and back %s" % out)
		for q in line: if floor_at(Vector3(q.x, LAND.HONEY, q.y), 2.0) < LAND.HONEY + 0.1: check(false, "the stone at %s is out of the honey" % q)
	# The rocking chairs: one keeps itself going, the other wants a shove
	var c = lv.valley.bog.made.WillowBankHutRocker; var g = lv.valley.bog.made.LonelyHutRocker; s.forced = {"move": Vector3.ZERO}; s.global_position = c.to_global(Vector3(0, 0.6, 1.9)); s.velocity = Vector3.ZERO; var most := 0.0; var full := 0.0
	for i in 60: await physics_frame; most = maxf(most, absf(c.swing))
	check(absf(floor_at(c.global_position + c.global_basis.z * 0.7) - c.global_position.y) < 0.12, "the chair by the willow stands on the porch (%.2f over it, %.2f)" % [c.global_position.y - floor_at(c.global_position + c.global_basis.z * 0.7), c.global_position.y - floor_at(c.global_position + c.global_basis.x * 0.6)]); check(most < 0.03, "nobody in it: it hardly moves (%.3f)" % most)
	s.controlled = true; s.forced = {"move": (c.global_position - s.global_position).normalized() * Vector3(1, 0, 1)}
	for i in 120: await physics_frame; full = maxf(full, absf(c.swing)); if i > 50: s.forced = {"move": Vector3.ZERO}
	check(full > 0.05, "run into it and it rocks (%.2f)" % full); full = 0.0
	s.global_position = g.to_global(Vector3(0, 0.6, 1.9)); s.velocity = Vector3.ZERO
	for i in 60 * 8: await physics_frame; full = maxf(full, absf(g.swing))
	check(g.sitter == null or full > 0.06 and full < 0.34, "Granny Croak keeps hers going (%.2f)" % full)
