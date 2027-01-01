extends RefCounted
## The ground you see and stand on, made from the numbers. Steep ground gets more triangles than the grid has, pushed about so that
## cliffs have ledges, cracks and overhangs; what you see is exactly what you bump into. Cut in cells, each with a plainer one for far away.

const CAVE := preload("res://scripts/land/features/cave.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const CELL := 24                          # squares to a cell
const FINEST := 1.7                       # metres: an edge longer than this on steep ground gets split

static var _rock: FastNoiseLite
static var _split: FastNoiseLite
static var _column: FastNoiseLite


static func material(place: Dictionary, kind: String, inside: bool, order: Dictionary) -> Material:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/land.gdshader")
	m.set_shader_parameter("ground", load("res://assets/textures/land/ground.webp")); m.set_shader_parameter("ground_n", load("res://assets/textures/land/ground_n.webp")); m.set_shader_parameter("close", load("res://assets/textures/land/close.webp")); m.set_shader_parameter("close_n", load("res://assets/textures/land/close_n.webp"))
	var tint: Color = {"ice": Color(1.05, 1.30, 1.45), "jade": Color(0.80, 1.18, 0.98), "honey": Color(1.60, 1.05, 0.50), "lava": Color(0.62, 0.52, 0.52)}.get(kind, order.get("stone", Color.WHITE)); m.set_shader_parameter("paved", order.get("paved", 0.0))
	m.set_shader_parameter("stone", tint); m.set_shader_parameter("snowy", 0.0 if inside else place.get("snow", 0.0)); m.set_shader_parameter("inside", 1.0 if inside else 0.0); m.set_shader_parameter("lush", clampf(place.get("green", 0.0) + 0.5 * place.get("wet", 0.0) - 0.5 * place.get("cold", 0.0), 0.0, 1.0)); if not inside: load("res://scripts/land/tread.gd").tell(m)
	if not inside and order.get("climate", false): load("res://scripts/land/climate.gd").tell(m)
	return m


static func cell_worker_budget(cells:int,logical:int,constrained:bool)->int:
	# Same reserved CPU policy as the existing native scatter jobs. Keep
	# at most two simultaneous cell scratch buffers on handheld profiles,
	# and bounded waves even on large desktop CPUs.
	var cpu:int=load("res://scripts/land/dress.gd").critical_worker_budget(cells,logical)
	# A 64-logical-core Threadripper A/B on identical lower-mountain cells
	# found 24 workers faster than 12, 32 or 56. Keep the old cap on
	# ordinary desktops and the handheld memory guard unchanged.
	var limit:=2 if constrained else (24 if logical>=32 else 12)
	return mini(cpu,limit)

static func _cover_batch(land,all:Dictionary,where:Array,workers:int)->Array:
	var made:Array=[];made.resize(where.size())
	if workers<=1:
		for i in where.size():made[i]=cell(land,all,where[i].x,where[i].y)
		return made
	# Existing BakedLand.of uses native Skin.cell on WorkerThreadPool.
	# The precomputed source arrays/noise are read-only here; only one
	# independent slot per worker is written. Scene and physics nodes
	# are never created on these workers.
	var work:=func(i:int)->void:made[i]=cell(land,all,where[i].x,where[i].y)
	var job:=WorkerThreadPool.add_group_task(work,where.size(),workers,true,"Native land mesh cell wave")
	WorkerThreadPool.wait_for_group_task_completion(job)
	for i in where.size():
		# A failed native worker must not leave a hole in the source terrain.
		if not made[i] is Array:made[i]=cell(land,all,where[i].x,where[i].y)
	return made

static func cover(land,root:Node3D)->void:
	var body:=StaticBody3D.new();body.name="Ground";body.add_to_group("land");root.add_child(body)
	var skin:Material=land.skin()
	var all:=points(land)
	var where:Array[Vector2i]=[]
	for cz in range(0,land.g.d-1,CELL):
		for cx in range(0,land.g.w-1,CELL):where.append(Vector2i(cx,cz))
	if where.is_empty():return
	var workers:=maxi(1,cell_worker_budget(where.size(),OS.get_processor_count(),OS.has_feature("mobile") or FINE.lite))
	# Publish the same cell, near, collision and far order as the original
	# row-major loop. Release one wave before generating the next.
	for begin in range(0,where.size(),workers):
		var wave:=where.slice(begin,mini(begin+workers,where.size()))
		var made:=_cover_batch(land,all,wave,workers)
		for q in made:
			if not q.is_empty():show(root,body,q,skin,CELL*land.g.step)


## A cell's two meshes, put up: the near one, and the plain one beyond [side] times a few.
static func show(root: Node3D, body: StaticBody3D, made: Array, skin: Material, side: float) -> void:
	var near := MeshInstance3D.new(); near.mesh = made[0]; near.material_override = skin; root.add_child(near)
	var shape := CollisionShape3D.new(); var solid := ConcavePolygonShape3D.new(); solid.set_faces(preload("res://scripts/land/collision_faces.gd").extract(made[0])); shape.shape = solid; body.add_child(shape)
	var far := MeshInstance3D.new(); far.mesh = made[1]; far.material_override = skin; far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(far); var room := FINE.swap(side * 2.6, side * 1.4); near.visibility_range_end = room; far.visibility_range_begin = room; FINE.align_lod_bounds([near, far])


## Every point of the grid: where it is, how it lies, what's on it. Safe on any thread, and so's cell().
static func points(land) -> Dictionary:
	_dice(land.seed_); var g = land.g; var n: int = g.w * g.d
	var at := PackedVector3Array(); at.resize(n); var nor := PackedVector3Array(); nor.resize(n); var a := PackedColorArray(); a.resize(n); var b := PackedVector2Array(); b.resize(n); var c := PackedVector2Array(); c.resize(n)
	var road: PackedFloat32Array = g.layer("road"); var wet: PackedFloat32Array = g.layer("wet"); var snow: PackedFloat32Array = g.layer("snow"); var green: PackedFloat32Array = g.layer("green"); var mud: PackedFloat32Array = g.layer("mud"); var scree: PackedFloat32Array = g.layer("scree"); var ash: PackedFloat32Array = g.layer("ash"); var field: PackedFloat32Array = g.layer("field"); var kept: PackedFloat32Array = g.layer("kept"); var roof: PackedFloat32Array = g.layer("roof"); var h: PackedFloat32Array = g.h; var w: int = g.w; var d: int = g.d; var step: float = g.step
	for j in d:
		for i in w:
			var k := j * w + i; var nn := Vector3(h[j * w + maxi(i - 1, 0)] - h[j * w + mini(i + 1, w - 1)], step * 2.0, h[maxi(j - 1, 0) * w + i] - h[mini(j + 1, d - 1) * w + i]).normalized(); var p := Vector3(g.from.x + i * step, h[k], g.from.y + j * step)
			at[k] = p + push(p, nn, step) * (1.0 - kept[k]) if i > 0 and j > 0 and i < w - 1 and j < d - 1 else p; nor[k] = nn; a[k] = Color(road[k], wet[k], snow[k], green[k]); b[k] = Vector2(mud[k], scree[k] if roof[k] < 0.02 else -0.85 * roof[k]); c[k] = Vector2(ash[k], field[k])
	return {"at": at, "nor": nor, "a": a, "b": b, "c": c, "kept": kept, "w": w, "d": d}


static func _dice(seed_: int) -> void:
	_rock = FastNoiseLite.new(); _rock.seed = seed_ + 51; _rock.frequency = 0.11; _rock.fractal_octaves = 3; _split = FastNoiseLite.new(); _split.seed = seed_ + 52; _split.noise_type = FastNoiseLite.TYPE_CELLULAR; _split.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB; _split.frequency = 0.16; _split.fractal_type = FastNoiseLite.FRACTAL_NONE; _column = _split.duplicate(); _column.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE


## The cell from square [cx, cz]: [the near mesh, the plain one], or nothing where the ground's all open. q.grain, if there is one:
## how many times plainer it may be at each point. The land's meta "open": a byte to a square, 1 and 2 for the triangle of it that isn't there.
static func cell(land, q: Dictionary, cx: int, cz: int) -> Array:
	var g = land.g; var step: float = g.step; var w: int = q.w; var d: int = q.d; var at: PackedVector3Array = q.at; var nor: PackedVector3Array = q.nor; var a: PackedColorArray = q.a; var b: PackedVector2Array = q.b; var c: PackedVector2Array = q.c; var kept: PackedFloat32Array = q.kept; var open: PackedByteArray = land.get_meta("open", PackedByteArray())
	var s := Sheet.new(); s.skin = load("res://scripts/land/skin.gd"); s.fine = minf(FINEST, step * 0.85); var grain: PackedFloat32Array = q.get("grain", PackedFloat32Array()); var ez := mini(cz + CELL, d - 1); var ex := mini(cx + CELL, w - 1); var mids: Array = land.mouths.filter(func(m): return Rect2(g.from + Vector2(cx, cz) * step, Vector2(ex - cx, ez - cz) * step).grow(6.0 + m.half).has_point(m.at))
	for j in range(cz, ez + 1):
		for i in range(cx, ex + 1): var k := j * w + i; s.v.append(at[k]); s.n.append(nor[k]); s.a.append(a[k]); s.b.append(b[k]); s.c.append(c[k]); s.still.append(kept[k])
	if not grain.is_empty(): for j in range(cz, ez + 1): for i in range(cx, ex + 1): s.grain.append(grain[j * w + i])
	var across := ex - cx + 1
	for j in ez - cz:
		for i in ex - cx:
			var k := j * across + i
			var gone := 0 if open.is_empty() else open[(cz + j) * w + cx + i]
			if not gone & 1: s.cut(k, k + 1, k + across, 0)
			if not gone & 2: s.cut(k + 1, k + across + 1, k + across, 0)
	for m in mids: s.bore(CAVE.hole(m, step))
	if s.idx.is_empty(): return []
	return [s.done(), _far(at, nor, a, b, c, w, cx, cz, ex, ez, open)]


## Which way, and how far, a bit of steep ground is pushed: into blocks and beds.
static func push(p: Vector3, n: Vector3, step: float) -> Vector3:
	var steep := smoothstep(0.80, 0.45, n.y)
	if steep <= 0.0: return Vector3.ZERO
	var lump := _rock.get_noise_3dv(p); var tall := Vector3(p.x + lump * 1.5, p.y * 0.20, p.z - lump * 1.5); var column := _column.get_noise_3dv(tall); var crack := clampf((_split.get_noise_3dv(tall) + 1.0) * 4.0, 0.0, 1.0) - 0.75
	var ledge := fposmod((p.y + column * 9.0 + lump * 1.2) / 5.2, 1.0); return Vector3(n.x, 0.1 * lump, n.z).normalized() * (0.55 * column + 0.45 * crack + 0.35 * lump + 0.75 * (0.5 - ledge)) * steep * step * 0.46      # (columns, each broken off at heights of its own)


static func _far(at, nor, a, b, c, w: int, cx: int, cz: int, ex: int, ez: int, open := PackedByteArray()) -> ArrayMesh:
	var s := Sheet.new(); s.fine = INF; var xs := []; var zs := []; var i := cx; var j := cz
	while i < ex: xs.append(i); i += 2
	xs.append(ex)
	while j < ez: zs.append(j); j += 2
	zs.append(ez); xs.push_front(cx); xs.append(ex); zs.push_front(cz); zs.append(ez)      # (a skirt all round, so there's no gap to the next one)
	for q in zs.size():
		for p in xs.size(): var k: int = zs[q] * w + xs[p]; var rim: bool = p == 0 or q == 0 or p == xs.size() - 1 or q == zs.size() - 1; s.v.append(at[k] - Vector3(0, 4.0 if rim else 0.0, 0)); s.n.append(nor[k]); s.a.append(a[k]); s.b.append(b[k]); s.c.append(c[k])
	var n := xs.size()
	for q in zs.size() - 1:
		for p in n - 1:
			var k := q * n + p; var i0: int = mini(xs[p], ex - 1); var i1: int = maxi(xs[p + 1], i0 + 1); var j0: int = mini(zs[q], ez - 1); var j1: int = maxi(zs[q + 1], j0 + 1); var gone := 0; var all := 0
			if not open.is_empty(): for jj in range(j0, j1): for ii in range(i0, i1): all += 1; gone += int(open[jj * w + ii] != 0)
			if gone == 0: s.idx.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n]); continue
			if gone == all or xs[p] == xs[p + 1] or zs[q] == zs[q + 1]: continue
			for jj in range(j0, j1):      # (at the edge of a hole: square by square, or it would lie over whatever's in the hole)
				for ii in range(i0, i1):
					var o: int = open[jj * w + ii]; if o == 3: continue
					var m := s.v.size(); for e in [jj * w + ii, jj * w + ii + 1, (jj + 1) * w + ii, (jj + 1) * w + ii + 1]: s.v.append(at[e]); s.n.append(nor[e]); s.a.append(a[e]); s.b.append(b[e]); s.c.append(c[e])
					if not o & 1: s.idx.append_array([m, m + 1, m + 2])
					if not o & 2: s.idx.append_array([m + 1, m + 3, m + 2])
	return s.done(false)


class Sheet:
	var skin: GDScript                         # (this file: a class in it can't see its functions by itself)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var a := PackedColorArray(); var b := PackedVector2Array(); var c := PackedVector2Array(); var still := PackedFloat32Array(); var grain := PackedFloat32Array(); var idx := PackedInt32Array(); var fine := 1.7; var _mid := {}

	## A triangle, or the four it's better as. Whether an edge is split depends on the edge alone, so neighbours always agree.
	func cut(i: int, j: int, k: int, deep: int) -> void:
		var x := _half(i, j) if deep < 3 else -1; var y := _half(j, k) if deep < 3 else -1; var z := _half(k, i) if deep < 3 else -1; var many := int(x >= 0) + int(y >= 0) + int(z >= 0)
		if many == 0: idx.append_array([i, j, k])
		elif many == 3: cut(i, x, z, deep + 1); cut(x, j, y, deep + 1); cut(z, y, k, deep + 1); cut(x, y, z, deep + 1)
		elif many == 1:
			if x >= 0: cut(i, x, k, deep + 1); cut(x, j, k, deep + 1)
			elif y >= 0: cut(i, j, y, deep + 1); cut(i, y, k, deep + 1)
			else: cut(i, j, z, deep + 1); cut(z, j, k, deep + 1)
		else:
			if x < 0: cut(z, y, k, deep + 1); cut(i, j, y, deep + 1); cut(i, y, z, deep + 1)
			elif y < 0: cut(i, x, z, deep + 1); cut(x, j, k, deep + 1); cut(x, k, z, deep + 1)
			else: cut(x, j, y, deep + 1); cut(i, x, y, deep + 1); cut(i, y, k, deep + 1)

	func _half(i: int, j: int) -> int:
		var p := v[i]; var q := v[j]; var up := (n[i].y + n[j].y) * 0.5
		if p.distance_to(q) < fine * (1.0 if grain.is_empty() else (grain[i] + grain[j]) * 0.5) * minf(lerpf(1.0, 2.6, smoothstep(0.55, 0.85, up)), lerpf(2.6, 0.55, smoothstep(0.04, 0.16, 1.0 - n[i].dot(n[j])))): return -1      # (more where it's steep, and where it folds)
		var key := Vector2i(mini(i, j), maxi(i, j))
		if _mid.has(key): return _mid[key]
		var held := maxf(still[i], still[j]); var m := (p + q) * 0.5; m -= (n[i] * (m - p).dot(n[i]) + n[j] * (m - q).dot(n[j])) * 0.3 * (1.0 - held); var nn := (n[i] + n[j]).normalized(); var was: Vector3 = (skin.push(p, n[i], fine) + skin.push(q, n[j], fine)) * 0.5
		m += (skin.push(m, nn, fine) - was) * 0.8 * (1.0 - held); v.append(m); n.append(nn); a.append(a[i].lerp(a[j], 0.5)); b.append((b[i] + b[j]) * 0.5); c.append((c[i] + c[j]) * 0.5); still.append(held); if not grain.is_empty(): grain.append((grain[i] + grain[j]) * 0.5)
		_mid[key] = v.size() - 1; return v.size() - 1

	## Cuts out whatever's between these walls, right along them.
	func bore(walls: Array) -> void:
		var was := idx; idx = PackedInt32Array(); var made := {}
		for t in range(0, was.size(), 3):
			var some := [was[t], was[t + 1], was[t + 2]]; var clear := false
			for w: Plane in walls: if w.distance_to(v[some[0]]) >= 0.0 and w.distance_to(v[some[1]]) >= 0.0 and w.distance_to(v[some[2]]) >= 0.0: clear = true; break
			if clear: idx.append_array(some); continue
			for q in walls.size():
				var w: Plane = walls[q]; var out := []; var left := []
				for e in some.size():
					var i: int = some[e]; var j: int = some[(e + 1) % some.size()]; var di := w.distance_to(v[i]); var dj := w.distance_to(v[j])
					if di >= 0.0: out.append(i)
					else: left.append(i)
					if (di >= 0.0) != (dj >= 0.0): var x := _on(i, j, di / (di - dj), q, made); out.append(x); left.append(x)
				for e in range(1, out.size() - 1): if (v[out[e]] - v[out[0]]).cross(v[out[e + 1]] - v[out[0]]).length_squared() > 1e-8: idx.append_array([out[0], out[e], out[e + 1]])
				some = left; if some.size() < 3: break

	func _on(i: int, j: int, t: float, wall: int, made: Dictionary) -> int:
		var key := Vector3i(mini(i, j), maxi(i, j), wall)
		if not made.has(key): v.append(v[i].lerp(v[j], t)); n.append(n[i].lerp(n[j], t).normalized()); a.append(a[i].lerp(a[j], t)); b.append(b[i].lerp(b[j], t)); c.append(c[i].lerp(c[j], t)); still.append(lerpf(still[i], still[j], t)); grain.append(1.0); made[key] = v.size() - 1
		return made[key]

	func done(real := true) -> ArrayMesh:
		if real:                                                              # which way it really faces, now that it's been pushed about
			var nn := PackedVector3Array(); nn.resize(v.size())
			for t in range(0, idx.size(), 3): var o := v[idx[t]]; var f := (v[idx[t + 2]] - o).cross(v[idx[t + 1]] - o); nn[idx[t]] += f; nn[idx[t + 1]] += f; nn[idx[t + 2]] += f
			for i in nn.size(): var steep := smoothstep(0.88, 0.65, n[i].y); n[i] = n[i].lerp(nn[i].normalized(), steep * 0.85).normalized()
		var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = a; arrays[Mesh.ARRAY_TEX_UV2] = b; arrays[Mesh.ARRAY_TEX_UV] = c; arrays[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays); return mesh
