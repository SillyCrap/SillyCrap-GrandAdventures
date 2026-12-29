extends RefCounted
## A crooked boardwalk on posts, for over a marsh, a lake or honey: planks no two alike, logs under them, and old rope for a rail that
## sags from post to post and stirs in the wind. Some of the posts are taller, with a lantern on.
##
##   const BOARDWALK := preload("res://scripts/buildings/boardwalk.gd")
##   var made := BOARDWALK.lay(parent, [Vector3(0, 1, 0), Vector3(6, 1.2, 4), Vector3(14, 1, 5)], {"bed": func(x, z): return terrain.ground_y(x, z)})
##
## The points are where its top goes (the parent's metres); it bends round them by itself. What an order can say:
##   wide 2.3 (metres)      bed  func(x, z) -> how high the ground is under it, for the posts to stand on (or a number)      seed 1
##   rail "rope" | "one" (on the right only) | "none"      open [[from, to], ...] metres along it with no rail, [from, to, -1] for the left only (1 the right)
##   lamps 9.0 metres from lantern to lantern (0 none)      place "marsh" (buildings/places.gd)      wander 0.25 (metres it strays by itself)      age 0..1
##   cliff true: it goes along a rock face (give it `bed`). Where the ground's more than REACH down a post becomes a strut back into the rock, and there's only
##         a rail where you could fall. "heart": Vector2, the middle of a rock it winds round: the struts all go that way
##         "rock": that rock itself, a TriangleMesh (see ledge.gd), so that they really end in it
## Its rails stop you walking off, and you can jump over them. A walk that ends against another leaves the last metre and a half open.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const STEP := 0.31                               # from plank to plank
const POST := 2.5                                # from post to post, about
const REACH := 5.0                               # the longest post along a cliff


static func lay(parent: Node, points: Array, o := {}) -> Node3D:
	var from: Vector3 = points[0]; var line := bend(points, o.get("wander", 0.25), o.get("seed", 1)); var bed := PackedFloat32Array(); var under: Variant = o.get("bed", from.y - 1.2)
	for i in line.size(): bed.append((under.call(line[i].x, line[i].z) if under is Callable else float(under)) - from.y); line[i] -= from
	var feet := PackedVector3Array()                                       # (along a cliff: where each side's post or strut ends up, and INF where nobody can fall)
	if o.get("cliff", false) and under is Callable:
		for i in line.size():
			for w in [-1.0, 1.0]:
				var q: Vector3 = _side(line, i) * float(w); var half: float = o.get("wide", 2.3) * 0.5; var edge: Vector3 = line[i] + q * half; var out: Vector3 = edge + q * 0.12; var g: float = under.call(out.x + from.x, out.z + from.z) - from.y; var safe: bool = under.call(edge.x + q.x * 0.9 + from.x, edge.z + q.z * 0.9 + from.z) - from.y > edge.y - 0.9
				var foot := Vector3(out.x, g - 0.5, out.z)
				if edge.y - g > REACH:
					foot = edge - Vector3.UP * 1.4
					var into: Vector3 = -q; if o.has("heart"): into = Vector3(o.heart.x - from.x - edge.x, 0, o.heart.y - from.z - edge.z).normalized()
					var rock: TriangleMesh = o.get("rock")
					if rock:                                      # (the rock itself: see ledge.gd)
						var there: Vector3 = load("res://scripts/buildings/ledge.gd").hold(rock, edge + from - Vector3.UP * 0.36, o.get("heart", Vector2(edge.x + into.x + from.x, edge.z + into.z + from.z))); foot = there - from if there != Vector3.INF else there
					for k in (0 if rock else 30):
						var at: Vector3 = edge + into * 0.22 * k - Vector3.UP * (0.5 + 0.34 * k); foot = at
						if under.call(at.x + from.x, at.z + from.z) - from.y > at.y + 0.25: break
				feet.append(foot); feet.append(Vector3(1.0 if safe else 0.0, 1.0 if o.has("heart") and edge.y - g > REACH else 0.0, 0))
	o = o.duplicate(); o["feet"] = feet
	var order := {"style": "dock", "place": o.get("place", "marsh"), "seed": o.get("seed", 1)}
	var node := MAKER.own("boardwalk %d" % hash([line, bed, o.get("wide", 2.3), o.get("rail", "rope"), o.get("open", []), o.get("lamps", 9.0), o.get("age", 0.5), feet]), order, _draw.bind(line, bed, o), 90.0)
	node.name = "Boardwalk"; node.position = from; parent.add_child(node); return node


## Round the points, evenly, straying a little.
static func bend(points: Array, wander := 0.25, seed_ := 1) -> PackedVector3Array:
	var fine := PackedVector3Array(); var n := points.size()
	for i in n - 1:
		var a: Vector3 = points[maxi(i - 1, 0)]; var b: Vector3 = points[i]; var c: Vector3 = points[i + 1]; var d: Vector3 = points[mini(i + 2, n - 1)]; var parts := maxi(2, int(b.distance_to(c) / 0.1))
		for k in parts: var p := b.cubic_interpolate(c, a, d, float(k) / parts); p.y = lerpf(b.y, c.y, smoothstep(0.0, 1.0, float(k) / parts)); fine.append(p)
	fine.append(points[-1]); var long := 0.0
	for i in fine.size() - 1: long += fine[i].distance_to(fine[i + 1])
	var many := maxi(2, roundi(long / STEP)); var out := PackedVector3Array(); var at := 0; var run := 0.0; var noise := FastNoiseLite.new(); noise.seed = seed_; noise.frequency = 0.12
	for k in many + 1:
		var want := minf(long * k / many, long - 0.0001)
		while at < fine.size() - 2 and run + fine[at].distance_to(fine[at + 1]) < want: run += fine[at].distance_to(fine[at + 1]); at += 1
		var p := fine[at].lerp(fine[at + 1], clampf((want - run) / maxf(fine[at].distance_to(fine[at + 1]), 0.0001), 0.0, 1.0)); var way := fine[at + 1] - fine[at]; way.y = 0.0
		var ends := smoothstep(0.0, 3.0, minf(want, long - want)); out.append(p + way.normalized().cross(Vector3.UP) * noise.get_noise_1d(want) * wander * 2.0 * ends + Vector3.UP * noise.get_noise_1d(want * 1.7 + 200.0) * 0.12 * ends)
	return out


static func _side(l: PackedVector3Array, i: int) -> Vector3:
	var way := l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]; way.y = 0.0; return way.normalized().cross(Vector3.UP)


## Is there no rail there, [run] metres along, on that side?
static func _gap(o: Dictionary, run: float, side: float) -> bool:
	for g in o.get("open", []): if run >= g[0] and run <= g[1] and (g.size() < 3 or g[2] == int(side)): return true
	return false


static func _draw(s, r: RandomNumberGenerator, look: Dictionary, p, l: PackedVector3Array, bed: PackedFloat32Array, o: Dictionary) -> void:
	var wide: float = o.get("wide", 2.3); var half := wide * 0.5; var rail: String = o.get("rail", "rope"); var long := (l.size() - 1) * STEP; var age: float = o.get("age", 0.5); var lamps: float = o.get("lamps", 9.0)
	for i in l.size():                                                          # planks
		if i > 2 and i < l.size() - 3 and r.randf() < 0.012 + 0.02 * age: continue
		var q := _side(l, i).rotated(Vector3.UP, r.randf_range(-0.07, 0.07)); var a: float = half + r.randf_range(-0.13, 0.16); var b: float = half + r.randf_range(-0.13, 0.16); var c := l[i] + Vector3.DOWN * (0.045 + r.randf() * 0.022); var tip: float = r.randf_range(-0.012, 0.012)
		s.beam(c - q * a + Vector3.UP * tip, c + q * b - Vector3.UP * tip, STEP - r.randf_range(0.02, 0.07), 0.075, ["floor", "floor", "wood", "under"][r.randi() % 4])
	for e in [-0.34, 0.34]:                                                     # the logs they're nailed to
		var under := PackedVector3Array(); for i in range(0, l.size() + 3, 4): var k := mini(i, l.size() - 1); under.append(l[k] + _side(l, k) * e * wide + Vector3.DOWN * 0.19)
		s.tube(under, 0.095, "bark", 6)
	var feet: PackedVector3Array = o.get("feet", PackedVector3Array()); var cliff := not feet.is_empty()
	var posts := maxi(1, roundi(long / POST)); var tops := [[], []]; var next := lamps * 0.4
	for k in posts + 1:
		var i := mini(roundi(float(k) / posts * (l.size() - 1)), l.size() - 1); var q := _side(l, i); var run := i * STEP
		s.beam(l[i] - q * (half + 0.16) + Vector3.DOWN * 0.31, l[i] + q * (half + 0.16) + Vector3.DOWN * 0.31, 0.15, 0.15, "bark")
		for e in 2:
			var w := e * 2.0 - 1.0; var railed: bool = rail != "none" and (rail == "rope" or e == 1) and not _gap(o, run, w) and not (cliff and feet[i * 4 + e * 2 + 1].x > 0.5); var lit: bool = railed and lamps > 0.0 and run >= next and (e == k % 2); var up: float = (2.15 if lit else r.randf_range(0.98, 1.16)) if railed else r.randf_range(-0.02, 0.16)
			var foot := l[i] + q * w * (half + 0.10 + r.randf() * 0.10); foot.y = bed[i] - 0.9; if cliff: foot = feet[i * 4 + e * 2]
			var strut := cliff and (Vector2(foot.x - l[i].x, foot.z - l[i].z).length() < half + 0.05 or feet[i * 4 + e * 2 + 1].y > 0.5); if strut and foot != Vector3.INF: s.beam(l[i] + q * w * (half - 0.05) + Vector3.DOWN * 0.36, foot, 0.17, 0.17, "bark")
			if strut: foot = l[i] + q * w * (half + 0.06) + Vector3.DOWN * 0.62
			var top := l[i] + q * w * (half + 0.03) + Vector3.UP * up + Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.05, 0.05)); var thick := r.randf_range(0.075, 0.10)
			s.tube(PackedVector3Array([foot, foot.lerp(top, 0.5) + Vector3(r.randf_range(-0.03, 0.03), 0, r.randf_range(-0.03, 0.03)), top]), PackedFloat32Array([thick * 1.15, thick * 1.05, thick * 0.92]), "bark", 7); var lean := (top - foot).normalized(); s.tube(PackedVector3Array([top - lean * 0.01, top + lean * 0.03, top + lean * 0.045]), PackedFloat32Array([thick * 0.92, thick * 0.6, 0.005]), "wood", 7)
			if p.snow > 0.05 and railed: s.cushion(Vector2(thick, thick) * 1.9, top + lean * 0.03, 0.03 + 0.10 * p.snow)
			tops[e].append([i, (l[i] + q * w * (half + 0.05)) if railed else Vector3.INF, run])
			if not railed: continue
			for h in [0.90, 0.48]:                                              # (lashed on, twice round)
				var c := foot.lerp(top, clampf((l[i].y + h - foot.y) / (top.y - foot.y), 0.0, 1.0)); var coil := PackedVector3Array()
				for a in 11: coil.append(c + Vector3(cos(a * 1.26), 0, sin(a * 1.26)) * (thick + 0.012) + Vector3.UP * (a - 5) * 0.012)
				s.tube(coil, 0.016, "rope", 4)
			s.solid(Vector3(0.18, 1.1, 0.18), l[i] + q * w * (half + 0.09) + Vector3.UP * 0.5)      # (it doesn't stick out past the ropes: hooves catch on that)
			if lit:
				next = run + lamps; var arm := top - q * w * 0.42 - Vector3.UP * 0.02; s.beam(top - Vector3.UP * 0.10 + q * w * 0.12, arm, 0.07, 0.07, "wood"); s.beam(top - Vector3.UP * 0.42, top - Vector3.UP * 0.10 - q * w * 0.27, 0.05, 0.05, "wood")
				var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, arm - Vector3.UP * 0.05); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.36, 0.55, 0.36), r, look.merged({"lantern": "lantern" if r.randf() < 0.5 else "red_lantern"}, true)); s.at = was; s.lamp(arm - Vector3.UP * 0.4)
	for e in 2:                                                                 # rope from post to post
		for k in tops[e].size() - 1:
			var a: Vector3 = tops[e][k][1]; var b: Vector3 = tops[e][k + 1][1]
			if a == Vector3.INF or b == Vector3.INF or _gap(o, (tops[e][k][2] + tops[e][k + 1][2]) * 0.5, e * 2.0 - 1.0): continue
			for h in [0.90, 0.48]:
				var sag: float = a.distance_to(b) * r.randf_range(0.055, 0.12); var rope := PackedVector3Array(); s.hang(maxf(a.y, b.y) + h, 0.0, 0.8)
				for j in 9: var t := j / 8.0; rope.append(a.lerp(b, t) + Vector3.UP * (h - sag * 4.0 * t * (1.0 - t)))
				s.tube(rope, 0.021 if h > 0.6 else 0.016, "rope", 5); s.unhang()
			s.ramp(a + Vector3.UP * 0.92, b + Vector3.UP * 0.92, 0.22); s.ramp(a + Vector3.UP * 0.45, b + Vector3.UP * 0.45, 0.22)
	var i := 0
	while i < l.size() - 1:                                                     # what you walk on
		var j := mini(i + 1, l.size() - 1); var first := Vector2(l[j].x - l[i].x, l[j].z - l[i].z)      # (as far as it's straight, or a ramp's end stands up like a kerb on the inside of the bend)
		while j < mini(i + 5, l.size() - 1) and absf(first.angle_to(Vector2(l[j + 1].x - l[j].x, l[j + 1].z - l[j].z))) < 0.16: j += 1
		var way := (l[j] - l[i]).normalized() * 0.12; s.ramp(l[i] - way - Vector3.UP * 0.02, l[j] + way - Vector3.UP * 0.02, wide); i = j
