extends RefCounted
## Three Lantern City, upstairs (docs/three-lantern-city.md): from house to house without touching the street. A rope bridge right over the market square, from the top of THE TIPSY GOAT to the top of
## SNOWDROP NOODLES, with dancers on it (city_life.gd); a covered one over Main Street, just inside the East Gate; little ones between the balconies all along the south side; and the back way out of
## THE TIPSY GOAT, straight onto Paper Street. Which balcony and where along it: city_town.gd's OVER, because the houses have to leave their rails open there.

const LAND := preload("res://scripts/world/city_land.gd")
const TOWN := preload("res://scripts/world/city_town.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PLACE := TOWN.PLACE
const PURPLE := Color("a673ff")
const WIDE := 1.9                    # the bridges
const RAIL := 0.24                   # so far in from the edge of a balcony is its rail


static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	var out := []; var all := Node3D.new(); all.name = "Upstairs"; parent.add_child(all); made["Upstairs"] = all
	for q in TOWN.OVER: out.append([q[0], _over.bind(all, made, q)])
	out.append(["BackDoor", _back.bind(all, made, ground)])
	return out


## Where you step off a balcony: [along] metres from the middle of that side of that floor, [in_] from the very edge.
static func edge(house: Node3D, floor_: int, face: int, along: float, in_ := 0.10) -> Vector3:
	for l in house.get_meta("levels", []):
		if l.floor == floor_ and l.part == 0: return house.transform * (l.at * (Basis(Vector3.UP, PI * 0.5 * face) * Vector3(along, -0.02, (l.half.x if face % 2 else l.half.y) - in_)))
	return Vector3.INF


static func _over(all: Node3D, made: Dictionary, q: Array) -> void:
	if not (made.has(q[1]) and made.has(q[5])): return
	var a := edge(made[q[1]], q[2], q[3], q[4]); var b := edge(made[q[5]], q[6], q[7], q[8]); if a == Vector3.INF or b == Vector3.INF: push_error("no balcony for " + str(q[0])); return
	var n: Node3D
	if q[9] == "rope": n = load("res://scripts/props/rope_bridge.gd").new().build(a, b, q[10], true, false); one(n); _hung(n)
	else:
		var ends := []; for e in [[q[1], q[2], q[3], q[4], 1.0], [q[5], q[6], q[7], q[8], -1.0]]: for k: float in [-1.0, 1.0]: ends.append(edge(made[e[0]], e[1], e[2], e[3] + k * e[4] * WIDE * 0.5, RAIL))
		n = span(ends, q[9], q[10])
	n.name = q[0]; n.set_meta("ends", PackedVector3Array([a, b])); all.add_child(n); made[q[0]] = n


## A bridge with its ends cut to fit: houses hardly ever stand square to each other, and a square bridge would have a corner in somebody's balcony, with a rail on it.
## [corners]: one end left and right, the other end left and right (as you go). [kind]: "arched", "covered" or "boards" (two balconies that all but touch, no rails).
static func span(corners: Array, kind: String, seed_: int) -> Node3D:
	var a: Vector3 = (corners[0] + corners[1]) * 0.5; var b: Vector3 = (corners[2] + corners[3]) * 0.5; var x := Vector3(b.x - a.x, 0, b.z - a.z).normalized(); var home := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), (a + b) * 0.5); var c := corners.map(func(p): return (home.affine_inverse() * p).snappedf(0.01))
	var long := Vector2(b.x - a.x, b.z - a.z).length(); var arch := 0.0 if kind == "boards" else 0.12 + long * 0.035
	var n := MAKER.own("span %s %s" % [kind, hash(c)], {"style": "teahouse", "seed": seed_, "place": PLACE}, func(s, r, look, _p):
		s.floor_y = -60.0; s.storey = 100.0; var white: float = s.snow
		var rise: float = b.y - a.y; var flat := RAIL / long                                  # (level as far as the edge of the higher balcony, or that'd be a lip)
		var at := func(u: float, k: float) -> Vector3:
			var p: Vector3 = c[0].lerp(c[2], u).lerp(c[1].lerp(c[3], u), (k + 1.0) * 0.5); var w := clampf(u / (1.0 - flat) if rise > 0.0 else (u - flat) / (1.0 - flat), 0.0, 1.0); p.y = lerpf(-rise * 0.5, rise * 0.5, w) + arch * 4.0 * w * (1.0 - w) + 0.012; return p
		var many := maxi(3, int(long / (0.9 if s.low else 0.24)))
		for i in many:
			var u := (i + 0.5) / many; var over: Vector3 = at.call(u, 1.0) - at.call(u, -1.0); var on: Vector3 = at.call(u + 0.01, 0.0) - at.call(u - 0.01, 0.0); var z := over.normalized(); var up := z.cross(on).normalized(); s.another()
			s.box(Vector3(long / many * 0.96, 0.06, over.length() + (0.0 if s.low else 0.03 * float(i * 5 % 3))), at.call(u, 0.0) - Vector3(0, 0.03, 0), "floor", Basis(up.cross(z), up, z))
		var parts := maxi(2, int(long / 0.8))
		var cuts := range(parts + 1).map(func(i): return float(i) / parts) + [flat if rise <= 0.0 else 1.0 - flat]; cuts.sort()
		for i in cuts.size() - 1:
			var u: float = cuts[i]; var v: float = cuts[i + 1]; if v - u < 0.01: continue
			var slab := PackedVector3Array(); for w: float in [u, v]: for k: float in [-1.0, 1.0]: for y: float in [0.0, -0.2]: slab.append(at.call(w, k) + Vector3(0, y, 0))
			s.hull(slab); if kind == "boards": continue
			for k: float in [-1.0, 1.0]:
				var side := PackedVector3Array(); for w: float in [u, v]: for e: float in [0.96, 1.04]: for y: float in [-0.05, 0.95]: side.append(at.call(w, k * e) + Vector3(0, y, 0))
				s.hull(side)
		if kind == "boards": return
		var posts := maxi(1, roundi(long / 1.5)); var bits := 3 if s.low else 9
		for k: float in [-1.0, 1.0]:
			for i in bits:
				var p: Vector3 = at.call(float(i) / bits, k); var q: Vector3 = at.call((i + 1.0) / bits, k); s.beam(p + Vector3.DOWN * 0.15, q + Vector3.DOWN * 0.15, 0.13, 0.26, "post"); s.beam(p + Vector3.UP * 0.88, q + Vector3.UP * 0.88, 0.08, 0.08, "post")
				if not s.low: s.beam(p + Vector3.UP * 0.45, q + Vector3.UP * 0.45, 0.045, 0.045, "wood")
			for i in posts + 1:
				var p: Vector3 = at.call(float(i) / posts, k); s.stand(Vector3(0.12, 1.05, 0.12), p, "post"); s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.085, 0.05), Vector2(0.06, 0.11), Vector2(0, 0.17)]), p + Vector3(0, 1.05, 0), "gold", 8); s.cushion(Vector2(0.15, 0.15), p + Vector3(0, 1.12, 0), white * 0.1)
		for i in (0 if s.low else maxi(1, posts - 1)):                                    # lanterns underneath, for whoever's in the street
			var was: Transform3D = s.at; s.at = was * Transform3D(Basis(), at.call((i + 1.0) / posts if posts > 1 else 0.5, 0.0) - Vector3(0, 0.25, 0)); MAKER.PIECES._hanging_round_lantern(s, Vector3.ONE, r, look); s.at = was
		if kind == "covered":
			var bays := maxi(1, roundi(long / 2.2)); var top := 2.85 + arch
			for k: float in [-1.0, 1.0]:
				var foot := func(u: float) -> Vector3: return c[0].lerp(c[2], u) if k < 0.0 else c[1].lerp(c[3], u)
				for i in bays + 1: s.stand(Vector3(0.14, top, 0.14), foot.call(lerpf(0.012, 0.988, float(i) / bays)), "post")
				s.beam(foot.call(0.0) + Vector3.UP * (top - 0.1), foot.call(1.0) + Vector3.UP * (top - 0.1), 0.12, 0.2, "trim")
				for i in (0 if s.low else bays):                          # fretwork under the beam
					for y: float in [0.27, 0.45]: s.beam(foot.call((i + 0.04) / bays) + Vector3.UP * (top - y), foot.call((i + 0.96) / bays) + Vector3.UP * (top - y), 0.04, 0.035, "trim2")
					for j in 7: s.box(Vector3(0.03, 0.2, 0.04), foot.call((i + 0.08 + 0.14 * j) / bays) + Vector3.UP * (top - 0.36), "trim2")
			var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, atan2(b.y - a.y, long)), Vector3.ZERO); MAKER.PIECES._little_roof(s, long + 0.1, WIDE + 1.1, top); s.at = was
		, 110.0)
	n.transform = home; return n


## Everything on a rope bridge that never moves by itself, in one go: it's a hundred beams, and a phone would draw them one by one.
static func one(bridge: Node3D) -> void:
	var by := {}
	for m in bridge.get_children(): if m is MeshInstance3D and m.mesh != null: by.get_or_add(m.material_override if m.material_override else m.mesh.surface_get_material(0), []).append(m)
	for mat in by:
		var st := SurfaceTool.new(); for m: MeshInstance3D in by[mat]: for i in m.mesh.get_surface_count(): st.append_from(m.mesh, i, m.transform)
		var n := MeshInstance3D.new(); n.name = "Timber"; n.mesh = st.commit(); n.material_override = mat; for m in by[mat]: bridge.remove_child(m); m.free()
		bridge.add_child(n, true)


## What hangs on the one over the square: lanterns under it, every other one purple, and at either end a notice nobody's ever minded.
static func _hung(b) -> void:
	var way := Vector3(b.b.x - b.a.x, 0, b.b.z - b.a.z).normalized(); var side := Vector3(way.z, 0, -way.x); var at: Array = [0.14, 0.32, 0.5, 0.68, 0.86].map(func(t): return b.point(t) - b.a)
	for k in 2:                                                   # (two colours are two pieces)
		var some := []; for i in at.size(): if i % 2 == k: some.append(at[i])
		var n := MAKER.own("dancing bridge lanterns %d %d" % [k, hash(some)], {"style": "teahouse", "seed": 3 + k, "place": PLACE.merged({"snow": 0.0}, true), "colours": {"lantern": PURPLE} if k else {}}, func(s, _r, _look, _p):
			s.floor_y = -60.0; s.storey = 100.0
			for p: Vector3 in some:
				for e: float in [-1.0, 1.0]:
					var q := p + side * e * 1.02 + Vector3.DOWN * 0.44; s.another(); s.hang(q.y, 0.4, 0.5); s.tube(PackedVector3Array([q, q + Vector3.DOWN * 0.34]), 0.014, "rope", 5); s.egg(q + Vector3.DOWN * 0.56, Vector3(0.23, 0.24, 0.23), "lantern", Basis(), 14, 9)
					for y: float in [-0.34, -0.80]: s.turned(PackedVector2Array([Vector2(0.0, y - 0.03), Vector2(0.10, y - 0.03), Vector2(0.10, y + 0.03), Vector2(0.0, y + 0.03)]), q, "wood", 10)
					s.tube(PackedVector3Array([q + Vector3.DOWN * 0.82, q + Vector3.DOWN * 1.06]), 0.022, "chilli", 5); s.unhang(), 130.0); n.name = "Lanterns%d" % k; n.position = b.a; b.add_child(n)
	for e in 2:
		var foot: Vector3 = [b.a, b.b][e]; var out: Vector3 = way * (-1.0 if e == 0 else 1.0)
		var n := MAKER.own("no dancing", {"style": "dock", "place": PLACE, "seed": 5}, func(s, _r, _look, _p): s.floor_y = -60.0; s.storey = 100.0; s.box(Vector3(0.92, 0.34, 0.045), Vector3.ZERO, "sign"); s.box(Vector3(0.98, 0.05, 0.08), Vector3(0, 0.19, 0), "wood"), 50.0)
		n.name = "NoDancing%d" % e; n.position = foot + side * 1.02 * (1.0 if e == 0 else -1.0) + Vector3.UP * 1.28 + out * 0.15; n.rotation.y = atan2(out.x, out.z); b.add_child(n)
		var l := Label3D.new(); l.text = "NO DANCING\non the bridge. or near it."; l.font_size = 64; l.pixel_size = 0.00112; l.outline_size = 0; l.modulate = Color("f0dfb8"); l.position.z = 0.03; l.double_sided = false; l.visibility_range_end = 22.0; n.add_child(l)


## Out the back of the inn, one floor up, and you're on Paper Street: that's how steep it is here.
static func _back(all: Node3D, made: Dictionary, ground: Callable) -> void:
	if not made.has("TipsyGoat"): return
	var a := edge(made.TipsyGoat, 1, 2, TOWN.BACK_DOOR); var b := Vector3(TOWN.BACK_WAY[0].x, 0, TOWN.BACK_WAY[0].z); b.y = float(ground.call(b.x, b.z)) + 0.05; var flat := Vector3(b.x - a.x, 0, b.z - a.z); var x := flat.normalized()
	var n := MAKER.piece("bridge", "arched", Vector3(snappedf(flat.length() + 0.2, 0.05), snappedf(b.y - a.y, 0.05), 1.7), {"seed": 2, "style": "teahouse", "place": PLACE}, 80.0); n.transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), (a + b) * 0.5)
	n.name = "BackDoor"; n.set_meta("ends", PackedVector3Array([a, b])); all.add_child(n); made["BackDoor"] = n
	load("res://scripts/buildings/paving.gd").street(all, LAND._flat(TOWN.BACK_WAY), 1.7, ground, {"name": "BackWay", "seed": 74, "size": 0.7, "place": TOWN.SWEPT, "missing": 0.12, "kerb": false})


## Is a string from house to house in the way of whoever walks over one of the bridges?
static func in_the_way(string: Node3D, made: Dictionary) -> bool:
	var box := AABB(); var got := false
	for m: MeshInstance3D in string.find_children("*", "MeshInstance3D", true, false):
		var at := m.transform; var up: Node = m.get_parent()                       # (the town's put together before it's in the world: no global_transform yet)
		while up != string: at = (up as Node3D).transform * at; up = up.get_parent()
		var one_: AABB = at * m.get_aabb(); box = one_ if not got else box.merge(one_); got = true
	if not got: return false
	var t := string.transform; var u := t * Vector3(box.position.x, 0, 0); var v := t * Vector3(box.end.x, 0, 0); var low := t.origin.y + box.position.y; var high := t.origin.y + box.end.y
	for q in TOWN.OVER:
		if not made.has(q[0]): continue
		var e: PackedVector3Array = made[q[0]].get_meta("ends"); var dir := Vector2(e[1].x - e[0].x, e[1].z - e[0].z).normalized() * 0.4; var side := dir.orthogonal() * 2.9; var a := Vector2(e[0].x, e[0].z) - dir; var b := Vector2(e[1].x, e[1].z) + dir
		if high < minf(e[0].y, e[1].y) - (2.4 if q[9] == "rope" else 0.6) or low > maxf(e[0].y, e[1].y) + 2.9: continue
		for k: float in [-1.0, 0.0, 1.0]: if Geometry2D.segment_intersects_segment(Vector2(u.x, u.z), Vector2(v.x, v.z), a + side * k, b + side * k) != null: return true
	return false
