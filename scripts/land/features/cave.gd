extends RefCounted
## Bores a cave or a tunnel through the hill. It cuts a way in to the foot of the slope, opens a mouth with a lip of rock round it,
## makes sure there's enough hill on top (heaping up more if there isn't), and lines the inside: floor, walls and roof, all solid.
##
##   {"add": "cave", "at": Vector2(12, -30), "long": 34.0}                     straight into the hill from here
##   {"add": "cave", "through": [Vector2(12, -30), Vector2(20, -50)]}          or along this line
##       wide 4.6   high 3.9   fall 0.0 (how much the floor drops, a rise over a run)   rooms 1 (or [[0.8, 7.0], ...]: how far in, how wide)
##       both false (true: it comes out at the other end)   kind "" "ice" "jade" "honey" "lava" "mine"   lamps 9.0 (metres apart; 0 for none)

const PATH := preload("res://scripts/land/path.gd")
const COVER := 1.3                        # at least this much hill on top of it
const SIDES := 15                         # points round the arch; and
const FLOOR := 7                          # across the floor


static func cave(land, f: Dictionary) -> void:
	var g = land.g; var wide: float = f.get("wide", 4.6); var high: float = f.get("high", maxf(3.6, wide * 0.82)); var half := wide * 0.5; var points: Array = f.get("through", []); var both: bool = f.get("both", false); var step: float = g.step
	if points.size() < 2:
		var at: Vector2 = f.get("at", points[0] if points.size() else Vector2.ZERO); var up: Vector2 = f.get("into", uphill(g, at)); var long: float = f.get("long", 30.0)
		points = [at, at + up * long * 0.35, at + (up * long * 0.7 + up.orthogonal() * long * 0.16 * land.noise.get_noise_1d(at.x * 9.0) * 3.0), at + up * long]
	var line = PATH.through(points, f.get("wander", 0.0 if both else 2.0), land.dice.randi()); line.even(3); var n: int = line.at.size(); var fall: float = f.get("fall", 0.0)
	var set_: bool = points[0] is Vector3
	for i in n:
		line.y[i] = g.height(line.at[0].x, line.at[0].y) - fall * line.run[i]
		if set_: var s: float = line.run[i] / line.long() * (points.size() - 1); var k := mini(int(s), points.size() - 2); line.y[i] = lerpf(points[k].y, points[k + 1].y, s - k)
	# Where does it go under? From where there's room for it beneath the ground.
	var into := 0; var out := n - 1
	while into < n * 0.45 and g.height(line.at[into].x, line.at[into].y) < line.y[into] + high * 0.75: into += 1
	if both: while out > n * 0.55 and g.height(line.at[out].x, line.at[out].y) < line.y[out] + high * 0.75: out -= 1
	into = maxi(into, 2); out = mini(out, n - 3) if both else out
	var swell := PackedFloat32Array(); swell.resize(n); swell.fill(1.0); var rooms: Variant = f.get("rooms", 0 if both else 1)
	if rooms is int: var some := []; for k in rooms: some.append([lerpf(0.45, 0.86, (k + 1.0) / rooms) if rooms > 1 else 0.82, wide * land.dice.randf_range(1.5, 2.1)]); rooms = some
	for i in n:
		for q in rooms: swell[i] = maxf(swell[i], 1.0 + (q[1] / wide - 1.0) * exp(-pow((line.run[i] - q[0] * line.long()) / (q[1] * 0.62), 2.0)))
		swell[i] *= 1.0 + 0.10 * land.noise.get_noise_1d(line.run[i] * 2.6 + 9.0)
	var it := {"line": line, "half": half, "high": high, "swell": swell, "into": into, "out": out, "both": both, "kind": f.get("kind", ""), "order": f}
	# The ground: level up to the mouth, and a proper face for it to go in at.
	var reach := half * 2.2 + 9.0; line.ready(reach + 6.0); var road: PackedFloat32Array = g.layer("road"); var kept: PackedFloat32Array = g.layer("kept"); var scree: PackedFloat32Array = g.layer("scree"); var green: PackedFloat32Array = g.layer("green")
	for k in land.within(line.at, reach + 6.0):
		var p: Vector2 = g.spot(k); var q: Vector3 = line.near(p)
		if q.x == INF: continue
		var y: float = line.level(q.y); var rough: float = land.noise.get_noise_2d(p.x * 3.0, p.y * 3.0); var w := half * swell[int(q.y)]; var s: float = lerpf(line.run[int(q.y)], line.run[mini(int(q.y) + 1, n - 1)], fmod(q.y, 1.0)); var under: bool = s > line.run[into] and (not both or s < line.run[out])
		if under:
			var top: float = y + high * (0.6 + 0.4 * swell[int(q.y)]) + COVER + 0.6 * rough; var t := maxf(q.x - w - 0.6, 0.0)
			if g.h[k] < top - t * 1.15: g.h[k] = top - t * 1.15; scree[k] = maxf(scree[k], 0.5)
			if minf(s - line.run[into], line.run[out] - s if both else INF) < step * 2.0 and q.x < half + 3.0: green[k] = 0.0; kept[k] = maxf(kept[k], 0.7)
		else:                                                                  # the way in
			var t := q.x - half - 0.5; var deep := smoothstep(0.0, 9.0, minf(absf(s - line.run[into]), absf(s - line.run[out]) if both else INF))      # (the banks stand steeper by the mouth)
			if t <= 0.0: g.h[k] = y - 0.07 + rough * 0.03; road[k] = maxf(road[k], 0.75); kept[k] = 1.0; green[k] = 0.0
			else: g.h[k] = clampf(g.h[k], y - t * 0.8, y + t * lerpf(4.0, 1.3, deep) * (1.0 + 0.4 * rough)); kept[k] = maxf(kept[k], 1.0 - smoothstep(0.3, 1.2, t))
	land.caves.append(it)
	for m in ([into, out] if both else [into]):
		var way: Vector2 = line.way(m) * (1.0 if m == into else -1.0); land.mouths.append({"at": line.at[m], "y": line.y[m], "way": way, "half": half * swell[m], "high": high})
	land.after(func(root): root.add_child(lining(land, it)))


static func uphill(g, at: Vector2) -> Vector2:
	var r := 7.0; var v := Vector2(g.height(at.x + r, at.y) - g.height(at.x - r, at.y), g.height(at.x, at.y + r) - g.height(at.x, at.y - r)); return v.normalized() if v.length() > 0.05 else Vector2(0, -1)


## Is this bit of the hillside where a mouth goes? (then it's left out)
static func gone(m: Dictionary, a: Vector3, b: Vector3, c: Vector3, step: float) -> bool:
	var top := maxf(a.y, maxf(b.y, c.y)); var mid := (a + b + c) / 3.0; var p: Vector2 = Vector2(mid.x, mid.z) - m.at; var along: float = p.dot(m.way); var off: float = absf(p.dot(m.way.orthogonal()))
	return off < m.half + 0.35 and along > -step * 1.7 and along < step * 1.7 and top > m.y + 0.7


## Is [p] inside it?
static func inside(it: Dictionary, p: Vector3) -> bool:
	var q: Vector3 = it.line.near(Vector2(p.x, p.z))
	if q.x == INF or q.y < it.into or q.y > it.out: return false
	var k := int(q.y); return q.x < it.half * it.swell[k] + 0.3 and p.y > it.line.level(q.y) - 1.0 and p.y < it.line.level(q.y) + it.high * it.swell[k] + 0.5


## The inside, with a lip of rock where it comes out: one skin, from the hillside round the lip and all the way in.
static func lining(land, it: Dictionary) -> Node3D:
	var root := Node3D.new(); root.name = "Cave"; var line = it.line; var rings := []; var many := SIDES + FLOOR
	for e in ([[it.into, 1.0], [it.out, -1.0]] if it.both else [[it.into, 1.0]]):
		var lip := []                                                          # [how far along, how much bigger]
		for q in [[2.6, 3.6], [0.4, 3.1], [-0.9, 2.1], [-1.5, 1.0], [-1.1, 0.25]]: lip.append([e[0], e[1] * q[0], q[1]])
		if e[1] > 0.0: rings = lip
		else: lip.reverse(); it._tail = lip
	for i in range(it.into, it.out + 1): rings.append([i, 0.0, 0.0])
	if it.both: rings.append_array(it._tail)
	else: for q in [[0.8, -0.18], [1.5, -0.45], [1.9, -0.8], [2.0, -1.0]]: rings.append([it.out, q[0], q[1]])          # (rounded off at the end)
	var v := PackedVector3Array(); var c := PackedColorArray(); var uv2 := PackedVector2Array(); var bump := FastNoiseLite.new(); bump.seed = land.seed_ + 61; bump.frequency = 0.21; bump.fractal_octaves = 3; var wet: float = clampf(land.place.get("wet", 0.0) + 0.25, 0.0, 1.0)
	for ring in rings:
		var i: int = ring[0]; var way: Vector2 = line.way(i); var mid: Vector2 = line.at[i] + way * ring[1]; var y: float = line.y[i]; var side := way.orthogonal(); var w: float = it.half * it.swell[i]; var h: float = it.high * (0.45 + 0.55 * it.swell[i]); var more: float = maxf(ring[2], 0.0); var less: float = 1.0 + minf(ring[2], 0.0)
		for k in many:
			var off: float; var up: float; var on_floor := k >= SIDES
			if on_floor: off = lerpf(-w, w, (k - SIDES + 1.0) / (FLOOR + 1.0)); up = 0.0
			else: var a := PI * k / (SIDES - 1.0); off = cos(a) * w * (1.0 - 0.10 * sin(a)); up = pow(sin(a), 0.72) * h
			var p := Vector3(mid.x + side.x * off * less, y + up * less, mid.y + side.y * off * less); var rock := bump.get_noise_3dv(p); var out := Vector3(side.x * off / w, up / h * 0.9, side.y * off / w); out = out.normalized() if out.length() > 0.01 else Vector3.UP
			if on_floor: p.y += -more * 0.9 + rock * 0.10 if more > 0.0 else rock * 0.10 + 0.02
			else:
				var beds := absf(fposmod((p.y + off * 0.12 + rock) / 1.35, 1.0) - 0.5) - 0.25; p += out * (more * (1.0 + 0.45 * rock) + maxf(rock, -0.15) * 0.75 + beds * 0.45)
				if up < 0.01: p.y -= 0.35 + more
			v.append(p); var low: float = clampf(1.0 - up / 1.6, 0.0, 1.0); c.append(Color(0.55 * clampf(1.4 - absf(off) / w * 1.2, 0.0, 1.0) if on_floor else 0.0, wet * (0.25 + 0.6 * maxf(rock, 0.0) + 0.2 * low), 0.0, 0.0)); uv2.append(Vector2(land.place.get("mud", 0.0) * 0.5 if on_floor else 0.0, 0.7 * low * maxf(absf(off) / w - 0.35, 0.0) * 1.5))
	var idx := PackedInt32Array()
	for r in rings.size() - 1:
		for k in many: var a := r * many + k; var b := r * many + (k + 1) % many; idx.append_array([a, b, a + many, b, b + many, a + many])
	var mesh := ArrayMesh.new(); var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_COLOR] = c; arrays[Mesh.ARRAY_TEX_UV2] = uv2; arrays[Mesh.ARRAY_INDEX] = idx
	var normals := PackedVector3Array(); normals.resize(v.size())
	for t in range(0, idx.size(), 3): var a := v[idx[t]]; var nn := (v[idx[t + 2]] - a).cross(v[idx[t + 1]] - a); for q in 3: normals[idx[t + q]] += nn
	for i in normals.size(): normals[i] = normals[i].normalized()
	arrays[Mesh.ARRAY_NORMAL] = normals; mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays); var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = land.skin(it.kind, true); root.add_child(m)
	var body := StaticBody3D.new(); var shape := CollisionShape3D.new(); var solid := ConcavePolygonShape3D.new(); solid.backface_collision = true; solid.set_faces(mesh.get_faces()); shape.shape = solid; body.add_child(shape); body.add_to_group("land"); root.add_child(body)
	return root
