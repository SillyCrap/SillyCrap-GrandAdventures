extends SceneTree
## Jade Valley in the whole game (docs/WORLD_ROUTE.md, stop 3): every road, gate, bridge and door used by a real character, up onto the walls and
## all the way round on top of them; no hole or step where the new land's set into the old; a checkpoint with room for five; and
## everybody who lives there getting about. -- part=ways|doors|walls|edge|rest
var LAND; var TOWN; var YARD
var main; var lv; var jade; var space: PhysicsDirectSpaceState3D
var bad := 0; var done := 0

func _initialize() -> void: create_timer(900.0).timeout.connect(quit.bind(2)); run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok: bad += 1
	print(("ok   " if ok else "BAD  ") + what)

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/jade_land.gd"); TOWN = load("res://scripts/world/jade_town.gd"); YARD = load("res://scripts/world/jade_yard.gd")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; jade = lv.valley.jade; space = lv.get_world_3d().direct_space_state
	if main.get("larry"): main.larry.global_position = Vector3(0, 1, 6)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "doors"]: await doors()
	if part in ["all", "walls"]: await walls()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	print("JADE VALLEY %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

func floor_at(p: Vector3, up := 1.0, down := 3.0) -> float:
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.DOWN * down, 1, [main.stiffles.get_rid()])); return h.position.y if not h.is_empty() else -INF

## Walks [who] along [way]. "" if they got there, or where they stuck.
func walk(who, way: Array, near := 0.55) -> String:
	who.global_position = way[0] + Vector3.UP * 0.4; who.velocity = Vector3.ZERO; who.controlled = true
	for i in 12: await physics_frame
	var stuck := 0; var best := INF; var k := 1; var round := 0; var side := 1.0; var tries := 0
	for i in 60 * 120:
		if k >= way.size(): who.forced = {"move": Vector3.ZERO}; return ""
		var to: Vector3 = way[k] - who.global_position; var d := Vector2(to.x, to.z).length()
		if d < near:
			if absf(to.y) > 1.6: who.forced = {"move": Vector3.ZERO}; return "at the wrong height, %s instead of %s" % [who.global_position.snappedf(0.1), way[k].snappedf(0.1)]
			k += 1; best = INF; stuck = 0; tries = 0; continue
		if d < best - 0.03: best = d; stuck = 0
		else:
			stuck += 1
			for c in who.get_slide_collision_count():                           # (somebody's in the way: round them, on the side they're not on, as a player would)
				var them = who.get_slide_collision(c).get_collider(); if not them is CharacterBody3D: continue
				stuck = mini(stuck, 40) if tries < 12 else stuck; if round <= 0: round = 45; tries += 1; side = (-1.0 if to.cross(them.global_position - who.global_position).y > 0.0 else 1.0) * (-1.0 if tries % 4 == 3 else 1.0)
		if stuck == 100: for c in who.get_slide_collision_count(): var hit = who.get_slide_collision(c); print("    against %s/%s at %s, facing %s" % [hit.get_collider().get_parent().name, hit.get_collider().name, hit.get_position().snappedf(0.01), hit.get_normal().snappedf(0.01)])
		if stuck > 100: who.forced = {"move": Vector3.ZERO}; return "stuck at %s on the way to %s" % [who.global_position.snappedf(0.1), way[k].snappedf(0.1)]
		who.forced = {"move": Vector3(to.x, 0, to.z).normalized().rotated(Vector3.UP, 1.15 * side if round > 0 and d > 1.0 else 0.0) * 0.8}; round -= 1; await physics_frame
	return "too slow"

## There, and back again.
func both(who, what: String, way: Array) -> void:
	var out: String = await walk(who, way); check(out == "", "%s, there %s" % [what, out]); var home := way.duplicate(); home.reverse()
	out = await walk(who, home); check(out == "", "%s, and back %s" % [what, out])

## A line on the ground through [points], with a point every couple of metres. Over a bridge it's as high as the deck.
func line(points: Array) -> Array:
	var way := []
	for i in points.size():
		var a: Vector2 = points[i]; var b: Vector2 = points[mini(i + 1, points.size() - 1)]; var n := maxi(1, ceili(a.distance_to(b) / 2.0)) if i < points.size() - 1 else 1
		for k in n:
			var p := a.lerp(b, float(k) / n); var g: float = lv.terrain.ground_y(p.x, p.y); var on := floor_at(Vector3(p.x, g, p.y), 3.4 if g < LAND.FLOOR - 0.4 else 1.9, 2.0); way.append(Vector3(p.x, maxf(g, on), p.y))
	return way

func ways() -> void:
	var s = main.stiffles
	await both(s, "down the pass and in at the East Gate", line([Vector2(-68.5, -33.6), Vector2(-73, -40), Vector2(-80, -43.4), Vector2(-83.2, -46), Vector2(-84.6, -52), Vector2(-84.8, -57.5), Vector2(-92, -57.5), Vector2(-101, -57.5), Vector2(-109, -57.6)]))
	await both(s, "Gate Street, out at the West Gate and to the bog", line([Vector2(-104, -57.8), Vector2(-119, -58.2), Vector2(-130, -57.8), Vector2(-139.5, -57.5), Vector2(-143.6, -58.4), Vector2(-147, -60.3), Vector2(-152, -60)]))
	await both(s, "along outside the wall to the bog's own road", line([Vector2(-141.6, -57.8), Vector2(-146.2, -59.0), Vector2(-146.5, -52), Vector2(-147, -44.5), Vector2(-150.5, -47.8)]))
	await both(s, "up the market to the hall", line([Vector2(-119.2, -58.5), Vector2(-118.8, -70), Vector2(-119.5, -80), Vector2(-119.4, -90), Vector2(-116.6, -95.6), Vector2(-117.4, -101.6)]))
	await both(s, "out at the Water Gate to the tea landing", line([Vector2(-110.6, -57), Vector2(-110.5, -48), Vector2(-110.6, -44), Vector2(-110.6, -39.6)]))
	await both(s, "through the garden and out at the North Gate", line([Vector2(-107.4, -104), Vector2(-107.2, -113), Vector2(-111.4, -120), Vector2(-116.4, -123.6), Vector2(-117.0, -130), Vector2(-117, -132.4), Vector2(-117, -138), Vector2(-117, -141)]))
	await both(s, "round the outside to the bog", line([Vector2(-117, -140.6), Vector2(-126, -139.2), Vector2(-134, -139.6), Vector2(-143.6, -138.8), Vector2(-146.2, -134.6), Vector2(-146, -127), Vector2(-144.2, -121), Vector2(-144, -108), Vector2(-146, -102.6), Vector2(-150.5, -101)]))
	await both(s, "over the wooden bridge", line([Vector2(-84.8, -58), Vector2(-84.0, -67), Vector2(-84.4, -76), Vector2(-84.4, -84), Vector2(-91, -84), Vector2(-97.6, -84)]))
	for r in LAND.land().roads:
		if r.kind != "stairs": continue
		var steps := [Vector2(-84.4, -72.0)]
		for i in range(1, r.line.at.size(), 2): steps.append(r.line.at[i])
		steps.append(Vector2(-61.4, -79.2)); await both(s, "up the hill", line(steps))

## In at every door, and out again.
func doors() -> void:
	var s = main.stiffles
	for h in TOWN.HOUSES:
		var house: Node3D = jade.made[h[0]]; var so: Dictionary = house.get_meta("sockets", {})
		if h[3].style == "pavilion": continue
		if not so.has("door"): check(false, "%s has a door" % h[0]); continue
		var door: Vector3 = house.to_global(so.door); var out: Vector3 = house.global_basis.z; var from := door + out * (1.7 if h[1].x > -99.0 else 3.4); from.y = floor_at(from, 1.5, 4.0)
		if h[0] == "PeachPagoda": from = door + out * 3.0; from.y = floor_at(from, 1.5, 4.0)
		var got: String = await walk(s, [from, door - out * 0.9]); check(got == "", "in at %s's door %s" % [h[0], got])

## Up every flight of stairs, and all the way round.
func walls() -> void:
	var s = main.stiffles; var w: Node3D = jade.made.Walls
	for t in w.get_meta("stairs"): await both(s, "up onto the wall at %s" % t.head.snappedf(1.0), [t.foot, t.foot.lerp(t.head, 0.5), t.head])
	var round_: PackedVector3Array = w.get_meta("walk"); var way := []
	for i in round_.size() + 1: var a := round_[i % round_.size()]; var b := round_[(i + 1) % round_.size()]; for k in 6: if i < round_.size(): way.append(a.lerp(b, k / 6.0))
	for g in w.get_meta("gates"): for i in way.size(): var p: Vector3 = way[i]; if Vector2(p.x - g.at.x, p.z - g.at.z).length() < 6.0: way[i] = Vector3(p.x, floor_at(p, 2.4, 2.0), p.z)
	var skips := 0
	for i in way.size():
		var from: Vector3 = way[i]; var to: Vector3 = way[(i + 1) % way.size()]; from.y = floor_at(from, 2.2, 2.0); to.y = floor_at(to, 2.2, 2.0); var out: String = await walk(s, [from, to], 0.8); if out != "": skips += 1; print("  between %s and %s: %s" % [from.snappedf(0.1), to.snappedf(0.1), out])
	check(skips == 0, "all the way round on top (%d places you can't)" % skips)

func edge() -> void:
	var holes := 0; var steps := 0; var seams := 0; var worst := 0.0; var where := Vector3.ZERO; var b: Rect2 = LAND.BOX
	var sides := [[b.position, Vector2(0, 1), Vector2(1, 0), b.size.y], [Vector2(b.end.x, b.position.y), Vector2(0, 1), Vector2(-1, 0), LAND.CORNER.y - b.position.y], [b.position, Vector2(1, 0), Vector2(0, 1), b.size.x], [Vector2(b.position.x, b.end.y), Vector2(1, 0), Vector2(0, -1), LAND.CORNER.x - b.position.x],
		[Vector2(LAND.CORNER.x, LAND.CORNER.y), Vector2(0, 1), Vector2(-1, 0), b.end.y - LAND.CORNER.y], [LAND.CORNER, Vector2(1, 0), Vector2(0, -1), b.end.x - LAND.CORNER.x]]
	for side in sides:
		for i in int(side[3] / 0.7):
			var prev := {}
			for k in 48:
				var p: Vector2 = side[0] + side[1] * 0.7 * i + side[2] * (4.0 - k * 0.15); var near: float = lv.terrain.ground_y(p.x, p.y)
				if near > -27.0: prev = {}; continue                                 # (up the cliffs nobody walks)
				var skip: Array[RID] = []; var hit := {}
				for tries in 6:                                                    # (through whatever's standing there, down to the ground)
					var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, near + 3.0, p.y), Vector3(p.x, near - 4.0, p.y), 1); ray.exclude = skip; hit = space.intersect_ray(ray)
					if hit.is_empty() or (hit.collider.is_in_group("land") and not hit.collider.is_in_group("land_things")) or lv.terrain.is_ancestor_of(hit.collider): break      # (the ground, not a stone lying on it)
					skip.append(hit.rid)
				if hit.is_empty():
					holes += 1
					if holes < 12: print("  hole at ", p.snappedf(0.1))
				elif not prev.is_empty() and prev.collider != hit.collider:
					seams += 1; var up := absf(hit.position.y - prev.position.y); if up > 0.45: steps += 1; print("  step of %.2f at %s" % [up, hit.position.snappedf(0.1)])
					if up > worst: worst = up; where = hit.position
				prev = hit
	check(seams > 100, "went over the join often enough to say (%d)" % seams)
	check(holes == 0, "no hole round the edge (%d)" % holes); check(steps == 0, "no step where the old land takes over (%d, the worst %.2f m at %s)" % [steps, worst, where.snappedf(0.1)])

func rest() -> void:
	var fire = null; for c in lv.campfires: if c.get_meta("checkpoint_site", "") == "jade_valley": fire = c
	check(fire != null and fire.seat_pads.size() == 5, "a checkpoint on the square, with room for five")
	check(jade.houses().size() >= 18, "houses you can go into (%d)" % jade.houses().size())
	var names := ["Mayor Chuanshan", "Noodle Seller Fu", "Mei Mei", "Bao", "Captain Hu", "Forest Monk Jin", "Stallkeeper Lan", "Tea Seller Min", "Lampkeeper Qiu"]; var at := {}; var far := {}
	main.stiffles.global_position = Vector3(-119.4, -30.8, -84.0); main.stiffles.forced = {"move": Vector3.ZERO}
	for n in names: far[n] = 0.0
	for i in 60 * 40:
		if i % 120 == 0:
			for n in names: var who = main.folk.by_name.get(n); if who: if at.has(n): far[n] += at[n].distance_to(who.global_position)
			for n in names: var who = main.folk.by_name.get(n); if who: at[n] = who.global_position
		await physics_frame
	for n in names:
		var who = main.folk.by_name.get(n); check(who != null, "%s lives here" % n)
		if who == null: continue
		var g := floor_at(who.global_position, 0.25, 1.2); check(LAND.covers(who.global_position.x, who.global_position.z) and absf(g - who.global_position.y) < 0.45, "%s has their feet on the ground at %s (%.2f)" % [n, who.global_position.snappedf(0.1), who.global_position.y - g])
		if n in ["Mei Mei", "Bao", "Captain Hu", "Forest Monk Jin", "Stallkeeper Lan"]: check(far[n] > 6.0, "%s gets about (%.1f m)" % [n, far[n]])
