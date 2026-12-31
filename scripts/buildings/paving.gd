extends RefCounted
## Real paving: every slab is a stone of its own, a little out of level, worn, with gaps where the grass comes through. For streets and squares in towns.
##
##   const PAVING := preload("res://scripts/buildings/paving.gd")
##   PAVING.street(parent, [Vector2(0, 0), Vector2(20, 2), ...], 6.0, ground)          along a line of points; ground is func(x, z) -> height
##   PAVING.walk(parent, points, 2.5, 4.1, ground, {"gaps": [[12, 16]]})                a sidewalk beside a street: from 2.5 to 4.1 m to the right of that line (minus: to the left), a step up
##   PAVING.square(parent, PackedVector2Array(corners), ground, {"stones": "comb"})    a yard, any shape: "comb" (six-sided, like a honeycomb) or "slabs"
##
## What an order can say:   size 1.1 (metres, about, for one stone)      gap 0.05      kerb true (a line of long stones along the edges)      missing 0.015 (how many have gone)
##   place "valley"      seed 1      colours {"flag": Color, "quoin": Color}      amber 0.0 (how many of them are honey-coloured)      ring Vector2, rings [3.2, ...] (a pattern round a spot)
## It lies on the ground that's there: nothing to bump into, and nothing to trip over. Except a sidewalk: that stands "up" 0.15 m over the street, and it's solid.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const TALL := 0.045                               # how far the stones stand out of the ground
const CHUNK := 14.0                               # metres to a piece, so what's out of sight isn't drawn


## Along a line: rows across it, each broken in a different place.
static func street(parent: Node, points: Array, wide: float, ground: Callable, o := {}) -> Node3D:
	var line := bend(points); var root := Node3D.new(); root.name = o.get("name", "Street"); parent.add_child(root); var long := 0.0; var run := PackedFloat32Array([0.0]); for i in line.size() - 1: long += line[i].distance_to(line[i + 1]); run.append(long)
	var bits := maxi(1, roundi(long / CHUNK)); var r := RandomNumberGenerator.new(); r.seed = int(o.get("seed", 1)) * 31 + 7; var size: float = o.get("size", 1.1); var stones := []; for k in bits: stones.append([])
	var at := func(d: float, off: float) -> Vector2:
		var i := clampi(run.bsearch(clampf(d, 0.0, long)) - 1, 0, line.size() - 2); var u := (clampf(d, 0.0, long) - run[i]) / maxf(run[i + 1] - run[i], 0.0001); var a := (line[i + 1] - line[maxi(i - 1, 0)] if u < 0.5 else line[mini(i + 2, line.size() - 1)] - line[i]).normalized(); return line[i].lerp(line[i + 1], u) + a.orthogonal() * -off
	var kerb: float = 0.34 if o.get("kerb", true) else 0.0; var half := wide * 0.5; var d := 0.0
	while d < long - 0.2:
		var step := minf(size * r.randf_range(0.62, 1.0), long - d); if long - d - step < size * 0.4: step = long - d
		var x := -half + kerb; var into: Array = stones[mini(int(d / long * bits), bits - 1)]; var first := true
		while x < half - kerb - 0.05:
			var w: float = size * r.randf_range(0.7, 1.5) * (r.randf_range(0.4, 0.9) if first else 1.0); first = false; if half - kerb - x - w < size * 0.45: w = half - kerb - x
			into.append([PackedVector2Array([at.call(d, x), at.call(d, x + w), at.call(d + step, x + w), at.call(d + step, x)]), "flag" if r.randf() > 0.2 else "quoin", smoothstep(half, 0.0, absf(x + w * 0.5))]); x += w
		d += step
	if kerb > 0.0:
		for e in [-1.0, 1.0]:
			var k := 0.0
			while k < long - 0.1:
				var w := minf(r.randf_range(1.1, 1.9), long - k); if long - k - w < 0.6: w = long - k
				var q := PackedVector2Array([at.call(k, e * half), at.call(k, e * (half - kerb)), at.call(k + w, e * (half - kerb)), at.call(k + w, e * half)]); if e > 0.0: q.reverse()
				stones[mini(int(k / long * bits), bits - 1)].append([q, "kerb", 0.0]); k += w
	for k in bits: if stones[k].size(): _lay(root, stones[k], ground, o, k)
	return root


## Same curved centre and edge offsets as street(), for explicitly owned
## junctions. No second set of near-coplanar stones laid over this footprint.
static func street_outline(points:Array,wide:float)->PackedVector2Array:
	var line:=bend(points);var left:=PackedVector2Array();var right:=PackedVector2Array()
	for i in line.size():
		var forward:Vector2=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var across:=forward.orthogonal()*wide*.5
		left.append(line[i]+across);right.append(line[i]-across)
	right.reverse();left.append_array(right)
	return left

static func _exclusive_parts(shape:PackedVector2Array,cuts:Array)->Array:
	var parts:Array=[shape]
	for cut:PackedVector2Array in cuts:
		var rest:Array=[]
		for part:PackedVector2Array in parts:
			for keep:PackedVector2Array in Geometry2D.clip_polygons(part,cut):
				if keep.size()<3 or _area(keep)<.002:continue
				if Geometry2D.is_polygon_clockwise(keep):keep.reverse()
				# Clipped shapes can be concave; the existing slab top uses a fan.
				for convex:PackedVector2Array in Geometry2D.decompose_polygon_in_convex(keep):
					if convex.size()>=3 and _area(convex)>=.002:rest.append(convex)
		parts=rest
		if parts.is_empty():break
	return parts


## Beside a street: long stones on edge along the gutter, slabs behind them. [inner] and [outer] are metres off the line, both to its right, or both less than nothing and to its left.
## "gaps": [[from, to], ...] metres along, where another street comes in.
static func walk(parent: Node, points: Array, inner: float, outer: float, ground: Callable, o := {}) -> Node3D:
	var line := bend(points); var root := Node3D.new(); root.name = o.get("name", "Sidewalk"); parent.add_child(root); var run := PackedFloat32Array([0.0]); for i in line.size() - 1: run.append(run[-1] + line[i].distance_to(line[i + 1]))
	var long := run[-1]; var up: float = o.get("up", 0.15); var r := RandomNumberGenerator.new(); r.seed = int(o.get("seed", 1)) * 37 + int(outer * 10.0); var size: float = o.get("size", 0.95); var side := signf(outer); var deep := absf(outer - inner); var stops: Array = o.get("gaps", []).duplicate(); stops.sort_custom(func(a, b): return a[0] < b[0]); stops.append([long, long])
	var at := func(d: float, off: float) -> Vector2:                             # ([off] metres from the gutter)
		var i := clampi(run.bsearch(clampf(d, 0.0, long)) - 1, 0, line.size() - 2); var u := (clampf(d, 0.0, long) - run[i]) / maxf(run[i + 1] - run[i], 0.0001); var a := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().lerp((line[mini(i + 2, line.size() - 1)] - line[i]).normalized(), u).normalized()
		return line[i].lerp(line[i + 1], u) + Vector2(-a.y, a.x) * (inner + side * off)
	var higher := func(x: float, z: float) -> float: return float(ground.call(x, z)) + up
	var from := 0.0; var k := 0
	for g in stops:
		var to: float = minf(g[0], long)
		if to - from > 1.2:
			var bits := maxi(1, roundi((to - from) / CHUNK))
			for b in bits:
				var d0 := lerpf(from, to, float(b) / bits); var d1 := lerpf(from, to, float(b + 1) / bits); var stones := []; var hard := []; var d := d0
				while d < d1 - 0.1:                                               # the kerb
					var w := minf(r.randf_range(1.0, 1.7), d1 - d); if d1 - d - w < 0.5: w = d1 - d
					stones.append([PackedVector2Array([at.call(d, 0.0), at.call(d + w, 0.0), at.call(d + w, 0.26), at.call(d, 0.26)]), "edge", 0.0]); hard.append([at.call(d, 0.0), at.call(d + w, 0.0), at.call(d + w, deep), at.call(d, deep)]); d += w
				d = d0
				while d < d1 - 0.1:
					var w := minf(size * r.randf_range(0.7, 1.2), d1 - d); if d1 - d - w < size * 0.4: w = d1 - d
					var x := 0.26
					while x < deep - 0.05:
						var e := size * r.randf_range(0.6, 1.0); if deep - x - e < size * 0.4: e = deep - x
						stones.append([PackedVector2Array([at.call(d, x), at.call(d + w, x), at.call(d + w, x + e), at.call(d, x + e)]), "flag" if r.randf() > 0.25 else "quoin", 0.0]); x += e
					d += w
				k += 1; _lay(root, stones, higher, o.merged({"foot": up + 0.05, "hard": hard, "missing": o.get("missing", 0.0)}, true), k)
		from = maxf(from, g[1])
	return root


## A yard of any shape.
static func square(parent: Node, shape: PackedVector2Array, ground: Callable, o := {}) -> Node3D:
	var root := Node3D.new(); root.name = o.get("name", "Square"); parent.add_child(root); var box := Rect2(shape[0], Vector2.ZERO); for p in shape: box = box.expand(p)
	var r := RandomNumberGenerator.new(); r.seed = int(o.get("seed", 1)) * 31 + 7; var size: float = o.get("size", 1.1); var turn: float = o.get("turn", 0.0); var mid := box.get_center(); var stones := {}; var amber: float = o.get("amber", 0.0); var kerb: float = 0.42 if o.get("kerb", true) else 0.0; var inner := shape
	if kerb > 0.0: var in_ := Geometry2D.offset_polygon(shape, -kerb); if in_.size() == 1: inner = in_[0]
	var far := box.size.length() * 0.5 + size; var cells := []
	if o.get("stones", "slabs") == "comb":
		var a := size * 0.62; var dx := a * 1.5; var dy := a * sqrt(3.0)
		for i in range(-ceili(far / dx), ceili(far / dx) + 1): for j in range(-ceili(far / dy), ceili(far / dy) + 1):
			var c := Vector2(i * dx, (j + (0.5 if posmod(i, 2) else 0.0)) * dy); var hex := PackedVector2Array(); for k in 6: hex.append(mid + (c + Vector2.from_angle(TAU * k / 6.0) * a).rotated(turn))
			cells.append(hex)
	else:
		var y := -far
		while y < far:
			var h: float = size * r.randf_range(0.75, 1.1); var x := -far - r.randf() * size
			while x < far: var w: float = size * r.randf_range(0.75, 1.5); cells.append(PackedVector2Array([mid + Vector2(x, y).rotated(turn), mid + Vector2(x + w, y).rotated(turn), mid + Vector2(x + w, y + h).rotated(turn), mid + Vector2(x, y + h).rotated(turn)])); x += w
			y += h
	var rings: Array = o.get("rings", []); var hub: Vector2 = o.get("ring", mid)
	for cell: PackedVector2Array in cells:
		for part: PackedVector2Array in Geometry2D.intersect_polygons(cell, inner):
			if part.size() < 3 or _area(part) < size * size * 0.06: continue
			var c := Vector2.ZERO; for p in part: c += p / part.size()
			var paint := "flag" if r.randf() > 0.22 else "quoin"; if rings.any(func(q): return absf(c.distance_to(hub) - q) < size * 0.5) or r.randf() < amber: paint = "amber"
			var key := Vector2i((c / CHUNK).floor()); if not stones.has(key): stones[key] = []
			stones[key].append([part, paint, 0.6])
	# Keep the original seed for the square's unaffected slabs even if
	# the opt-in kerb corner polygons are mitred.
	var key_stones:Dictionary=stones.duplicate(true) if o.get("exclusive_kerb",false) else {}
	if kerb > 0.0:
		var n := shape.size(); var inside := Geometry2D.offset_polygon(shape, -kerb * 0.96); var lap: PackedVector2Array = inside[0] if inside.size() else shape
		for i in n:
			var a := shape[i]; var b := shape[(i + 1) % n]; var parts := maxi(1, roundi(a.distance_to(b) / 1.6)); var way := (b - a).normalized(); var in_way := way.orthogonal(); if not Geometry2D.is_point_in_polygon((a + b) * 0.5 + in_way * 0.05, shape): in_way = -in_way
			for k in parts:
				var p := a.lerp(b, float(k) / parts); var q := a.lerp(b, float(k + 1) / parts); var one := PackedVector2Array([p, q, q + in_way * kerb, p + in_way * kerb])
				var original:=one.duplicate()
				if o.get("exclusive_kerb",false) and lap.size()==shape.size():
					# At a corner the two edge strips share the same mitred line.
					var ia:=a;var ib:=b;var da:=INF;var db:=INF
					for v in lap:
						if v.distance_squared_to(a)<da:da=v.distance_squared_to(a);ia=v
						if v.distance_squared_to(b)<db:db=v.distance_squared_to(b);ib=v
					one[2]=ia.lerp(ib,float(k+1)/parts);one[3]=ia.lerp(ib,float(k)/parts)
				var key := Vector2i(((p + q) * 0.5 / CHUNK).floor()); if not stones.has(key): stones[key] = []
				for bit in Geometry2D.intersect_polygons(one, shape): stones[key].append([bit, "kerb", 0.0])
				if o.get("exclusive_kerb",false):
					if not key_stones.has(key):key_stones[key]=[]
					for bit in Geometry2D.intersect_polygons(original,shape):key_stones[key].append([bit,"kerb",0.0])
	var m := 0
	for key in stones:
		m+=1
		_lay(root,stones[key],ground,o.merged({"paving_key_stones":key_stones[key]},true) if key_stones.has(key) else o,m)
	return root


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size(): a += p[i].cross(p[(i + 1) % p.size()])
	return absf(a) * 0.5


## Evenly along the points, rounding them off.
static func bend(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array(); var n := points.size()
	for i in n - 1:
		var a: Vector2 = points[maxi(i - 1, 0)]; var b: Vector2 = points[i]; var c: Vector2 = points[i + 1]; var d: Vector2 = points[mini(i + 2, n - 1)]; var parts := maxi(1, int(b.distance_to(c) / 0.8))
		for k in parts: out.append(b.cubic_interpolate(c, a, d, float(k) / parts))
	out.append(points[-1]); return out


static func _lay(root: Node3D, stones: Array, ground: Callable, o: Dictionary, k: int) -> void:
	var mid := Vector2.ZERO; for q in stones: mid += (q[0][0] as Vector2) / stones.size()
	mid = mid.snapped(Vector2.ONE * 0.5); var high := float(ground.call(mid.x, mid.y)); var colours: Dictionary = {"flag": Color("8f918c"), "quoin": Color("a09c90"), "amber": Color("b07a34")}; colours.merge(o.get("colours", {}), true)
	var order := {"style": "house", "place": o.get("place", "valley"), "seed": int(o.get("seed", 1)) * 20 + k, "colours": colours, "age": o.get("age", 0.5)}
	var node := MAKER.own("paving %d" % hash([o.get("paving_key_stones",stones), o.get("gap", 0.05), o.get("up", 0.0)]), order, _draw.bind(stones, mid, high, ground, o), 110.0); node.name = "Stones%d" % k; node.position = Vector3(mid.x, high, mid.y); root.add_child(node)
	for c in node.get_children(): if c is MeshInstance3D: c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _draw(s, r: RandomNumberGenerator, _look, p, stones: Array, mid: Vector2, high: float, ground: Callable, o: Dictionary) -> void:
	var gap: float = o.get("gap", 0.05); var gone: float = o.get("missing", 0.015); s.floor_y = -9.0; s.storey = 30.0
	for q in o.get("hard", []):                                                  # (what you walk on, if it isn't the ground)
		var lump := PackedVector3Array(); for v: Vector2 in q: var y := float(ground.call(v.x, v.y)) - high; lump.append(Vector3(v.x - mid.x, y + TALL, v.y - mid.y)); lump.append(Vector3(v.x - mid.x, y - 0.5, v.y - mid.y))
		s.hull(lump)
	for q in stones:
		var kerb: bool = q[1] == "kerb"; if not kerb and r.randf() < gone: continue
		var shape: PackedVector2Array = q[0]; if Geometry2D.is_polygon_clockwise(shape): shape = shape.duplicate(); shape.reverse()
		var c := Vector2.ZERO; for v in shape: c += v / shape.size()
		var y := float(ground.call(c.x, c.y)) - high; var lift: float = TALL + r.randf_range(-0.014, 0.014) + (0.07 if kerb else 0.0) - 0.012 * q[2]; var tip := Vector2(r.randf_range(-0.011, 0.011), r.randf_range(-0.011, 0.011))
		var parts:Array=[shape]
		var cuts:Array=o.get("exclusive_to",[])
		if not cuts.is_empty() and cuts.any(func(cut):return not Geometry2D.intersect_polygons(shape,cut).is_empty()):
			parts=_exclusive_parts(shape,cuts)
		for part:PackedVector2Array in parts:
			shape=part
			if Geometry2D.is_polygon_clockwise(shape):shape=shape.duplicate();shape.reverse()
			var top := PackedVector3Array(); var foot := PackedVector3Array(); var n := shape.size()
			for i in n:
				var a := shape[(i + n - 1) % n]; var b := shape[i]; var e := shape[(i + 1) % n]; var u := (b - a).normalized(); var v := (e - b).normalized(); var turn := maxf(0.25, absf(u.cross(v))); var w := b + (v - u) * (gap * 0.5) / turn; var h := float(ground.call(b.x, b.y)) - high
				w -= Vector2(mid.x, mid.y); var top_y := lerpf(y, h, 0.8) + lift + tip.dot(b - c); if o.has("visual_clearance"):top_y=maxf(top_y,h+float(o.get("far_visual_clearance",o.visual_clearance) if s.low else o.visual_clearance))
				top.append(Vector3(w.x, top_y, w.y)); foot.append(Vector3(w.x, h - o.get("foot", 0.03), w.y))
			var paint: String = {"kerb": "quoin", "edge": "quoin", "amber": "amber"}.get(q[1], q[1]); var pts := PackedVector3Array(); var nor := PackedVector3Array(); var uv := PackedVector2Array(); var hub := Vector3.ZERO; for t in top: hub += t / n
			var face := (top[2] - top[0]).cross(top[1] - top[0]).normalized(); if face.y < 0.0: face = -face
			var inner := PackedVector3Array(); for t in top: inner.append(t + (hub - t) * minf(0.4, 0.075 / maxf(t.distance_to(hub), 0.1)))
			var put := func(a: Vector3, b: Vector3, e: Vector3, na: Vector3, nb: Vector3, ne: Vector3, ua: Vector2, ub: Vector2, ue: Vector2) -> void: pts.append_array([a, b, e]); nor.append_array([na, nb, ne]); uv.append_array([ua, ub, ue])
			var up := Vector2(1.0, 1.0); var rim := Vector2(0.0, 0.92); var deep := Vector2(0.4, 0.30); var sit := Vector3.DOWN * 0.014
			for i in range(1, n - 1): put.call(inner[0], inner[i], inner[i + 1], face, face, face, up, up, up)
			for i in n:
				var j := (i + 1) % n; var out := (top[i] + top[j]) * 0.5 - hub; out.y = 0.0; out = out.normalized(); var soft := (face + out * 0.7).normalized()
				if s.low: put.call(inner[i], top[i], top[j], face, face, face, up, rim, rim); put.call(inner[i], top[j], inner[j], face, face, face, up, rim, up); continue
				put.call(inner[i], top[i] + sit, top[j] + sit, face, soft, soft, up, rim, rim); put.call(inner[i], top[j] + sit, inner[j], face, soft, face, up, rim, up)
				put.call(top[i] + sit, foot[i], foot[j], out, out, out, rim, deep, deep); put.call(top[i] + sit, foot[j], top[j] + sit, out, out, out, rim, deep, rim)
			s.facets(pts, nor, uv, paint)
