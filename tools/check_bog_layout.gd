extends SceneTree
## Run against a full checkout and its imported assets:
## GODOT --headless --path . --script res://tools/check_bog_layout.gd

const LOAD := preload("res://scenes/main.tscn")
const Y := Valley.Y


func _initialize() -> void:
	_run.call_deferred()


func _edge(graph: Dictionary, a: Vector3, b: Vector3) -> void:
	var x := Vector2(a.x, a.z)
	var z := Vector2(b.x, b.z)
	if not graph.has(x):
		graph[x] = []
	if not graph.has(z):
		graph[z] = []
	graph[x].append(z)
	graph[z].append(x)


func _normal_floor(space: PhysicsDirectSpaceState3D, xz: Vector2, intended: float, excluded: Array[RID]) -> Dictionary:
	var at := Vector3(xz.x, intended + 0.71, xz.y)
	var q := PhysicsRayQueryParameters3D.create(at, at - Vector3.UP * 3.9, 1, excluded)
	q.collide_with_areas = false
	q.hit_back_faces = false
	return space.intersect_ray(q)


func _band(label: String, edges: Array, space: PhysicsDirectSpaceState3D, col: BoxShape3D, excluded: Array[RID]) -> Dictionary:
	var total := 0
	var bad := 0
	var span := 0.0
	var max_step := 0.0
	var max_slope := 0.0
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = col
	sq.collision_mask = 1
	sq.collide_with_areas = false
	sq.exclude = excluded
	for e in edges:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var dx := Vector2(b.x - a.x, b.z - a.z)
		var dist := dx.length()
		span += dist
		var spacing := 0.29
		var n := maxi(1, ceili(dist / spacing))
		var prev := INF
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var query := Vector2(p.x, p.z)
			var found := _normal_floor(space, query, p.y, excluded)
			total += 1
			if found.is_empty():
				bad += 1
				print("BOG_NO_FLOOR ", label, " ", p)
				prev = INF
				continue
			var f: Vector3 = found.position
			var slope := rad_to_deg(acos(clampf((found.normal as Vector3).y, -1.0, 1.0)))
			max_slope = maxf(slope, max_slope)
			var delta := absf(f.y - prev) if is_finite(prev) else 0.0
			max_step = maxf(delta, max_step)
			prev = f.y
			sq.transform = Transform3D(Basis.IDENTITY, f + Vector3.UP * (col.size.y * 0.5 + 0.115))
			var overlaps := space.intersect_shape(sq, 3)
			var owners := []
			for o in overlaps:
				var owner := o.collider as Node
				if owner != null and owner.get_parent() is Terrain:
					owners.append("Ground")
				elif owner != null:
					owners.append(str(owner.name))
			# Terrain triangles next to a perfectly legal ramp can intersect a low square toe.
			# Reject hard obstacles; independently require floor grade and step tolerances everywhere.
			var wall := false
			for n0 in owners:
				var nm := String(n0)
				if nm == "Ground" or nm.begins_with("BogRamp") or nm.begins_with("BogDeckJoint") or nm.begins_with("BogShoreLanding") or nm.begins_with("BogBankRamp"):
					continue
				wall = true
			if f.y < p.y - 0.53 or f.y > p.y + 0.44 or delta > 0.27 or slope > 42.0 or wall:
				bad += 1
				print("BOG_SEAM ", label, " at=", p, " floor=", f.y, " step=", delta, " tilt=", slope, " contacts=", owners)
	return {"name": label, "samples": total, "bad": bad, "span": span, "max_step": max_step, "max_tilt": max_slope}


func _run() -> void:
	var root_game = LOAD.instantiate()
	root.add_child(root_game)
	root_game.start(false)
	for i in 5:
		await physics_frame
	var level = root_game.level
	var valley = level.valley
	if valley == null or valley.bog == null or root_game.stiffles == null:
		printerr("BOG_GAME_NOT_READY")
		quit(2)
		return
	if valley.bog.walks.size() != HoneyBog.WALKS.size() or valley.mouth_area == null or valley.cave_entry == Vector3.ZERO:
		printerr("BOG_LAYOUT_OR_CAVE_TRIGGER_MISSING")
		quit(2)
		return
	var pet = root_game.stiffles
	var real_col: BoxShape3D = pet.col.shape as BoxShape3D
	var copy := real_col.duplicate() as BoxShape3D
	copy.size.x *= 0.88
	copy.size.z *= 0.88
	var excluded: Array[RID] = []
	for player in root_game.players:
		if player.pet is CollisionObject3D:
			excluded.append(player.pet.get_rid())
	if not excluded.has(pet.get_rid()):
		excluded.append(pet.get_rid())
	var graph := {}
	var deck_edges := []
	for w in HoneyBog.WALKS:
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var p := Vector3(a.x, Y + float(HoneyBog.DECK_Y[a]), a.y)
		var q := Vector3(b.x, Y + float(HoneyBog.DECK_Y[b]), b.y)
		_edge(graph, p, q)
		deck_edges.append([p, q])
	var trail_edges := []
	for path in HoneyBog.DRY_TRAILS:
		for i in path.size() - 1:
			var a: Vector3 = path[i] + Vector3.UP * Y
			var b: Vector3 = path[i + 1] + Vector3.UP * Y
			_edge(graph, a, b)
			trail_edges.append([a, b])
	var seen := {}
	var queue := [Vector2(-139, -34)]
	while not queue.is_empty():
		var p: Vector2 = queue.pop_front()
		if seen.has(p):
			continue
		seen[p] = true
		for q in graph.get(p, []):
			if not seen.has(q):
				queue.append(q)
	if seen.size() != graph.size() or not seen.has(Vector2(-120, -130.5)) or not seen.has(Vector2(-186, -123)):
		printerr("BOG_UNLINKED ", seen.size(), " of ", graph.size())
		quit(3)
		return
	var deep := 0
	for x in range(-198, -149):
		for z in range(-134, -40):
			for pool in HoneyBog.POOLS:
				if Vector2(x, z).distance_to(Vector2(pool.x, pool.y)) < pool.z * 0.85:
					var expected := lerpf(Y - 0.9, Y, smoothstep(pool.z * 0.5, pool.z, Vector2(x, z).distance_to(Vector2(pool.x, pool.y))))
					if not HoneyBog.sticky(Vector3(x, Y - 0.35, z)) or not is_equal_approx(HoneyBog.shape(x, z, Y), expected):
						printerr("BOG_STICKY_REGRESSION ", x, " ", z)
						quit(4)
						return
					deep += 1
	var space: PhysicsDirectSpaceState3D = pet.get_world_3d().direct_space_state
	var deck := _band("deck", deck_edges, space, copy, excluded)
	var paths := _band("shore", trail_edges, space, copy, excluded)
	var mouth := _band("existing-cave-mouth", [[Vector3(-120, Y, -130.5), Vector3(-120, Y, -137.0)]], space, copy, excluded)
	print("BOG_LAYOUT_PROBE graphs=", seen.size(), " sticky_depth_samples=", deep, " ", deck, " ", paths, " ", mouth)
	quit(0 if deck.bad + paths.bad + mouth.bad == 0 else 5)
