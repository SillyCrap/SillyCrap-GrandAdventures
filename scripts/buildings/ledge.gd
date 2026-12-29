extends RefCounted
## A timber deck of whatever shape there's room for, hung on the side of a rock or out over a drop: planks cut to fit, beams under them, legs where there's ground
## in reach and struts back into the rock where there isn't, and old rope round the edge, that sags and stirs in the wind.
##
##   const LEDGE := preload("res://scripts/buildings/ledge.gd")
##   LEDGE.put(parent, [Vector2(2, -3), Vector2(5, -3), Vector2(6, 1), Vector2(2, 2)], 8.4, {"bed": func(x, z): return ground_y(x, z), "heart": Vector2(0, 0), "open": [3]})
##
## The corners are the parent's metres (x, z), in turn, with no dents in it (two decks for an L). What an order can say:
##   bed     func(x, z) -> how high the ground or the rock is there. Without it, it only has its beams
##   heart   the middle of the rock it hangs on: that's where its struts go
##   rock    the rock itself (a TriangleMesh, where it stands in the world). `bed` only knows how high its top is: where it's undercut, a strut that goes by
##           that ends in the air. With this every strut goes on till it's in the rock, and where there's none to be had it's left out
##   open    edges without a rail: a number (edge 0 goes from corner 0 to corner 1), or [number, from, to] in metres along it
##   lamps   a lantern on every so many posts (0 none)      way   which way the planks lie, radians      seed 1      place "marsh" (buildings/places.gd)      age 0..1
## You can't walk off it where there's rope; you can jump over it.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const POST := 2.0                                # from post to post, about
const REACH := 4.0                               # the longest leg


## Where a strut from [from] ends up, a hand's breadth into the [rock]: straight back towards [heart] if it can, or else off to one side; INF if there's nothing to
## put it against within seven metres or so (a long one's a thick one).
static func hold(rock: TriangleMesh, from: Vector3, heart: Vector2) -> Vector3:
	var back := Vector3(heart.x - from.x, 0, heart.y - from.z).normalized(); var best := Vector3.INF; var least := INF
	for turn: float in [0.0, 0.45, -0.45, 0.9, -0.9]:
		for down: float in [1.35, 1.0, 1.9, 0.75, 0.55]:
			var way := (back.rotated(Vector3.UP, turn) + Vector3.DOWN * down).normalized(); var hit := rock.intersect_ray(from, way)
			if hit.is_empty(): continue
			var long: float = from.distance_to(hit.position); var cost := long * (1.0 + absf(turn) * 0.7 + absf(down - 1.35) * 0.4)
			if long > 0.5 and long < 7.2 and cost < least: least = cost; best = hit.position + way * 0.30
	return best


static func put(parent: Node, corners: Array, y: float, o := {}) -> Node3D:
	var mid := Vector2.ZERO; for c: Vector2 in corners: mid += c / corners.size()
	var line := PackedVector2Array(); for c: Vector2 in corners: line.append(c - mid)
	var rock: TriangleMesh = o.get("rock")
	var posts := []; var bed: Variant = o.get("bed"); var heart: Vector2 = o.get("heart", mid) - mid                # [where, how high the rail is (0 none here), its foot, whether that's a leg]
	for e in line.size():
		var a := line[e]; var b := line[(e + 1) % line.size()]; var long := a.distance_to(b); var n := maxi(1, roundi(long / POST))
		for k in n + 1:
			var q := a.lerp(b, float(k) / n); var gone := _open(o, e, long * k / n, long); var foot := Vector3(q.x, -0.7, q.y); var leg := true
			if bed is Callable:
				var g: float = bed.call(q.x + mid.x, q.y + mid.y) - y
				if g > -REACH: foot.y = minf(g - 0.4, -0.35)
				elif rock:
					var there := hold(rock, Vector3(q.x + mid.x, y - 0.30, q.y + mid.y), heart + mid); leg = false; foot = there - Vector3(mid.x, y, mid.y) if there != Vector3.INF else there
				else:
					leg = false; var way := (heart - q).normalized()
					for i in 34:
						var at := q + way * 0.20 * i; foot = Vector3(at.x, -0.5 - 0.27 * i, at.y)
						if bed.call(at.x + mid.x, at.y + mid.y) - y > foot.y + 0.2: break
						if i == 33: foot = Vector3(q.x, -0.7, q.y)
			posts.append([Vector3(q.x, 0, q.y), 0.0 if gone else 1.0, foot, leg, e])
	var order := {"style": "dock", "place": o.get("place", "marsh"), "seed": o.get("seed", 1)}
	var node := MAKER.own("ledge %d" % hash([line, posts, o.get("lamps", 0), o.get("way", 0.0), o.get("age", 0.5)]), order, _draw.bind(line, posts, o), 90.0); node.name = o.get("name", "Ledge"); node.position = Vector3(mid.x, y, mid.y); parent.add_child(node); return node


static func _open(o: Dictionary, e: int, at: float, _long: float) -> bool:
	for q in o.get("open", []): if (q is int and q == e) or (q is Array and q[0] == e and at > q[1] - 0.01 and at < q[2] + 0.01): return true
	return false


## From where to where it goes at [t] metres across, lengthwise along [way].
static func _cut(line: PackedVector2Array, way: Vector2, t: float) -> Vector2:
	var side := way.orthogonal(); var lo := INF; var hi := -INF
	for i in line.size():
		var a := line[i]; var b := line[(i + 1) % line.size()]; var ta := side.dot(a) - t; var tb := side.dot(b) - t
		if (ta < 0.0) == (tb < 0.0): continue
		var at := way.dot(a.lerp(b, ta / (ta - tb))); lo = minf(lo, at); hi = maxf(hi, at)
	return Vector2(lo, hi)


static func _draw(s, r: RandomNumberGenerator, look: Dictionary, p, line: PackedVector2Array, posts: Array, o: Dictionary) -> void:
	var way := Vector2.from_angle(o.get("way", 0.0)); var side := way.orthogonal(); var lo := INF; var hi := -INF; var age: float = o.get("age", 0.5)
	for q in line: lo = minf(lo, side.dot(q)); hi = maxf(hi, side.dot(q))
	var on := func(along: float, t: float, y: float) -> Vector3: var q := way * along + side * t; return Vector3(q.x, y, q.y)
	var t := lo
	while t < hi - 0.04:                                                        # the planks, no two as long as each other
		var w := minf(r.randf_range(0.24, 0.34), hi - t); var a := _cut(line, way, t + w * 0.15); var b := _cut(line, way, t + w * 0.85); var from := minf(a.x, b.x) if a.x < INF and b.x < INF else minf(a.x, b.x); var to := maxf(a.y, b.y)
		if to > from: var y := -0.045 - r.randf() * 0.02; var tip := r.randf_range(-0.010, 0.010); s.another(); s.beam(on.call(from - r.randf() * 0.12, t + w * 0.5, y - tip), on.call(to + r.randf() * 0.12, t + w * 0.5, y + tip), w - r.randf_range(0.015, 0.05), 0.075, ["floor", "floor", "wood", "under"][r.randi() % 4])
		t += w
	var k0 := INF; var k1 := -INF
	for q in line: k0 = minf(k0, way.dot(q)); k1 = maxf(k1, way.dot(q))
	var many := maxi(2, roundi((k1 - k0) / 1.5))
	for k in many:                                                              # and what they're nailed to
		var at := lerpf(k0 + 0.25, k1 - 0.25, float(k) / (many - 1)); var c := _cut(line, -side, at)
		if c.y > c.x: var a := -side * c.x + way * at; var b := -side * c.y + way * at; s.tube(PackedVector3Array([Vector3(a.x, -0.19, a.y), Vector3(b.x, -0.19, b.y)]), 0.10, "bark", 7)
	for e in line.size(): var a := line[e]; var b := line[(e + 1) % line.size()]; s.beam(Vector3(a.x, -0.17, a.y), Vector3(b.x, -0.17, b.y), 0.12, 0.20, "bark")
	var lamps: int = o.get("lamps", 0); var lit_ := 0; var hull := PackedVector3Array()
	for q in line: hull.append(Vector3(q.x, 0.0, q.y)); hull.append(Vector3(q.x, -0.30, q.y))
	s.hull(hull); var last := Vector3.INF
	for i in posts.size():
		var q: Array = posts[i]; var at: Vector3 = q[0]; var railed: bool = q[1] > 0.0; var foot: Vector3 = q[2]; var twin := last.distance_to(at) < 0.05; last = at; var out := at.normalized()
		if not twin:
			var lit := lamps > 0 and railed and i % lamps == 1; var up := 2.2 if lit else r.randf_range(0.98, 1.16); var thick := r.randf_range(0.075, 0.10)
			if not q[3] and foot != Vector3.INF: var stout := 0.13 + 0.014 * at.distance_to(foot); s.beam(at - Vector3.UP * 0.30, foot, stout, stout, "bark")
			var low: Vector3 = foot if q[3] else at - Vector3.UP * 0.62
			if railed or q[3]:
				var top := at + Vector3.UP * (up if railed else -0.05) + Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.05, 0.05)); s.tube(PackedVector3Array([low, low.lerp(top, 0.5) + Vector3(r.randf_range(-0.03, 0.03), 0, r.randf_range(-0.03, 0.03)), top]), PackedFloat32Array([thick * 1.15, thick * 1.05, thick * 0.92]), "bark", 7)
				if railed:
					s.solid(Vector3(0.24, 1.1, 0.24), at + Vector3.UP * 0.5); s.tube(PackedVector3Array([top - Vector3.UP * 0.01, top + Vector3.UP * 0.05]), PackedFloat32Array([thick * 0.92, thick * 0.4]), "bark", 7)
					if p.snow > 0.05: s.cushion(Vector2(thick, thick) * 1.9, top + Vector3.UP * 0.04, 0.03 + 0.10 * p.snow)
					for h in [0.90, 0.48]:
						var c := low.lerp(top, clampf((h - low.y) / (top.y - low.y), 0.0, 1.0)); var coil := PackedVector3Array(); for a in 11: coil.append(c + Vector3(cos(a * 1.26), 0, sin(a * 1.26)) * (thick + 0.012) + Vector3.UP * (a - 5) * 0.012)
						s.tube(coil, 0.016, "rope", 4)
				if lit:
					var arm := top - out * 0.44 - Vector3.UP * 0.02; s.beam(top - Vector3.UP * 0.10 + out * 0.12, arm, 0.07, 0.07, "wood"); s.beam(top - Vector3.UP * 0.42, top - Vector3.UP * 0.10 - out * 0.27, 0.05, 0.05, "wood"); lit_ += 1
					var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, arm - Vector3.UP * 0.05); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.36, 0.55, 0.36), r, look.merged({"lantern": "lantern" if lit_ % 2 else "red_lantern"}, true)); s.at = was; s.lamp(arm - Vector3.UP * 0.4)
		if i + 1 >= posts.size() or posts[i + 1][4] != q[4] or not railed or posts[i + 1][1] <= 0.0: continue
		var b: Vector3 = posts[i + 1][0]
		for h in [0.90, 0.48]:
			var sag: float = at.distance_to(b) * r.randf_range(0.05, 0.05 + 0.10 * age); var rope := PackedVector3Array(); s.hang(h, 0.0, 0.8)
			for j in 9: var f := j / 8.0; rope.append(at.lerp(b, f) + Vector3.UP * (h - sag * 4.0 * f * (1.0 - f)))
			s.tube(rope, 0.021 if h > 0.6 else 0.016, "rope", 5); s.unhang()
		s.ramp(at + Vector3.UP * 0.92, b + Vector3.UP * 0.92, 0.22); s.ramp(at + Vector3.UP * 0.45, b + Vector3.UP * 0.45, 0.22)
