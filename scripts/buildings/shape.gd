extends RefCounted
## Geometry being put together: boxes, posts, beams, curved sheets, whole models, all gathered by finish ("wall",
## "wood", "roof"...). A finished building is one mesh and one draw, however many pieces it's made of (a dropped-in
## model keeps its own material, so that's one more). Metres. +Y up, +Z out of the front. Set [at] to place what
## follows; put it back afterwards.

var at := Transform3D.IDENTITY:      # where the next piece goes...
	set(v): at = v; _now = home * v
var home := Transform3D.IDENTITY:    # ...in the wing being built (an L-shaped house is two of them)
	set(v): home = v; _now = v * at
var _now := Transform3D.IDENTITY
var low := false                     # building the far-off version: leave out whatever nobody could see from there
var snow := 0.0                      # how much is lying (0..1)
var lumps := FastNoiseLite.new()     # where it's lying thicker
var spare := RandomNumberGenerator.new()   # dice for trimmings, so they don't upset the building's own
var open := true                     # out in the weather: snow lies on it, moss grows on it
var floor_y := 0.0                   # the storey being built: its floor, and how tall (dirt gathers at the foot of a wall,
var storey := 3.0                    # and the eaves shade the top of it)
var lamps: Array[Vector3] = []       # where a light belongs
var solids: Array = []               # what you bump into: [Transform3D, size]
var ramps: Array = []                # what you walk up: [Transform3D, size]
var hulls: Array = []                # roofs, to land on: [Transform3D, corners]
var levels: Array = []               # every floor above the ground: where a bridge could meet it
var ties: Array[Vector3] = []        # where a rope could be tied
var route := PackedVector3Array()    # the way in and up through every floor, a step at a time
var sockets := {}                    # named spots, for whoever placed the building: "door", "counter", "chimney"...

var _v := {}                         # finish -> its corners
var _n := {}
var _uv := {}
var _more := {}                      # (in the weather, how high up the storey)
var _dice := {}
var _d := 0.5
var _own := {}                       # finish -> the material a dropped-in model brought with it


func _to(finish: String) -> void:
	if not _v.has(finish):
		_v[finish] = PackedVector3Array(); _n[finish] = PackedVector3Array(); _uv[finish] = PackedVector2Array()
		_more[finish] = PackedVector2Array(); _dice[finish] = PackedFloat32Array()


## The next piece gets its own dice, so no two boards or slabs are quite the same shade.
func another() -> void:
	_d = fposmod(_d * 1.6180339 + 0.2718, 1.0)


func _rest(finish: String, points: PackedVector3Array) -> void:
	var m: PackedVector2Array = _more[finish]; var d: PackedFloat32Array = _dice[finish]
	var o := 0.5 if open else 0.0
	for p in points:
		m.append(Vector2(o, clampf((p.y - floor_y) / storey, -1.0, 2.0))); d.append(_d)
	_more[finish] = m; _dice[finish] = d


## A flat four-sided face, corners anticlockwise as you look at it.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, finish: String) -> void:
	_to(finish)
	a = _now * a; b = _now * b; c = _now * c; d = _now * d
	var n := (c - a).cross(d - b).normalized()
	var points := PackedVector3Array([a, c, b, a, d, c])
	_v[finish].append_array(points)
	_n[finish].append_array(PackedVector3Array([n, n, n, n, n, n]))
	var w := a.distance_to(b); var h := a.distance_to(d)
	var ub := Vector2(w, 0); var ud := Vector2(0, h)                       # (metres, the long way first: that's the grain)
	if h > w:
		ub = Vector2(0, w); ud = Vector2(h, 0)
	_uv[finish].append_array(PackedVector2Array([Vector2.ZERO, ub + ud, ub, Vector2.ZERO, ud, ub + ud]))
	_rest(finish, points)


func tri(a: Vector3, b: Vector3, c: Vector3, finish: String) -> void:
	_to(finish)
	a = _now * a; b = _now * b; c = _now * c
	var n := (b - a).cross(c - a).normalized()
	_v[finish].append_array(PackedVector3Array([a, c, b]))
	_n[finish].append_array(PackedVector3Array([n, n, n]))
	_uv[finish].append_array(PackedVector2Array([Vector2.ZERO, Vector2(a.distance_to(c), 0), Vector2(0, a.distance_to(b))]))
	_rest(finish, PackedVector3Array([a, c, b]))


## A box [size], its middle at [mid].
func box(size: Vector3, mid: Vector3, finish: String, turn := Basis.IDENTITY) -> void:
	another()
	var x := turn.x * size.x * 0.5; var y := turn.y * size.y * 0.5; var z := turn.z * size.z * 0.5
	quad(mid - x - y + z, mid + x - y + z, mid + x + y + z, mid - x + y + z, finish)
	quad(mid + x - y - z, mid - x - y - z, mid - x + y - z, mid + x + y - z, finish)
	quad(mid + x - y + z, mid + x - y - z, mid + x + y - z, mid + x + y + z, finish)
	quad(mid - x - y - z, mid - x - y + z, mid - x + y + z, mid - x + y - z, finish)
	quad(mid - x + y + z, mid + x + y + z, mid + x + y - z, mid - x + y - z, finish)
	quad(mid - x - y - z, mid + x - y - z, mid + x - y + z, mid - x - y + z, finish)


## The same, standing on [foot].
func stand(size: Vector3, foot: Vector3, finish: String) -> void:
	box(size, foot + Vector3(0, size.y * 0.5, 0), finish)


## A straight timber from [a] to [b], [wide] across and [deep] the other way.
func beam(a: Vector3, b: Vector3, wide: float, deep: float, finish: String) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.01 else side.normalized()
	box(Vector3(wide, deep, a.distance_to(b)), (a + b) * 0.5, finish, Basis(side, side.cross(along).normalized() * -1.0, -along).orthonormalized())


## A flat-sided drum: [n] sides, [radius] to its corners, from [y0] to [y1]. One side faces +Z.
func prism(n: int, radius: float, y0: float, y1: float, finish: String, top_radius := -1.0) -> void:
	another()
	var t := radius if top_radius < 0.0 else top_radius
	for k in n:
		var a := TAU * (k - 0.5) / n; var b := TAU * (k + 0.5) / n; var u := Vector3(sin(a), 0, cos(a)); var v := Vector3(sin(b), 0, cos(b))
		quad(u * radius + Vector3(0, y0, 0), v * radius + Vector3(0, y0, 0), v * t + Vector3(0, y1, 0), u * t + Vector3(0, y1, 0), finish)
		tri(Vector3(0, y1, 0), u * t + Vector3(0, y1, 0), v * t + Vector3(0, y1, 0), finish)


## A flat slab with this outline (seen from above: x, z), from [y0] to [y1], with a bite out of it if [hole] has corners.
func slab(outline: PackedVector2Array, y0: float, y1: float, finish: String, hole := PackedVector2Array(), hard := false) -> void:
	another()
	for part: PackedVector2Array in ([outline] if hole.is_empty() else Geometry2D.clip_polygons(outline, hole)):
		var tris := Geometry2D.triangulate_polygon(part)
		for i in range(0, tris.size(), 3):
			var a := part[tris[i]]; var b := part[tris[i + 1]]; var c := part[tris[i + 2]]
			if (b - a).cross(c - a) > 0.0:
				var t := b; b = c; c = t
			tri(Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(c.x, y1, c.y), finish); tri(Vector3(a.x, y0, a.y), Vector3(c.x, y0, c.y), Vector3(b.x, y0, b.y), finish)
		var way := -1.0 if Geometry2D.is_polygon_clockwise(part) else 1.0
		for i in part.size():
			var a := part[i]; var b := part[(i + 1) % part.size()]
			if way > 0.0: quad(Vector3(b.x, y0, b.y), Vector3(a.x, y0, a.y), Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), finish)
			else: quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), finish)
		if hard:
			for bit: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(part):
				var pts := PackedVector3Array()
				for q in bit: pts.append(Vector3(q.x, y0, q.y)); pts.append(Vector3(q.x, y1, q.y))
				hull(pts)


## A walkway round something: the slab between two outlines with as many corners each.
func ring(outer: PackedVector2Array, inner: PackedVector2Array, y0: float, y1: float, finish: String, hard := false) -> void:
	for i in outer.size():
		var j := (i + 1) % outer.size(); slab(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), y0, y1, finish, PackedVector2Array(), hard)


var _from := {}
## Remember where we've got to, for keep_out().
func mark() -> void:
	_from = {"solids": solids.size(), "hulls": hulls.size()}
	for f in _v: _from[f] = _v[f].size()


## Whatever's been added since mark() and pokes into one of these rooms is pushed back to its wall.
func keep_out(rooms: Array[AABB]) -> void:
	if rooms.is_empty():
		return
	var all := rooms[0]
	for b in rooms: all = all.merge(b)
	for f in _v:
		var v: PackedVector3Array = _v[f]
		for i in range(_from.get(f, 0), v.size()):
			if all.has_point(v[i]): v[i] = _outside(v[i], rooms)
		_v[f] = v
	for i in range(_from.hulls, hulls.size()):
		var x: Transform3D = hulls[i][0]; var pts := PackedVector3Array()
		for q: Vector3 in hulls[i][1]: pts.append(_outside(x * q, rooms))
		hulls[i] = [Transform3D.IDENTITY, pts]


## Whatever's been added since mark() on the inside of this room is out of the weather.
func indoors(room: AABB) -> void:
	room = home * room
	for f in _v:
		var v: PackedVector3Array = _v[f]; var m: PackedVector2Array = _more[f]
		for i in range(_from.get(f, 0), v.size()):
			if room.has_point(v[i]): m[i] = Vector2(floorf(m[i].x * 2.0 + 0.01) * 0.5 - (0.5 if fposmod(m[i].x, 1.0) > 0.3 else 0.0), m[i].y)
		_more[f] = m


func _outside(q: Vector3, rooms: Array[AABB]) -> Vector3:
	for b in rooms:
		if b.has_point(q):
			var gaps := [q.x - b.position.x, b.end.x - q.x, b.end.z - q.z, q.z - b.position.z]; var least := gaps.find(gaps.min())
			return Vector3(b.position.x, q.y, q.z) if least == 0 else Vector3(b.end.x, q.y, q.z) if least == 1 else Vector3(q.x, q.y, b.end.z) if least == 2 else Vector3(q.x, q.y, b.position.z)
	return q


## Something round, turned on a lathe: [outline] is (radius, height) going up. Smooth-sided.
func turned(outline: PackedVector2Array, foot: Vector3, finish: String, sides := 12) -> void:
	if low:
		sides = mini(sides, 6)
	_to(finish); another()
	var v: PackedVector3Array = _v[finish]; var n: PackedVector3Array = _n[finish]; var uv: PackedVector2Array = _uv[finish]
	var first := v.size(); var around := 0.0
	for q in outline:
		around = maxf(around, q.x * TAU)
	for i in outline.size() - 1:
		var p := outline[i]; var q := outline[i + 1]
		var slope := Vector2(q.y - p.y, p.x - q.x).normalized()
		for k in sides:
			var a := TAU * k / sides; var b := TAU * (k + 1) / sides
			var ca := Vector3(sin(a), 0, cos(a)); var cb := Vector3(sin(b), 0, cos(b))
			var na := _now.basis * (ca * slope.x + Vector3.UP * slope.y); var nb := _now.basis * (cb * slope.x + Vector3.UP * slope.y)
			var p0 := _now * (foot + ca * p.x + Vector3.UP * p.y); var p1 := _now * (foot + cb * p.x + Vector3.UP * p.y)
			var q0 := _now * (foot + ca * q.x + Vector3.UP * q.y); var q1 := _now * (foot + cb * q.x + Vector3.UP * q.y)
			v.append_array(PackedVector3Array([p0, q1, p1, p0, q0, q1]))
			n.append_array(PackedVector3Array([na, nb, nb, na, na, nb]))
			var u0 := around * k / sides; var u1 := around * (k + 1) / sides
			uv.append_array(PackedVector2Array([Vector2(p.y, u0), Vector2(q.y, u1), Vector2(p.y, u1), Vector2(p.y, u0), Vector2(q.y, u0), Vector2(q.y, u1)]))
	_v[finish] = v; _n[finish] = n; _uv[finish] = uv
	_rest(finish, v.slice(first))


func post(foot: Vector3, high: float, radius: float, finish: String, sides := 12) -> void:
	turned(PackedVector2Array([Vector2(radius * 1.06, 0), Vector2(radius, high)]), foot, finish, sides)


## A curved sheet: [rows] of points, each row the same length, facing up out of (along the row) x (up the rows).
## [lay]: the same shape as [rows], where each point is on the finish (metres; tiles want columns across). Else measured.
func sheet(rows: Array, finish: String, flip := false, lay := []) -> void:
	_to(finish); another()
	var h := rows.size(); var w: int = rows[0].size()
	var normals := []
	for j in h:
		var line := PackedVector3Array()
		for i in w:
			var across: Vector3 = rows[j][mini(i + 1, w - 1)] - rows[j][maxi(i - 1, 0)]
			var up: Vector3 = rows[mini(j + 1, h - 1)][i] - rows[maxi(j - 1, 0)][i]
			if across.length_squared() < 1e-8:                                  # (the rows meet in a point up here)
				across = rows[maxi(j - 1, 0)][mini(i + 1, w - 1)] - rows[maxi(j - 1, 0)][maxi(i - 1, 0)]
			var n := across.cross(up).normalized()
			line.append(_now.basis * (-n if flip else n))
		normals.append(line)
	if lay.is_empty():
		var up := 0.0
		for j in h:
			var line := PackedVector2Array(); var along := 0.0
			for i in w:
				along += 0.0 if i == 0 else rows[j][i].distance_to(rows[j][i - 1])
				line.append(Vector2(along, up))
			lay.append(line)
			up += rows[j][w / 2].distance_to(rows[mini(j + 1, h - 1)][w / 2])
	var v: PackedVector3Array = _v[finish]; var nn: PackedVector3Array = _n[finish]; var uv: PackedVector2Array = _uv[finish]
	var first := v.size()
	for j in h - 1:
		for i in w - 1:
			var a: Vector3 = _now * rows[j][i]; var b: Vector3 = _now * rows[j][i + 1]
			var c: Vector3 = _now * rows[j + 1][i + 1]; var d: Vector3 = _now * rows[j + 1][i]
			var na: Vector3 = normals[j][i]; var nb: Vector3 = normals[j][i + 1]; var nc: Vector3 = normals[j + 1][i + 1]; var nd: Vector3 = normals[j + 1][i]
			if flip:
				v.append_array(PackedVector3Array([a, b, c, a, c, d])); nn.append_array(PackedVector3Array([na, nb, nc, na, nc, nd]))
				uv.append_array(PackedVector2Array([lay[j][i], lay[j][i + 1], lay[j + 1][i + 1], lay[j][i], lay[j + 1][i + 1], lay[j + 1][i]]))
			else:
				v.append_array(PackedVector3Array([a, c, b, a, d, c])); nn.append_array(PackedVector3Array([na, nc, nb, na, nd, nc]))
				uv.append_array(PackedVector2Array([lay[j][i], lay[j + 1][i + 1], lay[j][i + 1], lay[j][i], lay[j + 1][i], lay[j + 1][i + 1]]))
	_v[finish] = v; _n[finish] = nn; _uv[finish] = uv
	_rest(finish, v.slice(first))


## A bendy tube through [points], [radius] thick (one number, or one for each point).
func tube(points: PackedVector3Array, radius: Variant, finish: String, sides := 6) -> void:
	if low:
		sides = 3
	var rows := []
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.UP)
		side = Vector3.RIGHT if side.length() < 0.02 else side.normalized()
		var up := side.cross(along)
		var r: float = radius[i] if radius is PackedFloat32Array or radius is Array else radius
		var ring := PackedVector3Array()
		for k in sides + 1:
			var a := TAU * k / sides
			ring.append(points[i] + (side * cos(a) + up * sin(a)) * r)
		rows.append(ring)
	sheet(rows, finish, true)


## A whole model (a .glb you dropped in, or any scene), as it stands. It keeps its own materials, unless [dress]
## says otherwise: {"its material's name": "one of our finishes"}, or {"*": ...} for all of it.
func model(scene: Node, place: Transform3D, dress := {}) -> void:
	for m: MeshInstance3D in ([scene] if scene is MeshInstance3D else []) + scene.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		var x := _now * place * _within(m, scene)
		var turn := x.basis.inverse().transposed()
		for s in m.mesh.get_surface_count():
			var mat: Material = m.get_active_material(s)
			var its: String = mat.resource_name if mat else ""
			var finish: String = dress.get(its, dress.get("*", ""))
			if finish == "":
				finish = "own:%d" % (mat.get_instance_id() if mat else 0)
				_own[finish] = mat
			_to(finish)
			var arrays: Array = m.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var norms = arrays[Mesh.ARRAY_NORMAL]; var uvs = arrays[Mesh.ARRAY_TEX_UV]; var index = arrays[Mesh.ARRAY_INDEX]
			var order: PackedInt32Array = index if index else PackedInt32Array(range(verts.size()))
			var v: PackedVector3Array = _v[finish]; var n: PackedVector3Array = _n[finish]; var uv: PackedVector2Array = _uv[finish]
			var first := v.size()
			for i in order:
				v.append(x * verts[i])
				n.append((turn * norms[i]).normalized() if norms else Vector3.UP)
				uv.append(uvs[i] if uvs else Vector2.ZERO)
			_v[finish] = v; _n[finish] = n; _uv[finish] = uv
			another()
			_rest(finish, v.slice(first))


static func _within(n: Node3D, top: Node) -> Transform3D:
	var x := Transform3D.IDENTITY
	var here: Node = n
	while here and here != top:
		if here is Node3D:
			x = here.transform * x
		here = here.get_parent()
	return x


## Snow lying on something flat: a soft cushion [size] (x, z) and [deep], its middle at [mid]. Lumpy, thin at the edges.
func cushion(size: Vector2, mid: Vector3, deep: float, turn := Basis.IDENTITY) -> void:
	if deep < 0.02 or (low and size.x * size.y < 0.6):
		return
	var nx := clampi(int(size.x / 0.28), 3, 14); var nz := clampi(int(size.y / 0.28), 3, 14)
	if low:
		nx = 2; nz = 2
	var rows := []
	for j in nz + 1:
		var line := PackedVector3Array(); var z := float(j) / nz * 2.0 - 1.0
		for i in nx + 1:
			var x := float(i) / nx * 2.0 - 1.0
			var round_ := (1.0 - pow(absf(x), 5.0)) * (1.0 - pow(absf(z), 5.0))
			var lump := 0.75 + 0.5 * sin(x * 5.1 + mid.x * 3.0 + mid.y) * sin(z * 4.3 + mid.z * 2.0 + mid.x)
			line.append(mid + turn * Vector3(x * size.x * 0.5, deep * round_ * lump - 0.015 * (1.0 - round_), -z * size.y * 0.5))
		rows.append(line)
	sheet(rows, "snow")


## A leaf, seen from both sides: from [foot] to [tip], [wide] across.
func leaf(foot: Vector3, tip: Vector3, wide: float, finish := "leaf") -> void:
	another()
	var along := tip - foot; var side := along.cross(Vector3(0.3, 1.0, 0.2)).normalized() * wide * 0.5; var mid := foot + along * 0.45 + Vector3(0, wide * 0.12, 0)
	quad(foot, mid + side, tip, mid - side, finish); quad(foot, mid - side, tip, mid + side, finish)


## You can't walk through here.
func solid(size: Vector3, mid: Vector3) -> void:
	solids.append([_now * Transform3D(Basis.IDENTITY, mid), size])


## A slope you can walk up, from [a] (the bottom, in the middle) to [b], [wide] across.
func ramp(a: Vector3, b: Vector3, wide: float) -> void:
	var along := b - a; var long := along.length()
	along = along.normalized()
	var side := along.cross(Vector3.UP).normalized()
	var up := side.cross(along)
	ramps.append([_now * Transform3D(Basis(side, up, -along), (a + b) * 0.5 - up * 0.1), Vector3(wide, 0.2, long)])


## A solid lump with these corners (a roof).
func hull(corners: PackedVector3Array) -> void:
	hulls.append([_now, corners])


func go(place: Vector3) -> void:
	route.append(_now * place)


func tie(place: Vector3) -> void:
	ties.append(_now * place)


## What follows hangs from [top] and swings: [give] at the top, and [more] for every metre below it. (Only things made
## with a swaying surface: strings of lanterns and so on.)
func hang(top: float, give: float, more := 0.5) -> void:
	storey = -1.0 / more; floor_y = top + give / more


func socket(name: String, place: Vector3) -> void:
	sockets[name] = _now * place


func lamp(place: Vector3) -> void:
	lamps.append(_now * place)


func triangles() -> int:
	var n := 0
	for f in _v:
		n += _v[f].size() / 3
	return n


## Everything so far as one mesh. [finishes] says what each finish is: a Color ([kinds] says what sort of stuff it's the
## colour of) or a Material of its own. All the coloured ones go in one surface, made of [surface] (building.gdshader).
func mesh(finishes: Dictionary, kinds: Dictionary, surface: Material) -> ArrayMesh:
	var out := ArrayMesh.new()
	var together := {}                                                    # material -> its finishes
	for f: String in _v:
		if _v[f].is_empty():
			continue
		var made: Variant = _own.get(f, finishes.get(f, finishes.get("wood")))
		var mat: Material = surface if made is Color else made
		if not together.has(mat):
			together[mat] = []
		together[mat].append(f)
	for mat in together:
		var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var c := PackedColorArray()
		for f: String in together[mat]:
			v.append_array(_v[f]); n.append_array(_n[f]); uv.append_array(_uv[f])
			if mat == surface:
				var tint: Color = finishes.get(f, finishes.get("wood")); var kind := Vector2(kinds.get(f, 13), 0)
				var from: PackedVector2Array = _more[f]; var dice: PackedFloat32Array = _dice[f]
				for i in from.size():
					uv2.append(from[i] + kind); tint.a = dice[i]; c.append(tint)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_TEX_UV] = uv
		if mat == surface:
			arrays[Mesh.ARRAY_COLOR] = c; arrays[Mesh.ARRAY_TEX_UV2] = uv2
		var st := SurfaceTool.new()
		st.create_from_arrays(arrays)
		st.index()                                                            # (share corners: a third of the memory)
		st.commit(out)
		if mat:
			out.surface_set_material(out.get_surface_count() - 1, mat)
		out.surface_set_name(out.get_surface_count() - 1, "+".join(together[mat]).left(60))
	return out
