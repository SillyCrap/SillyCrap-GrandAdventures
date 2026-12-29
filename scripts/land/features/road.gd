extends RefCounted
## Roads, tracks and stairs. A road cuts into the hill on one side and builds up on the other, and never gets steeper than you
## say. Give it two ends and it finds its own way up, with hairpins if it needs them. Over water it's a bridge; where the ground
## falls away it's a bridge; through a ridge that's too deep to cut, a tunnel.
##
##   {"add": "road", "through": [Vector2(-80, 60), Vector2(70, -50)]}
##       find true (look for a way; false goes straight through the points)   wide 5.0   steep 0.16 (a rise over a run)
##       kind "road" "track" "stairs"   most_cut 8.0   most_fill 5.0 (deeper than that: a tunnel, a bridge)
##       walls 1.0 (how steep it's cut into a hillside; 3.0 leaves a crack with sheer sides)
##       fills 1.0 (how steep the bank is on the side that drops away; along the top of a cliff 3.0 or so, or it runs out over everything below)
##       levels [[Vector2, height], ...]: how high it is at each of those points, if you'd rather say than leave it to the ground (scripts/world/pass_land.gd)
##       edge "rope" "lanterns" "stones" "" (along the side that drops away)   bridge "stone" "wood" "rope" (or it picks)

const PATH := preload("res://scripts/land/path.gd")
const CLEAR := 2.1                        # a bridge is at least this far over the water


static func road(land, f: Dictionary) -> void:
	var g = land.g; var points: Array = f.through; var kind: String = f.get("kind", "road"); var steep: float = f.get("steep", {"road": 0.16, "track": 0.24, "stairs": 0.62}[kind]); var wide: float = f.get("wide", {"road": 5.0, "track": 3.4, "stairs": 3.6}[kind]); var half := wide * 0.5; var way := points
	if f.get("find", true):
		var by := points.duplicate()
		while true:                                                             # (a stop it can only get to by doubling back is left out)
			way = [by[0]]
			for i in by.size() - 1: var leg := find(land, _flat(by[i]), _flat(by[i + 1]), steep, wide, f, way); way.append_array(leg.slice(1) if leg.size() > 1 else [by[i + 1]])
			var lost: Variant = _unloop(land, way, wide + 5.5, steep, by)
			if lost == null: break
			by.erase(lost); push_warning("Land: the road can't go by %s without doubling back, so it doesn't" % lost)
			for yard in land.flats: if yard.at.distance_to(_flat(lost)) < yard.reach: land.after_roads.append([yard, lost, minf(wide, 3.4)])
	var line = PATH.through(way, f.get("wander", 0.0), land.dice.randi())
	if line.at.size() < 3: push_warning("Land: a road needs two ends"); return
	line.even(14 if f.get("find", true) else 2); line.unfold(); line.spread(wide + 5.5); line.unfold(); var n: int = line.at.size(); var ground := PackedFloat32Array(); ground.resize(n); var over := PackedFloat32Array(); over.resize(n); over.fill(-INF)
	for i in n: ground[i] = g.height(line.at[i].x, line.at[i].y)
	for w in land.rivers + land.lakes:                                          # what it has to get over
		for i in n:
			var y := INF
			if w.has("line"):
				var q: Vector3 = w.line.near(line.at[i])
				if q.x < w.half[int(q.y)] + 0.8: y = w.line.level(q.y)
			elif line.at[i].distance_to(w.at) < w.radius and ground[i] < w.y: y = w.y
			if y < INF: over[i] = maxf(over[i], y + CLEAR)
	var fixed := {}
	for e in [[0, points[0]], [n - 1, points[-1]]]: if e[1] is Vector3: fixed[e[0]] = e[1].y
	for q in land.flats:                                                       # it comes in level to a yard that's already there
		for i in [0, n - 1]: if line.at[i].distance_to(q.at) < q.reach + 3.0: fixed[i] = q.y
	if f.has("ends"):                                                          # (unless it's told how high: null there is as high as the road it leaves from)
		for i in 2:
			var at_: int = [0, n - 1][i]
			if f.ends[i] != null: fixed[at_] = f.ends[i]; continue
			for r in land.roads: var on: Vector3 = r.line.near(line.at[at_]); if on.x < r.half + 1.0: fixed[at_] = r.line.level(on.y)
	var raw := ground.duplicate()
	if f.has("levels"):                                                        # (told all the way: straight from each of those to the next)
		var stops := []
		for q in f.levels:
			var i0 := 0
			for i in n: if line.at[i].distance_squared_to(q[0]) < line.at[i0].distance_squared_to(q[0]): i0 = i
			stops.append([i0, q[1]])
		for k in stops.size():
			fixed[stops[k][0]] = stops[k][1]
			if k > 0: for i in range(stops[k - 1][0], stops[k][0] + 1): raw[i] = lerpf(stops[k - 1][1], stops[k][1], (line.run[i] - line.run[stops[k - 1][0]]) / maxf(line.run[stops[k][0]] - line.run[stops[k - 1][0]], 0.01))
	for i in n: if over[i] > -INF: raw[i] = maxf(raw[i], over[i] + 0.2)
	for k in 5:
		line.grade(raw, steep, fixed); var fine := true
		for i in n: if over[i] > -INF and line.y[i] < over[i] - 0.05 and not fixed.has(i): raw[i] += (over[i] - line.y[i]) * 1.8; fine = false
		if fine: break
	# On the ground, over it or under it?
	var how := PackedByteArray(); how.resize(n); var cut_most: float = f.get("most_cut", 8.0); var fill_most: float = f.get("most_fill", 5.0)
	for i in n:
		if over[i] > -INF: how[i] = 1
		elif line.y[i] - ground[i] > fill_most: how[i] = 1
		elif ground[i] - line.y[i] > cut_most: how[i] = 2
	_tidy(how, line.run, 2, 9.0); _tidy(how, line.run, 1, 7.0, over); var spans := _spans(how); var reach := half + 26.0; line.ready(reach)
	var road_: PackedFloat32Array = g.layer("road"); var snow: PackedFloat32Array = g.layer("snow"); var green: PackedFloat32Array = g.layer("green"); var scree: PackedFloat32Array = g.layer("scree"); var kept: PackedFloat32Array = g.layer("kept"); var mud: PackedFloat32Array = g.layer("mud"); var wet: PackedFloat32Array = g.layer("wet"); var muddy: float = clampf(land.place.get("mud", 0.0) + 0.35 * land.place.get("wet", 0.0) + (0.25 if kind == "track" else 0.0), 0.0, 1.0)
	var walls: float = f.get("walls", 1.0); var fills: float = f.get("fills", 1.0)
	for k in land.within(line.at, reach):
		var p: Vector2 = g.spot(k); var q: Vector3 = line.near(p)
		if q.x == INF: continue
		var i := int(q.y)
		if how[i] != 0 and how[mini(i + 1, n - 1)] != 0:
			if how[i] == 1: g.h[k] = minf(g.h[k], line.level(q.y) - (0.9 if q.x < half + 1.0 else -INF))          # (nothing pokes up through a bridge)
			continue
		var y: float = line.level(q.y); var rough: float = land.noise.get_noise_2d(p.x * 3.0, p.y * 3.0); var t := q.x - half - 0.35; var off := q.x * q.z
		if q.x < half: road_[k] = maxf(road_[k], 1.0 - smoothstep(half - 0.9, half + 0.3, q.x + rough * 0.7))
		if t <= 0.0:                                                            # the way itself: a little higher in the middle, ruts if it's muddy
			g.h[k] = y + 0.07 * (1.0 - q.x / half) + rough * 0.05 - muddy * 0.13 * (exp(-pow((absf(off) - half * 0.42) * 2.2, 2.0)) + 0.3 * absf(rough)); kept[k] = 1.0; mud[k] = maxf(mud[k], muddy * (0.75 + 0.6 * rough)); green[k] = 0.0; continue
		var up := lerpf(1.5, 3.2, smoothstep(2.0, 7.0, g.h[k] - y)) * (0.85 + 0.5 * rough) * walls; var down := (0.85 + 0.35 * rough) * fills; var was: float = g.h[k]; var ditch := 0.22 * exp(-pow((t - 0.5) * 1.8, 2.0)) if was > y else 0.0
		g.h[k] = clampf(was, y - t * down, y + t * up - ditch) if wet[k] < 0.95 else minf(was, y + t * up)
		var moved := absf(g.h[k] - was); scree[k] = maxf(scree[k], smoothstep(0.3, 2.5, moved) * 0.8); kept[k] = maxf(kept[k], 1.0 - smoothstep(0.4, 1.6, t))
		mud[k] = maxf(mud[k], muddy * (1.0 - smoothstep(0.0, 1.8, t))); land.banks[k] = maxf(land.banks.get(k, 0.0), exp(-pow((t - 1.1) * 1.1, 2.0)))                  # (where the snow off the road gets pushed)
	var road := {"line": line, "half": half, "how": how, "spans": spans, "kind": kind, "order": f}; land.roads.append(road)
	for s in spans:
		var a := maxi(s[1] - 1, 0); var b := mini(s[2] + 1, n - 1)
		if s[0] == 1:                                                            # (snow blows in on the way onto a bridge: no bare road right up to the edge of it)
			for e in [a, b]:
				for k in land.within(PackedVector2Array([line.at[e]]), 4.6):
					var far: float = g.spot(k).distance_to(line.at[e]) + 2.2 * land.noise.get_noise_2d(g.spot(k).x * 4.0, g.spot(k).y * 4.0); var bare := smoothstep(1.2, 3.6, far); road_[k] *= lerpf(0.40, 1.0, bare); mud[k] *= lerpf(0.10, 1.0, bare)
		if s[0] == 1: land.bridges.append({"road": road, "from": a, "to": b, "wide": wide, "kind": f.get("bridge", "")})
		if s[0] == 1: land.floors = land.floors + range(maxi(a - 1, 0), mini(b + 1, n - 1) + 1).map(func(i): return [line.at[i], wide * 0.5 + 0.55])      # (no reeds up through the boards, no stones in the way)
		else: land.lay({"add": "cave", "through": _part(line, a, b), "both": true, "wide": wide + 0.6, "kind": f.get("tunnel", "")})


## Take out any loop it makes. If that's because of somewhere it was sent, say where instead.
static func _unloop(land, way: Array, gap: float, steep: float, by: Array) -> Variant:
	var i := 0
	while i < way.size() - 3:
		var far := 0.0; var cut := -1; var a := _flat(way[i])
		for k in range(i + 1, way.size()):
			var b := _flat(way[k]); far += b.distance_to(_flat(way[k - 1])); var off := a.distance_to(b)
			if far > gap * 1.9 and (off < gap * 0.6 or _over(way, i, k)) or far > gap * 2.2 and off < gap and absf(land.height(a.x, a.y) - land.height(b.x, b.y)) < 0.8 + off * steep * 1.5: cut = k
		if cut > 0:
			for q in by.slice(1, -1): for k in range(i, cut + 1): if _flat(q).distance_to(_flat(way[k])) < 0.5: return q
			var rest := way.slice(cut); way.resize(i + 1); way.append_array(rest)
		i += 1
	return null


## A track from the nearest road to a yard it couldn't go through.
static func side_track(land, yard: Dictionary, to, wide: float) -> void:
	var best := INF; var from := Vector2.ZERO
	for r in land.roads: for i in r.line.at.size(): if r.how[i] == 0 and r.line.at[i].distance_to(yard.at) < best: best = r.line.at[i].distance_to(yard.at); from = r.line.at[i]
	if best < INF and best > yard.reach: road(land, {"add": "road", "through": [from, _flat(to)], "kind": "track", "wide": wide, "beside": false})


static func _over(way: Array, i: int, k: int) -> bool: return k < way.size() - 1 and Geometry2D.segment_intersects_segment(_flat(way[i]), _flat(way[i + 1]), _flat(way[k]), _flat(way[k + 1])) != null
static func _flat(p) -> Vector2: return Vector2(p.x, p.z) if p is Vector3 else p


static func _part(line, a: int, b: int) -> Array:
	var out := []; for i in range(a, b + 1, 3): out.append(Vector3(line.at[i].x, line.y[i], line.at[i].y))
	if (b - a) % 3: out.append(Vector3(line.at[b].x, line.y[b], line.at[b].y))
	return out


## A bridge or tunnel shorter than [least] isn't worth it; two with a sliver of ground between them are one.
static func _tidy(how: PackedByteArray, run: PackedFloat32Array, what: int, least: float, over := PackedFloat32Array()) -> void:
	for turn in 2:
		var i := 0
		while i < how.size():
			var on := how[i] == what; var j := i
			while j < how.size() - 1 and (how[j + 1] == what) == on: j += 1
			var far := run[j] - run[i]
			if on and turn == 1 and far < least and (over.is_empty() or Array(over.slice(i, j + 1)).max() == -INF): for k in range(i, j + 1): how[k] = 0
			elif not on and turn == 0 and i > 0 and j < how.size() - 1 and far < 5.0: for k in range(i, j + 1): how[k] = what
			i = j + 1


static func _spans(how: PackedByteArray) -> Array:
	var out := []; var i := 0
	while i < how.size():
		var j := i
		while j < how.size() - 1 and how[j + 1] == how[i]: j += 1
		if how[i] != 0: out.append([how[i], i, j])
		i = j + 1
	return out


## The easiest way from [a] to [b] that isn't too steep: it goes round things, along valleys, and back and forth up a hillside.
static func find(land, a: Vector2, b: Vector2, steep: float, wide: float, f := {}, been := []) -> Array:
	var g = land.g; var cell: float = maxf(g.step * 2.0, 4.0); var box: Rect2 = g.box().grow(-g.step); var w := int(box.size.x / cell) + 1; var d := int(box.size.y / cell) + 1; var n := w * d; var h := PackedFloat32Array(); h.resize(n); var toll := PackedFloat32Array(); toll.resize(n)
	for i in n:
		var p := box.position + Vector2(i % w, i / w) * cell; h[i] = g.height(p.x, p.y); toll[i] = 1.0
		for q in land.rivers: if q.line.near(p).x < q.half[-1] + 2.0: toll[i] = 5.0
		for q in land.lakes: if p.distance_to(q.at) < q.radius + 2.0: toll[i] = 9.0
		for q in land.flats: if p.distance_to(q.at) < q.reach - 1.0: toll[i] = maxf(toll[i], 2.5)
		if i % w < 2 or i / w < 2 or i % w > w - 3 or i / w > d - 3: toll[i] *= 2.0
	for q in been:                                                             # (not back over the way it's come)
		var p := _flat(q); var c := ((p - box.position) / cell).round(); var r := ceili((wide + 5.0) / cell)
		if p.distance_to(a) < (wide + 5.0) * 1.3: continue
		for z in range(maxi(int(c.y) - r, 0), mini(int(c.y) + r + 1, d)):
			for x in range(maxi(int(c.x) - r, 0), mini(int(c.x) + r + 1, w)): if Vector2(x, z).distance_to(c) * cell < wide + 5.0: toll[z * w + x] = maxf(toll[z * w + x], 14.0)
	var from := _cell(a, box, cell, w, d); var to := _cell(b, box, cell, w, d); var best := PackedFloat32Array(); best.resize(n); best.fill(INF); var came := PackedInt32Array(); came.resize(n); came.fill(-1); best[from] = 0.0; var heap := [[0.0, from]]
	var moves := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(-2, 1), Vector2i(-1, 2), Vector2i(2, -1), Vector2i(1, -2), Vector2i(-2, -1), Vector2i(-1, -2)]
	var bridge: float = f.get("most_bridge", 48.0); var tunnel: float = f.get("most_tunnel", 60.0); var hop := maxf(steep, 0.12)
	var end := Vector2(to % w, to / w); var shut := PackedByteArray(); shut.resize(n); var digs: float = f.get("digs", 1.0)      # (more: it would rather go round than dig)
	while not heap.is_empty():
		var top: Array = _pop(heap); var k: int = top[1]
		if k == to: break
		if shut[k]: continue
		shut[k] = 1; var x := k % w; var z := k / w
		for m: Vector2i in moves:
			var i := x + m.x; var j := z + m.y
			if i < 0 or j < 0 or i >= w or j >= d: continue
			var o := j * w + i
			if shut[o]: continue
			var far := Vector2(m).length() * cell; var climb := absf(h[o] - h[k]) / far; var hard := maxf(climb - steep * 0.9, 0.0) / steep; var cost := far * (toll[o] + 0.6 * climb / steep + digs * (3.0 * hard + 5.0 * hard * hard))
			if came[k] >= 0:                                                      # (and it doesn't care to turn about)
				var was := Vector2(x - came[k] % w, z - came[k] / w).normalized(); cost += cell * 0.9 * (1.0 - was.dot(Vector2(m).normalized()))
			if best[k] + cost < best[o]: best[o] = best[k] + cost; came[o] = k; _push(heap, [best[o] + end.distance_to(Vector2(i, j)) * cell, o])
			# Where it drops away or rears up in front of you: what would it cost to go straight over, or straight through?
			if absf(m.x) + absf(m.y) > 2 or climb < hop * 1.6 and toll[o] < 4.0: continue
			var under := h[o] > h[k] and toll[o] < 4.0; var gap := Vector2(m).length() * cell; var most: float = tunnel if under else bridge
			for q in range(2, int(most / gap) + 1):
				i = x + m.x * q; j = z + m.y * q
				if i < 2 or j < 2 or i >= w - 2 or j >= d - 2: break
				o = j * w + i; far = gap * q
				if shut[o] or toll[o] > 4.0 or absf(h[o] - h[k]) / far > hop: continue
				var fine := true; var deep := 0.0
				for c in range(1, q): var y: float = h[(z + m.y * c) * w + x + m.x * c] - lerpf(h[k], h[o], float(c) / q); deep = maxf(deep, absf(y)); fine = fine and (y > 0.5 if under else y < 0.7)
				if not fine or deep < (6.0 if under else 1.2): continue
				cost = far * (4.5 if under else 3.2) + (70.0 if under else 16.0)
				if best[k] + cost < best[o]: best[o] = best[k] + cost; came[o] = k; _push(heap, [best[o] + end.distance_to(Vector2(i, j)) * cell, o])
				break
	var out := [b]; var k := came[to]
	while k >= 0 and k != from: out.push_front(box.position + Vector2(k % w, k / w) * cell); k = came[k]
	out.push_front(a); return out


static func _cell(p: Vector2, box: Rect2, cell: float, w: int, d: int) -> int:
	return clampi(roundi((p.y - box.position.y) / cell), 0, d - 1) * w + clampi(roundi((p.x - box.position.x) / cell), 0, w - 1)


static func _push(heap: Array, one: Array) -> void:
	heap.append(one); var i := heap.size() - 1
	while i > 0:
		var up := (i - 1) >> 1
		if heap[up][0] <= one[0]: break
		heap[i] = heap[up]; i = up
	heap[i] = one


static func _pop(heap: Array) -> Array:
	var top: Array = heap[0]; var last: Array = heap.pop_back(); var n := heap.size()
	if n == 0: return top
	var i := 0
	while true:
		var c := i * 2 + 1
		if c >= n: break
		if c + 1 < n and heap[c + 1][0] < heap[c][0]: c += 1
		if heap[c][0] >= last[0]: break
		heap[i] = heap[c]; i = c
	heap[i] = last; return top
