extends RefCounted
## What grows on the farm terraces: rice in the flooded fields at the bottom, vegetables in rows, clover and hay higher up. It follows the walls
## (scripts/land/field_walls.gd): each field runs from the bank on top of its own wall to the foot of the next. Everything that grows bends when you walk through it.
##   build(root, land)

const FARM := preload("res://scripts/world/farm_land.gd")
const WALLS := preload("res://scripts/land/field_walls.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const P := preload("res://scripts/land/plants.gd")
const DRESS := preload("res://scripts/land/dress.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const WATER := preload("res://scripts/land/features/water.gd")
const FROM := 2.02                        # metres behind the wall's edge: where the bank ends
const RICE := [Color(0.13, 0.20, 0.06), Color(0.50, 0.66, 0.22)]
const HAY := [Color(0.30, 0.26, 0.10), Color(0.80, 0.68, 0.34)]
const CLOVER := [Color(0.08, 0.15, 0.05), Color(0.30, 0.46, 0.16)]
const VEG := ["cabbages", "carrots", "leeks", "pumpkins", "bean_poles", "honey_melons", "cabbages", "tea_bushes"]

static var _meshes := {}


static func box() -> Rect2: return Rect2(43, 9, 64, 49)


## The fields: [{"at": the edge of the bank, "way": uphill, "deep": how far to the next wall, "y"}, ...], each one a piece of a terrace between two gaps.
static func plots() -> Array:
	var out := []
	for l in WALLS.lines(FARM.hill, FARM.field, box(), FARM.STEP):
		var at: PackedVector2Array = l.at; var n := at.size(); var up := []; var deep := PackedFloat32Array(); deep.resize(n)
		for i in n: up.append((at[mini(i + 1, n - 1)] - at[maxi(i - 1, 0)]).normalized().orthogonal())
		for i in n:
			var far := FROM
			while far < 8.0:
				var p: Vector2 = at[i] + up[i] * (far + 0.32)
				if FARM.field(p) < 0.97 or FARM.hill(p) >= l.y + FARM.STEP: break
				far += 0.2
			deep[i] = far - FROM
		for round_ in 2: var was := deep.duplicate(); for i in range(1, n - 1): deep[i] = minf(was[i], (was[i - 1] + was[i] + was[i + 1]) / 3.0)
		var from := -1; var long := 15 + int(l.y * 7.0) % 9
		for i in n + 1:
			var good := i < n and deep[i] > 0.75
			if good and from < 0: from = i
			if from >= 0 and (not good or i - from > long):
				if i - from >= 6: out.append({"at": at.slice(from, i), "way": up.slice(from, i), "deep": deep.slice(from, i), "y": l.y})
				from = i + 1 if good else -1
	return out


static func build(root: Node3D, land) -> Node3D:
	var all := Node3D.new(); all.name = "Fields"; root.add_child(all); var i := 0; var r := RandomNumberGenerator.new(); r.seed = 77
	for q in plots():
		i += 1; var wide := 0.0; for d in q.deep: wide += d / q.deep.size()
		if q.y < 9.1 and wide > 1.2: _paddy(all, land, q, r)
		elif i % 3 == 0 and wide > 1.0: _vegetables(all, land, q, r, i)
		elif i % 3 == 1: _rows(all, land, q, "hay", 0.30, 0.34, r)
		else: _rows(all, land, q, "clover", 0.36, 0.40, r)
	return all


## A spot in a field: how far along it (in points), how far in.
static func _spot(q: Dictionary, far: float, deep: float) -> Vector2:
	var k := clampi(int(far), 0, q.at.size() - 2); return q.at[k].lerp(q.at[k + 1], far - k) + q.way[k].lerp(q.way[k + 1], far - k).normalized() * (FROM + deep)


static func _mesh(kind: String, k: int, plain: bool) -> ArrayMesh:
	var key := "%s %d %s" % [kind, k, plain]
	if not _meshes.has(key):
		_meshes[key] = {"rice": func(): return P.tuft(k + 3, 4 if plain else 9, 2 if plain else 3, 0.46, 0.05 if plain else 0.026, RICE[0], RICE[1]), "hay": func(): return P.tuft(k + 13, 4 if plain else 10, 2 if plain else 3, 0.72, 0.045 if plain else 0.022, HAY[0], HAY[1]),
			"clover": func(): return P.tuft(k + 23, 5 if plain else 12, 2, 0.24, 0.085 if plain else 0.060, CLOVER[0], CLOVER[1])}[kind].call()
	return _meshes[key]


## Row by row along the field.
static func _rows(all: Node3D, land, q: Dictionary, kind: String, gap: float, between: float, r: RandomNumberGenerator, up := 0.0) -> void:
	var n: int = q.at.size(); var buffers := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]; var thin := 1.7 if FINE.lite else 1.0; var row := 0.12; var mid := Vector3(q.at[n / 2].x, q.y, q.at[n / 2].y)
	while row < 8.0:
		var far := r.randf() * 0.4
		while far < n - 1.0:
			if q.deep[clampi(int(far + 0.5), 0, n - 1)] > row + 0.08:
				var p := _spot(q, far + r.randf_range(-0.12, 0.12), row + r.randf_range(-0.04, 0.04)); var turn := r.randf() * TAU; var big := r.randf_range(0.82, 1.18); var c := cos(turn) * big; var s := sin(turn) * big; var y: float = land.height(p.x, p.y) + up
				if y < q.y + 0.35: buffers[r.randi() % 3].append_array([c, 0, s, p.x - mid.x, 0, big * r.randf_range(0.9, 1.15), 0, y - mid.y, -s, 0, c, p.y - mid.z, 1, 1, 1, 1, r.randf(), 0.0, r.randf_range(0.0, 0.25), 1.0])
			far += gap * thin / WALLS.GAP
		row += between * thin
	for k in 3:
		if buffers[k].is_empty(): continue
		var lods:Array=[]
		for plain in [false, true]:
			var m := MultiMeshInstance3D.new(); m.name = kind.capitalize(); m.multimesh = DRESS.many(_mesh(kind, k, plain), buffers[k]); m.material_override = P.paint(); m.position = mid; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var swap := FINE.swap(24.0, 11.0)
			m.visibility_range_begin = swap if plain else 0.0; m.visibility_range_end = FINE.swap(95.0, 48.0) if plain else swap; all.add_child(m);lods.append(m)
		FINE.align_lod_bounds(lods,FINE.multimesh_lod_bounds([_mesh(kind,k,false),_mesh(kind,k,true)],buffers[k]))


## A flooded field: still water from the bank to the next wall, a low ridge of mud across either end, and rice.
static func _paddy(all: Node3D, land, q: Dictionary, r: RandomNumberGenerator) -> void:
	var n: int = q.at.size(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var y: float = q.y + 0.075; const ACROSS := [-0.30, 0.25, 0.9]
	for i in n:
		var deep: float = q.deep[i] + 0.36
		for k in 5: var far: float = [-0.32, 0.12, deep * 0.5, deep - 0.3, deep][k]; var p := _spot(q, i, far); st.set_color(Color(0.0, 0.0, [0.5, 0.12, 0.0, 0.12, 0.4][k], [0.1, 0.35, 0.5, 0.35, 0.1][k])); st.set_uv(p); st.set_normal(Vector3.UP); st.add_vertex(Vector3(p.x, y, p.y))
	for i in n - 1: for k in 4: var a := i * 5 + k; for t in [a, a + 5, a + 1, a + 1, a + 5, a + 6]: st.add_index(t)
	var m: MeshInstance3D = WATER._node(st.commit(), "Paddy", 0.0); all.add_child(m)
	var mud := SurfaceTool.new(); mud.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in [0, n - 1]:                                                          # (the ridges across the ends)
		var side: Vector2 = (q.at[1] - q.at[0]).normalized() * (-1.0 if e == 0 else 1.0) if e == 0 else (q.at[n - 1] - q.at[n - 2]).normalized(); var long: float = q.deep[e] + 0.6; var rows := []
		for w in [[-0.34, -0.10], [-0.14, 0.15], [0.10, 0.17], [0.42, -0.10]]:
			var row := []; for k in 7: var p: Vector2 = _spot(q, e, -0.35 + long * k / 6.0) + side * (float(w[0]) + 0.05 * sin(k * 2.1)); row.append(Vector3(p.x, q.y + w[1] + 0.02 * sin(k * 3.7), p.y))
			rows.append(row)
		for w in 3: for k in 6:
			var c := [rows[w][k], rows[w][k + 1], rows[w + 1][k + 1], rows[w + 1][k]]; var up: Vector3 = (c[1] - c[0]).cross(c[3] - c[0]); var flip := up.y > 0.0
			for t in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]): mud.set_normal(Vector3.UP); mud.set_color(Color(0.4, 0.2, 0.0, 0.5 if w == 1 else 0.2)); mud.set_uv(Vector2.ZERO); mud.set_uv2(Vector2(0.8, 0.0)); mud.add_vertex(c[t])
	mud.index(); mud.generate_tangents(); var b := MeshInstance3D.new(); b.name = "PaddyRidge"; b.mesh = mud.commit(); b.material_override = land.skin(); all.add_child(b)
	_rows(all, land, q, "rice", 0.30, 0.42, r, 0.0)


## Beds, one kind each, from the building maker's crops.
static func _vegetables(all: Node3D, land, q: Dictionary, r: RandomNumberGenerator, i: int) -> void:
	var n: int = q.at.size(); var kind: String = VEG[i % VEG.size()]; var far := 1.4
	while far < n - 2.4:
		var deep: float = q.deep[clampi(int(far + 1.4), 0, n - 1)]; var rows := clampi(int((deep - 0.1) / 1.25), 1, 3)
		for k in rows:
			var p := _spot(q, far + 1.4, 0.70 + k * 1.3); var a := _spot(q, far, 0.6 + k * 1.3); var b := _spot(q, far + 2.8, 0.6 + k * 1.3); var turn := atan2(-(b - a).y, (b - a).x)
			var bed := MAKER.piece("crop", kind, Vector3(1.62, 1.0, 1.05), {"style": "house", "seed": 3 + (r.randi() % 3), "place": {"snow": 0.0, "green": 0.8}}, 34.0); bed.position = Vector3(p.x, land.height(p.x, p.y) - 0.01, p.y); bed.rotation.y = turn; all.add_child(bed)
		far += 3.6
