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
var watch = null                      # (tests: every piece drawn, and the box it fills)
var low := false                     # building the far-off version: leave out whatever nobody could see from there
var snow := 0.0                      # how much is lying (0..1)
var lumps := FastNoiseLite.new()     # where it's lying thicker
var spare := RandomNumberGenerator.new()   # dice for trimmings, so they don't upset the building's own
var open := true                     # out in the weather: snow lies on it, moss grows on it
var floor_y := 0.0                   # the storey being built: its floor, and how tall (dirt gathers at the foot of a wall,
var storey := 3.0                    # and the eaves shade the top of it)
var cover := "snow"                 # what lies about here: "snow", or "ash"
var honeyed := 0.0                   # how much honey comes over the eaves (0..1)
var roofing := "grey"                # what's on the roof (building_maker.gd, tiles)
var lamps := []       # where a light belongs
var solids: Array = []               # what you bump into: [Transform3D, size]
var ramps: Array = []                # what you walk up: [Transform3D, size]
var hulls: Array = []                # roofs, to land on: [Transform3D, corners]
var levels: Array = []               # every floor above the ground: where a bridge could meet it
var ties: Array[Vector3] = []        # where a rope could be tied
var route := PackedVector3Array()    # the way in and up through every floor, a step at a time
var sockets := {}                    # named spots, for whoever placed the building: "door", "counter", "chimney"...

var loose: Array = []                # what can come off: {id, kind, at, size, finish...} (building_body.gd does the breaking)
const FINE := preload("res://scripts/visual/how_fine.gd")
const MOST := 510                    # (as many as the shader keeps track of)
var _id := 0                         # the loose thing being drawn, 0 if it's part of the building
var _was := {}
var _nest := 0
var _hung := Vector3.ZERO            # what's being drawn hangs from here: (height, how much it gives there, and more for each metre down)
var _hangs := false
var _gives := Vector2.ZERO            # what's being drawn is soft: (height where it starts to give, height where it gives all the way)
var springs := []                    # what bounces whoever lands on it: [where, its half size, how much, what flies up, its colour]
var joined := false                  # slopes of roof drawn now run on into each other: no bare tiles along the joins
var drift := false                   # snow put down now is a drift lying on a deck
var alive := false                   # what's being drawn grows: its leaves stir in the wind, and give when somebody pushes through
var root := 0.0                      # (from this height up)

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


## On a phone round things get fewer sides, and soft ones fewer folds. What fits where is still worked out from the whole shape, point for point ([full], reach()): with any other
## measure a pot that just fitted on a PC wouldn't here, and everything after it would come out differently, on two machines in the same game.
var full := PackedVector3Array()
var told := false                    # (what's being drawn has been measured already)
var fine := false                    # this has to be drawn as it is (roofs: tiles, snow and eaves have to meet)
func _measured() -> bool: return FINE.lite and not low
func _lighter() -> bool: return _measured() and not fine

## Every other one of [from], and always the last.
static func _half(from) -> Array:
	var got := []; var n: int = (from.size() - 1) / 2
	for i in n + 1: got.append(from[roundi(float(i) / n * (from.size() - 1))])
	return got


## The next piece gets its own dice, so no two boards or slabs are quite the same shade.
func another() -> void:
	_d = fposmod(_d * 1.6180339 + 0.2718, 1.0)


func _rest(finish: String, points: PackedVector3Array) -> void:
	if _measured() and not told: full.append_array(points)
	var m: PackedVector2Array = _more[finish]; var d: PackedFloat32Array = _dice[finish]
	var o := (0.5 if open else 0.0) + 32.0 * _id
	if _gives != Vector2.ZERO:
		for p in points:
			m.append(Vector2(o, 20.0 + clampf((p.y - _gives.x) / (_gives.y - _gives.x), 0.0, 1.0))); d.append(_d)
	elif _hangs:
		for p in points:
			m.append(Vector2(o, 10.0 + clampf(_hung.y + _hung.z * (_hung.x - p.y), 0.0, 3.0 if _hung.z >= 0.0 else 0.6))); d.append(_d)
	else:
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
func facets(points: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, finish: String) -> void:
	if points.is_empty(): return
	_to(finish); another(); var turned_ := Transform3D(_now.basis, Vector3.ZERO); var placed := _now * points
	_v[finish].append_array(placed); _n[finish].append_array(turned_ * normals); _uv[finish].append_array(uvs); _rest(finish, placed)


## [hidden]: the faces nobody gets to see, up against something or on top of it; a phone doesn't draw those (FRONT + BACK and so on).
const FRONT := 1; const BACK := 2; const RIGHT := 4; const LEFT := 8; const TOP := 16; const BOTTOM := 32
func box(size: Vector3, mid: Vector3, finish: String, turn := Basis.IDENTITY, hidden := 0) -> void:
	another()
	var x := turn.x * size.x * 0.5; var y := turn.y * size.y * 0.5; var z := turn.z * size.z * 0.5; var had := told
	if hidden > 0 and _measured():
		if not told: full.append_array(_now * PackedVector3Array([mid - x - y - z, mid + x - y - z, mid - x + y - z, mid + x + y - z, mid - x - y + z, mid + x - y + z, mid - x + y + z, mid + x + y + z]))
		told = true
	else: hidden = 0
	if not hidden & FRONT: quad(mid - x - y + z, mid + x - y + z, mid + x + y + z, mid - x + y + z, finish)
	if not hidden & BACK: quad(mid + x - y - z, mid - x - y - z, mid - x + y - z, mid + x + y - z, finish)
	if not hidden & RIGHT: quad(mid + x - y + z, mid + x - y - z, mid + x + y - z, mid + x + y + z, finish)
	if not hidden & LEFT: quad(mid - x - y - z, mid - x - y + z, mid - x + y + z, mid - x + y - z, finish)
	if not hidden & TOP: quad(mid - x + y + z, mid + x + y + z, mid + x + y - z, mid - x + y - z, finish)
	if not hidden & BOTTOM: quad(mid - x - y - z, mid + x - y - z, mid + x - y + z, mid - x - y + z, finish)
	told = had


## The same, standing on [foot].
func stand(size: Vector3, foot: Vector3, finish: String, hidden := 0) -> void:
	box(size, foot + Vector3(0, size.y * 0.5, 0), finish, Basis.IDENTITY, hidden)


## A straight timber from [a] to [b], [wide] across and [deep] the other way.
func beam(a: Vector3, b: Vector3, wide: float, deep: float, finish: String, hidden := 0) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.01 else side.normalized()
	box(Vector3(wide, deep, a.distance_to(b)), (a + b) * 0.5, finish, Basis(side, side.cross(along).normalized(), -along).orthonormalized(), hidden)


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
		var tris := Geometry2D.triangulate_polygon(part); var mid := (y0 + y1) * 0.5
		if not low and finish in ["under", "floor", "wood", "post"] and part.size() > 3 and absf(part[0].distance_squared_to(part[2])) > 16.0:
			for i in tris: blocks.append(_now * Vector3(part[i].x, mid, part[i].y))
			for i in (part.size() if y1 - y0 > 0.2 else 0):
				var a := part[i] * 0.995; var b := part[(i + 1) % part.size()] * 0.995; blocks.append_array(_now * PackedVector3Array([Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]))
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


## The same for a round room, [radius] across from the middle.
func indoors_round(radius: float) -> void:
	for f in _v:
		var v: PackedVector3Array = _v[f]; var m: PackedVector2Array = _more[f]
		for i in range(_from.get(f, 0), v.size()):
			if Vector2(v[i].x, v[i].z).length() < radius: m[i] = Vector2(floorf(m[i].x * 2.0 + 0.01) * 0.5 - (0.5 if fposmod(m[i].x, 1.0) > 0.3 else 0.0), m[i].y)
		_more[f] = m


func _outside(q: Vector3, rooms: Array[AABB]) -> Vector3:
	for b in rooms:
		if b.has_point(q):
			var gaps := [q.x - b.position.x, b.end.x - q.x, b.end.z - q.z, q.z - b.position.z]; var least := gaps.find(gaps.min())
			return Vector3(b.position.x, q.y, q.z) if least == 0 else Vector3(b.end.x, q.y, q.z) if least == 1 else Vector3(q.x, q.y, b.end.z) if least == 2 else Vector3(q.x, q.y, b.position.z)
	return q


## Something round, turned on a lathe: [outline] is (radius, height) going up. Smooth-sided.
func turned(outline: PackedVector2Array, foot: Vector3, finish: String, sides := 12) -> void:
	var had := told
	if low:
		sides = mini(sides, 6)
	elif sides > 9 and _lighter():
		for q in outline: for k in sides: full.append(_now * (foot + Vector3(sin(TAU * k / sides) * q.x, q.y, cos(TAU * k / sides) * q.x)))
		sides = maxi(roundi(sides * 0.62), 7); had = told; told = true
	_to(finish); another()
	var v: PackedVector3Array = _v[finish]; var n: PackedVector3Array = _n[finish]; var uv: PackedVector2Array = _uv[finish]
	var first := v.size(); var around := 0.0
	for q in outline:
		around = maxf(around, q.x * TAU)
	var gone := outline[0].y
	for i in outline.size() - 1:
		var p := outline[i]; var q := outline[i + 1]; var g0 := gone; gone += p.distance_to(q); var g1 := gone
		var slope := Vector2(q.y - p.y, p.x - q.x).normalized(); var from := slope; var into := slope                    # (round where it's round, sharp where it turns a corner)
		if i > 0: var l := outline[i - 1]; var was := Vector2(p.y - l.y, l.x - p.x).normalized(); if was.dot(slope) > 0.62: from = (was + slope).normalized()
		if i + 2 < outline.size(): var l := outline[i + 2]; var next := Vector2(l.y - q.y, q.x - l.x).normalized(); if next.dot(slope) > 0.62: into = (next + slope).normalized()
		for k in sides:
			var a := TAU * k / sides; var b := TAU * (k + 1) / sides
			var ca := Vector3(sin(a), 0, cos(a)); var cb := Vector3(sin(b), 0, cos(b))
			var na := _now.basis * (ca * from.x + Vector3.UP * from.y); var nb := _now.basis * (cb * from.x + Vector3.UP * from.y); var ma := _now.basis * (ca * into.x + Vector3.UP * into.y); var mb := _now.basis * (cb * into.x + Vector3.UP * into.y)
			var p0 := _now * (foot + ca * p.x + Vector3.UP * p.y); var p1 := _now * (foot + cb * p.x + Vector3.UP * p.y)
			var q0 := _now * (foot + ca * q.x + Vector3.UP * q.y); var q1 := _now * (foot + cb * q.x + Vector3.UP * q.y)
			v.append_array(PackedVector3Array([p0, q1, p1, p0, q0, q1]))
			n.append_array(PackedVector3Array([na, mb, nb, na, ma, mb]))
			var u0 := around * k / sides; var u1 := around * (k + 1) / sides
			uv.append_array(PackedVector2Array([Vector2(g0, u0), Vector2(g1, u1), Vector2(g0, u1), Vector2(g0, u0), Vector2(g1, u0), Vector2(g1, u1)]))
	_v[finish] = v; _n[finish] = n; _uv[finish] = uv
	_rest(finish, v.slice(first)); told = had


## An egg, or any squashed ball: [radii] along its own x, y and z, [turn]ed. For anything carved or fat.
func egg(mid: Vector3, radii: Vector3, finish: String, turn := Basis.IDENTITY, sides := 12, rings := 8) -> void:
	if low: sides = mini(sides, 6); rings = mini(rings, 4)
	another(); var rows := []
	for i in rings + 1:
		var up := -cos(PI * i / rings); var out := maxf(sin(PI * i / rings), 0.004); var ring_ := PackedVector3Array()
		for k in sides + 1: var a := TAU * (k % sides) / sides; ring_.append(mid + turn * (Vector3(cos(a) * out, up, sin(a) * out) * radii))
		rows.append(ring_)
	sheet(rows, finish, true)


func post(foot: Vector3, high: float, radius: float, finish: String, sides := 12) -> void:
	turned(PackedVector2Array([Vector2(radius * 1.06, 0), Vector2(radius, high)]), foot, finish, sides)


## A curved sheet: [rows] of points, each row the same length, facing up out of (along the row) x (up the rows).
## [lay]: the same shape as [rows], where each point is on the finish (metres; tiles want columns across). Else measured.
## [ids]: which loose patch each point belongs to, if any (patch()).
func sheet(rows: Array, finish: String, flip := false, lay := [], ids := []) -> void:
	_to(finish); another(); var had := told
	if (rows[0].size() > 8 or rows.size() > 8) and _lighter():
		told = true
		for line: PackedVector3Array in rows: full.append_array(_now * line)
		if rows[0].size() > 8:
			rows = rows.map(func(line): return PackedVector3Array(_half(line))); lay = lay.map(func(line): return PackedVector2Array(_half(line))); ids = ids.map(func(line): return PackedInt32Array(_half(line)))
		if rows.size() > 8: rows = _half(rows); lay = _half(lay) if not lay.is_empty() else []; ids = _half(ids) if not ids.is_empty() else []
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
	_rest(finish, v.slice(first)); told = had
	if not ids.is_empty():
		var m: PackedVector2Array = _more[finish]; var k := first
		for j in h - 1:
			for i in w - 1:
				var a: int = ids[j][i]; var b: int = ids[j][i + 1]; var c: int = ids[j + 1][i + 1]; var d: int = ids[j + 1][i]
				for q in ([a, b, c, a, c, d] if flip else [a, c, b, a, d, c]): m[k].x = fposmod(m[k].x, 32.0) + 32.0 * q; k += 1
		_more[finish] = m


## Where a bit of loose snow goes to when it's gone: from where it's drawn ([from]) in under the tiles ([to]), along
## [out] and down. (The shader reads this off UV: how far down, then which way and how far across.)
func away(from: Vector3, to: Vector3, out: Vector3) -> Vector2:
	var way := _now.basis * out; var step := floorf(fposmod(atan2(way.x, way.z) / TAU * 24.0 + 0.5, 24.0)); var gap := to - from
	return Vector2(-gap.y, step * 4.0 + 2.0 + clampf(gap.dot(out), -1.9, 1.9))


## A bendy tube through [points], [radius] thick (one number, or one for each point). [ids]: the loose patch each point
## belongs to, if any; [into] is how far under the line it hides when it's gone.
func tube(points: PackedVector3Array, radius: Variant, finish: String, sides := 6, ids := PackedInt32Array(), into := 0.0) -> void:
	if low:
		sides = 3
	var rows := []; var lay := []; var whose := []; var before := Vector3.ZERO
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.UP)
		if before != Vector3.ZERO and ids.is_empty(): side = before - along * before.dot(along)      # (carried along from the last one, so that it never twists)
		side = Vector3.RIGHT if side.length() < 0.02 else side.normalized(); before = side
		var up := side.cross(along)
		var r: float = radius[i] if radius is PackedFloat32Array or radius is Array else radius
		var ring := PackedVector3Array()
		for k in sides + 1:
			var a := TAU * k / sides
			ring.append(points[i] + (side * cos(a) + up * sin(a)) * r)
		rows.append(ring)
		if not ids.is_empty():
			var on := PackedVector2Array(); var its := PackedInt32Array(); var flat := Vector3(side.x, 0, side.z).normalized()
			for q in ring: on.append(away(q, points[i] - Vector3(0, into, 0), flat)); its.append(ids[i])
			lay.append(on); whose.append(its)
	if ids.is_empty() and finish == "bark":                                # (the grain runs along it)
		var gone := 0.0
		for i in points.size():
			gone += points[i].distance_to(points[maxi(i - 1, 0)]); var on := PackedVector2Array(); var r: float = radius[i] if radius is PackedFloat32Array or radius is Array else radius
			for k in sides + 1: on.append(Vector2(gone, TAU * r * k / sides))
			lay.append(on)
	sheet(rows, finish, true, lay, whose)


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


## Something soft: a cushion, a mattress, a pillow with a dent in it.
func cushion_of(size: Vector2, mid: Vector3, deep: float, finish: String, turn := Basis.IDENTITY) -> void:
	var rows := []; var n := 2 if low else 12
	for j in n + 1:
		var line := PackedVector3Array(); var z := sin((float(j) / n - 0.5) * PI)
		for i in n + 1:
			var x := sin((float(i) / n - 0.5) * PI); var up := pow(maxf(0.0, (1.0 - pow(absf(x), 4.0)) * (1.0 - pow(absf(z), 4.0))), 0.45); var k := 1.0 - 0.06 * x * x * z * z
			line.append(mid + turn * Vector3(x * size.x * 0.5 * k, deep * up * (0.90 + 0.22 * lumps.get_noise_3d(x * 4.0 + mid.x * 9.0, mid.y, z * 4.0 + mid.z * 9.0)), -z * size.y * 0.5 * k))
		rows.append(line)
	sheet(rows, finish)


## A blanket over a bed: [size] is the top of the mattress (x, z), its middle at [mid]; it comes [down] over the two long
## sides and the foot (+z), in folds, not quite straight. Tucked in at the head.
func blanket(size: Vector2, mid: Vector3, down: float, finish: String) -> void:
	var nx := 6 if low else 26; var nz := 4 if low else 22; var rows := []; var lay := []; var wide := size.x * 0.5; var long := size.y
	for j in nz + 1:
		var line := PackedVector3Array(); var on := PackedVector2Array(); var v := float(j) / nz * (long + down)
		for i in nx + 1:
			var u := (float(i) / nx * 2.0 - 1.0) * (wide + down); var over := maxf(absf(u) - wide, 0.0); var foot := maxf(v - long, 0.0); var x := clampf(u, -wide, wide); var z := minf(v, long) - long * 0.5
			var fall := minf(over + foot, down * 1.02) * (1.0 + 0.14 * lumps.get_noise_2d(u * 3.0 + v * 5.0, 7.0)); var fold := smoothstep(0.0, 0.16, maxf(over, foot))
			var rump := 0.055 * lumps.get_noise_3d(u * 3.4, 3.0, v * 3.4) + 0.028 * lumps.get_noise_3d(u * 9.0, 9.0, v * 7.0)
			x += signf(u) * fold * (0.035 + 0.030 * sin(v * 17.0 + u)) if over > 0.0 else 0.0; z += fold * (0.035 + 0.030 * sin(u * 17.0)) if foot > 0.0 else 0.0
			line.append(mid + Vector3(x, (0.05 + rump) * (1.0 - fold) - fall + 0.02 * smoothstep(0.0, 0.1, v), z)); on.append(Vector2(u, v))
		rows.append(line); lay.append(on)
	rows.reverse(); lay.reverse(); sheet(rows, finish, false, lay)


## Cloth dropped on something and left: [size], over [on], func(x, z) -> how high that is there (from [mid]).
func dropped(size: Vector2, mid: Vector3, on: Callable, finish: String, turn := 0.0) -> void:
	var n := 4 if low else 18; var rows := []; var lay := []
	for j in n + 1:
		var line := PackedVector3Array(); var uv := PackedVector2Array(); var z := -(float(j) / n - 0.5) * size.y
		for i in n + 1:
			var x := (float(i) / n - 0.5) * size.x; var p := Vector2(x + 0.10 * lumps.get_noise_2d(z * 5.0, 1.0), z + 0.10 * lumps.get_noise_2d(x * 5.0, 4.0)).rotated(turn); var rump := 0.5 + 0.5 * sin((x * 0.8 + z) * 11.0 + 3.0 * lumps.get_noise_2d(x * 3.0, z * 3.0))
			var edge := smoothstep(0.0, 0.10, minf(size.x * 0.5 - absf(x), size.y * 0.5 - absf(z))); line.append(mid + Vector3(p.x, float(on.call(p.x, p.y)) + 0.012 + 0.055 * rump * edge, p.y)); uv.append(Vector2(x, z))
		rows.append(line); lay.append(uv)
	sheet(rows, finish, false, lay)


## A curtain [wide] across and [tall], gathered on a rail along x at [top], its middle there. It stirs in a draught.
func curtain(wide: float, tall: float, top: Vector3, finish: String) -> void:
	var nx := 4 if low else 20; var rows := []; var lay := []; var was := _hangs; var whole := fine; fine = true
	hang(top.y, 0.0, 0.42)
	for side in ([1.0] if low else [1.0, -1.0]):
		rows = []; lay = []
		for j in (2 if low else 6):
			var line := PackedVector3Array(); var uv := PackedVector2Array(); var t := 1.0 - float(j) / (1 if low else 5)
			for i in nx + 1:
				var u := float(i) / nx - 0.5; line.append(top + Vector3(u * wide * (0.86 + 0.14 * t + 0.10 * sin(t * PI)), -tall * t + 0.012 * sin(u * 9.0) * t, sin(u * TAU * 3.5 + t * 0.7) * lerpf(0.018, 0.040, t))); uv.append(Vector2(u * wide * 1.7, t * tall))
			rows.append(line); lay.append(uv)
		sheet(rows, finish, side < 0.0, lay)
	_hangs = was; fine = whole


## The soft dark under something standing on a floor (its size, x and z; it fades out a bit beyond).
func shade(size: Vector2, mid: Vector3, more := 0.30) -> void:
	if low: return
	var x := size.x * 0.5 + more; var z := size.y * 0.5 + more; var line := []; var on := []
	for k in 2: line.append(PackedVector3Array([mid + Vector3(-x, 0.008, z - k * z * 2.0), mid + Vector3(x, 0.008, z - k * z * 2.0)])); on.append(PackedVector2Array([Vector2(-1, 1 - k * 2), Vector2(1, 1 - k * 2)]))
	sheet(line, "shade", false, on)


## The same along an edge: dark at [from], gone by [to] (two lines with as many points, left to right as you face it from the dark side).
func shade_along(from: PackedVector3Array, to: PackedVector3Array) -> void:
	if low: return
	var a := PackedVector2Array(); var b := PackedVector2Array()
	for i in from.size(): a.append(Vector2.ZERO); b.append(Vector2(0, 1))
	sheet([from, to], "shade", false, [a, b])


## Snow lying on something flat: a soft cushion [size] (x, z) and [deep], its middle at [mid]. Lumpy, thin at the edges.
func cushion(size: Vector2, mid: Vector3, deep: float, turn := Basis.IDENTITY) -> void:
	if deep < 0.02 or (low and size.x * size.y < 0.6):
		return
	var nx := clampi(int(size.x / 0.28), 3, 14); var nz := clampi(int(size.y / 0.28), 3, 14)
	if low:
		nx = 2; nz = 2
	var rows := []; var lay := []; var ids := []; var its := 0
	if (alive or drift) and not low:                                      # on a plant: it comes off when the plant's shaken. A drift on a deck: when a dolphin's wings blow it off
		var top := _now * (mid + Vector3(0, deep * 0.5, 0)); its = patch({"kind": "snow", "bush": true, "drift": drift, "at": top, "eave": top, "deep": deep * 0.8, "down": Vector3(0, -1, 0), "size": size, "row": 3, "on": _id})
	for j in nz + 1:
		var line := PackedVector3Array(); var z := float(j) / nz * 2.0 - 1.0; var on := PackedVector2Array(); var whose := PackedInt32Array()
		for i in nx + 1:
			var x := float(i) / nx * 2.0 - 1.0
			var round_ := (1.0 - pow(absf(x), 5.0)) * (1.0 - pow(absf(z), 5.0))
			var lump := 0.75 + 0.5 * sin(x * 5.1 + mid.x * 3.0 + mid.y) * sin(z * 4.3 + mid.z * 2.0 + mid.x)
			line.append(mid + turn * Vector3(x * size.x * 0.5, deep * round_ * lump - 0.015 * (1.0 - round_), -z * size.y * 0.5))
			if its > 0: on.append(Vector2(line[-1].y - mid.y + 0.08, 2.0)); whose.append(its)
		rows.append(line)
		if its > 0: lay.append(on); ids.append(whose)
	sheet(rows, "snow", false, lay, ids)


## The same on something round: [radius] to its rim, which hangs over it a little here and there.
func cap(radius: float, mid: Vector3, deep: float) -> void:
	if deep < 0.02 or (low and radius < 0.4): return
	var n := 6 if low else 12; var rows := []
	for ring in 5:
		var far: float = [1.0, 0.97, 0.82, 0.48, 0.001][ring]; var high: float = [-0.03, 0.42, 0.80, 0.97, 1.0][ring]; var line := PackedVector3Array()
		for i in n + 1:
			var a := TAU * (i % n) / n; var wob := 1.0 + 0.09 * sin(a * 3.0 + mid.x * 5.0) + 0.05 * sin(a * 5.0 + mid.z * 7.0); line.append(mid + Vector3(sin(a) * radius * far * wob, deep * high * (0.88 + 0.16 * sin(a * 2.0 + mid.y * 3.0 + mid.x)) if ring < 4 else deep * high, cos(a) * radius * far * wob))
		rows.append(line)
	sheet(rows, "snow", true)


## A leaf, seen from both sides: from [foot] to [tip], [wide] across.
func leaf(foot: Vector3, tip: Vector3, wide: float, finish := "leaf", drawn := true) -> void:
	another()
	if not drawn: var a := tip - foot; var e := a.cross(Vector3(0.3, 1.0, 0.2)).normalized() * wide * 0.5; var m := foot + a * 0.45 + Vector3(0, wide * 0.12, 0); full.append_array(_now * PackedVector3Array([foot, tip, m - e, m + e])); return      # (only measured)
	var still := alive and not _hangs
	if still: _hangs = true; _hung = Vector3(root, 0.10, -0.42)
	var along := tip - foot; var side := along.cross(Vector3(0.3, 1.0, 0.2)).normalized() * wide * 0.5; var mid := foot + along * 0.45 + Vector3(0, wide * 0.12, 0)
	quad(foot, mid + side, tip, mid - side, finish); quad(foot, mid - side, tip, mid + side, finish)
	if still: _hangs = false


## What follows is a stem: rooted at the bottom, and giving more the higher it goes. Call unhang() after.
func grow(more := 0.42) -> void:
	_hangs = true; _hung = Vector3(root, 0.0, -more)


## Whatever's been drawn since [was] and would go through a post goes round it.
func wrap(was: Dictionary) -> void:
	var posts := taken.filter(func(t): return t[1] == "post")
	for f in _v.keys() + [""]:                                             # ("": what's only been measured)
		var v: PackedVector3Array = _v[f] if f != "" else full; var changed := false
		for i in range(was.f.get(f, 0) if f != "" else was.full, v.size()):
			for t in posts:
				var b: AABB = t[0]
				if not b.has_point(v[i]): continue
				var mid := b.get_center(); var out := Vector2(v[i].x - mid.x, v[i].z - mid.z); var r := b.size.x * 0.5
				if out.length() < r: out = (out.normalized() if out.length() > 0.001 else Vector2(0, 1)) * (r + 0.01); v[i] = Vector3(mid.x + out.x, v[i].y, mid.z + out.y); changed = true
		if changed and f == "": full = v
		elif changed: _v[f] = v


## What throws its shadow on a phone: whatever's solid, and the roofs. Walls and slabs do; nobody can tell from the shadow, and it's a tenth of the work. (casts_ gives it back as triangles.)
var casts := []; var casting := true
func casts_() -> PackedVector3Array:
	var out := PackedVector3Array(); var put := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: out.append_array(PackedVector3Array([a, c, b, a, d, c]))
	for q in casts:
		var z: Vector3 = q[1] * 0.5; var m := Vector3.ZERO
		if minf(z.x, z.z) < 0.065 and z.y < 0.6: m.y = z.y - 0.05; z.y = 0.05                                             # (a railing: just what your hand's on)
		var at: Transform3D = q[0]; var c := []; for k in 8: c.append(at * (m + Vector3(z.x if k & 1 else -z.x, z.y if k & 2 else -z.y, z.z if k & 4 else -z.z)))
		put.call(c[4], c[5], c[7], c[6]); put.call(c[1], c[0], c[2], c[3]); put.call(c[5], c[1], c[3], c[7]); put.call(c[0], c[4], c[6], c[2]); put.call(c[6], c[7], c[3], c[2])
	for q in slopes:
		var on: Callable = q[4]; var us := [0.0, 0.16, 0.5, 0.84, 1.0]
		for j in 2: for i in 4: put.call(on.call(us[i], j * 0.5), on.call(us[i + 1], j * 0.5), on.call(us[i + 1], (j + 1) * 0.5), on.call(us[i], (j + 1) * 0.5))
	return out


## What nobody can see through, as triangles: walls with their windows shut, floors, roofs. Whatever's behind it needn't be drawn (building_maker.gd, _hides). So only what's solid right
## to its edges, and never a door: a thing that ought to be seen and isn't is far worse than one that's drawn for nothing.
## No cracks: one you could look through between two panels and it all counts for nothing. [past] is how far a panel goes on into the posts beside it and the beam over it.
var blocks := PackedVector3Array(); var past := Vector2(-0.02, -0.02)
func block(size: Vector3, mid: Vector3) -> void:                              # a panel standing across z
	if low: return
	var x := Vector3(size.x * 0.5 + past.x, 0, 0); var y := Vector3(0, size.y * 0.5 + past.y, 0); blocks.append_array(_now * PackedVector3Array([mid - x - y, mid + x - y, mid + x + y, mid - x - y, mid + x + y, mid - x + y]))
func block_foot(size: Vector3, foot: Vector3) -> void:                        # the four sides of what a house stands on
	if low: return
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k); var wide := size.x if k % 2 == 0 else size.z; var out := size.z if k % 2 == 0 else size.x; var c := foot + turn * Vector3(0, 0, out * 0.5); var x := turn * Vector3(wide * 0.5, 0, 0); var y := Vector3(0, size.y, 0)
		blocks.append_array(_now * PackedVector3Array([c - x, c + x, c + x + y, c - x, c + x + y, c - x + y]))
func block_roofs() -> void:
	for q in slopes:
		var on: Callable = q[4]; var us := [0.0, 0.5, 1.0]; var ts := [0.12, 0.55, 0.97]
		for i in 2:
			for j in 2:
				var c := []; for e in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]: c.append((on.call(us[e[0]], ts[e[1]]) as Vector3) - Vector3(0, 0.24, 0))      # (it hangs: straight from here to there runs a little over it)
				blocks.append_array(PackedVector3Array([c[0], c[1], c[2], c[0], c[2], c[3]]))


## You can't walk through here. [until]: the loose thing that has to be gone before you can.
func solid(size: Vector3, mid: Vector3, until := 0) -> void:
	if casting: casts.append([_now * Transform3D(Basis.IDENTITY, mid), size])
	solids.append([_now * Transform3D(Basis.IDENTITY, mid), size] if until == 0 else [_now * Transform3D(Basis.IDENTITY, mid), size, until])


## A pane in a window, seen from both sides: it cracks from wherever it's hit, then goes, all but what's stuck in the
## frame. (UV says how far across and up it is, -1 to 1; + 4 if it's a round one.) Its number, or 0.
func pane(size: Vector2, mid: Vector3, finish: String, round_ := false) -> int:
	if low:
		box(Vector3(size.x, size.y, 0.02), mid, "paper" if finish == "glass" else finish)
		return 0
	loosen("glass"); var its := _id; another()
	var o := Vector2(4, 4) if round_ else Vector2.ZERO; var x := Vector3(size.x * 0.5, 0, 0); var y := Vector3(0, size.y * 0.5, 0)
	var out := open
	for side in [1.0, -1.0]:
		if finish == "glass": open = side > 0.0                              # (its front's the outside: it looks different from in there)
		quad(mid - x * side - y, mid + x * side - y, mid + x * side + y, mid - x * side + y, finish)
		var uv: PackedVector2Array = _uv[finish]; var v: PackedVector3Array = _v[finish]; var back := (_now * Transform3D(Basis.IDENTITY, mid)).affine_inverse()
		for i in range(v.size() - 6, v.size()):
			var q := back * v[i]; uv[i] = Vector2(signf(q.x), signf(q.y)) + o
		_uv[finish] = uv
	open = out; fixed()
	return its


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


## What follows hangs from [top] and swings in the wind and when somebody barges past: [give] at the top, and [more] for
## every metre below it. Call unhang() after.
func hang(top: float, give: float, more := 0.5) -> void:
	_hangs = true; _hung = Vector3((_now * Vector3(0, top, 0)).y, give, more)


## How far above where we're drawing the roof is, to hang something from it: 0 if there's none within [most] metres.
var slopes := []                     # every slope of roof so far: [a, b, c, d, a way back to flat] (building_maker.gd, _slope)
func over(most := 1.5) -> float:
	var here := _now.origin; var best := most + 1.0
	for q in slopes:
		var a: Vector3 = q[0]; var b: Vector3 = q[1]; var c: Vector3 = q[2]; var d: Vector3 = q[3]
		var along := b - a; var wide := along.length(); along /= wide; var up := along.cross(Vector3.UP) * -1.0; var from := here - a; from.y = 0.0
		var long := absf((d - a).dot(up)); var t := from.dot(up) / maxf(long, 0.01)
		if t < 0.0 or t > 1.0: continue
		var left := (d - a).dot(along) * t; var right := lerpf(wide, (c - a).dot(along), t); var x := from.dot(along)
		if x < left or x > right: continue
		var y: float = q[4].call(clampf((x - left) / maxf(right - left, 0.01), 0.0, 1.0), t).y - here.y - thick()
		if y > 0.0: best = minf(best, y)
	return best if best <= most else 0.0


## How thick the roof is, and whether it's proper round tiles in rows.
func thick() -> float: return 0.34 if roofing == "thatch" else 0.13
func tiled() -> bool: return not roofing in ["thatch", "slate", "iron"]


## What follows is soft (a mattress, hay, a heap of cushions): from [top] down to [foot] it sinks under whoever's on it, and
## wobbles when they jump. Call firm() after. Then springy() says how it throws them back.
func soft(foot: float, top: float) -> void: _gives = Vector2((_now * Vector3(0, foot, 0)).y, (_now * Vector3(0, top, 0)).y)
func firm() -> void: _gives = Vector2.ZERO


## Land here and you go up again: [how] of the speed you came down with (hay .55, a good mattress .85). [kind] of bits fly up ("" none).
func springy(size: Vector3, mid: Vector3, how: float, kind := "", tint := Color.WHITE) -> void:
	springs.append([_now * Transform3D(Basis.IDENTITY, mid), size * 0.5, how, kind, tint])


func unhang() -> void:
	_hangs = false


## What follows can come off in one go: [kind] is what it's made of ("glass", "clay", "wood", "lantern", "cloth", "leaf"),
## which decides how hard it is to break and what the bits look like. Finish with fixed().
func loosen(kind: String, about := {}) -> void:
	_nest += 1
	if low or _nest > 1 or loose.size() >= MOST:                       # (part of something bigger that comes off whole)
		return
	_id = loose.size() + 1; _was = {"kind": kind, "about": about}
	for f in _v: _was[f] = _v[f].size()


func fixed() -> void:
	_nest -= 1
	if _id == 0 or _nest > 0:
		return
	var box := AABB(); var first := true; var most := 0; var finish := "wood"
	for f in _v:
		var v: PackedVector3Array = _v[f]; var from: int = _was.get(f, 0)
		for i in range(from, v.size()):
			if first: box = AABB(v[i], Vector3.ZERO); first = false
			else: box = box.expand(v[i])
		if v.size() - from > most and not f in ["snow", "ice"]: most = v.size() - from; finish = f
	loose.append({"id": _id, "kind": _was.kind, "box": box, "finish": finish, "out": _now.basis.z.normalized()})
	loose[-1].merge(_was.about); _id = 0


## A patch of snow (or anything else that slides) with an id of its own, for sheet()'s [ids].
func patch(about: Dictionary) -> int:
	if low or loose.size() >= MOST:
		return 0
	about["id"] = loose.size() + 1; loose.append(about)
	return about.id


## What's been drawn since [was] (begin()) is a door leaf: hinged at the origin of where it was drawn, [wide] along +x, and
## hanging at [rest] radians. It's taken out of the building and hung as a thing of its own (swing_door.gd).
var doors := []

func door(was: Dictionary, wide: float, high: float, rest: float) -> void:
	var leaf = get_script().new(); var back := _now.affine_inverse(); var turn := back.basis.orthonormalized(); leaf._own = _own
	for f in _v:
		var n: int = was.f.get(f, 0)
		if _v[f].size() == n: continue
		var pick := func(from): return from[f].slice(n)
		var v: PackedVector3Array = pick.call(_v); var m: PackedVector3Array = pick.call(_n)
		for i in v.size(): v[i] = back * v[i]; m[i] = turn * m[i]
		leaf._v[f] = v; leaf._n[f] = m; leaf._uv[f] = pick.call(_uv); leaf._more[f] = pick.call(_more); leaf._dice[f] = pick.call(_dice)
	undo(was); doors.append({"leaf": leaf, "at": _now, "size": Vector2(wide, high), "rest": rest})


## Trying things for size. begin() before drawing something; reach(that) is the box it really fills (in the building's own
## space, whatever drew it); undo(that) takes it all back.
func begin() -> Dictionary:
	var was := {"solids": solids.size(), "ramps": ramps.size(), "hulls": hulls.size(), "lamps": lamps.size(), "loose": loose.size(), "sockets": sockets.duplicate(), "f": {}, "d": _d, "full": full.size(), "casts": casts.size(), "blocks": blocks.size()}
	for f in _v: was.f[f] = _v[f].size()
	return was


func reach(was: Dictionary, seen_from := Transform3D.IDENTITY) -> AABB:
	var by := seen_from.affine_inverse(); var box := AABB(); var first := true; var all := []
	if _measured(): all.append([full, was.full])
	else: for f in _v: all.append([_v[f], was.f.get(f, 0)])
	for part in all:
		var v: PackedVector3Array = part[0]
		for i in range(part[1], v.size()):
			var q := by * v[i]
			if first: box = AABB(q, Vector3.ZERO); first = false
			else: box = box.expand(q)
	return box


func undo(was: Dictionary) -> void:
	for f in _v:
		var n: int = was.f.get(f, 0)
		if _v[f].size() == n: continue
		for all in [_v, _n, _uv, _more, _dice]:
			var a = all[f]; a.resize(n); all[f] = a
	full.resize(was.full); casts.resize(was.casts); blocks.resize(was.blocks); solids.resize(was.solids); ramps.resize(was.ramps); hulls.resize(was.hulls); lamps.resize(was.lamps); loose.resize(was.loose); sockets = was.sockets; _d = was.d


## Space that's spoken for: [box, what for]. ("post", "way" to walk through, "wall", or whatever stands there.)
var taken: Array = []
var later: Array = []                 # what goes on the window sills (pieces.gd sills())
var chosen: Array = []               # which spot each thing ended up in (the far-off version puts them in the same ones)
var _next := 0
var _next_in := 0


func take(box: AABB, what: String) -> void:
	taken.append([_now * box, what])


## Is there anything there already, apart from [but]? "" if not.
func meets(box: AABB, but: Array = [], slack := 0.05) -> String:
	for t in taken:
		if t[1] in but: continue
		var over: Vector3 = box.intersection(t[0]).size if box.intersects(t[0]) else Vector3.ZERO
		if over.x > slack and over.y > slack and over.z > slack: return t[1]
	return ""


func socket(name: String, place: Vector3) -> void:
	var at: Vector3 = _now * place
	if name == "door" and sockets.has(name) and sockets[name].y < at.y - 1.5: return      # (the way in is the one downstairs, not a balcony's)
	sockets[name] = at


func lamp(place: Vector3) -> void:
	lamps.append(_now * place)


## Everything drawn so far has seen better days: above the height [from] it leans over ([way]: metres across and along for each metre up), and the ridge of the
## roof sags by [sag] in the middle ([half]: from the middle to its ends; it starts at the [eaves]). Below [from] nothing moves, so doors shut and stairs meet
## their floors. Walls, windows, lamps and what you bump into all go along. Floors stay level. (building_maker.gd, "tipsy")
func lean(way: Vector2, from: float, sag: float, half: float, eaves: float) -> void:
	var to := func(q: Vector3) -> Vector3:
		if q.y <= from: return q
		var up := q.y - from; up = up * up / (up + 0.5); var mid := clampf(1.0 - q.x * q.x / (half * half), 0.0, 1.0)      # (it starts gently)
		return Vector3(q.x + way.x * up, q.y - sag * mid * smoothstep(eaves, eaves + 1.8, q.y), q.z + way.y * up)
	for f in _v:
		var v: PackedVector3Array = _v[f]; var n: PackedVector3Array = _n[f]
		for i in v.size():
			if v[i].y <= from: continue
			v[i] = to.call(v[i]); var m := n[i]; n[i] = Vector3(m.x, m.y - way.x * m.x - way.y * m.z, m.z).normalized()
		_v[f] = v; _n[f] = n
	var tilt := Basis(Vector3(way.y, 0, -way.x).normalized(), Vector2(way.x, way.y).length()) if way != Vector2.ZERO else Basis.IDENTITY
	var move := func(t: Transform3D, upright: bool) -> Transform3D:
		if t.origin.y <= from: return t
		return Transform3D((tilt * t.basis) if upright else t.basis, to.call(t.origin))
	for all in [solids, ramps, casts]:
		for q in all: q[0] = move.call(q[0], q[1].y > 1.0 and all != ramps)
	for i in blocks.size(): blocks[i] = to.call(blocks[i])
	for q in springs: q[0] = move.call(q[0], false)
	for q in hulls:
		var back: Transform3D = q[0].affine_inverse(); var c: PackedVector3Array = q[1]; for i in c.size(): c[i] = back * (to.call(q[0] * c[i]) as Vector3)
		q[1] = c
	for q in doors: q.at = move.call(q.at, true)
	for q in levels: q.at = move.call(q.at, false)
	for i in lamps.size(): if lamps[i] is Vector3: lamps[i] = to.call(lamps[i])
	for i in ties.size(): ties[i] = to.call(ties[i])
	for i in route.size(): route[i] = to.call(route[i])
	for k in sockets: if sockets[k] is Vector3: sockets[k] = to.call(sockets[k])
	for q in loose:
		if q.has("box"): q.box = AABB(to.call(q.box.get_center()) - q.box.size * 0.5, q.box.size)
		for k in ["at", "eave"]: if q.get(k) is Vector3: q[k] = to.call(q[k])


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
		var coded: bool = mat == surface or (mat != null and mat.has_meta("coded"))          # (it wants to be told what each bit is)
		for f: String in together[mat]:
			v.append_array(_v[f]); n.append_array(_n[f]); uv.append_array(_uv[f])
			if coded:
				var tint: Color = finishes[f] if finishes.get(f) is Color else mat.get_meta("tints", {}).get(f, Color.WHITE); var kind := Vector2(kinds.get(f, 13), 0)
				var from: PackedVector2Array = _more[f]; var dice: PackedFloat32Array = _dice[f]
				for i in from.size():
					uv2.append(from[i] + kind); tint.a = dice[i]; c.append(tint)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_TEX_UV] = uv
		if coded:
			arrays[Mesh.ARRAY_COLOR] = c; arrays[Mesh.ARRAY_TEX_UV2] = uv2
		var st := SurfaceTool.new()
		st.create_from_arrays(arrays)
		st.index()                                                            # (share corners: a third of the memory)
		st.commit(out)
		if mat:
			out.surface_set_material(out.get_surface_count() - 1, mat)
		out.surface_set_name(out.get_surface_count() - 1, "+".join(together[mat]).left(60))
	return out
