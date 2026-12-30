extends RefCounted
## The wall that holds a terrace up, or a river in: big hewn stones that lean back into the hill, buttresses, a coping, goats' mouths where the wet gets out, and a balustrade so nobody walks
## off it after dark. For any town built up a hill, and for quays.
##
##   const RETAIN := preload("res://scripts/buildings/terrace_wall.gd")
##   RETAIN.put(parent, [Vector3(0, 6, 0), Vector3(20, 6, 0), ...], ground, {"rail": "stone"})
##
## The points are its top edge: where it is, and how high what's up there is. What's down there is on your right as you go along it. ground is func(x, z) -> height, for its foot.
##   rail  "stone" (posts and slabs) | "wood" | "wall" (a plain low one) | "" (none)      gaps [[from, to], ...] metres along it where there's none (stairs come up there)
##   lean 0.09 (metres back for every metre up)      butts 6.5 (metres from one buttress to the next, 0 none)      drains 9.0      lamps 0.0 (metres from one lit niche to the next)
##   rings 0.0 (iron rings to tie a boat to, for a quay)      place "valley"      seed 1      colours {}

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const RAMPART := preload("res://scripts/buildings/rampart.gd")
const LONG := 12.0                                # metres to a piece


static func put(parent: Node, top: Array, ground: Callable, o := {}) -> Node3D:
	var root := Node3D.new(); root.name = o.get("name", "TerraceWall"); parent.add_child(root); var run := 0.0; var n := top.size()
	for i in n - 1:
		var a: Vector3 = top[i]; var b: Vector3 = top[i + 1]; var way := Vector2(b.x - a.x, b.z - a.z); var long := way.length(); if long < 0.05: continue
		way /= long; var frame := Transform3D(Basis(Vector3(way.x, 0, way.y), Vector3.UP, Vector3(-way.y, 0, way.x)), a); var ends := [0.0, 0.0]
		for e in 2:
			var c := i + e; if c == 0 or c == n - 1: continue
			var u := Vector2(top[c].x - top[c - 1].x, top[c].z - top[c - 1].z).angle(); var v := Vector2(top[c + 1].x - top[c].x, top[c + 1].z - top[c].z).angle(); ends[e] = clampf(tan(angle_difference(u, v) * 0.5), -1.2, 1.2) * (1.0 if e == 0 else -1.0)
		var bits := maxi(1, roundi(long / LONG))
		for k in bits:
			var p := long * k / bits; var q := long * (k + 1) / bits; var foot := []; var m := maxi(2, roundi((q - p) / 1.5))
			for j in m + 1:
				var x := lerpf(p, q, float(j) / m); var low := INF
				for z in [0.5, 1.4, 2.2]: var w := frame * Vector3(x, 0, z); low = minf(low, float(ground.call(w.x, w.z)) - a.y)
				foot.append(snappedf(minf(low, -0.4), 0.05))
			var gaps := []; for g in o.get("gaps", []): if g[1] > run + p and g[0] < run + q: gaps.append([g[0] - run - p, g[1] - run - p])
			var order := {"style": "gatehouse", "place": o.get("place", "valley"), "seed": int(o.get("seed", 1)) * 100 + i * 7 + k, "storeys": 1, "age": o.get("age", 0.5), "colours": {"stone": Color("8a8d8b"), "trim_stone": Color("a3a298"), "quoin": Color("94958f")}.merged(o.get("colours", {}), true)}
			var draw := _draw.bind(q - p, foot, [ends[0] if k == 0 else 0.0, ends[1] if k == bits - 1 else 0.0], (b.y - a.y) / long, gaps, o.get("rail", "stone"), o.get("lean", 0.09), [o.get("butts", 6.5), o.get("drains", 9.0), o.get("lamps", 0.0), o.get("rings", 0.0)])
			var node := MAKER.own("terrace wall %d" % hash(draw.get_bound_arguments()), order, draw, 120.0); node.name = "Wall%d_%d" % [i, k]; node.transform = frame * Transform3D(Basis.IDENTITY, Vector3(p, (b.y - a.y) * k / bits, 0)); root.add_child(node)
		run += long
	return root


## Along x from 0 to [long], its top edge at y 0 (and so much higher for every metre along: [rise]), out is +z.
static func _draw(s, r: RandomNumberGenerator, look: Dictionary, p, long: float, foot: Array, ends: Array, rise: float, gaps: Array, rail: String, lean: float, every: Array) -> void:
	var m := foot.size() - 1; var low := 0.0; for f in foot: low = minf(low, f)
	s.floor_y = low; s.storey = -low + 1.2; var ground := func(x: float) -> float: var u := clampf(x / long * m, 0.0, m - 0.001); return lerpf(foot[int(u)], foot[int(u) + 1], fmod(u, 1.0))
	var x_at := func(u: float, d: float) -> float: return lerpf(d * ends[0], long + d * ends[1], u)
	var out := func(y: float) -> float: return 0.12 - y * lean                    # (how far out it is, that much under the top)
	var rows := []; var tiers := 4 if s.low else 7
	for t in tiers + 1:
		rows.append(range(m + 1).map(func(i): var u := float(i) / m; var y: float = lerpf(foot[i] - 0.6, -0.22, float(t) / tiers); var d: float = out.call(y) + (0.0 if t == tiers or i == 0 or i == m else r.randf_range(-0.05, 0.05)); var x: float = x_at.call(u, d); return Vector3(x, y + u * long * rise, d)))
	s.sheet(rows, "stone")
	var a: float = x_at.call(0.0, 0.2); var b: float = x_at.call(1.0, 0.2); var line := func(y: float, z: float, wide: float, deep: float, finish: String) -> void: s.beam(Vector3(a, y + a * rise, z), Vector3(b, y + b * rise, z), wide, deep, finish)
	line.call(-0.10, -0.04, 0.62, 0.24, "trim_stone")
	if not s.low:
		var x := 0.0
		while x < long - 0.2:                                                     # (its coping's laid stone by stone)
			var w := minf(r.randf_range(0.9, 1.5), long - x); if long - x - w < 0.4: w = long - x
			s.box(Vector3(w - 0.03, 0.07, 0.68), Vector3(x + w * 0.5, 0.045 + (x + w * 0.5) * rise, -0.04), "quoin", Basis(Vector3.BACK, atan(rise) + r.randf_range(-0.006, 0.006))); x += w
	for i in m:                                                                  # what you bump into
		var x0 := long * i / m; var x1 := long * (i + 1) / m; var y0: float = minf(foot[i], foot[i + 1]) - 0.6; var q := PackedVector3Array()
		for x in [x0, x1]: q.append_array([Vector3(x, y0, -0.5), Vector3(x, y0, out.call(y0) + 0.02), Vector3(x, 0.08 + x * rise, -0.38), Vector3(x, 0.08 + x * rise, 0.24)])
		s.hull(q)
	if every[0] > 0.0:
		for k in maxi(0, roundi(long / every[0])):
			var x: float = (k + 0.5) * long / maxi(1, roundi(long / every[0])); var y: float = ground.call(x); if y > -1.6: continue
			var top: float = lerpf(y, 0.0, 0.62) if y < -2.6 else -0.5; var w: float = r.randf_range(0.72, 0.9); var base: float = out.call(y - 0.3) + 0.34; s.another()
			s.beam(Vector3(x, y - 0.5 + x * rise, base - 0.34), Vector3(x, top + x * rise, out.call(top) - 0.10), w, 0.72, "quoin"); s.box(Vector3(w + 0.16, 0.16, 0.62), Vector3(x, top + 0.02 + x * rise, out.call(top) + 0.02), "trim_stone", Basis(Vector3.RIGHT, 0.34)); s.solid(Vector3(w, top - y, 0.5), Vector3(x, (top + y) * 0.5 + x * rise, out.call(y) + 0.12))
	if every[1] > 0.0:
		for k in maxi(0, roundi(long / every[1])):
			var x: float = (k + 0.22) * long / maxi(1, roundi(long / every[1])); var y := -0.9; if ground.call(x) > -2.2: continue
			RAMPART._spout(s, Vector3(x, y + x * rise, out.call(y) + 0.02))
			if p.snow > 0.3 and not s.low:                                        # (it's frozen on the way down)
				for i in 3: var t: float = r.randf_range(0.35, 1.1); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, t * 0.6), Vector2(0.05, t)]), Vector3(x + r.randf_range(-0.08, 0.08), y - 0.2 - t + x * rise, out.call(y) + 0.52), "ice", 6)
	if every[2] > 0.0:
		for k in maxi(0, roundi(long / every[2])):
			var x: float = (k + 0.78) * long / maxi(1, roundi(long / every[2])); var y: float = ground.call(x) + 1.7; if y > -0.7: continue
			_niche(s, Vector3(x, y + x * rise, out.call(y)), lean)
	if every[3] > 0.0 and not s.low:
		for k in maxi(1, roundi(long / every[3])):
			var x: float = (k + 0.5) * long / maxi(1, roundi(long / every[3])); var y := maxf(ground.call(x) + 1.3, -1.1); var ring := PackedVector3Array(); for i in 13: ring.append(Vector3(x + 0.15 * sin(TAU * i / 12.0), y - 0.15 + 0.15 * cos(TAU * i / 12.0), out.call(y) + 0.07))
			s.tube(ring, 0.022, "dark", 5); s.box(Vector3(0.10, 0.10, 0.12), Vector3(x, y, out.call(y) + 0.02), "dark")
	if rail != "": _rail(s, r, long, rise, gaps, rail)
	if p.green > 0.05 and low < -2.0 and not s.low:
		var was: Transform3D = s.at; var ivy := PIECES.pick("vine", "gatehouse", r, "climber", p.snow)
		for k in int(long / 7.0 + r.randf()): var x := r.randf_range(1.0, maxf(1.1, long - 1.0)); var y: float = ground.call(x); s.at = was * Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(x, y + 0.1 + x * rise, out.call(y) + 0.02)); PIECES.draw(ivy, s, Vector3(r.randf_range(1.2, 2.2), minf(r.randf_range(1.4, 3.2), -y - 0.4), 0.2), r, look)
		s.at = was


## A little arch in the wall with a light in it.
static func _niche(s, at: Vector3, lean: float) -> void:
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, -lean), at); s.box(Vector3(0.62, 0.70, 0.05), Vector3(0, 0.33, 0.0), "dark"); s.box(Vector3(0.86, 0.12, 0.30), Vector3(0, -0.07, 0.08), "trim_stone")
	for e in [-1.0, 1.0]: s.box(Vector3(0.13, 0.62, 0.20), Vector3(e * 0.37, 0.27, 0.05), "trim_stone")
	for i in 5: var t := lerpf(-1.1, 1.1, i / 4.0); s.box(Vector3(0.24, 0.17, 0.20), Vector3(0.40 * sin(t), 0.56 + 0.24 * cos(t), 0.05), "trim_stone", Basis(Vector3.BACK, -t))
	s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.10, 0.01), Vector2(0.14, 0.10), Vector2(0.13, 0.26), Vector2(0.08, 0.32), Vector2(0.0, 0.33)]), Vector3(0, 0.02, 0.08), "lantern", 8); s.box(Vector3(0.20, 0.03, 0.20), Vector3(0, 0.36, 0.08), "dark"); s.lamp(Vector3(0, 0.25, 0.45)); s.at = was


static func _rail(s, r: RandomNumberGenerator, long: float, rise: float, gaps: Array, kind: String) -> void:
	var from := 0.0; var stops := gaps.duplicate(); stops.sort_custom(func(a, b): return a[0] < b[0]); stops.append([long, long])
	for g in stops:
		var to: float = clampf(g[0], 0.0, long)
		if to - from > 0.5:
			var bays := maxi(1, roundi((to - from) / 1.9)); var each := (to - from) / bays; var z := -0.08
			s.hull(PackedVector3Array([Vector3(from, from * rise, z - 0.12), Vector3(from, from * rise, z + 0.12), Vector3(from, 1.05 + from * rise, z - 0.12), Vector3(from, 1.05 + from * rise, z + 0.12), Vector3(to, to * rise, z - 0.12), Vector3(to, to * rise, z + 0.12), Vector3(to, 1.05 + to * rise, z - 0.12), Vector3(to, 1.05 + to * rise, z + 0.12)]))
			if kind == "wall": s.beam(Vector3(from, 0.38 + from * rise, z), Vector3(to, 0.38 + to * rise, z), 0.36, 0.66, "stone"); s.beam(Vector3(from, 0.76 + from * rise, z), Vector3(to, 0.76 + to * rise, z), 0.50, 0.12, "trim_stone")
			for i in bays + 1:
				if kind == "wall": break
				var x := from + i * each; var y := 0.06 + x * rise; s.another()
				if kind == "wood":
					s.post(Vector3(x, y, z), 1.05, 0.065, "post", 6); s.egg(Vector3(x, y + 1.09, z), Vector3(0.08, 0.07, 0.08), "trim")
					if i < bays: for h in [0.42, 0.92]: s.beam(Vector3(x, y + h, z), Vector3(x + each, y + h + each * rise, z), 0.07, 0.08, "trim")
					if i < bays and not s.low: for k in 4: var q := (k + 0.5) / 4.0; s.beam(Vector3(x + each * q, y + 0.42 + each * q * rise, z), Vector3(x + each * q, y + 0.92 + each * q * rise, z), 0.04, 0.04, "trim")
					continue
				s.stand(Vector3(0.24, 1.0, 0.24), Vector3(x, y - 0.05, z), "quoin"); s.turned(PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.09, 0.05), Vector2(0.13, 0.11), Vector2(0.14, 0.18), Vector2(0.10, 0.26), Vector2(0.0, 0.31)]), Vector3(x, y + 0.95, z), "trim_stone", 6 if s.low else 10)
				if i == bays: continue
				var a := Vector3(x + 0.12, y, z); var b := Vector3(x + each - 0.12, y + each * rise, z); s.beam(a + Vector3.UP * 0.80, b + Vector3.UP * 0.80, 0.17, 0.13, "trim_stone"); s.beam(a + Vector3.UP * 0.30, b + Vector3.UP * 0.30, 0.10, 0.50, "quoin")
				if not s.low: s.beam(a.lerp(b, 0.12) + Vector3(0, 0.31, 0.055), a.lerp(b, 0.88) + Vector3(0, 0.31, 0.055), 0.03, 0.26, "stone"); s.egg(a.lerp(b, 0.5) + Vector3(0, 0.65, 0), Vector3(0.13, 0.09, 0.07), "trim_stone")
		from = maxf(from, minf(g[1], long))
