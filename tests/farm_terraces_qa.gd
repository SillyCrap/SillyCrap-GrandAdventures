extends SceneTree
## The farm terraces in the whole game (docs/farm-terraces.md): every lane, bridge and flight of steps walked by a real character, there and back; in at the doors;
## no hole or step where the land's set in; its two checkpoints with room for five; and what the cow folk get up to: tipping, dinner, the leaky delivery.
## -- part=ways|more|edge|tip|rest
var LAND; var PLACE
var main; var lv; var farm; var space: PhysicsDirectSpaceState3D
var bad := 0; var done := 0; var high := 40.0; var low := -8.0                          # (between these somebody might walk: edge())

func _initialize() -> void: create_timer(900.0).timeout.connect(quit.bind(2)); run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok: bad += 1
	print(("ok   " if ok else "BAD  ") + what)

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/farm_land.gd"); PLACE = load("res://scripts/world/farm_place.gd")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; farm = lv.farm; space = lv.get_world_3d().direct_space_state
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)
	for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	if part in ["ways", "more"]: for n in main.folk.all: n.set_played(true)          # (it's the roads that are being tried: everybody else steps aside)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "more"]: await more()
	if part in ["all", "edge"]: edge()
	if part in ["all", "tip"]: await tip()
	if part in ["all", "rest"]: await rest()
	print("FARM TERRACES %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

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
		if stuck == 100: print("    he's %s, at %.2f m/s, flat %s, dozing %s, at a menu %s, frozen %s, fainted %s, limp %s, shoved %.1f, sliding %.1f, playing %s, asked for %s" % [who.cur_anim, who.velocity.length(), who.pancake, who.dozing, who.menu_input_blocked, who.frozen, who.fainted, who.rig != null and who.rig.ragdolling, who.shoved_t, who.sliding, who.act_until if who.get("act_until") != null else "-", who.forced])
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
			var p := a.lerp(b, float(k) / n); var g: float = lv.terrain.ground_y(p.x, p.y); var on := floor_at(Vector3(p.x, g, p.y), 1.5, 2.0); way.append(Vector3(p.x, maxf(g, on), p.y))
	return way

## The lanes the land tool made, along their own middles.
func roads(from: int, to: int) -> void:
	var all: Array = LAND.land().roads
	for i in range(from, mini(to, all.size())):
		var r: Dictionary = all[i]; var way := []
		for k in r.line.at.size(): var p: Vector2 = r.line.at[k]; way.append(Vector3(p.x, r.line.y[k], p.y))
		await both(main.stiffles, "%s from %s to %s" % [r.kind, way[0].snappedf(0.1), way[-1].snappedf(0.1)], way)

func ways() -> void:
	await roads(0, 3)
	var s = main.stiffles; await both(s, "in from Lantern Town's stone bridge", line([Vector2(38.0, 26.5), Vector2(39.4, 26.6), Vector2(43.0, 26.8)])); await both(s, "in from the wooden bridge", line([Vector2(38.6, 47.8), Vector2(39.6, 46.8), Vector2(43.0, 46.6)]))
	if main.get("larry"): await both(main.larry, "Larry, up the lane", line([Vector2(43.0, 26.8), Vector2(47.0, 27.4)]))

func more() -> void:
	await roads(3, 99); var s = main.stiffles
	var a: Vector3 = PLACE.ROPE[0]; var b: Vector3 = PLACE.ROPE[1]; var out := (a - b).normalized(); var over := []
	over.append(a + out * 2.4)
	for k in 11: over.append(farm.made.Bridge.point(k / 10.0))
	over.append(b - out * 2.4)
	for i in over.size(): over[i].y = maxf(over[i].y, lv.terrain.ground_y(over[i].x, over[i].z)) if i in [0, over.size() - 1] else over[i].y
	await both(s, "over the rope bridge", over)
	await both(s, "on up to Cloud Dock", line([Vector2(52.6, -45.0), Vector2(52.5, -48.6), Vector2(52.5, -51.0)]))
	for h in ["Dairy", "LowHouse", "HighHouse"]:
		var house: Node3D = farm.made[h]; var so: Dictionary = house.get_meta("sockets", {})
		if not so.has("door"): check(false, "%s has a door" % h); continue
		var door: Vector3 = house.to_global(so.door); var way: Vector3 = house.global_basis.z; var from := door + way * 2.2; from.y = floor_at(from, 1.5, 4.0)
		var got: String = await walk(s, [from, door - way * 0.9]); check(got == "", "in at %s's door %s" % [h, got])
	var barn: Node3D = farm.made.Barn; await both(s, "into the barn", [barn.to_global(Vector3(0, 0, 5.4)), barn.to_global(Vector3(0, 0.15, 0.6))])

func edge() -> void:
	var holes := 0; var steps := 0; var seams := 0; var worst := 0.0; var where := Vector3.ZERO; var line_: Array = LAND.EDGE; var middle: Vector2 = LAND.BOX.get_center()
	for i in line_.size():
		var a: Vector2 = line_[i]; var b: Vector2 = line_[(i + 1) % line_.size()]; var along := (b - a).normalized(); var out := Vector2(along.y, -along.x); if out.dot(middle - (a + b) * 0.5) > 0.0: out = -out
		for j in int(a.distance_to(b) / 0.7):
			var prev := {}
			for k in 44:
				var p: Vector2 = a + along * (0.7 * j + 0.017) + out * (3.313 - k * 0.15); var near: float = lv.terrain.ground_y(p.x, p.y)
				if near > high or near < low or not Rect2(-218, -238, 376, 346).has_point(p): prev = {}; continue                # (up the cliffs and down in the gorge nobody walks)
				var skip: Array[RID] = []; var hit := {}; var past := []
				for tries in 6:                                                    # (through whatever's standing there, down to the ground)
					var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, near + 3.0, p.y), Vector3(p.x, near - 4.0, p.y), 1); ray.exclude = skip; hit = space.intersect_ray(ray)
					if hit.is_empty() or hit.collider.name != &"OverhangRock" and (hit.collider.is_in_group("land") and not hit.collider.is_in_group("land_things")) or lv.terrain.is_ancestor_of(hit.collider) or hit.collider.get_parent() == lv: break
					skip.append(hit.rid); past.append(str(main.get_path_to(hit.collider)).right(50))
				if hit.is_empty():
					holes += 1
					if holes < 12: print("  hole at ", p.snappedf(0.1), " land ", snappedf(near, 0.1), " past ", past)
				elif hit.collider.get_parent() == lv and absf(hit.position.y - near) > 0.3: prev = {}; continue          # (a wall along the old terrace, not the ground)
				elif not prev.is_empty() and prev.collider != hit.collider:
					seams += 1; var up := absf(hit.position.y - prev.position.y); if up > 0.35 and hit.normal.y > 0.7 and prev.normal.y > 0.7: steps += 1; if steps < 24: print("  step of %.2f at %s, from %s (%s to %s)" % [up, hit.position.snappedf(0.1), prev.position.snappedf(0.1), prev.collider.name, hit.collider.name])
					if up > worst: worst = up; where = hit.position
				prev = hit
	var gone := 0                                                              # and none anywhere inside
	for i in int(LAND.BOX.size.x): for j in int(LAND.BOX.size.y):
		var x: float = LAND.BOX.position.x + i + 0.37; var z: float = LAND.BOX.position.y + j + 0.41
		if not LAND.covers(x, z) or not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, LAND.ground_y(x, z) + 2.5, z), Vector3(x, LAND.ground_y(x, z) - 3.0, z), 1)).is_empty(): continue
		var g: float = LAND.ground_y(x, z); var lean := 0.0; for w: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: lean = maxf(lean, absf(LAND.ground_y(x + w.x, z + w.y) - g))
		if lean > 2.0 and not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, g + lean + 2.0, z), Vector3(x, g - lean - 3.0, z), 1)).is_empty(): continue         # (a cliff: half a metre to the side it's somewhere else)
		gone += 1; if gone < 14: print("  nothing underfoot at %s" % Vector3(x, LAND.ground_y(x, z), z).snappedf(0.1))
	check(gone == 0, "ground everywhere on it (%d)" % gone)
	check(seams > 100, "went over the join often enough to say (%d)" % seams)
	check(holes == 0, "no hole round the edge (%d)" % holes); check(steps == 0, "no step where the old land takes over (%d, the worst %.2f m at %s)" % [steps, worst, where.snappedf(0.1)])

## Into the last of the sleepers, at a run: they all go, whoever did it is paid, and nobody else is; and they get up again.
func tip() -> void:
	var cows := []; for n in ["Dozy Lu", "Big Nap", "Sister Snooze", "Five More Minutes"]: cows.append(main.folk.by_name.get(n))
	check(cows.all(func(c): return c != null), "four asleep on their feet at the top of the farm"); var s = main.stiffles; var game := root.get_node("Game")
	var first: Vector3 = cows[3].global_position; var from := first + Vector3(2.7, 0.3, 0); s.global_position = from; s.velocity = Vector3.ZERO; s.controlled = true; s.forced = {"move": Vector3.ZERO}
	for i in 90: await physics_frame
	check(cows.all(func(c): return c.asleep()), "and they sleep through somebody standing there"); var slot: int = game.wallet_owner(s); var had := []; for k in range(1, 6): had.append(game.gold_for(k))
	for i in 210:
		s.forced = {"move": Vector3(-1, 0, 0) if cows[3].tipped == 0 and i < 90 else Vector3.ZERO}; await physics_frame
		if i % 15 == 0 and cows[3].tipped == 0: print("  at %s, %.1f m/s, against %s" % [s.global_position.snappedf(0.1), s.velocity.length(), range(s.get_slide_collision_count()).map(func(c): return s.get_slide_collision(c).get_collider().name)])
	check(cows.all(func(c): return c.tipped == 1), "one push and the whole row goes over %s" % str(cows.map(func(c): return c.tipped))); print("  ran from %s to %s, at %s" % [from.snappedf(0.1), s.global_position.snappedf(0.1), first.snappedf(0.1)])
	for i in 90: await physics_frame
	for k in range(1, 6): check((game.gold_for(k) > had[k - 1]) == (k == slot), "player %d's purse: %d, then %d" % [k, had[k - 1], game.gold_for(k)])
	for i in 60 * 8: await physics_frame
	check(cows.all(func(c): return c._tip < 0.0 and not c.asleep() and c.model_root.transform.basis.y.y > 0.95), "back on their feet, and awake"); had[0] = game.gold_for(slot)
	cows[3].tip(Vector3.LEFT, s); for i in 60 * 3: await physics_frame
	check(cows[2].tipped == 1, "whoever's awake doesn't go down with the next one"); check(game.gold_for(slot) == had[0], "and there's nothing more in it the same day")

func rest() -> void:
	for q in [["EastTerracesFire", Vector2(50.0, 23.25)], ["GlacierOverlookSpurFire", Vector2(84.6, -27.4)]]:
		var fire = lv.get_node_or_null(NodePath(q[0])); check(fire != null and Vector2(fire.global_position.x, fire.global_position.z).distance_to(q[1]) < 4.0 and fire.seat_pads.size() == 5, "a checkpoint with room for five: %s" % q[0])
	# the leaky delivery
	var bean = main.folk.by_name.get("Butter Bean"); check(bean != null, "Butter Bean carries the water"); var s = main.stiffles; s.global_position = Vector3(56.0, LAND.ground_y(56.0, 28.4) + 0.4, 28.4); s.forced = {"move": Vector3.ZERO}; var low := 1.0
	for i in 60 * 75:
		await physics_frame; if bean and bean.trips == 0: low = minf(low, bean.full)
		if bean and bean.trips > 0: break
	check(bean != null and bean.trips > 0 and low < 0.35, "from the well to the barn, and it's all run out by then (%.2f left)" % low)
	# everybody's feet
	var names := ["Dozy Lu", "Big Nap", "Sister Snooze", "Five More Minutes", "Auntie Clover", "Hooftread", "Daisy Wu", "Butter Bean", "Little Lin", "Auntie Mei", "Old Shu", "Brother Bo"]
	for n in names:
		var who = main.folk.by_name.get(n); check(who != null, "%s lives here" % n)
		if who == null: continue
		var g := floor_at(who.global_position, 0.4, 1.4); check(LAND.covers(who.global_position.x, who.global_position.z) and absf(g - who.global_position.y) < 0.45, "%s has their feet on the ground at %s (%.2f)" % [n, who.global_position.snappedf(0.1), who.global_position.y - g])
	# dinner
	var bell = farm.made.Bell; s.global_position = bell.global_position + Vector3(-1.4, 0.6, 1.6); for i in 40: await physics_frame
	bell.tug(Vector3(3.2, 0, 0), s); for i in 60 * 7: await physics_frame
	var up := ["Auntie Clover", "Hooftread", "Butter Bean"].map(func(n): return main.folk.by_name[n]); check(up.all(func(c): return c.called == 1), "they hear the dinner bell %s" % str(up.map(func(c): return c.called)))
	check(up.any(func(c): return c.global_position.distance_to(bell.global_position) < 4.5), "and come running (%s)" % str(up.map(func(c): return snappedf(c.global_position.distance_to(bell.global_position), 0.1))))
	bell.tug(Vector3(3.2, 0, 0), s); for i in 60 * 6: await physics_frame
	check(up.all(func(c): return c.called == 1 and c._dinner < 0.0), "there isn't any, and they don't fall for it twice")
