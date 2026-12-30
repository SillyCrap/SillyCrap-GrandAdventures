extends RefCounted
## Rivers and lakes. A river always runs downhill: it cuts through what's in its way, digs steeper banks on the outside of its
## bends and leaves gravel on the inside, and goes over in falls where the ground drops away.
##
##   {"add": "river", "through": [Vector2(0, -90), Vector2(20, 0), Vector2(-10, 90)]}      by way of these
##   {"add": "river", "from": Vector2(30, -70)}                                            from a spring, wherever the ground takes it
##       (in the cold both freeze from their banks in, and carry ice: "sheets", see scripts/land/ice_sheets.gd)
##       levels [[Vector2, height], ...]: how high the water is from there on (it goes over a fall where that's lower), if you'd rather say than leave it to the ground
##       wide 7.0   deep 1.3   wander 6.0 (metres it strays from the line)   step 1.3 (how high a fall is, at least)   source 0.45 (how wide it starts)   pool 1.6 (how wide it is under a tall fall)
##   {"add": "lake", "at": Vector2(0, 20), "radius": 18.0}      level (as high as its lowest bank)   deep 3.0   ragged 0.25
##   {"add": "lake", "shore": [Vector2, ...]}                   any shape you like, going round      level   deep   ragged 1.2 (metres the shore wanders off the line)
##       shelf 5.0 (metres it takes to get deep)      "kind": "honey" (sticky)      islands [{"at": Vector2, "radius": 6.0, "high": 1.5}]

const PATH := preload("res://scripts/land/path.gd")
const LONG := preload("res://scripts/land/long_fall.gd")
const CANYON := 2.6                       # how steep rock stands above a river ("walls": 9.0 leaves a gorge as sheer as it is)


static func river(land, f: Dictionary) -> void:
	var g = land.g; var line; var points: Array = f.get("through", [])
	if points.size() < 2: points = downhill(land, f.get("from", points[0] if points.size() else Vector2.ZERO), int(f.get("most", 400)))
	if points.size() < 2: push_warning("Land: a river needs somewhere to go"); return
	line = PATH.through(points, f.get("wander", 6.0 if f.has("through") else 1.5), land.dice.randi()); var n: int = line.at.size(); var wide: float = f.get("wide", 7.0); var deep: float = f.get("deep", 1.3); var half := PackedFloat32Array(); half.resize(n)
	for i in n: half[i] = wide * 0.5 * lerpf(f.get("source", 0.45), 1.0, smoothstep(0.0, 0.6, float(i) / n)) * (1.0 + 0.18 * land.noise.get_noise_1d(line.run[i] * 1.7 + 50.0))
	# How high the water is. It can never go up again; and it goes down in steps, each one cut back into the ground above it.
	var want := PackedFloat32Array(); want.resize(n); var most := INF
	for i in n:
		var side: Vector2 = line.way(i).orthogonal() * half[i]; var p: Vector2 = line.at[i]; var low := minf(g.height(p.x, p.y), minf(g.height(p.x + side.x, p.y + side.y), g.height(p.x - side.x, p.y - side.y)))
		most = minf(most - 0.006 * (line.run[i] - line.run[maxi(i - 1, 0)]), low - 0.45); want[i] = most
	if f.has("levels"):                                                          # (said outright: from each of its points on, till the next one)
		for q in f.levels:
			var from := 0
			for i in n:
				if line.at[i].distance_squared_to(q[0]) < line.at[from].distance_squared_to(q[0]): from = i
			for i in range(from, n): want[i] = q[1]
	if f.has("ends"): for i in n: want[i] = maxf(want[i], f.ends)             # (into a lake that's this high)
	var step: float = f.get("step", 1.3); var level := want[n - 1]; line.y.resize(n)
	for i in range(n - 1, -1, -1):
		if want[i] - level > step and (i == 0 or want[i - 1] - want[i] < 0.9 * PATH.SHORT): level = want[i] - 0.15          # (up to the top of a steep bit in one go)
		level = minf(level + 0.006 * PATH.SHORT, maxf(level, want[i])); line.y[i] = minf(level, want[i])
	for i in n - 1:                                                              # (a tall one's dug a pool for itself, out where it lands)
		var drop: float = line.y[i] - line.y[i + 1]
		if drop > LONG.TALL: for k in range(i + 1, n): half[k] = maxf(half[k], wide * 0.5 * f.get("pool", 1.6) * smoothstep(9.0, 3.0, absf(line.run[k] - line.run[i] - LONG.leap(drop))))
	var tall := 0.0
	for i in n: var p: Vector2 = line.at[i]; for q in [6.0, 14.0]: for s in [-1.0, 1.0]: var o: Vector2 = p + line.way(i).orthogonal() * s * q; tall = maxf(tall, g.height(o.x, o.y) - line.y[i])
	var walls: float = f.get("walls", CANYON); var reach := wide * 0.6 + 7.0 + clampf(tall / walls, 0.0, 34.0); line.ready(reach); var wet: PackedFloat32Array = g.layer("wet"); var scree: PackedFloat32Array = g.layer("scree"); var green: PackedFloat32Array = g.layer("green"); var kept: PackedFloat32Array = g.layer("kept"); var mud: PackedFloat32Array = g.layer("mud"); var muddy: float = land.place.get("mud", 0.0)
	var steep: float = f.get("lip", 0.55)                                       # (how fast the ground may fall away beside it: on the edge of a cliff, a lot)
	for k in land.within(line.at, reach):
		var p: Vector2 = g.spot(k); var q: Vector3 = line.near(p)
		if q.x == INF: continue
		var on := int(q.y); var y: float = line.level(q.y) if on >= n - 1 or line.y[on] - line.y[on + 1] < 0.8 else line.y[on + int(q.y > on + 0.12)]      # (the rock's cut back sheer behind a fall, so it comes down in front of it)
		var w := lerpf(half[int(q.y)], half[mini(int(q.y) + 1, n - 1)], fmod(q.y, 1.0)); var bend: float = line.bend(q.y) * q.z; var rough: float = land.noise.get_noise_2d(p.x * 3.0, p.y * 3.0); var t := q.x - w + rough * 0.7
		if t < 0.0:
			var share := clampf(-t / w, 0.0, 1.0); g.h[k] = y - deep * (0.25 + 0.75 * pow(share, 0.7)) * (1.0 - 0.35 * bend) + rough * 0.25; wet[k] = 1.0; scree[k] = maxf(scree[k], 0.55 + 0.4 * rough); kept[k] = 1.0; green[k] = 0.0; continue
		var beach := clampf(0.55 + 0.6 * bend, 0.12, 1.0) * (1.0 + 0.5 * rough); var rise := lerpf(1.5, 0.14, beach); var strip := 1.5 + 5.0 * beach
		var bank: float = y + 0.12 + rise * minf(t, strip) + walls * (0.75 + 0.6 * rough) * maxf(t - strip, 0.0)      # nothing stands higher than this
		var lip: float = y + 0.28 - maxf(t - (2.0 if steep < 1.0 else 0.6), 0.0) * steep; g.h[k] = clampf(g.h[k], lip, maxf(bank, lip))              # and nothing lower
		var damp := 1.0 - smoothstep(0.0, 2.6, t); wet[k] = maxf(wet[k], damp * 0.8); kept[k] = maxf(kept[k], 1.0 - smoothstep(0.8, 2.0, t))
		scree[k] = maxf(scree[k], smoothstep(0.35, 0.8, beach) * (1.0 - smoothstep(strip * 0.6, strip * 1.2, t)) * 0.9); mud[k] = maxf(mud[k], muddy * (1.0 - smoothstep(1.0, 6.0, t))); green[k] = maxf(green[k], (1.0 - smoothstep(3.0, 13.0, t)) * smoothstep(0.6, 2.2, t) * 0.55 * land.grows)
	var falls := []
	for i in n - 1: if line.y[i] - line.y[i + 1] > 0.8: falls.append({"at": Vector3(line.at[i].x, line.y[i], line.at[i].y), "to": line.y[i + 1], "wide": half[i] * 2.0, "way": line.way(i)})
	land.rivers.append({"line": line, "half": half, "falls": falls, "deep": deep, "order": f})


## Where water would go from here, over the ground as it is. It fills hollows till it can get out.
static func downhill(land, from: Vector2, most := 400) -> Array:
	var g = land.g; var step: float = g.step * 2.0; var out := [from]; var p := from; var way := Vector2.ZERO; var box: Rect2 = g.box().grow(-g.step * 0.5)
	for k in most:
		var best := INF; var to := p
		for i in 16:
			var dir := Vector2.from_angle(TAU * i / 16.0); var q := p + dir * step
			if way != Vector2.ZERO and dir.dot(way) < -0.1: continue             # (it doesn't turn back on itself)
			var y: float = g.height(q.x, q.y) - 0.35 * step * (dir.dot(way) if way != Vector2.ZERO else 0.0) * 0.4
			if y < best: best = y; to = q
		way = (way * 0.5 + (to - p).normalized()).normalized(); p = to; out.append(p)
		if not box.has_point(p): break
		for l in land.lakes: if p.distance_to(l.at) < l.radius * 0.9: return out
	return out


static func lake(land, f: Dictionary) -> void:
	if f.has("shore"): basin(land, f); return
	var g = land.g; var at: Vector2 = f.at; var radius: float = f.get("radius", 16.0); var ragged: float = f.get("ragged", 0.25); var deep: float = f.get("deep", 3.0); var low := INF; var ring := []
	for i in 40:
		var a := TAU * i / 40.0; var r: float = radius * (1.0 + ragged * 1.6 * land.noise.get_noise_2d(cos(a) * 45.0 + at.x, sin(a) * 45.0 + at.y)); ring.append(r); var p := at + Vector2.from_angle(a) * r; low = minf(low, g.height(p.x, p.y))
	var y: float = f.get("level", low - 0.3); var line := PackedVector2Array([at]); var wet: PackedFloat32Array = g.layer("wet"); var kept: PackedFloat32Array = g.layer("kept"); var scree: PackedFloat32Array = g.layer("scree"); var mud: PackedFloat32Array = g.layer("mud"); var green: PackedFloat32Array = g.layer("green")
	var steep: float = f.get("lip", 0.5)
	for k in land.within(line, radius * (1.0 + ragged) + 26.0):
		var p: Vector2 = g.spot(k) - at; var a := fposmod(p.angle(), TAU) / TAU * 40.0; var r := lerpf(ring[int(a) % 40], ring[(int(a) + 1) % 40], fmod(a, 1.0)); var t := p.length() - r; var rough: float = land.noise.get_noise_2d(p.x * 3.0, p.y * 3.0)
		if t < 0.0: g.h[k] = y - deep * smoothstep(0.0, radius * 0.6, -t) - 0.12 + rough * 0.2; wet[k] = 1.0; kept[k] = 1.0; scree[k] = 0.5; green[k] = 0.0; continue
		var lip := y + 0.3 - maxf(t - (3.0 if steep < 1.0 else 1.4), 0.0) * steep; g.h[k] = clampf(g.h[k], lip, maxf(lip, y + 0.15 + 0.22 * minf(t, 4.0) + 1.7 * maxf(t - 4.0, 0.0))); wet[k] = maxf(wet[k], 1.0 - smoothstep(0.0, 3.0, t)); mud[k] = maxf(mud[k], land.place.get("mud", 0.0) * (1.0 - smoothstep(2.0, 8.0, t))); green[k] = maxf(green[k], 0.6 * land.grows * smoothstep(1.0, 3.0, t) * (1.0 - smoothstep(5.0, 14.0, t))); kept[k] = maxf(kept[k], 1.0 - smoothstep(0.5, 2.0, t))
	land.lakes.append({"at": at, "radius": radius * (1.0 + ragged), "y": y, "ring": ring, "order": f})


## A lake with a shore that's been drawn, and islands.
static func basin(land, f: Dictionary) -> void:
	var g = land.g; var line := PackedVector2Array(f.shore); var ragged: float = f.get("ragged", 1.2); var deep: float = f.get("deep", 3.0); var shelf: float = f.get("shelf", 5.0); var isles: Array = f.get("islands", []); var honey: bool = f.get("kind", "") == "honey"
	var box := Rect2(line[0], Vector2.ZERO); var low := INF; for p in line: box = box.expand(p); low = minf(low, g.height(p.x, p.y))
	var y: float = f.get("level", low - 0.3); var wet: PackedFloat32Array = g.layer("wet"); var kept: PackedFloat32Array = g.layer("kept"); var scree: PackedFloat32Array = g.layer("scree"); var mud: PackedFloat32Array = g.layer("mud"); var green: PackedFloat32Array = g.layer("green"); var round_ := box.grow(26.0); var muddy: float = land.place.get("mud", 0.0)
	var inside := {}                                                             # how far out from the shore each of its points is
	for k in g.h.size():
		var p: Vector2 = g.spot(k)
		if not round_.has_point(p): continue
		var t := INF; for i in line.size(): t = minf(t, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[(i + 1) % line.size()])))
		t = sqrt(t) * (-1.0 if Geometry2D.is_point_in_polygon(p, line) else 1.0); var rough: float = land.noise.get_noise_2d(p.x * 3.0, p.y * 3.0); t += rough * ragged * 1.6; var isle := {}
		for o in isles: var d: float = o.radius - p.distance_to(o.at) + rough * ragged; if d > t: t = d; isle = o
		if t < 1.6: inside[k] = t
		if t < 0.0: g.h[k] = y - deep * smoothstep(0.0, shelf, -t) - 0.10 + rough * 0.12; wet[k] = 1.0; kept[k] = 1.0; scree[k] = 0.0 if honey else 0.5; mud[k] = maxf(mud[k], muddy) if honey else mud[k]; green[k] = 0.0; continue
		if isle.is_empty(): var lip := y + 0.26 - maxf(t - 3.0, 0.0) * 0.5; g.h[k] = clampf(g.h[k], lip, maxf(lip, y + 0.12 + 0.20 * minf(t, 4.0) + 1.7 * maxf(t - 4.0, 0.0)))
		else: g.h[k] = y + 0.12 + isle.get("high", 1.0) * smoothstep(0.0, isle.get("slope", 3.0), t) + rough * 0.12
		wet[k] = maxf(wet[k], 1.0 - smoothstep(0.0, 2.2, t)); mud[k] = maxf(mud[k], muddy * (1.0 - smoothstep(1.0, 5.0, t))); green[k] = maxf(green[k], 0.75 * land.grows * smoothstep(0.5, 2.0, t) * (1.0 - smoothstep(6.0, 16.0, t))); kept[k] = maxf(kept[k], 1.0 - smoothstep(0.3, 1.2, t))
	var mid := box.get_center(); var ring := []                                  # (and as near as a round one gets to it, for whoever only wants that)
	for i in 40:
		var way := Vector2.from_angle(TAU * i / 40.0); var far := 0.0
		while far < 200.0 and Geometry2D.is_point_in_polygon(mid + way * far, line): far += 1.0
		ring.append(far)
	land.lakes.append({"at": mid, "radius": box.size.length() * 0.5, "y": y, "ring": ring, "order": f, "inside": inside, "kind": f.get("kind", "water")})


## Its surface: a sheet over every point that's under it, and one more all round, in under the bank.
static func _over(land, l: Dictionary) -> ArrayMesh:
	var g = land.g; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var at := {}; var deep: float = l.order.get("deep", 3.0)
	for k in l.inside:
		var p: Vector2 = g.spot(k); at[k] = at.size(); st.set_color(Color(0.0, 0.0, smoothstep(-1.4, 0.2, l.inside[k]), clampf((l.y - g.h[k]) / deep, 0.0, 1.0))); st.set_uv(p); st.set_normal(Vector3.UP); st.add_vertex(Vector3(p.x, l.y, p.y))
	for k in l.inside:
		if not (at.has(k + 1) and at.has(k + g.w) and at.has(k + g.w + 1)): continue
		var some := false; for q in [k, k + 1, k + g.w, k + g.w + 1]: some = some or l.inside[q] < 0.5
		if some: for q in [k, k + 1, k + g.w, k + 1, k + g.w + 1, k + g.w]: st.add_index(at[q])
	return st.commit()


## The water itself: a sheet that follows the bed, hangs down over the falls and runs in under the banks.
static func surface(land, root: Node3D) -> void:
	var ice = load("res://scripts/land/ice.gd"); var cold: float = ice.cold(land)
	for r in land.rivers:
		root.add_child(_node(_ribbon(r, land), "River", cold))
		for f in r.falls:
			if f.at.y - f.to > LONG.TALL: root.add_child(LONG.make(f.at, f.to, f.way, f.wide)); continue
			_spray(root, f)
			if cold > 0.15 and f.at.y - f.to > 1.2: root.add_child(ice.fall(land, f, cold))
	if cold > 0.2 or land.order.has("sheets"): load("res://scripts/land/ice_sheets.gd").afloat(land, root, cold)
	for l in land.lakes:
		var m := _node(_over(land, l) if l.has("inside") else _sheet(l), "Lake", cold); root.add_child(m)
		if l.get("kind", "") == "honey":
			var liquid = load("res://scripts/liquid/liquid.gd"); m.name = "Honey"; m.remove_from_group("land_water"); m.material_override = liquid.paint("honey lake")
			liquid.sea(m, func(at: Vector3) -> Array: return ["honey", l.y] if land.g.box().has_point(Vector2(at.x, at.z)) and l.y - land.height(at.x, at.z) > 0.12 and at.y > l.y - 3.0 and wet_at(land, l, at) else []); continue
		if cold > 0.75: var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = m.mesh.create_trimesh_shape(); b.add_child(c); m.add_child(b)      # (you can walk on it)


static func _node(mesh: ArrayMesh, name: String, cold := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.name = name; m.mesh = mesh; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_to_group("land_water")
	cold = snappedf(cold, 0.1)
	if not _paints.has(cold): var p := ShaderMaterial.new(); p.shader = load("res://shaders/running_water.gdshader"); p.set_shader_parameter("cold", cold); load("res://scripts/liquid/liquid.gd").fill_in(p); _paints[cold] = p; load("res://scripts/liquid/liquid.gd").tell(p)
	m.material_override = _paints[cold]; return m


## What a land's water is made of, to keep in a file ([mesh, name, how cold] or a fall each); and put up again from that.
static func kept(land) -> Array:
	var cold: float = load("res://scripts/land/ice.gd").cold(land); var out := []
	for r in land.rivers:
		out.append([_ribbon(r, land), "River", cold])
		for f in r.falls: out.append([f.at, f.to, f.way, f.wide])
	return out


static func rebuilt(water: Array, root: Node3D) -> void:
	for q in water: root.add_child(_node(q[0], q[1], q[2]) if q[0] is ArrayMesh else LONG.make(q[0], q[1], q[2], q[3]))


static var _paints := {}


## COLOR: how fast (r), how white (g), how near the bank (b), how deep (a). UV: across and along, in metres. UV2: how long the water's been on its way,
## counted as metres at 1.25 a second (so its pattern's drawn out where it's quick), and 1 for "it's going somewhere".
## [r].haste: how quickly it's in a hurry when it drops; .ragged: how uneven the edge is that it falls over, in metres (0.4).
static func _ribbon(r: Dictionary, land = null) -> ArrayMesh:
	var line = r.line; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := 0; var cuts := {}; var n: int = line.at.size(); var gone := 0.0; var took := 0.0; var ragged: float = r.get("ragged", 0.0); var ACROSS := [-1.0, -0.62, -0.2, 0.2, 0.62, 1.0] if ragged == 0.0 else [-1.0, -0.8, -0.62, -0.42, -0.2, 0.0, 0.2, 0.42, 0.62, 0.8, 1.0]
	for i in n:
		var drop: float = line.y[i] - line.y[mini(i + 1, n - 1)]; var steps := [[0.0, 0.0]]
		if drop > LONG.TALL: steps = [[0.0, 0.0]]; cuts[rows] = true                    # (it's got one of its own)
		elif drop > 0.35: steps = [[0.0, 0.0], [0.14, 0.015], [0.26, 0.06], [0.36, 0.16], [0.44, 0.32], [0.51, 0.54], [0.57, 0.78], [0.61, 1.0]] if drop < 1.2 else [[0.0, 0.0], [0.18, 0.01], [0.36, 0.05], [0.52, 0.14], [0.66, 0.29], [0.78, 0.50], [0.88, 0.75], [0.95, 1.0]]       # (over the edge, and down)
		for q in steps:
			var way: Vector2 = line.way(i); var at: Vector2 = line.at[i] + way * PATH.SHORT * q[0]; var y: float = line.y[i] - drop * q[1]; var side := way.orthogonal().rotated(ragged * (0.8 * sin(i * 0.31) + 0.5 * sin(i * 0.83 + 2.0))); var white := 0.0; for k in 5: white = maxf(white, clampf((line.y[maxi(i - k - 1, 0)] - line.y[maxi(i - k, 0)] - 0.1) * 1.2, 0.0, 0.92) * maxf(1.0 - k * (0.2 if ragged == 0.0 else 0.38), 0.0))
			if q[1] > 0.0: white = maxf(white * (1.0 - q[1]), clampf(drop * 1.4, 0.0, 1.0) * smoothstep(0.0, 0.4, q[1]))
			white = maxf(white, clampf(drop * 0.8, 0.0, 0.35)) if drop > 0.35 else white;  var fast := clampf(0.35 + (line.y[maxi(i - 6, 0)] - line.y[mini(i + 6, n - 1)]) * float(r.get("haste", 0.35)), 0.25, 1.0); var over: float = 1.5 if q[1] == 0.0 or q[1] == 1.0 else 0.2
			var here: float = line.run[i] + PATH.SHORT * q[0] + (line.y[0] - y); took += (here - gone) * 1.25 / maxf(lerpf(0.6, 2.4, fast), sqrt(20.0 * drop * q[1])); gone = here
			var by := [over, over]; if over > 1.0 and land: for k in 2: by[k] = _under(land, at + side * (r.half[i] * (k * 2.0 - 1.0)), side * (k * 2.0 - 1.0), y)
			for e in ACROSS:
				var off: float = e * (r.half[i] + by[int(e > 0.0)]); st.set_color(Color(fast, white, smoothstep(0.55, 1.0, absf(off) / (r.half[i] + 0.3)), 1.0 - absf(e) * 0.8)); st.set_uv(Vector2(off, gone)); st.set_uv2(Vector2(took, 1.0)); st.set_normal(Vector3.UP if drop < 0.35 or q[1] == 0.0 or q[1] == 1.0 else Vector3(way.x * minf(q[1] * 6.0, 1.0), 0.35 + maxf(1.0 - q[1] * 6.0, 0.0), way.y * minf(q[1] * 6.0, 1.0)).normalized()); var on: float = ragged * (1.0 - q[1]) * (sin(off * 1.3 + i * 2.1) + 0.6 * sin(off * 2.9 + i * 5.3)) if drop > 0.35 else 0.0; st.add_vertex(Vector3(at.x + side.x * off + way.x * on, y, at.y + side.y * off + way.y * on))
			rows += 1
	for j in rows - 1: if not cuts.has(j): for i in ACROSS.size() - 1: var a := j * ACROSS.size() + i; var b := a + ACROSS.size(); for k in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(k)
	return st.commit()


## How far a sheet of water can run on in under the bank: only as far as there's ground over it (on the lip of a fall there's soon nothing but air).
static func _under(land, edge: Vector2, out: Vector2, y: float) -> float:
	for far in [1.5, 1.2, 0.9, 0.6, 0.4]: if land.g.height(edge.x + out.x * far, edge.y + out.y * far) > y - 0.05: return far
	return 0.2


static func _sheet(l: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const RINGS := [0.0, 0.35, 0.65, 0.88, 1.0]
	for r in RINGS:
		for i in 40:
			var p: Vector2 = Vector2.from_angle(TAU * i / 40.0) * (l.ring[i] * r + (2.0 if r == 1.0 else 0.0)); st.set_color(Color(0.0, 0.0, smoothstep(0.80, 1.0, r), 1.0 - r * 0.85)); st.set_uv(p); st.set_normal(Vector3.UP); st.add_vertex(Vector3(l.at.x + p.x, l.y, l.at.y + p.y))
	for j in RINGS.size() - 1: for i in 40: var a := j * 40 + i; var b := j * 40 + (i + 1) % 40; for k in [a, a + 40, b, b, a + 40, b + 40]: st.add_index(k)
	return st.commit()


## Mist off the foot of a fall.
static func _spray(root: Node3D, f: Dictionary) -> void:
	if f.at.y - f.to < 1.6: return
	var p := CPUParticles3D.new(); p.amount = clampi(int((f.at.y - f.to) * 2.2 + f.wide), 8, 26); p.lifetime = 2.2; p.position = Vector3(f.at.x + f.way.x, f.to + 0.2, f.at.z + f.way.y); p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(f.wide * 0.35, 0.1, f.wide * 0.35); p.direction = Vector3.UP; p.spread = 50.0; p.gravity = Vector3(0, -0.5, 0); p.initial_velocity_min = 0.5; p.initial_velocity_max = 1.7; p.scale_amount_min = 1.0; p.scale_amount_max = 2.6
	var q := QuadMesh.new(); q.size = Vector2(1.6, 1.6); var m := StandardMaterial3D.new(); var soft := GradientTexture2D.new(); soft.width = 64; soft.height = 64; soft.fill = GradientTexture2D.FILL_RADIAL; soft.fill_from = Vector2(0.5, 0.5); soft.fill_to = Vector2(0.98, 0.5); soft.gradient = Gradient.new(); soft.gradient.set_color(0, Color.WHITE); soft.gradient.set_color(1, Color(1, 1, 1, 0)); soft.gradient.add_point(0.5, Color(1, 1, 1, 0.36)); m.albedo_texture = soft; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.albedo_color = Color(0.92, 0.96, 1.0, 0.20); m.vertex_color_use_as_albedo = true; q.material = m; p.mesh = q
	var fade := Gradient.new(); fade.set_color(0, Color(1, 1, 1, 0)); fade.set_color(1, Color(1, 1, 1, 0)); fade.add_point(0.25, Color(1, 1, 1, 1)); p.color_ramp = fade; p.visibility_range_end = 120.0; p.add_to_group(&"waterfall_wet_mist"); root.add_child(p)


## How deep the water is there (0: dry), and how high its top is: Vector2(deep, level).
static func depth(land, at: Vector3) -> Vector2:
	var p := Vector2(at.x, at.z); var level := -INF
	for r in land.rivers:
		var q: Vector3 = r.line.near(p)
		if q.x < r.half[int(q.y)] + 0.8: level = maxf(level, r.line.level(q.y))
	for l in land.lakes:
		if l.has("inside"):
			if wet_at(land, l, at): level = maxf(level, l.y)
		elif p.distance_to(l.at) < l.ring[int(fposmod((p - l.at).angle(), TAU) / TAU * 40.0) % 40] + 0.5: level = maxf(level, l.y)
	return Vector2(maxf(level - at.y, 0.0), level)


## Is that spot under a lake that's been drawn (as near as the grid tells)?
static func wet_at(land, l: Dictionary, at: Vector3) -> bool:
	var g = land.g; var i := roundi((at.x - g.from.x) / g.step); var j := roundi((at.z - g.from.y) / g.step)
	return i >= 0 and j >= 0 and i < g.w and j < g.d and l.inside.get(j * g.w + i, 9.0) < 0.4
