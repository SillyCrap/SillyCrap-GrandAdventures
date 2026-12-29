extends SceneTree
## Lantern Town in the whole game (docs/WORLD_ROUTE.md, stop 4): every road, bridge, flight of steps and door used by a real character; no hole or
## step where the new land's set into the old; a checkpoint with room for five; and everybody who lives there with their feet on the ground.
## -- part=ways|hill|doors|edge|rest
var LAND; var TOWN; var YARD
var main; var lv; var town; var space: PhysicsDirectSpaceState3D
var bad := 0; var done := 0

func _initialize() -> void: create_timer(900.0).timeout.connect(quit.bind(2)); run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok: bad += 1
	print(("ok   " if ok else "BAD  ") + what)

func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	LAND = load("res://scripts/world/lantern_land.gd"); TOWN = load("res://scripts/world/lantern_town.gd"); YARD = load("res://scripts/world/lantern_yard.gd")
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0)
	for i in 30: await physics_frame
	lv = main.level; town = lv.town; space = lv.get_world_3d().direct_space_state
	if main.get("larry"): main.larry.global_position = Vector3(60, 14, 33)
	if part != "rest" and part != "all":                       # (it's the roads that are being tried: everybody else steps aside)
		for n in main.folk.all: n.set_played(true)
		lv.town_ext.sky.next_straggle = INF
		for w in lv.town_ext.dolphins.whales: w.pass_t = INF
		for pu in main.powerups: pu.visible = false; pu.gone_until = INF; pu.set_deferred("monitoring", false)
	if part in ["all", "ways"]: await ways()
	if part in ["all", "hill"]: await hill()
	if part in ["all", "doors"]: await doors()
	if part in ["all", "edge"]: edge()
	if part in ["all", "rest"]: await rest()
	print("LANTERN TOWN %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)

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
			var p := a.lerp(b, float(k) / n); var g: float = lv.terrain.ground_y(p.x, p.y); var on := floor_at(Vector3(p.x, g, p.y), 4.5 if absf(p.x) < 14.0 and p.y > 12.0 and g < -0.3 else 1.5, 2.0); way.append(Vector3(p.x, maxf(g, on), p.y))
	return way

## The roads the land tool made, along their own middles (every second one if it's shared out: [part] of 2).
func roads(part: int) -> void:
	var all: Array = LAND.land().roads
	for i in range(part, all.size(), 2):
		var r: Dictionary = all[i]; var way := []
		for k in r.line.at.size(): var p: Vector2 = r.line.at[k]; way.append(Vector3(p.x, r.line.y[k], p.y))
		await both(main.stiffles, "%s from %s to %s" % [r.kind, way[0].snappedf(0.1), way[-1].snappedf(0.1)], way)

func ways() -> void:
	var s = main.stiffles; await roads(0)
	await both(s, "up from Jade Valley and in at the West Gate", line([Vector2(-34, -6.4), Vector2(-28.5, -4.4), Vector2(-24.5, 2.0), Vector2(-20, 1.6), Vector2(-15.2, 1.4), Vector2(-10.5, 0.9), Vector2(-5, 1.4)]))
	await both(s, "over the stone bridge and down Canal Street", line([Vector2(0, 10.6), Vector2(0, 14), Vector2(0, 18.2), Vector2(0, 22.6), Vector2(0.4, 31), Vector2(1.4, 41), Vector2(0.9, 51), Vector2(0.3, 58.6)]))
	await both(s, "on up to the old terrace", line([Vector2(0.4, -25.6), Vector2(0.2, -31)]))

func hill() -> void:
	var s = main.stiffles; await roads(1)
	await both(s, "from the road to Casey's porch", line([Vector2(8.4, -1.8), Vector2(11.5, -2.6)]) + line([Vector2(21.4, -4.8), Vector2(22.4, -6.4), Vector2(22.6, -8.4)]))
	await both(s, "over the ice", line([Vector2(-33.0, 54.4), Vector2(-31.4, 58.6), Vector2(-28.4, 60.0)]))
	await both(s, "from the bridges to the farm", line([Vector2(39.0, 26.6), Vector2(43.0, 26.8)])); await both(s, "from the wooden bridge to the farm", line([Vector2(39.6, 46.8), Vector2(42.6, 42.4)]))
	for b in TOWN.LITTLE: await both(s, "over the little bridge at %s" % b[0], line([b[0] + Vector2(2.4, 0), b[0], (b[0] + b[1]) * 0.5, b[1]]))

## In at every door, and out again.
func doors() -> void:
	var s = main.stiffles
	for h in TOWN.HOUSES + [TOWN.PAGODA]:
		var house: Node3D = town.made[h[0]]; var so: Dictionary = house.get_meta("sockets", {})
		if not so.has("door"): check(false, "%s has a door" % h[0]); continue
		var door: Vector3 = house.to_global(so.door); var out: Vector3 = house.global_basis.z; var from := door + out * 2.2; from.y = floor_at(from, 1.5, 4.0)
		var got: String = await walk(s, [from, door - out * 0.9]); check(got == "", "in at %s's door %s" % [h[0], got])

func edge() -> void:
	var holes := 0; var steps := 0; var seams := 0; var worst := 0.0; var where := Vector3.ZERO; var line_: Array = LAND.EDGE; var middle := Vector2(4, 24)
	for i in line_.size():
		var a: Vector2 = line_[i]; var b: Vector2 = line_[(i + 1) % line_.size()]; var along := (b - a).normalized(); var out := Vector2(along.y, -along.x); if out.dot(middle - (a + b) * 0.5) > 0.0: out = -out
		for j in int(a.distance_to(b) / 0.7):
			var prev := {}
			for k in 44:
				var p: Vector2 = a + along * 0.7 * j + out * (3.3 - k * 0.15); var near: float = lv.terrain.ground_y(p.x, p.y)
				if near > 14.0 or near < -8.0 or not Rect2(-218, -238, 376, 346).has_point(p): prev = {}; continue                # (up the cliffs and down in the gorge nobody walks)
				var skip: Array[RID] = []; var hit := {}
				for tries in 6:                                                    # (through whatever's standing there, down to the ground)
					var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, near + 3.0, p.y), Vector3(p.x, near - 4.0, p.y), 1); ray.exclude = skip; hit = space.intersect_ray(ray)
					if hit.is_empty() or (hit.collider.is_in_group("land") and not hit.collider.is_in_group("land_things") and not hit.collider.is_in_group("wayside")) or lv.terrain.is_ancestor_of(hit.collider) or hit.collider.get_parent() == lv: break
					skip.append(hit.rid)
				if hit.is_empty():
					holes += 1
					if holes < 12: print("  hole at ", p.snappedf(0.1), " land ", snappedf(near, 0.1))
				elif hit.collider.get_parent() == lv and absf(hit.position.y - near) > 0.3: prev = {}; continue          # (a wall along the old terrace, not the ground)
				elif not prev.is_empty() and prev.collider != hit.collider:
					seams += 1; var up := absf(hit.position.y - prev.position.y); if up > 0.45 and hit.normal.y > 0.7 and prev.normal.y > 0.7: steps += 1; if steps < 24: print("  step of %.2f at %s, from %s (%s to %s)" % [up, hit.position.snappedf(0.1), prev.position.snappedf(0.1), prev.collider.name, hit.collider.name])
					if up > worst: worst = up; where = hit.position
				prev = hit
	# (up to 45 cm: out on the wild slopes the two grids, 2 m and 1.25 m, can differ by that much in one spot. Where roads cross, land_joins_qa.gd and part=ways have a look)
	check(seams > 100, "went over the join often enough to say (%d)" % seams)
	check(holes == 0, "no hole round the edge (%d)" % holes); check(steps == 0, "no step where the old land takes over (%d, the worst %.2f m at %s)" % [steps, worst, where.snappedf(0.1)])

func rest() -> void:
	var fire = lv.campfires[0]; check(Vector2(fire.global_position.x - 4.0, fire.global_position.z - 2.0).length() < 1.0 and fire.seat_pads.size() == 5, "a checkpoint on the square, with room for five")
	check(lv.houses.size() >= 16, "houses you can go into (%d)" % lv.houses.size()); check(town.pots.size() >= 15 and town.statues.is_empty(), "things to smash (%d), retired character monuments absent (%d)" % [town.pots.size(), town.statues.size()])
	var names := ["Casey", "Carl", "Belton", "Gomez", "Rusty", "Mo", "Ralph", "Alf", "Chef Purrcy", "Moo Shu", "Honey Fern", "Noodles", "Officer Brock", "Ja-Wu"]; var at := {}; var far := {}
	main.stiffles.global_position = Vector3(1.0, 0.6, 5.4); main.stiffles.forced = {"move": Vector3.ZERO}
	for n in names: far[n] = 0.0
	for i in 60 * 40:
		if i % 120 == 0:
			for n in names: var who = main.folk.by_name.get(n); if who: if at.has(n): far[n] += at[n].distance_to(who.global_position)
			for n in names: var who = main.folk.by_name.get(n); if who: at[n] = who.global_position
		await physics_frame
	for n in names:
		var who = main.folk.by_name.get(n); check(who != null, "%s lives here" % n)
		if who == null: continue
		var g := floor_at(who.global_position, 0.25, 1.2); check(LAND.covers(who.global_position.x, who.global_position.z) and absf(g - who.global_position.y) < 0.45, "%s has their feet on the ground at %s (%.2f), went %.1f m" % [n, who.global_position.snappedf(0.1), who.global_position.y - g, far[n]])
