extends SceneTree
## Do the pieces of land fit together? Every border between two pieces that are set into the world (scripts/terrain.gd, SET_IN): is there ground on
## both sides of it, and does it carry on at the same height, wherever somebody could walk? A step is a jump from one spot to the next, twelve centimetres on, with ground you can walk on either side of it.
## Run it after changing the edge of any place, or the ground near it.
const STEP := 0.35             # as high as anybody steps up without noticing
const LEAN := 0.80             # steeper than this nobody walks
var land; var bad := 0; var space: PhysicsDirectSpaceState3D

func _initialize() -> void: create_timer(200.0).timeout.connect(quit.bind(2)); run.call_deferred()
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print(("ok   " if ok else "BAD  ") + what)

## The ground under (x, z), whatever stands on it. Null if there's none.
func down(x: float, z: float, from: float) -> Variant:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, -90, z), 1); var skip: Array[RID] = []
	for i in 14:
		q.exclude = skip; var h := space.intersect_ray(q)
		if h.is_empty(): return null
		var it: Node = h.collider
		if it is StaticBody3D and not it.is_in_group("land_things") and not it.is_in_group("wayside") and (it.is_in_group("land") or it.is_in_group("snowground") or str(it.name).begins_with("Ground") or str(it.get_parent().name).contains("errain")): return h.position.y
		skip.append(h.rid)
	return null

func run() -> void:
	land = load("res://scripts/terrain.gd").new(); root.add_child(land)                              # (the ground alone: seconds instead of minutes)
	land.build([load("res://scripts/ridge.gd").PEAK])
	for k in ["bog", "jade", "lantern", "farm", "dock", "pass", "canyon", "falls"]: root.add_child(load("res://scripts/world/%s_land.gd" % k).land().build())
	for i in 6: await physics_frame
	space = land.get_world_3d().direct_space_state; var T = load("res://scripts/terrain.gd")
	var only := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("only="): only = a.substr(5)            # (only=jade: just that one)
	for piece in T.SET_IN:
		if only != "" and not piece.resource_path.contains(only): continue
		var who: String = piece.resource_path.get_file().get_basename(); var b: Rect2 = piece.BOX; var n := 0; var holes := []; var steps := []
		for j in range(0, int(b.size.y), 2): for i in range(0, int(b.size.x), 2):
			var p := b.position + Vector2(i + 0.37, j + 0.41); var on: bool = piece.covers(p.x, p.y)
			for way: Vector2 in [Vector2(2, 0), Vector2(0, 2)]:
				var q := p + way
				if piece.covers(q.x, q.y) == on or p.y < -239.0: continue                # (beyond that it's the high mountain, which isn't here: two_falls_qa part=edge)
				var a := p; var c := q                                             # (where exactly the border is)
				for k in 9:
					var m := (a + c) * 0.5
					if piece.covers(m.x, m.y) == on: a = m
					else: c = m
				if absf(a.x + 30.0) > 183.0 or a.y > 104.0: continue                  # (the edge of the world)
				var dir := way.normalized(); var y: float = land.ground_y(a.x, a.y); var got := []; n += 1
				for k in 25: got.append(down(a.x + dir.x * (k - 12) * 0.12 + dir.y * 0.013, a.y + dir.y * (k - 12) * 0.12 + dir.x * 0.013, y + 9.0))
				if got.has(null) and got.all(func(v): return v == null or v > -80.0): got = []; for k in 25: got.append(down(a.x + dir.x * (k - 12) * 0.12 + dir.y * 0.013, a.y + dir.y * (k - 12) * 0.12 + dir.x * 0.013, y + 60.0))      # (inside a cliff: from higher up)
				if got.has(null): holes.append(a.snappedf(0.1)); continue
				var up := 0.0; var where := 0                                      # (the biggest jump from one spot to the next, twelve centimetres on)
				for k in range(5, 18): if absf(got[k + 1] - got[k]) > up: up = absf(got[k + 1] - got[k]); where = k
				var lean: float = maxf(absf(got[where] - got[maxi(where - 5, 0)]) / (0.12 * maxi(mini(where, 5), 1)), absf(got[mini(where + 6, 24)] - got[where + 1]) / (0.12 * maxi(mini(23 - where, 5), 1)))
				if up > STEP and lean < LEAN: steps.append([snappedf(up, 0.01), (a + dir * (where - 11.5) * 0.12).snappedf(0.1)])
		steps.sort_custom(func(u, v): return u[0] > v[0])
		check(holes.is_empty(), "%s: ground on both sides of its edge (%d places looked at, %d without: %s)" % [who, n, holes.size(), holes.slice(0, 8)])
		check(steps.is_empty(), "%s: no step where you'd walk over its edge (%d: %s)" % [who, steps.size(), steps.slice(0, 12)])
	print("LAND JOINS %s" % ("PASS" if bad == 0 else "FAIL")); quit(1 if bad else 0)
