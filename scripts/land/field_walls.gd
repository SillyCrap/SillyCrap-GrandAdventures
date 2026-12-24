extends RefCounted
## Terraced fields: the walls. features/ground_work.gd cuts a hill into level fields ({"add": "fields", ...}); this finds the line where each one ends, stands a
## dry stone wall along it (every stone's a stone near by, a drawing of them further off), lays the bank over the top that you walk along, and here and there
## lets a few long slabs stick out of the wall for steps. What you see is what you bump into.
##
##   lines(hill, share, box, step) -> [{"at": the line (Vector2s, uphill on the left), "y": how high the field above it is}, ...]
##   build(land, order, root)         done by itself for every "fields" in a land

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const FINE := 0.5                         # metres: how closely the hill's looked at
const GAP := 0.55                         # metres from one point of a wall to the next
const PIECE := 20                         # points to a piece of wall
const STONES := {"cliff": Color(0.50, 0.51, 0.50), "flag": Color(0.60, 0.59, 0.55), "quoin": Color(0.42, 0.44, 0.45), "stone": Color(0.55, 0.52, 0.46), "dark": Color(0.10, 0.10, 0.09)}
const BACK := 1.95                        # how far back the bank on top of it goes


## Where the hill passes a multiple of [step], as far as it's a field there ([share] over a half).
static func lines(hill: Callable, share: Callable, box: Rect2, step: float) -> Array:
	var w := int(box.size.x / FINE) + 1; var d := int(box.size.y / FINE) + 1; var y := PackedFloat32Array(); y.resize(w * d); var on := PackedFloat32Array(); on.resize(w * d)
	for k in w * d: var p := box.position + Vector2(k % w, k / w) * FINE; on[k] = share.call(p); y[k] = hill.call(p) / step if on[k] > 0.0 else -INF
	var next := {}; var spots := {}                                            # from one edge of the net to the next, with uphill on the left
	for j in d - 1:
		for i in w - 1:
			var a := j * w + i; var b := a + 1; var c := a + w; var e := c + 1
			if minf(minf(on[a], on[b]), minf(on[c], on[e])) < 0.5: continue
			for t in [[a, b, c], [b, e, c]]:
				var lo := minf(y[t[0]], minf(y[t[1]], y[t[2]])); var hi := maxf(y[t[0]], maxf(y[t[1]], y[t[2]]))
				for level in range(ceili(lo + 0.0001), floori(hi) + 1):
					var from := -1; var to := -1
					for q in 3:
						var m: int = t[q]; var n: int = t[(q + 1) % 3]
						if (y[m] >= level) == (y[n] >= level): continue
						var key := (mini(m, n) * 3 + (0 if absi(m - n) == 1 else 1 if absi(m - n) == w else 2)) * 64 + level
						if not spots.has(key): spots[key] = box.position + Vector2(m % w, m / w).lerp(Vector2(n % w, n / w), (level - y[m]) / (y[n] - y[m])) * FINE
						if y[m] >= level: to = key
						else: from = key
					if from >= 0 and to >= 0: next[from] = to
	var into := {}; for k in next: into[next[k]] = true
	var out := []; var seen := {}
	for round_ in 2:                                                             # (first the ones with two ends, then the rings)
		for k in next:
			if seen.has(k) or (round_ == 0 and into.has(k)): continue
			var line := PackedVector2Array(); var at: int = k
			while true:
				line.append(spots[at]); seen[at] = true
				if not next.has(at) or seen.has(next[at]): break
				at = next[at]
			if next.has(at) and next[at] == k: line.append(spots[k])
			line = even(line)
			if line.size() > 5: out.append({"at": line, "y": (k % 64) * step})
	return out


## The same line, smoother, with its points GAP apart.
static func even(line: PackedVector2Array) -> PackedVector2Array:
	for round_ in 3:
		var was := line.duplicate(); for i in range(1, line.size() - 1): line[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
	var long := 0.0; for i in line.size() - 1: long += line[i].distance_to(line[i + 1])
	var n := maxi(int(long / GAP), 1); var out := PackedVector2Array(); var gap := long / n; var i := 0; var gone := 0.0
	for k in n + 1:
		while i < line.size() - 2 and gone + line[i].distance_to(line[i + 1]) < k * gap: gone += line[i].distance_to(line[i + 1]); i += 1
		var bit := line[i].distance_to(line[i + 1]); out.append(line[i].lerp(line[i + 1], clampf((k * gap - gone) / maxf(bit, 0.0001), 0.0, 1.0)))
	return out


static func build(land, f: Dictionary, root: Node3D) -> void:
	var all := Node3D.new(); all.name = "FieldWalls"; root.add_child(all); var step: float = f.get("step", 1.5); var body := StaticBody3D.new(); body.name = "FieldBanks"; body.add_to_group("land"); all.add_child(body); var hard := PackedVector3Array(); var r := RandomNumberGenerator.new(); r.seed = land.seed_ + 5
	var place: Dictionary = land.place.duplicate(); place["snow"] = place.get("snow", 0.0) * 0.4; var count := 0; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var laid := 0
	for l in f.lines:
		var at: PackedVector2Array = l.at; var up := PackedVector2Array(); var n := at.size()
		for i in n: up.append((at[mini(i + 1, n - 1)] - at[maxi(i - 1, 0)]).normalized().orthogonal())
		laid += _bank(st, laid, land, at, up, l.y, step, hard)
		for from in range(0, n - 1, PIECE):
			var to := mini(from + PIECE, n - 1)
			if n - 1 - to < 5: to = n - 1
			var mid := Vector3(at[(from + to) / 2].x, l.y - step - 0.28, at[(from + to) / 2].y); var line := PackedVector3Array(); var back := PackedVector3Array()
			for i in range(from, to + 1): line.append(Vector3(at[i].x, l.y, at[i].y) - mid); back.append(Vector3(up[i].x, 0, up[i].y))
			var steps := to - from > 13 and count % 2 == 0; count += 1
			var b := MAKER.own("field wall %d %d" % [land.seed_, count], {"style": "temple", "seed": count % 97, "place": place, "moss": f.get("moss", 0.22), "mud": 0.08, "finishes": STONES}, _wall.bind(line, back, step, [from == 0, to == n - 1], steps), 70.0); b.name = "FieldWall%d" % count; b.position = mid; all.add_child(b)
			if to == n - 1: break
	st.index(); st.generate_tangents(); var m := MeshInstance3D.new(); m.name = "Banks"; m.mesh = st.commit(); m.material_override = land.skin(); body.add_child(m)
	var shape := CollisionShape3D.new(); var solid := ConcavePolygonShape3D.new(); solid.set_faces(hard); shape.shape = solid; body.add_child(shape)


## The bank on top of a wall: trodden along the edge, grass behind, down into the field at the back. (And what you bump into: that, and the wall's face.)
static func _bank(st: SurfaceTool, _laid: int, land, at: PackedVector2Array, up: PackedVector2Array, y: float, step: float, hard: PackedVector3Array) -> int:
	const ROWS := [[0.02, 0.0], [0.10, 0.07], [0.42, 0.07], [0.95, 0.10], [1.45, 0.07], [BACK, -0.16]]
	var n := at.size(); var rows := []; var snow: PackedFloat32Array = land.g.layer("snow")
	for q in ROWS:
		var row := PackedVector3Array()
		for i in n: var p: Vector2 = at[i] + up[i] * float(q[0]); row.append(Vector3(p.x, y - step - 0.3 if q[1] == 0.0 else y + q[1] + (0.025 * land.noise.get_noise_2d(p.x * 9.0, p.y * 9.0) if q[0] > 0.2 else 0.0), p.y))
		rows.append(row)
	for a in rows.size() - 1:
		for i in n - 1:
			var q := [rows[a][i], rows[a][i + 1], rows[a + 1][i + 1], rows[a + 1][i]]
			for k in [0, 1, 2, 0, 2, 3]: hard.append(q[k])
			if a < 1: continue
			for k in [0, 1, 2, 0, 2, 3]:
				var v: Vector3 = q[k]; var far: float = ROWS[a + (1 if k > 1 else 0)][0]; var lies: float = land.g.read(snow, v.x, v.z)
				st.set_normal(Vector3(0, 1, 0) if far < 1.4 else (Vector3(up[i].x, 0, up[i].y) * 0.4 + Vector3.UP).normalized()); st.set_color(Color(0.75 if far < 0.6 else 0.45 if far < 1.2 else 0.05, 0.05, lies * 0.8, 0.35 if far < 0.6 else 0.7 if far < 1.2 else 1.0)); st.set_uv(Vector2.ZERO); st.set_uv2(Vector2(0.12, 0.0)); st.add_vertex(v)
	return n


## A piece of wall: [line] along the top edge of its face, [back] into the hill.
static func _wall(s, r: RandomNumberGenerator, _look, _p, line: PackedVector3Array, back: PackedVector3Array, high: float, ends: Array, steps: bool) -> void:
	var n := line.size(); var low := -high - 0.28; var lean := 0.13
	var on := func(far: float, up: float, out := 0.0) -> Vector3:               # a spot on the face: how far along (in points), how high, how far out of it
		var i := clampi(int(far), 0, n - 2); var t := far - i; var way := back[i].lerp(back[i + 1], t).normalized(); return line[i].lerp(line[i + 1], t) + way * (lean * (up - low) / -low - lean * 0.35 - out) + Vector3.UP * up
	if s.low:
		for i in range(0, n - 1, 2): var j := mini(i + 2, n - 1); s.quad(on.call(i, low), on.call(j, low), on.call(j, 0.10), on.call(i, 0.10), "stone"); s.quad(on.call(i, 0.10), on.call(j, 0.10), line[j] + back[j] * 0.5 + Vector3.UP * 0.10, line[i] + back[i] * 0.5 + Vector3.UP * 0.10, "stone")
		return
	for i in n - 1: s.quad(on.call(i, low, -0.05), on.call(i + 1, low, -0.05), on.call(i + 1, 0.02, -0.05), on.call(i, 0.02, -0.05), "dark")      # (what's behind the cracks)
	var beds := [low]; while beds[-1] < -0.16: beds.append(beds[-1] + r.randf_range(0.17, 0.34) * lerpf(1.3, 0.85, (beds[-1] - low) / -low))      # the beds they lie in: bigger ones at the foot, never quite level
	var spread: float = -low / (beds[-1] - low); for k in beds.size(): beds[k] = low + (beds[k] - low) * spread
	var wave := r.randf() * 9.0; var bed := func(k: int, far: float) -> float: return beds[k] + (0.0 if k == 0 or k == beds.size() - 1 else 0.055 * sin(far * 1.15 + k * 2.4 + wave) + 0.035 * sin(far * 2.7 + k * 5.1 + wave))
	var tall := {}                                                               # (where one's as high as two beds)
	for k in beds.size() - 1:
		var far := -r.randf_range(0.0, 0.7)
		while far < n - 1.0:
			var long := r.randf_range(0.42, 1.3) * (1.25 if k < 2 else 1.0); var a := maxf(far, 0.0); var b := minf(far + long, n - 1.0); far += long
			if n - 1.0 - b < 0.25: b = n - 1.0; far = n
			for q in tall.get(k, []):                                             # (round the ones that stick up from the bed below)
				if a < q.y and b > q.x: b = q.x if a < q.x else b; far = b if a < q.x else q.y; a = a if a < q.x else q.y
			if b - a < 0.14: continue
			var two: bool = k < beds.size() - 2 and long < 0.95 and r.randf() < 0.22; s.another(); _stone(s, r, on, bed, a, b, k, k + (2 if two else 1))
			if two: tall[k + 1] = tall.get(k + 1, []) + [Vector2(a, b)]
	var far := 0.0                                                               # the slabs along the top
	while far < n - 1.0:
		var b := minf(far + r.randf_range(0.7, 1.5), n - 1.0); if n - 1.0 - b < 0.4: b = n - 1.0
		var deep := r.randf_range(0.34, 0.50); var up := r.randf_range(0.075, 0.11); var g := 0.03; s.another()
		var q := [on.call(far + g, 0.0, 0.07), on.call(b - g, 0.0, 0.06), on.call(b - g, 0.0, -deep), on.call(far + g, 0.0, -deep)]; var t := [q[0] + Vector3.UP * up + back[0] * 0.02, q[1] + Vector3.UP * up, q[2] + Vector3.UP * up, q[3] + Vector3.UP * up]
		s.quad(t[0], t[1], t[2], t[3], "flag"); for k in 4: s.quad(q[k], q[(k + 1) % 4], t[(k + 1) % 4], t[k], "flag")
		s.quad(q[3], q[2], q[1], q[0], "flag"); far = b
	for e in 2:
		if ends[e]: s.another(); s.stand(Vector3(0.44, high + 0.44, 0.44), on.call([0.0, n - 1.0][e], low, -0.12), "quoin")
	if steps:                                                                    # long slabs built into it, for legs that can't jump that far
		var up := 5; var foot := r.randf_range(2.0, n - 9.0)
		for k in range(1, up):
			var h := -high + high * k / up; var a := foot + k * 1.02; var p: Vector3 = on.call(a, h, -0.1); var way: Vector3 = back[clampi(int(a), 0, n - 1)]; s.another(); s.beam(p + Vector3.DOWN * 0.07, p - way * 0.92 + Vector3.DOWN * 0.07, 0.52, 0.14, "flag")
			var was: Transform3D = s.at; s.at = was * Transform3D(Basis.looking_at(way, Vector3.UP), p - way * 0.42); s.solid(Vector3(0.62, 0.14, 1.06), Vector3(0, -0.07, 0)); s.at = was


## One stone: no two corners the same, worn round at the edges, some further out than others.
static func _stone(s, r: RandomNumberGenerator, on: Callable, bed: Callable, a: float, b: float, k0: int, k1: int) -> void:
	var g := 0.022; var c := []; var up := func(far: float, k: int, by: float) -> float: return bed.call(k, far) + by
	var w := b - a; var m := (a + b) * 0.5 + r.randf_range(-0.12, 0.12) * w                                         # (eight corners: a bend half way along the top and the foot, and one at either end)
	for q in [[a + g, k0, 0.012], [m, k0, 0.012], [b - g, k0, 0.012], [b - g, -1, 0.0], [b - g, k1, -0.012], [m, k1, -0.012], [a + g, k1, -0.012], [a + g, -1, 0.0]]:
		var y: float = up.call(q[0], q[1], q[2]) if q[1] >= 0 else (bed.call(k0, q[0]) + bed.call(k1, q[0])) * 0.5; var cut := 0.16 if q[1] >= 0 and q[0] != m else 0.0
		c.append(Vector2(q[0] + (m - q[0]) * cut * r.randf_range(0.2, 1.0), y + ((bed.call(k0, m) + bed.call(k1, m)) * 0.5 - y) * cut * r.randf_range(0.2, 1.0)))
	var mid := Vector2(m, (bed.call(k0, m) + bed.call(k1, m)) * 0.5); var out := r.randf_range(0.015, 0.075); var paint: String = ["cliff", "cliff", "flag", "quoin", "stone"][r.randi() % 5]; var rim := []; var edge := []; var top := []
	for v: Vector2 in c: rim.append(on.call(v.x, v.y, -0.05)); var p := v.lerp(mid, 0.10); edge.append(on.call(p.x, p.y, out * 0.55)); p = v.lerp(mid, 0.34); top.append(on.call(p.x, p.y, out + r.randf_range(0.0, 0.022)))
	var heart: Vector3 = on.call(mid.x, mid.y, out + 0.016)
	for k in 8: var l := (k + 1) % 8; s.quad(rim[k], rim[l], edge[l], edge[k], paint); s.quad(edge[k], edge[l], top[l], top[k], paint); s.tri(top[k], top[l], heart, paint)
