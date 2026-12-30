extends Node3D
## A flume: a long wooden trough on legs with honey running down it, from wherever it's made to wherever it's drunk. It's meant for honey. Get in and it takes you as well, round the bends
## and off the end.
##
##   load("res://scripts/props/play/flume.gd").put(parent, [Vector3(...), ...], func(x, z): return ground_y(x, z), {})
##
## The points are the middle of its floor, from the top down: it runs through them in one smooth line, and has to go down all the way (a fifth or so is good: 1 m in 5).
##   keep  func(at: Vector2) -> bool: may a leg stand there? (keep them off the street)       each 4.6 (metres from one pair of legs to the next)
##   last 3.0 (how fast it lets you go at the end, m/s: slow drops you in, fast throws you)     pool  (how high what it runs into is)     seed 1     name     place "marsh"     colours {}

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const SYNTH := preload("res://scripts/synth.gd")
const STEP := 0.55                 # metres from one bit of it to the next
const FLOOR := 0.60                # half as wide as its floor is
const TOP := 0.92                  # and as it is across the top
const SIDE := 0.58                 # how high its sides are
const PIECE := 16                  # so many bits to one piece

var line := PackedVector3Array()   # every bit of it, from the top down
var slid := 0                      # (tests)
var last := 3.0
var _going := {}                   # who: [how fast, how far down]
var _near := []
var _look := 0.0
var _box := AABB()


static func put(parent: Node, points: Array, bed: Callable, o := {}) -> Node3D:
	var me = new(); me.name = o.get("name", "Flume"); me.last = o.get("last", 3.0); var c := Curve3D.new()
	for i in points.size(): var slope: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0; c.add_point(points[i], -slope, slope)
	var long := c.get_baked_length(); var n := roundi(long / STEP); for i in n + 1: me.line.append(c.sample_baked(long * i / n, true))
	for i in range(1, n + 1): me.line[i].y = minf(me.line[i].y, me.line[i - 1].y - 0.012)        # (it never stands still)
	me._box = AABB(me.line[0], Vector3.ZERO); for p in me.line: me._box = me._box.expand(p)
	me._box = me._box.grow(1.6); var legs: Array = _legs(me.line, bed, o.get("keep", Callable()), o.get("each", 4.6)); parent.add_child(me)
	for from in range(0, n, PIECE):
		var to := mini(from + PIECE, n); var bits := []; for i in range(from, to + 1): bits.append([me.line[i] - me.line[from], _side(me.line, i)])
		var some := []; for q in legs: if q[0] >= from and q[0] < to: some.append([q[0] - from, q[1] - me.line[from], q[2] - me.line[from]])
		var node := MAKER.own("flume %d" % hash([bits, some, from == 0, to == n]), {"style": "dock", "place": o.get("place", "marsh"), "seed": int(o.get("seed", 1)) * 50 + from, "colours": o.get("colours", {})}, _draw.bind(bits, some, from == 0, to == n), 110.0)
		node.name = "Flume%d" % (from / PIECE); node.position = me.line[from]; me.add_child(node)
	me._honey(o.get("pool", INF)); return me


## What's running down it: as wide as the trough is at that depth, and off the end of it down to [pool].
func _honey(pool: float) -> void:
	var L = load("res://scripts/liquid/liquid.gd"); var c := Curve3D.new(); for i in range(0, line.size(), 2): c.add_point(line[i])
	c.add_point(line[-1]); var long := c.get_baked_length(); var rows := []; var lump := FastNoiseLite.new(); lump.seed = 5; lump.frequency = 0.5; var n := roundi(long / 0.3)          # [middle, to the side, half as wide, up, how far along]
	for i in n + 1: var s := long * i / n; var way := (c.sample_baked(minf(s + 0.2, long)) - c.sample_baked(maxf(s - 0.2, 0.0))).normalized(); var side := Vector3(way.z, 0, -way.x).normalized(); rows.append([c.sample_baked(s) + Vector3.UP * 0.03, side, 0.655 * minf(1.0, 0.55 + s), way.cross(side), s])
	var end: Vector3 = line[-1]; var out := (line[-1] - line[-2]).slide(Vector3.UP).normalized(); var side_: Vector3 = rows[-1][1]; var where := end
	if pool != INF:
		for i in range(1, 15): var u := i / 14.0; where = Vector3(end.x, lerpf(end.y, pool, u * u), end.z) + out * 0.62 * u + Vector3.UP * 0.03 * (1.0 - u); rows.append([where, side_, lerpf(0.62, 0.30, pow(u, 0.7)), (out * (0.2 + u) + Vector3.UP * (1.0 - u)).normalized(), long + (end.y - pool) * u])
	const COLS := 12; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in rows:
		for k in COLS + 1:
			var x := 2.0 * k / COLS - 1.0; var fat: float = 0.085 * pow(maxf(1.0 - x * x, 0.0), 0.3) * (1.0 + 0.6 * lump.get_noise_2d(x * 3.0, q[4] * 1.6)); st.set_uv(Vector2(x * q[2], q[4])); st.set_uv2(Vector2(clampf(q[4] / 2.0, 0.0, 1.0), absf(x))); st.set_color(Color(1, 1, 1, 0.5 + fat / 0.09)); st.set_normal(q[3]); st.set_tangent(Plane(q[1], 1.0))
			st.add_vertex(q[0] + q[1] * x * q[2] + q[3] * fat)
	for j in rows.size() - 1: for i in COLS: var k := j * (COLS + 1) + i; for q in [k, k + 1, k + COLS + 1, k + 1, k + COLS + 2, k + COLS + 1]: st.add_index(q)
	st.generate_normals(); var m := MeshInstance3D.new(); m.name = "Honey"; m.mesh = st.commit(); m.material_override = L.running(1.0, 0.07, 7.0, 0.0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 120.0; add_child(m)
	if pool != INF: L.feet(m, [where + out * 0.12, where + out * 0.12 + side_ * 0.2, where + out * 0.12 - side_ * 0.2])


## To the left as you go down, level.
static func _side(l: PackedVector3Array, i: int) -> Vector3:
	var way := l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]; return Vector3(way.z, 0, -way.x).normalized()


## Where its legs stand: [which bit, one foot, the other]. As narrow as they fit; if there's no room for them, it does without.
static func _legs(l: PackedVector3Array, bed: Callable, keep: Callable, each: float) -> Array:
	var out := []; var due := 1.2
	for i in l.size():
		if i * STEP < due: continue
		var side := _side(l, i); var p := l[i]; var deep := p.y - float(bed.call(p.x, p.z)); if deep < 0.5: continue
		for wide: float in [0.80, 1.25, 1.8, 2.4]:
			var ok := true; var feet := []
			for e: float in [1.0, -1.0]:
				var at := p + side * e * (wide + 0.055 * deep); at.y = bed.call(at.x, at.z); feet.append(at); if keep.is_valid() and not keep.call(Vector2(at.x, at.z)): ok = false
			if ok: out.append([i, feet[0], feet[1]]); due = i * STEP + each; break
	return out


func _physics_process(dt: float) -> void:
	_look -= dt
	if _look < 0.0:
		_look = 0.2; _near = []
		for p in get_tree().get_nodes_in_group(&"pet"): if p.is_inside_tree() and _box.grow(3.0).has_point(global_transform.affine_inverse() * p.global_position): _near.append(p)
	for p in _going.keys(): if not is_instance_valid(p): _going.erase(p)
	if _near.is_empty(): _going.clear(); return
	var back := global_transform.affine_inverse(); var n := line.size() - 1
	for p in _near:
		if not is_instance_valid(p) or not "velocity" in p: continue
		var q: Vector3 = back * p.global_position; var i := 0; var best := INF; var from: int = maxi(_going[p][1] - 4, 0) if _going.has(p) else 0; var to: int = mini(_going[p][1] + 8, n) if _going.has(p) else n
		for k in range(from, to + 1): var d := Vector2(line[k].x - q.x, line[k].z - q.z).length_squared(); if d < best: best = d; i = k
		var side := _side(line, i); var off := side.dot(q - line[i]); var up := q.y - line[i].y; var on: bool = absf(off) < TOP and up > -0.4 and up < 0.5 and i > 1 and (i < n or (line[n] - line[n - 1]).normalized().dot(q - line[n]) < 0.55) and best < 1.4 and p.get("frozen") != true and p.get("fainted") != true
		if not on:
			if _going.has(p):
				var fast: float = _going[p][0]; var far: int = _going[p][1]; _going.erase(p)
				if far >= n - 3 and i >= n - 1: p.velocity = (line[n] - line[n - 1]).slide(Vector3.UP).normalized() * minf(fast, last) + Vector3.UP * 1.4; slid += 1; _noise(p, SYNTH.marimba(SYNTH.note(392.0, 5), 0.5), -8.0)
			continue
		var way := (line[mini(i + 1, n)] - line[maxi(i - 1, 0)]).normalized(); var v: float = _going[p][0] if _going.has(p) else maxf(1.2, way.dot(p.velocity))
		if not _going.has(p): _noise(p, SYNTH.whistle(1100.0, 0.9), -13.0)
		var most := lerpf(last, 9.0, smoothstep(0.0, 5.0, (n - i) * STEP)); v = v + (-way.y * 15.0 - 0.35 * v * 0.55) * dt; v = move_toward(v, most, 11.0 * dt) if v > most else maxf(v, 1.2); _going[p] = [v, i]
		p.velocity = way * v - side * off * 2.4
		if "sliding" in p: p.sliding = 0.12
		if "facing" in p: p.facing = way.slide(Vector3.UP).normalized()


func _noise(p: Node3D, sound: AudioStream, db: float) -> void:
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(sound, p.global_position, db, 1.0, "SFX", 30.0, 4.0)


## One piece of it. bits: [[where, which way's left], ...], legs: [[which bit, foot, foot], ...]
static func _draw(s, r: RandomNumberGenerator, _look, _p, bits: Array, legs: Array, first: bool, end: bool) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var n := bits.size() - 1; var on := func(i: int, x: float, y: float) -> Vector3: return bits[i][0] + bits[i][1] * x + Vector3.UP * y
	var rows_of := func(a: Vector2, b: Vector2, thick: float) -> Array:                  # (a board, from a to b across it, laid all the way along)
		var out := (b - a).orthogonal().normalized() * thick; var rim := [a, a.lerp(b, 0.04) - out * 0.12, b.lerp(a, 0.04) - out * 0.12, b, b + out, a + out, a]; var rows := []
		for i in (range(0, n + 1) if not s.low else [0, n / 4, n / 2, n * 3 / 4, n]): rows.append(PackedVector3Array(rim.map(func(q: Vector2): return on.call(i, q.x, q.y))))
		return rows
	if s.low:
		for q in [[Vector2(-TOP, SIDE), Vector2(-FLOOR, 0)], [Vector2(-FLOOR, 0), Vector2(FLOOR, 0)], [Vector2(FLOOR, 0), Vector2(TOP, SIDE)]]: s.sheet(rows_of.call(q[0], q[1], 0.07), "wood", true)
	else:
		for k in 4: var x := lerpf(-FLOOR, FLOOR, k / 4.0); s.another(); s.sheet(rows_of.call(Vector2(x + 0.006, 0.0), Vector2(x + FLOOR * 0.5 - 0.006, 0.0), 0.06), ["floor", "wood", "floor", "wood"][k], true)
		for e: float in [-1.0, 1.0]:
			for k in 2:
				var a := Vector2(e * lerpf(FLOOR, TOP, k * 0.5), SIDE * k * 0.5 + 0.004); var b := Vector2(e * lerpf(FLOOR, TOP, (k + 1) * 0.5), SIDE * (k + 1) * 0.5 - 0.004); s.another()
				s.sheet(rows_of.call(a if e > 0.0 else b, b if e > 0.0 else a, 0.05), "wood" if k else "bark", true)
			var rail := PackedVector3Array(); for i in n + 1: rail.append(on.call(i, e * (TOP + 0.02), SIDE + 0.02))
			s.tube(rail, 0.065, "red_paint", 8)
	# hoops, to keep it together
	for i in range(1, n, 3 if not s.low else 6):
		s.another(); s.beam(on.call(i, -FLOOR - 0.16, -0.115), on.call(i, FLOOR + 0.16, -0.115), 0.13, 0.11, "bark")
		for e: float in [-1.0, 1.0]: s.beam(on.call(i, e * (FLOOR + 0.10), -0.15), on.call(i, e * (TOP + 0.10), SIDE + 0.05), 0.09, 0.08, "bark")
	if s.snow > 0.05 and not s.low:                       # (snow only stays on the rails: it's warm in there)
		for e: float in [-1.0, 1.0]:
			for i in range(0, n, 2): if r.randf() < 0.6: s.beam(on.call(i, e * (TOP + 0.02), SIDE + 0.085), on.call(i + 1, e * (TOP + 0.02), SIDE + 0.085), 0.12, 0.05, "snow")
	# its legs
	for q in legs:
		var i: int = q[0]; s.another(); s.beam(on.call(i, -TOP - 0.25, -0.26), on.call(i, TOP + 0.25, -0.26), 0.17, 0.18, "wood")
		for k in 2:
			var e: float = [1.0, -1.0][k]; var top: Vector3 = on.call(i, e * 0.78, -0.30); var foot: Vector3 = q[1 + k]; var deep := top.y - foot.y; var stout := 0.095 + 0.004 * deep
			s.tube(PackedVector3Array([top + Vector3.UP * 0.06, top.lerp(foot, 0.5), foot - Vector3.UP * 0.35]), PackedFloat32Array([stout * 0.92, stout, stout * 1.1]), "bark", 5 if s.low else 9); s.stand(Vector3(0.46, 0.44, 0.46), foot - Vector3.UP * 0.22, "rubble")
			if deep < 5.0: s.solid(Vector3(0.24, minf(deep, 3.0), 0.24), Vector3(foot.x, foot.y + minf(deep, 3.0) * 0.5, foot.z))
			s.beam(on.call(i, e * 0.14, -0.33), top.lerp(foot, clampf(0.9 / maxf(deep, 0.9), 0.0, 0.8)), 0.07, 0.08, "wood")
		var a: Vector3 = on.call(i, 0.78, -0.30); var b: Vector3 = on.call(i, -0.78, -0.30); var levels := int((a.y - maxf(q[1].y, q[2].y) - 2.6) / 2.6)
		for k in levels:                                     # (braced, but not where people walk under it)
			var t := (k + 0.55) * 2.6; var u := (k + 1.45) * 2.6; var fa: float = a.y - q[1].y; var fb: float = b.y - q[2].y
			s.beam(a.lerp(q[1], t / fa), b.lerp(q[2], minf(u / fb, 0.97)), 0.06, 0.12, "wood"); s.beam(b.lerp(q[2], t / fb), a.lerp(q[1], minf(u / fa, 0.97)), 0.06, 0.12, "wood")
	if first: for e: float in [-1.0, 1.0]: s.egg(on.call(0, e * (TOP + 0.02), SIDE + 0.03), Vector3(0.11, 0.11, 0.11), "gold")
	if end:
		for e: float in [-1.0, 1.0]: s.egg(on.call(n, e * (TOP + 0.02), SIDE + 0.03), Vector3(0.11, 0.11, 0.11), "gold")
		for k in 5: var x := (k - 2) * 0.26; s.egg(on.call(n, x, -0.05), Vector3(0.10, 0.07, 0.08), "honey")
	# what you slide on, and what keeps you in
	for i in range(0, n, 2):
		var j := mini(i + 2, n)
		s.hull(PackedVector3Array([on.call(i, -FLOOR - 0.1, -0.14), on.call(i, FLOOR + 0.1, -0.14), on.call(j, -FLOOR - 0.1, -0.14), on.call(j, FLOOR + 0.1, -0.14), on.call(i, -FLOOR - 0.1, 0.0), on.call(i, FLOOR + 0.1, 0.0), on.call(j, -FLOOR - 0.1, 0.0), on.call(j, FLOOR + 0.1, 0.0)]))
		for e: float in [-1.0, 1.0]:
			s.hull(PackedVector3Array([on.call(i, e * FLOOR, -0.1), on.call(j, e * FLOOR, -0.1), on.call(i, e * (FLOOR + 0.12), -0.1), on.call(j, e * (FLOOR + 0.12), -0.1), on.call(i, e * TOP, SIDE + 0.06), on.call(j, e * TOP, SIDE + 0.06), on.call(i, e * (TOP + 0.12), SIDE + 0.06), on.call(j, e * (TOP + 0.12), SIDE + 0.06)]))
