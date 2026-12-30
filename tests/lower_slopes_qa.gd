extends SceneTree
## The sculpted land round the lower places (scripts/world/lower_slopes.gd) in the real game:
##   godot --headless --fixed-fps 60 --path . --script res://tests/lower_slopes_qa.gd
## Is the bake still about the ground that's written down? Is what you see what you stand on, are the roads as they were, does it meet its
## neighbours without a gap or a step, is the way down to the Queen open, and does it cost no more than it should?
var bad := 0
var main


func _initialize() -> void: run.call_deferred()


func say(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("SLOPES ", "PASS " if ok else "BAD  ", what)


func run() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	while main.get("pause") == null or not main.is_processing(): await process_frame
	main.start(0)
	for i in 20: await physics_frame
	var MINE = load("res://scripts/world/lower_slopes.gd"); say(MINE.there(), "there's a baked land (assets/land/lower_slopes.res)")
	if not MINE.there(): quit(1); return
	written(MINE); feet(MINE); joins(MINE); bees(); cost(MINE)
	print("SLOPES %d bad" % bad); quit(0 if bad == 0 else 1)


## The first solid thing of the world's own ground under [from], down to [low]; whatever's built on it is looked through.
func ground(from: Vector3, low: float) -> Dictionary:
	var space = main.level.get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.create(from, Vector3(from.x, low, from.z), 1); var out: Array[RID] = []
	for go in 16:
		q.exclude = out; var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or main.level.terrain.is_ancestor_of(hit.collider) or hit.collider.name == "Ground": return hit
		out.append(hit.rid)
	return {}


## The old ground under it, now and when it was surveyed; and the trails, which stay where they were.
func written(MINE) -> void:
	var it = MINE.baked(); var was: PackedFloat32Array = it.notes.written; var road: PackedFloat32Array = it.land().g.layer("road"); var n := 0; var off := []; var moved := []; var SET: Array = load("res://scripts/terrain.gd").SET_IN; var trails := 0; var OWN := [load("res://scripts/world/pass_land.gd"), load("res://scripts/world/farm_land.gd"), load("res://scripts/world/dock_land.gd"), load("res://scripts/world/canyon_land.gd"), load("res://scripts/world/falls_land.gd")]
	for j in it.d:
		for i in it.w:
			var x: float = it.from.x + i * it.step; var z: float = it.from.y + j * it.step; var k: int = j * it.w + i
			if x < -216 or x > 158 or z > 108 or z < -238 or SET.any(func(p): return p != MINE and p.covers(x, z)): continue
			if OWN.any(func(q): return q.BOX.grow(6.0).has_point(Vector2(x, z)) and q.rim(Vector2(x, z)) > -7.0): continue      # (beside the farm terraces, Cloud Dock and the pass it's their ground the slopes come to meet, not the old one)
			n += 1; var y: float = MINE.old.call(x, z)
			if absf(was[k] - y) > 0.05: off.append(Vector3(x, y, z).round())
			if road[k] > 0.5: trails += 1; if absf(it.h[k] - y) > 0.05: moved.append([Vector3(x, y, z).round(), snappedf(it.h[k] - y, 0.01)])
	say(off.size() <= n / 400, "it's about the ground as it's written: %d of %d spots differ%s" % [off.size(), n, "" if off.is_empty() else " (run tools/land/lower.sh) e.g. %s" % [off.slice(0, 4)]])
	say(moved.is_empty(), "the old trails that are left are where they were: %d of %d moved %s" % [moved.size(), trails, moved.slice(0, 4)])


## What the scripts think the ground's height is, and what's there.
func feet(MINE) -> void:
	var it = MINE.baked(); var g = it.land().g; var kept: PackedFloat32Array = g.layer("kept"); var open: PackedByteArray = it.notes.open; var dice := RandomNumberGenerator.new(); dice.seed = 5; var none := []; var off := []; var n := 0; var flats := 0
	for q in 5000:
		var x := dice.randf_range(-216, 330); var z := dice.randf_range(-236, 200); var c: int = roundi((z - it.from.y) / 2.0) * it.w + roundi((x - it.from.x) / 2.0); var shut := false; var still := true
		for e in [c, c - 1, c + 1, c - it.w, c + it.w, c - it.w - 1, c - it.w + 1, c + it.w - 1, c + it.w + 1]: shut = shut or open[e] != 0; still = still and kept[e] > 0.98
		if shut: continue
		n += 1; var y: float = MINE.ground_y(x, z); var hit := ground(Vector3(x, y + 9, z), y - 9)
		if hit.is_empty(): none.append(Vector3(x, y, z).round()); continue
		if still and g.normal(x, z).y > 0.8: flats += 1; if absf(hit.position.y - y) > 0.15: off.append([Vector3(x, y, z).round(), snappedf(hit.position.y - y, 0.01)])
	say(none.size() <= n / 200, "no holes in it: %d of %d looked at %s" % [none.size(), n, none.slice(0, 5)]); say(off.size() <= flats / 40, "beside the trails the ground's where the scripts say: %d of %d off %s" % [off.size(), flats, off.slice(0, 5)])


## All along where it meets the bog, Jade Valley, Lantern Town, the terraces, the hidden wood and the high mountain: ground everywhere, and
## nowhere a step up that isn't in the lie of the land.
func joins(MINE) -> void:
	var B = load("res://scripts/bee_cave_passage.gd"); var gaps := {}; var steps := {}; var n := 0; var SET: Array = load("res://scripts/terrain.gd").SET_IN
	var whose := func(x: float, z: float) -> String:
		if z < -240.0: return "high mountain"
		if x < -220.0: return "hidden wood"
		if not MINE.BOX.has_point(Vector2(x, z)): return "lower_slopes"
		for p in SET: if p.covers(x, z): return p.resource_path.get_file().get_basename()
		return "old land"
	for z in range(-250, 112, 2):
		for x in range(-226, 164, 2):
			var a: String = whose.call(x, z)
			for way: Vector2 in [Vector2(2, 0), Vector2(0, 2)]:
				var b: String = whose.call(x + way.x, z + way.y)
				if a == b or (a != "lower_slopes" and b != "lower_slopes"): continue
				var other := b if a == "lower_slopes" else a; var last := NAN; var before := 0.0
				for s in 9:
					var p := Vector2(x, z) + way * (s * 0.5 - 1.0) + Vector2(0.07, 0.11)      # (never right on a seam: a ray slips between two edges there)
					if absf(p.x - B.MOUTH.x) < 7.0 and p.y < -136.0 and p.y > -152.0: last = NAN; continue
					var hit := ground(Vector3(p.x, 180, p.y), -140.0); n += 1
					if hit.is_empty(): gaps.get_or_add(other, []).append(Vector2(p.x, p.y)); last = NAN; continue
					if not is_nan(last) and hit.normal.y > 0.8 and before > 0.8 and absf(hit.position.y - last) > 0.75: steps.get_or_add(other, []).append(Vector3(p.x, hit.position.y, p.y).snappedf(0.1))
					last = hit.position.y; before = hit.normal.y
	var holes := 0; for k in gaps: holes += gaps[k].size(); print("SLOPES      gap to ", k, ": ", gaps[k].size(), " ", gaps[k].slice(0, 5))
	var ups := 0      # (the corner with the terraces and Cloud Dock is still the old land: that seam goes when it does)
	for k in steps:
		if k != "old land": ups += steps[k].size()
		print("SLOPES      step to ", k, ": ", steps[k].size(), " ", steps[k].slice(0, 5))
	say(holes == 0, "no gap at any edge (%d looked at, %d gaps)" % [n, holes]); say(ups <= 4, "no steps on level ground at the edges (%d; a ledge or two high up on the cliffs is all right)" % ups)


func bees() -> void:
	var B = load("res://scripts/bee_cave_passage.gd"); var space = main.level.get_world_3d().direct_space_state; var shut := []; var line: PackedVector3Array = B.centerline(); var mine: Node = main.level.terrain.get_node("LowerSlopes")
	for i in line.size() - 1:
		for side in [-2.2, 0.0, 2.2]:
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(line[i] + Vector3(side, 1.5, 0), line[i + 1] + Vector3(side, 1.5, 0), 1))
			if not hit.is_empty() and mine.is_ancestor_of(hit.collider): shut.append(hit.position.snappedf(0.1))
	say(shut.is_empty(), "the way down to the Queen is open %s" % [shut])


func cost(MINE) -> void:
	var near := 0; var plain := 0; for c in MINE.baked().cells: near += c[0].surface_get_array_index_len(0) / 3; plain += c[1].surface_get_array_index_len(0) / 3
	var size := FileAccess.get_file_as_bytes(MINE.FILE).size() / 1048576.0; say(near < 450000 and plain < 70000 and size < 9.0, "it costs %d triangles close up, %d from afar, %.1f MB" % [near, plain, size])
