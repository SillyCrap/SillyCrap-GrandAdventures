extends SceneTree
## The sculpted high mountain (scripts/world/mountain_rock.gd) in the real game:
##   godot --headless --fixed-fps 60 --path . --script res://tests/mountain_rock_qa.gd
## Is the bake still about the ground that's written down? Is what you see what you stand on, are the roads as they were, is there no
## hole in it, no ridge in a dolphin's way, and does it cost no more than it should?
var FALLS; var CITY; var MONKS            # (loaded in run(): they want the game's classes)
var bad := 0
var main


func _initialize() -> void: run.call_deferred()


func say(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("MOUNTAIN ", "PASS " if ok else "BAD  ", what)


func run() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	while main.get("pause") == null or not main.is_processing(): await process_frame
	main.start(0)
	FALLS = load("res://scripts/world/falls_land.gd"); CITY = load("res://scripts/world/city_land.gd"); MONKS = load("res://scripts/world/monk_land.gd")
	for i in 20: await physics_frame
	var high = main.level.high; var ROCK = load("res://scripts/world/mountain_rock.gd"); say(high.rock != null, "there's a baked mountain (assets/land/high_mountain.res)")
	if high.rock == null: quit(1); return
	var astray: Array = ROCK.astray(high); say(astray.is_empty(), "it's about the ground as it's written: %d of %d spots differ%s" % [astray.size(), high.heights.size(), "" if astray.is_empty() else " (run tools/land/mountain.sh) e.g. %s" % [astray.slice(0, 3)]])
	await feet(high); await road(high); flights(high); cost(high)
	print("MOUNTAIN %d bad" % bad); quit(0 if bad == 0 else 1)


func ray(from: Vector3, to: Vector3) -> Dictionary: return main.level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## What the scripts think the ground's height is, and what's there.
func feet(high) -> void:
	var land = high.get_meta("land"); var kept: PackedFloat32Array = land.g.layer("kept"); var open: PackedByteArray = high.rock.notes.open; var off := []; var none := []; var n := 0; var dice := RandomNumberGenerator.new(); dice.seed = 5; var ground: PhysicsBody3D = high.get_node("Land/Ground")
	for k in 4000:
		var x := dice.randf_range(-255, 255); var z := dice.randf_range(-995, -244); var i := roundi((x - land.g.from.x) / 2.0); var j := roundi((z - land.g.from.y) / 2.0); var c: int = j * high.rock.w + i; var y: float = high.land_face_y(x, z)
		if z > -310.0 and FALLS.rim(Vector2(x, z)) > -5.0: continue                # (where Two Falls Camp comes up out of it)
		if CITY.BOX.grow(6.0).has_point(Vector2(x, z)) and CITY.rim(Vector2(x, z)) > -5.0: continue      # (and Three Lantern City)
		if MONKS.BOX.grow(6.0).has_point(Vector2(x, z)) and MONKS.rim(Vector2(x, z)) > -5.0: continue      # (and the Monk Forest)
		if open[c] or open[c - 1] or open[c - high.rock.w] or open[c + 1] or open[c + high.rock.w]: continue
		var hit := {}; var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 9, z), Vector3(x, y - 9, z), 1); var out: Array[RID] = []
		for go in 12:
			q.exclude = out; hit = high.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty() or hit.collider == ground: break
			out.append(hit.rid)
		n += 1; var still := true; for e in [c - 1, c + 1, c - high.rock.w, c + high.rock.w, c - 1 - high.rock.w, c + 1 + high.rock.w, c - 1 + high.rock.w, c + 1 - high.rock.w]: still = still and kept[e] > 0.98
		if hit.is_empty(): none.append(Vector3(x, y, z).round()); continue
		var flat: float = land.g.normal(x, z).y; var far: float = absf(hit.position.y - y) * (flat if flat < 0.64 else 1.0)      # (on a cliff: how far from its face)
		if still and kept[c] > 0.98 and far > (0.12 if flat >= 0.64 else 1.6): off.append([Vector3(x, y, z).round(), snappedf(hit.position.y - y, 0.01)])
	say(none.size() <= n / 200, "no holes in it: %d of %d looked at%s" % [none.size(), n, "" if none.is_empty() else " %s" % [none.slice(0, 6)]]); say(off.is_empty(), "beside the roads and houses the ground's where the scripts say: %d off %s" % [off.size(), off.slice(0, 5)])


## Down the middle of the trail and a stride to either side: as it's written, and nothing on it.
func road(high) -> void:
	var worst := 0.0; var at := Vector3.ZERO; var blocked := []
	for i in high.TRAIL.size() - 1:
		if high._bridged(i): continue
		var a: Vector3 = high.TRAIL[i]; var b: Vector3 = high.TRAIL[i + 1]; var from := Vector2(a.x, a.y); var to := Vector2(b.x, b.y); var way := (to - from).normalized()
		for s in int(from.distance_to(to) / 2.0) + 1:
			for side in [-1.5, 0.0, 1.5]:
				var p: Vector2 = from + way * s * 2.0 + way.orthogonal() * side
				if p.y > -262.0 or FALLS.covers(p.x, p.y): continue                   # (Two Falls Camp's own ground: two_falls_qa)
				if CITY.covers(p.x, p.y): continue                                    # (Three Lantern City's: three_lantern_city_qa)
				if high.rebuilt(p.x, p.y): continue                                   # (and Lantern Pass's: lantern_pass_qa)
				var y: float = high.land_face_y(p.x, p.y); var was: float = _written(high, p.x, p.y)
				if absf(y - was) > worst: worst = absf(y - was); at = Vector3(p.x, y, p.y)
				var hit := ray(Vector3(p.x, y + 1.7, p.y), Vector3(p.x, y + 0.35, p.y))
				if not hit.is_empty() and high.get_node("Land").is_ancestor_of(hit.collider): blocked.append([Vector3(p.x, y, p.y).round(), str(hit.collider.name)])
	say(worst < 0.06, "the trail's just as it was written (%.2f m off at most, %s)" % [worst, at.round()]); say(blocked.is_empty(), "no rock or tree on the trail: %d %s" % [blocked.size(), blocked.slice(0, 5)]); await process_frame


func _written(high, x: float, z: float) -> float:
	var h: PackedFloat32Array = high.rock.notes.written; var fx: float = (x - high.X0) / 4.0; var fz: float = (z - high.Z0) / 4.0; var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j; var a: int = j * high.w + i
	return h[a] + (h[a + 1] - h[a]) * u + (h[a + high.w] - h[a]) * v if u + v <= 1.0 else h[a + 1 + high.w] + (h[a + high.w] - h[a + 1 + high.w]) * (1.0 - u) + (h[a + 1] - h[a + 1 + high.w]) * (1.0 - v)


## The dolphins' ways, well clear of the new rock (where it was clear before).
func flights(high) -> void:
	var hits := []; var n := 0
	for boat in main.level.find_children("*", "Node", true, false):
		var ways := []
		if boat.has_method("circuit_point") and boat.get("stops") != null: for leg in boat.stops.size(): for i in range(8, 93): ways.append([boat.circuit_point(leg, i / 100.0), 12.0])
		if boat.has_method("_far_course"): for pod in boat._pods: for i in 90: ways.append([boat._far_course(pod, i * TAU / 90.0), 8.0])
		for q in ways:
			var p: Vector3 = q[0]
			if absf(p.x) > 258.0 or p.z < -998.0 or p.z > -246.0: continue
			n += 1; var y: float = high.land_face_y(p.x, p.z)
			if y > p.y - q[1] and _written(high, p.x, p.z) < y - 1.0: hits.append([str(boat.name), p.round(), roundf(y)])
	say(hits.is_empty(), "nothing in the dolphins' way: %d of %d %s" % [hits.size(), n, hits.slice(0, 5)])


func cost(high) -> void:
	var near := 0; var nodes: int = high.get_node("Land").find_children("*", "", true, false).size(); var most := 0
	for c in high.rock.cells: var t: int = c[0].surface_get_array_index_len(0) / 3; near += t; most = maxi(most, t)
	var size := FileAccess.get_file_as_bytes(load("res://scripts/world/mountain_rock.gd").FILE).size() / 1048576.0
	say(most < 24000 and near < 1800000 and (size < 30.0), "it isn't too heavy: %d triangles up close, %d in the fullest cell, %d nodes, %.0f MB" % [near, most, nodes, size])
