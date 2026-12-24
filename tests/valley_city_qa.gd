extends SceneTree
## The city in the valley south of Lantern Town (scripts/world/valley_city.gd): everything stands on its ground, it meets the land next door
## without a step, the river goes on where the town's ends, nobody can bump into any of it, and it's lean enough.
##   godot --headless --path . --script res://tests/valley_city_qa.gd        (LIGHT_WORLD=1 as on a phone)

var bad := 0


func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "BAD  ", what)
	if not ok: bad += 1


func _initialize() -> void:
	var city = load("res://scripts/world/valley_city.gd"); var slopes = load("res://scripts/world/lower_slopes.gd"); var town = load("res://scripts/world/lantern_land.gd"); town.old = slopes.ground_y
	var next_door := func(x: float, z: float) -> float: return town.ground_y(x, z) if town.covers(x, z) else slopes.ground_y(x, z)
	check(city.there(), "it's been worked out (tools/land/bake_city.gd)"); var it: Resource = load(city.FILE); var land = it.land(); var light: bool = load("res://scripts/visual/how_fine.gd").lite

	# the houses
	var where: Array = city.homes(land.height); check(absi(where.size() - it.notes.many) <= 6, "the file goes with the script (%d homes, %d in the file)" % [where.size(), it.notes.many]); var many := 0; var up := 0; var worst := 0.0
	for q in it.notes.homes:
		var buf: PackedFloat32Array = q[1]
		for k in range(0, buf.size(), 16):
			var pose := Transform3D(Vector3(buf[k], buf[k + 4], buf[k + 8]), Vector3(buf[k + 1], buf[k + 5], buf[k + 9]), Vector3(buf[k + 2], buf[k + 6], buf[k + 10]), Vector3(buf[k + 3], buf[k + 7], buf[k + 11])); many += 1
			var low: float = q[0].get_aabb().position.y; var gap := -INF
			for c in [Vector3(3, 0, 2.6), Vector3(-3, 0, 2.6), Vector3(3, 0, -2.6), Vector3(-3, 0, -2.6)]: var at: Vector3 = pose * c; gap = maxf(gap, pose.origin.y + low - land.height(at.x, at.z))
			worst = maxf(worst, gap)
			if gap > 0.05: up += 1
	check(many == it.notes.many and many > 100, "a city's worth of houses (%d)" % many); check(up == 0, "every one of them has its feet in the ground (%d don't, the worst by %.2f m)" % [up, worst])

	# the edge
	var steps := 0; worst = 0.0; var at := Vector2.ZERO
	for x in range(-84, 88):
		if absf(x + 3.2) < 8.0: continue                                                    # (the river)
		var d: float = land.height(x, 106.0) - next_door.call(x, 106.0)
		if d < -0.02 or d > 0.45: steps += 1
		if absf(d) > absf(worst): worst = d; at = Vector2(x, 106)
	check(steps == 0, "it takes over from the land next door without a step (%d, the worst %.2f m at %s)" % [steps, worst, at])
	var theirs = town.land().rivers[0].line; var ours = land.rivers[0].line if not land.rivers.is_empty() else null
	check(ours == null or absf(theirs.y[-1] - ours.y[0]) < 0.12, "the river goes on at the same height")

	# in the game
	var root_: Node3D = city.put_up(); root.add_child(root_); check(root_.find_children("*", "CollisionObject3D", true, false).is_empty(), "there's nothing to bump into")
	check(not root_.find_children("River*", "MeshInstance3D", true, false).is_empty(), "there's water in the river"); var bare := 0; var homes := 0; var rest := 0
	for n in root_.get_children():
		if n is MultiMeshInstance3D and n.name.begins_with("Homes"): homes += count(n.multimesh.mesh) * n.multimesh.instance_count; bare += int(n.material_override == null)
		if n is MeshInstance3D and n.name.begins_with("Piece"): rest += count(n.mesh); bare += int(n.material_override == null)
	check(bare == 0, "all of it has its finish"); check(homes < (56000 if light else 80000) and rest < 50000, "lean enough: %d triangles of houses, %d of walls, towers and stairs%s" % [homes, rest, " (as on a phone)" if light else ""])
	print("VALLEY CITY ", "PASS" if bad == 0 else "FAIL: %d bad" % bad); quit(0 if bad == 0 else 1)


static func count(m: Mesh) -> int:
	var n := 0
	for k in m.get_surface_count(): var i: int = m.surface_get_array_index_len(k); n += (i if i else m.surface_get_array_len(k)) / 3
	return n
