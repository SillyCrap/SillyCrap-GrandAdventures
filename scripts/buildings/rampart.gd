extends RefCounted
## A town wall, all the way round or just along one side: big hewn stones at the foot, grey brick above, a walk along the top behind battlements,
## towers at the corners, gates you walk through with a hall on top, and stairs up. For Jade Valley, Three Lantern City, the Great Bridge's ends.
##
##   const RAMPART := preload("res://scripts/buildings/rampart.gd")
##   RAMPART.put(parent, [Vector3(0, 0, 0), Vector3(40, 0, 0), Vector3(40, 0, 30), ...], {"gates": [{"at": Vector2(20, 0), "name": "East Gate"}], "stairs": [{"at": Vector2(8, 0)}]})
##
## The corners are where the middle of the wall goes, and how high the ground is inside it. What an order can say:
##   high 5.4 (metres from the ground inside to the walk)      wide 3.2      closed true (all the way round)      seed 1
##   bed   func(x, z) -> how high the ground is outside, for the wall to reach down to (or a number of metres below the ground inside)
##   towers  "corners" (every one that turns by more than 40 degrees) | [1, 4] (these) | []      tower  what stands on them: an order for the building maker ("style": "" for nothing)
##   tops  [{"at": Vector2 (near which corner), "turn": 0.0, "over": 0.7 (metres towards the outside corner, to leave a way past), "order": {...}}]: something else on that one, a lookout say
##   gates [{"at": Vector2, "wide": 4.6, "rise": 1.3 (how much higher than the walk), "hall": an order, "name": "", "doors": true}]
##   stairs [{"at": Vector2 (where you come out on the walk), "way": 1 or -1 (which way along the wall they go down)}]
##   openings [Vector2, ...]: a gap in the low wall inside, for something else that comes up to the walk there (a ramp, a bridge)
##   landings [Vector2, ...]: a gap in the battlements, 2.4 m wide, where something comes alongside (pass_lights.gd's ferry)
##   cliff true: it stands on one, so what's below the ground inside is still wall, not a drift with a wall in it
##   place "valley" (places.gd)      flags: metres from one to the next, 9.0 (0 none)      colours {}
## Meta "gates" on what comes back: [{"at": Vector3, "out": Vector3, "name"}], "towers": [Vector3], "stairs": [{"foot", "head"}], "walk": a line you can walk, all the way along the top.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const LEAN := 0.085                               # how much it leans back for every metre up
const TOWER := 4.3                                # half as wide as a corner tower is
const TEETH := 1.62                               # from one battlement to the next


static func put(parent: Node, corners: Array, o := {}) -> Node3D:
	var root := Node3D.new(); root.name = "Rampart"; parent.add_child(root); var at: Array[Vector3] = []; for c in corners: at.append(c if c is Vector3 else Vector3(c.x, 0, c.y))
	var closed: bool = o.get("closed", true); var turn := 0.0; for i in at.size(): var a := at[i]; var b := at[(i + 1) % at.size()]; turn += a.x * b.z - b.x * a.z
	if closed and turn > 0.0: at.reverse()                                       # (so that out's always on the same side)
	var n := at.size(); var many := n if closed else n - 1; var towers := []; var want: Variant = o.get("towers", "corners"); var high: float = o.get("high", 5.4); var gates := []; var made := []; var stairs := []; var walk := PackedVector3Array(); var round_ := {}; var past := {}
	for i in n:
		if not closed and (i == 0 or i == n - 1): if want is String or (corners.size() and i in want): towers.append(i); continue
		var u := _flat(at[i] - at[(i + n - 1) % n]); var v := _flat(at[(i + 1) % n] - at[i])
		if (want is String and want == "corners" and absf(u.angle_to(v)) > deg_to_rad(40.0)) or (want is Array and i in want.map(func(w): return n - 1 - w if closed and turn > 0.0 else w)): towers.append(i)
	for i in many:
		var a := at[i]; var b := at[(i + 1) % n]; var way := _flat(b - a); var long := way.length(); way /= long; past[i] = []; var frame := Transform3D(Basis(Vector3(way.x, 0, way.y), Vector3.UP, Vector3(way.x, 0, way.y).cross(Vector3.UP)), a)
		var ends := [0.0, 0.0]; var from := 0.0; var to := long
		for e in 2:
			var c := i if e == 0 else (i + 1) % n
			if c in towers: if e == 0: from = TOWER - 0.5
			if c in towers: if e == 1: to = long - TOWER + 0.5
			if c in towers or (not closed and (c == 0 or c == n - 1)): continue
			var u := _flat(at[c] - at[(c + n - 1) % n]).angle(); var v := _flat(at[(c + 1) % n] - at[c]).angle(); ends[e] = tan(angle_difference(u, v) * 0.5) * (1.0 if e == 0 else -1.0)
		var cuts := []                                                           # gates in this stretch
		for g in o.get("gates", []):
			var q: Vector2 = g.at; var x := (q - Vector2(a.x, a.z)).dot(way); var off := absf((q - Vector2(a.x, a.z)).dot(way.orthogonal()))
			if x > 3.0 and x < long - 3.0 and off < 4.0: cuts.append([x, g])
		cuts.sort_custom(func(p, q): return p[0] < q[0]); var x0 := from; var steps := []
		for t in o.get("stairs", []):
			var x := (Vector2(t.at) - Vector2(a.x, a.z)).dot(way); var off := absf((Vector2(t.at) - Vector2(a.x, a.z)).dot(way.orthogonal()))
			if x > from and x < to and off < 4.0: steps.append([x, int(t.get("way", 1))])
		var let_in := steps.duplicate(); for t: Vector2 in o.get("openings", []): var x := (t - Vector2(a.x, a.z)).dot(way); if x > from and x < to and absf((t - Vector2(a.x, a.z)).dot(way.orthogonal())) < 4.0: let_in.append([x, 0])
		let_in.sort_custom(func(p, q): return p[0] < q[0])
		var docks := []; for t: Vector2 in o.get("landings", []): var x := (t - Vector2(a.x, a.z)).dot(way); if x > from and x < to and absf((t - Vector2(a.x, a.z)).dot(way.orthogonal())) < 4.0: docks.append(x)
		for k in cuts.size() + 1:
			var last := k == cuts.size(); var half: float = 0.0 if last else _gate_wide(cuts[k][1]) * 0.5; var x1: float = to if last else cuts[k][0] - half
			if x1 - x0 > 0.3:
				var bits := maxi(1, roundi((x1 - x0) / 24.0))
				for j in bits:
					var p := lerpf(x0, x1, float(j) / bits); var q := lerpf(x0, x1, float(j + 1) / bits); var drop := (b.y - a.y) / long
					var gaps := let_in.filter(func(s): return s[0] > p - 1.5 and s[0] < q + 1.5).map(func(s): return [s[0] - 1.05 - p, s[0] + 1.05 - p]); var open := [k > 0 and j == 0, not last and j == bits - 1]
					var by := docks.filter(func(x): return x > p and x < q).map(func(x): return x - p); var draw := _wall if by.is_empty() else _wall_with.bind(by)      # (a wall nothing comes alongside is known by what it always was)
					var wall := _own("wall", o, draw.bind(q - p, [ends[0] if j == 0 and k == 0 else 0.0, ends[1] if j == bits - 1 and last else 0.0], gaps, drop, _down(o, frame, p, q), high, o.get("wide", 3.2), o.get("flags", 9.0)), [snappedf(q - p, 0.01), ends, gaps, drop, i, j, k, open], i * 40 + j * 7 + k)
					wall.transform = frame * Transform3D(Basis.IDENTITY, Vector3(p, p * drop, 0)); root.add_child(wall)
			if not last:
				var g: Dictionary = cuts[k][1]; var spot := frame * Transform3D(Basis.IDENTITY, Vector3(cuts[k][0], cuts[k][0] * (b.y - a.y) / long, 0)); _gate(root, spot, g, o, high, i)
				gates.append({"at": spot.origin, "out": spot.basis.z, "name": g.get("name", "")}); x0 = cuts[k][0] + half
				var up: float = high + float(g.get("rise", 1.3)); for q in ([[-half - 2.6, high, 0.0]] if up > high + 0.1 else []) + [[-half + 0.9, up, 0.0], [-half + 1.9, up, -2.2], [half - 1.9, up, -2.2], [half - 0.9, up, 0.0]] + ([[half + 2.6, high, 0.0]] if up > high + 0.1 else []): past[i].append(spot * Vector3(q[0], q[1], q[2]))
		for t in steps:
			var run := ceili(high / 0.27) * 0.40 + 1.05; var side: float = -(o.get("wide", 3.2) * 0.5 + LEAN * high * 0.5) - 0.9
			var st := _own("stair", o, _stair.bind(high, o.get("wide", 3.2), float(t[1])), [t[1]], i); st.transform = frame * Transform3D(Basis.IDENTITY, Vector3(t[0], 0, 0)); root.add_child(st)
			stairs.append({"foot": st.transform * Vector3(t[1] * (run + 0.9), 0, side), "head": st.transform * Vector3(0, high, side)})
	for i in towers:
		var u := _flat(at[i] - at[(i + n - 1) % n]).normalized() if closed or i > 0 else _flat(at[1] - at[0]).normalized(); var v := _flat(at[(i + 1) % n] - at[i]).normalized() if closed or i < n - 1 else u
		var frame := Transform3D(Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(u.x, 0, u.y).cross(Vector3.UP)), at[i]); var bend := rad_to_deg(u.angle_to(v)); var sides := [true, bend < -40.0, bend > 40.0, absf(bend) <= 40.0 and (closed or (i > 0 and i < n - 1))]      # (where a wall comes in: -x, -z, +z, +x)
		if not closed and i == 0: sides = [false, false, false, true]
		if not closed and i == n - 1: sides = [true, false, false, false]
		var t := _own("tower", o, _tower.bind(high, o.get("wide", 3.2), sides, _down(o, frame, -TOWER, TOWER)), [sides], i); t.transform = frame; root.add_child(t); made.append(at[i])
		var top: Dictionary = {"style": "pavilion", "sides": 0, "bays": 1, "deep": 1, "bay": 4.3, "storeys": 1, "high": 3.2, "roof": "pyramid", "tiles": "grey", "base": 0.26, "open": true, "seed": 3 + i, "place": o.get("place", "valley"), "ways": [2, 1, 0, 3].filter(func(f): return sides[[2, 3, 1, 0][f]])}; top.merge(o.get("tower", {}), true); var facing := 0.0; var over := Vector3.ZERO      # (no rail where the walk comes in)
		for q in o.get("tops", []): if Vector2(q.at).distance_to(Vector2(at[i].x, at[i].z)) < 3.0: top = q.order.duplicate(true); top.merge({"place": o.get("place", "valley")}); facing = deg_to_rad(q.get("turn", 0.0)); over = Vector3(q.get("over", 0.0), 0, q.get("over", 0.0))
		top["has"] = {"bank": false, "yard": false, "street": false, "guard": false}.merged(top.get("has", {}), true)
		if top.style != "": var hut := MAKER.make(top); hut.name = "TowerTop%d" % i; hut.transform = frame * Transform3D(Basis(Vector3.UP, facing), Vector3.UP * high + over); root.add_child(hut)
		if over != Vector3.ZERO: round_[i] = [Vector3(-TOWER - 0.6, high, 0), Vector3(-3.1, high, -1.0), Vector3(-3.0, high, -3.0), Vector3(-1.0, high, -3.1), Vector3(0, high, -TOWER - 0.6)].map(func(v): return frame * v)
	for i in n: walk.append_array(PackedVector3Array(round_.get(i, [at[i] + Vector3.UP * high]))); walk.append_array(PackedVector3Array(past.get(i, [])))
	root.set_meta("stairs", stairs); root.set_meta("gates", gates); root.set_meta("towers", made); root.set_meta("walk", walk); return root


static func _flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func _gate_wide(g: Dictionary) -> float: return g.get("wide", 4.6) + 9.6


## How far down the ground goes under it, there.
static func _down(o: Dictionary, frame: Transform3D, a: float, b: float) -> float:
	var bed: Variant = o.get("bed", 0.5); var low := 0.0
	if not bed is Callable: return -float(bed) - 0.6
	for k in 9: for z in [-2.6, 2.2, 4.4]: var p := frame * Vector3(lerpf(a, b, k / 8.0), 0, z); low = minf(low, float(bed.call(p.x, p.z)) - frame.origin.y)
	return snappedf(maxf(low, -9.0) - 0.7, 0.05)


static func _own(what: String, o: Dictionary, draw: Callable, more: Array, seed_: int) -> Node3D:
	var order := {"style": "gatehouse", "place": o.get("place", "valley"), "seed": int(o.get("seed", 1)) * 100 + seed_, "storeys": 1, "snow": o.get("snow", null), "age": o.get("age", 0.45), "colours": {"brick": Color("7f858c"), "stone": Color("8d918e"), "trim_stone": Color("a9a89e"), "flag": Color("9a9c9a")}}
	if order.snow == null: order.erase("snow")
	if o.get("cliff", false): order["look"] = {"cliff": true}; what += " on a cliff"
	order.colours = order.colours.merged(o.get("colours", {}), true); var node := MAKER.own("rampart %s %d" % [what, hash([more, draw.get_bound_arguments()])], order, draw, 130.0); node.name = what.trim_suffix(" on a cliff").capitalize(); return node


## A stretch of it: along x from 0 to [long], out is +z. [ends]: how much further each end goes for every metre out, so the next one joins on.
static func _wall_with(s, r: RandomNumberGenerator, look: Dictionary, p, long: float, ends: Array, gaps: Array, drop: float, down: float, high: float, wide: float, flags: float, docks: Array) -> void: _wall(s, r, look, p, long, ends, gaps, drop, down, high, wide, flags, docks)
static func _wall(s, r: RandomNumberGenerator, look: Dictionary, p, long: float, ends: Array, gaps: Array, drop: float, down: float, high: float, wide: float, flags: float, docks := []) -> void:
	var half := wide * 0.5
	var x_at := func(u: float, d: float) -> float: return lerpf(d * ends[0], long + d * ends[1], u)
	var n := maxi(1, roundi(long / 3.0)); s.floor_y = down - 4.0 if look.get("cliff", false) else 0.0; s.storey = high + 1.5
	var face := func(finish: String, d0: float, y0: float, d1: float, y1: float, flip: bool, wave := 0.0) -> void:      # a skin between two lines along it
		var rows := []; for q in [[d0, y0], [(d0 + d1) * 0.5, (y0 + y1) * 0.5], [d1, y1]]: rows.append(range(n + 1).map(func(i): var x: float = x_at.call(float(i) / n, q[0]); return Vector3(x, q[1] + x * drop + (r.randf_range(-wave, wave) if i > 0 and i < n else 0.0), q[0])))
		s.sheet(rows, finish, flip)
	var line := func(finish: String, d: float, y: float, w: float, h: float) -> void: var a: float = x_at.call(0.0, d); var b: float = x_at.call(1.0, d); s.beam(Vector3(a, y + a * drop, d), Vector3(b, y + b * drop, d), w, h, finish)
	var at := func(y: float) -> float: return half + LEAN * (high - y)
	face.call("stone", at.call(down) + 0.26, down, at.call(1.5) + 0.22, 1.5, false); line.call("trim_stone", at.call(1.5) + 0.10, 1.55, 0.34, 0.20)
	face.call("brick", at.call(1.6), 1.6, at.call(high - 0.3), high - 0.3, false)
	line.call("brick", half + 0.04, high - 0.24, 0.24, 0.14); line.call("trim_stone", half + 0.06, high - 0.09, 0.42, 0.17)
	face.call("stone", -at.call(down) - 0.12, down, -at.call(0.8) - 0.10, 0.8, true); line.call("trim_stone", -at.call(0.8) - 0.02, 0.84, 0.24, 0.14); face.call("brick", -at.call(0.86), 0.86, -half, high - 0.1, true)
	face.call("flag", half - 0.3, high, -half - 0.04, high, false, 0.0)
	# what stops you falling off: battlements outside, a low wall inside
	var x := 0.0; var a0: float = x_at.call(0.0, half); var a1: float = x_at.call(1.0, half); var teeth := maxi(1, roundi((a1 - a0) / TEETH)); var each := (a1 - a0) / teeth
	var stretch := []; var u0 := a0      # the battlements, less the gaps in them
	for d: float in docks: stretch.append([u0, d - 1.2]); u0 = d + 1.2
	stretch.append([u0, a1])
	for q in stretch: s.beam(Vector3(q[0], high + 0.36 + q[0] * drop, half - 0.08), Vector3(q[1], high + 0.36 + q[1] * drop, half - 0.08), 0.46, 0.72, "brick")
	for i in teeth:
		x = a0 + (i + 0.5) * each; var y := high + 0.72 + x * drop; var w := each - 0.52; var h: float = 0.82 + r.randf_range(-0.02, 0.02); var gone := docks.any(func(d): return absf(d - x) < 1.2 + w * 0.4)
		if not gone: s.box(Vector3(w, h, 0.46), Vector3(x, y + h * 0.5, half - 0.08), "brick")
		if s.low or gone: continue
		s.box(Vector3(w + 0.10, 0.09, 0.58), Vector3(x, y + h + 0.04, half - 0.08), "trim_stone", Basis(Vector3.FORWARD, r.randf_range(-0.015, 0.015))); s.box(Vector3(w * 0.8, 0.10, 0.30), Vector3(x, y + h + 0.13, half - 0.08), "trim_stone")
		s.box(Vector3(0.13, 0.36, 0.48), Vector3(x, y + 0.40, half - 0.08), "dark"); s.box(Vector3(0.52, 0.05, 0.54), Vector3(x + each * 0.5, y + 0.02, half - 0.08), "trim_stone")
	for d: float in docks: s.box(Vector3(2.44, 0.16, 0.62), Vector3(d, high - 0.06 + d * drop, half - 0.12), "trim_stone"); s.solid(Vector3(2.44, 0.3, 0.8), Vector3(d, high - 0.13 + d * drop, half - 0.20))
	if docks.is_empty(): s.solid(Vector3(long + absf(half * (ends[0] - ends[1])) + 0.1, 1.6, 0.5), Vector3((a0 + a1) * 0.5, high + 0.8 + long * 0.5 * drop, half - 0.08))
	else: for q in stretch: s.solid(Vector3(q[1] - q[0], 1.6, 0.5), Vector3((q[0] + q[1]) * 0.5, high + 0.8 + (q[0] + q[1]) * 0.5 * drop, half - 0.08))
	var from := x_at.call(0.0, -half) as float; var stops := gaps.duplicate(); stops.append([x_at.call(1.0, -half), 0.0])
	for g in stops:
		var to: float = g[0]
		if to - from > 0.2:
			s.beam(Vector3(from, high + 0.30 + from * drop, 0.16 - half), Vector3(to, high + 0.30 + to * drop, 0.16 - half), 0.32, 0.62, "brick"); s.beam(Vector3(from, high + 0.66 + from * drop, 0.16 - half), Vector3(to, high + 0.66 + to * drop, 0.16 - half), 0.46, 0.13, "trim_stone")
			s.solid(Vector3(to - from, 1.25, 0.34), Vector3((from + to) * 0.5, high + 0.62 + (from + to) * 0.5 * drop, 0.16 - half))
			if not s.low: for k in maxi(1, int((to - from) / 6.0)): var q := lerpf(from, to, (k + 0.5) / maxi(1, int((to - from) / 6.0))); s.stand(Vector3(0.44, 0.95, 0.44), Vector3(q, high + q * drop, 0.16 - half), "stone"); s.turned(PackedVector2Array([Vector2(0.17, 0), Vector2(0.21, 0.08), Vector2(0.15, 0.24), Vector2(0.0, 0.33)]), Vector3(q, high + 0.95 + q * drop, 0.16 - half), "trim_stone", 8)
		from = g[1]
	# the lump of it
	var mid := (down + high) * 0.5; var tall := high - down
	if absf(drop) < 0.001: s.solid(Vector3(long, tall, wide + 0.2), Vector3(long * 0.5, mid, 0)); for e in 2: if absf(ends[e]) > 0.01: s.solid(Vector3(absf(ends[e]) * half * 2.0, tall, wide * 0.9), Vector3(long * e, mid, 0))
	else: s.ramp(Vector3(-0.1, high, 0), Vector3(long + 0.1, high + long * drop, 0), wide); s.hull(PackedVector3Array([Vector3(0, down, -half), Vector3(0, down, half + 0.2), Vector3(long, down + long * drop, -half), Vector3(long, down + long * drop, half + 0.2), Vector3(0, high - 0.1, -half), Vector3(0, high - 0.1, half), Vector3(long, high - 0.1 + long * drop, -half), Vector3(long, high - 0.1 + long * drop, half)]))
	s.solid(Vector3(long, 1.6 - down, 0.5), Vector3(long * 0.5, (1.6 + down) * 0.5, half + 0.42))
	# rainwater comes out of goats' mouths; ivy goes up it here and there; flags
	for k in maxi(1, int(long / 7.5)):
		var q := (k + 0.5) * long / maxi(1, int(long / 7.5)) + r.randf_range(-0.6, 0.6); _spout(s, Vector3(q, high - 0.42 + q * drop, half + 0.05))
	if flags > 0.0: for k in maxi(0, roundi(long / flags)): var q := (k + 0.5) * long / maxi(1, roundi(long / flags)); q = a0 + (floorf((q - a0) / each) + 1.0) * each; _flag(s, r, Vector3(q, high + 0.72 + q * drop, half - 0.08), k)
	var was: Transform3D = s.at; var ivy := PIECES.pick("vine", "gatehouse", r, "climber", p.snow)
	for k in int(long / 6.0 * clampf(p.green, 0.0, 1.0) + r.randf()):
		var out := r.randf() < 0.6; var q := r.randf_range(1.2, maxf(1.3, long - 1.2)); s.at = was * Transform3D(Basis(Vector3.RIGHT, -LEAN) if out else Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -LEAN), Vector3(q, 1.6 if out else 0.1, (at.call(1.6) + 0.02) if out else -at.call(0.1) - 0.02)); PIECES.draw(ivy, s, Vector3(r.randf_range(1.4, 2.6), r.randf_range(2.0, 3.6), 0.2), r, look)
	s.at = was


## A goat's head with its mouth open, for the rain to come out of.
static func _spout(s, at: Vector3) -> void:
	if s.low: s.box(Vector3(0.22, 0.24, 0.6), at + Vector3(0, 0, 0.2), "trim_stone"); return
	s.beam(at - Vector3(0, 0, 0.3), at + Vector3(0, 0.02, 0.30), 0.26, 0.26, "trim_stone"); s.egg(at + Vector3(0, 0.06, 0.36), Vector3(0.17, 0.17, 0.22), "trim_stone"); s.egg(at + Vector3(0, 0.0, 0.58), Vector3(0.11, 0.09, 0.17), "trim_stone"); s.egg(at + Vector3(0, -0.13, 0.52), Vector3(0.08, 0.04, 0.14), "trim_stone", Basis(Vector3.RIGHT, 0.35)); s.box(Vector3(0.10, 0.05, 0.10), at + Vector3(0, -0.075, 0.62), "dark")
	for e in [-1.0, 1.0]: s.tube(PackedVector3Array([at + Vector3(e * 0.08, 0.18, 0.34), at + Vector3(e * 0.15, 0.34, 0.26), at + Vector3(e * 0.24, 0.38, 0.12), at + Vector3(e * 0.29, 0.28, 0.02)]), PackedFloat32Array([0.05, 0.045, 0.03, 0.012]), "trim_stone", 6); s.egg(at + Vector3(e * 0.21, 0.09, 0.32), Vector3(0.10, 0.03, 0.05), "trim_stone", Basis(Vector3.BACK, -e * 0.5)); s.egg(at + Vector3(e * 0.10, 0.10, 0.50), Vector3(0.028, 0.028, 0.028), "dark")


## A pole on the battlements with a long three-cornered flag, that flies.
static func _flag(s, r, foot: Vector3, k: int) -> void:
	var tall: float = 3.5 + r.randf_range(-0.2, 0.3); s.post(foot, tall, 0.045, "wood", 6); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.05), Vector2(0.05, 0.14), Vector2(0.0, 0.30)]), foot + Vector3.UP * tall, "gold", 6); s.box(Vector3(0.6, 0.6, 0.3), foot + Vector3.UP * 0.3, "brick")
	var rows := []; var n := 3 if s.low else 9; var top: Vector3 = foot + Vector3.UP * (tall - 0.12); var paint: String = ["banner", "cloth_green", "banner", "gold"][k % 4] if k % 4 != 3 else "banner"
	s.hang(foot.y + tall, 0.05, 0.42)
	for j in 4: rows.append(range(n + 1).map(func(i): var u: float = float(i) / n; var h: float = lerpf(1.25, 0.10, u); return top + Vector3(0.05 + 2.1 * u, -0.10 * u - h * (3 - j) / 3.0 - 0.45 * u * u, 0.16 * sin(u * 6.5 + j * 0.3) * u)))
	s.sheet(rows, paint); s.sheet(rows.map(func(l): return l.map(func(q): return q - Vector3(0, 0, 0.012))), paint, true)
	if not s.low:
		for e in 2:
			var f := PackedVector3Array(); for i in n + 1: f.append(rows[e * 3][i])
			s.tube(f, 0.022, "gold", 4)
	s.unhang()


## Up the inside of the wall: from the ground at x = [way] * run to the walk at x = 0.
static func _stair(s, r, _look, _p, high: float, wide: float, way := 1.0) -> void:
	var half := wide * 0.5; const BROAD := 2.0; var many := ceili(high / 0.27); var run := many * 0.40; var z0 := -half - LEAN * high * 0.5; var z := z0 - BROAD * 0.5 + 0.1; s.floor_y = 0.0; s.storey = high
	s.stand(Vector3(2.1, high - 0.02, BROAD + 0.3), Vector3(0, 0, z), "stone"); s.box(Vector3(2.1, 0.12, BROAD + 0.42), Vector3(0, high - 0.05, z), "flag"); s.solid(Vector3(2.1, high, BROAD + 0.3), Vector3(0, high * 0.5, z))
	for i in many:
		var x := way * (1.05 + (i + 0.5) * 0.40); var top := high - (i + 1) * high / (many + 1)
		s.box(Vector3(0.44, 0.27, BROAD), Vector3(x, top - 0.135, z), "flag", Basis(Vector3.BACK, r.randf_range(-0.012, 0.012)))
	var far := way * (1.05 + run); var near := way * 1.05; var e := z - BROAD * 0.5 - 0.02; var i0 := [[Vector3(near, high - 0.25, e), Vector3(far, 0.0, e)], [Vector3(near, -0.4, e), Vector3(far, -0.4, e)]]
	s.sheet(i0, "stone", way < 0.0); s.beam(Vector3(near - way * 1.0, high - 0.02, e - 0.05), Vector3(near, high - 0.02, e - 0.05), 0.36, 0.22, "trim_stone"); s.beam(Vector3(near, high - 0.02, e - 0.05), Vector3(far + way * 0.1, 0.26, e - 0.05), 0.36, 0.22, "trim_stone")
	# a rail on the open side, of stone
	var posts := 7
	for k in posts + 1:
		var u := float(k) / posts; var q := Vector3(lerpf(near, far, u), lerpf(high, 0.27, u), e - 0.05); s.stand(Vector3(0.26, 0.92, 0.26), q, "stone")
		if not s.low: s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.14, 0.06), Vector2(0.09, 0.18), Vector2(0.0, 0.24)]), q + Vector3.UP * 0.92, "trim_stone", 8)
	for h in [0.42, 0.80]: s.beam(Vector3(near - way * 2.0, high + h, e - 0.05), Vector3(near, high + h, e - 0.05), 0.14, 0.15, "trim_stone"); s.beam(Vector3(near, high + h, e - 0.05), Vector3(far, 0.27 + h, e - 0.05), 0.14, 0.15, "trim_stone")
	s.beam(Vector3(near - way * 2.05, high + 0.46, e), Vector3(near - way * 2.05, high + 0.46, z + BROAD * 0.5 + 0.1), 0.24, 0.92, "stone"); s.solid(Vector3(0.3, 1.3, BROAD), Vector3(near - way * 2.05, high + 0.65, z)); s.solid(Vector3(2.1, 1.3, 0.3), Vector3(0, high + 0.65, e - 0.05))
	s.ramp(Vector3(far + way * 0.35, 0.0, z), Vector3(near, high, z), BROAD); s.ramp(Vector3(far, 1.05, e - 0.05), Vector3(near, high + 1.05, e - 0.05), 0.3); s.solid(Vector3(run * 0.45, high * 0.5, BROAD), Vector3(near + way * run * 0.22, high * 0.25, z))


## The blocks at the corners: as high as the walk, with room to go round. [sides]: where a wall comes in, -x, -z, +z, +x.
static func _tower(s, r, look, p, high: float, wide: float, sides: Array, down: float) -> void:
	s.set_meta("cliff", look.get("cliff", false)); _block(s, r, TOWER, TOWER, high, down, 0.0); var B := TOWER - 0.23; var half := wide * 0.5
	s.solid(Vector3(TOWER * 2.0 + 0.3, high - down, TOWER * 2.0 + 0.3), Vector3(0, (high + down) * 0.5, 0)); s.box(Vector3(TOWER * 2.0 - 0.1, 0.10, TOWER * 2.0 - 0.1), Vector3(0, high - 0.045, 0), "flag")
	var was: Transform3D = s.at
	for k in 4:                                                                  # +z, +x, -z, -x in turn
		s.at = was * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO); var gap: bool = sides[[2, 3, 1, 0][k]]
		_teeth(s, r, TOWER, B, high, (half - 0.34) if gap else 0.0)
		if not gap: _spout(s, Vector3(0, high - 0.42, TOWER + 0.06))
	s.at = was


## A leaning block of masonry and brick, [x] by [z] (half as wide as it is) at the top.
static func _block(s, _r, x: float, z: float, high: float, down: float, hole: float) -> void:
	s.floor_y = down - 4.0 if s.get_meta("cliff", false) else 0.0; s.storey = high + 1.5
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5); var a := x if k % 2 == 0 else z; var b := z if k % 2 == 0 else x
		if hole > 0.0 and k % 2 == 0: continue                                    # (the face with the arch in it's drawn by whoever's got one)
		var row := func(y: float, more: float) -> Array: var l := LEAN * (high - y) + more; return [turn * Vector3(-a - l, y, b + l), turn * Vector3(0, y, b + l), turn * Vector3(a + l, y, b + l)]
		s.sheet([row.call(down, 0.24), row.call(1.5, 0.22)], "stone"); s.sheet([row.call(1.5, 0.22), row.call(1.62, 0.0)], "trim_stone"); s.sheet([row.call(1.6, 0.0), row.call(high - 0.3, 0.0)], "brick")
		for q in [[high - 0.24, 0.04, 0.24, 0.14, "brick"], [high - 0.09, 0.06, 0.42, 0.17, "trim_stone"]]: s.beam(turn * Vector3(-a - q[1] - 0.12, q[0], b + q[1]), turn * Vector3(a + q[1] + 0.12, q[0], b + q[1]), q[2], q[3], q[4])


## Battlements along one side of a block ([half] as long as that is, [z] from its middle), with a gap in the middle [gap] wide each way.
static func _teeth(s, r, half: float, z: float, high: float, gap: float) -> void:
	for e in ([-1.0, 1.0] if gap > 0.0 else [0.0]):
		var a := -half if e <= 0.0 else gap; var b := -gap if e < 0.0 else half; var long := b - a; var n := maxi(1, roundi(long / TEETH)); var each := long / n
		s.box(Vector3(long, 0.72, 0.46), Vector3((a + b) * 0.5, high + 0.36, z), "brick"); s.solid(Vector3(long, 1.6, 0.5), Vector3((a + b) * 0.5, high + 0.8, z))
		for i in n:
			var x := a + (i + 0.5) * each; var w := each - (0.52 if n > 1 else 0.1); s.box(Vector3(w, 0.82, 0.46), Vector3(x, high + 1.13, z), "brick")
			if not s.low: s.box(Vector3(w + 0.10, 0.09, 0.58), Vector3(x, high + 1.58, z), "trim_stone", Basis(Vector3.FORWARD, r.randf_range(-0.015, 0.015))); s.box(Vector3(w * 0.8, 0.10, 0.30), Vector3(x, high + 1.67, z), "trim_stone"); if w > 0.7: s.box(Vector3(0.13, 0.36, 0.48), Vector3(x, high + 1.12, z), "dark")


const DEEP := 4.3                                 # half as deep as a gate is
const HALL := 1.15                                # and how far towards the outside the hall stands

static func _gate(root: Node3D, spot: Transform3D, g: Dictionary, o: Dictionary, high: float, i: int) -> void:
	var rise: float = g.get("rise", 1.3); var top := high + rise; var node := _own("gate", o, _gate_block.bind(high, top, o.get("wide", 3.2), g.get("wide", 4.6), _down(o, spot, -5.0, 5.0), g.get("doors", true)), [g.get("wide", 4.6), rise], 300 + i); node.name = "Gate"; node.transform = spot; root.add_child(node)
	var hall: Dictionary = {"style": "temple", "shape": "plain", "bays": 3, "deep": 1, "bay": 3.0, "all_round": true, "walk_in": false, "has": {"bank": false, "yard": false, "street": false, "guard": false}, "storeys": 1, "high": 3.3, "roof": "hip_gable", "tiles": "green", "porch": 0.0, "base": 0.28, "seed": 11 + i, "rich": 1.0, "place": o.get("place", "valley"), "yard": 0.0, "garden": 0.0}; hall.merge(g.get("hall", {}), true)
	if hall.style != "": var h := MAKER.make(hall); h.name = "GateHall"; h.transform = spot * Transform3D(Basis.IDENTITY, Vector3(0, top, HALL)); root.add_child(h)      # (over to the outside, so you can get by behind it)
	if g.get("name", "") != "":
		for e in [0.0, PI]:
			var l := Label3D.new(); l.name = "Name"; l.text = g.name; l.font_size = 72; l.outline_size = 12; l.modulate = Color("ffd98a"); l.outline_modulate = Color("2a130a"); l.pixel_size = minf(0.0068, 3.0 / (0.5 * 72.0 * g.name.length())); l.shaded = true; l.double_sided = false; l.visibility_range_end = 60.0
			l.transform = spot * Transform3D(Basis(Vector3.UP, e), Basis(Vector3.UP, e) * Vector3(0, top - 0.82, DEEP + 0.33)); root.add_child(l)


## The gate itself: a block with a vaulted way through, two studded doors standing open, and steps up to it from the walk on either side.
static func _gate_block(s, r, look, p, high: float, top: float, wide: float, way: float, down: float, doors: bool) -> void:
	var half := way * 0.5; var W := half + 4.8; var spring := top * 0.375; var crown := minf(spring + half * 0.96, top - 1.85); s.set_meta("cliff", look.get("cliff", false)); _block(s, r, W, DEEP, top, down, half); var n := 6 if s.low else 14
	var arch := func(u: float) -> Vector2: var a := PI * (1.0 - u); return Vector2(cos(a) * half, spring + sin(a) * (crown - spring))
	var was: Transform3D = s.at
	for k in 2:
		s.at = was * Transform3D(Basis(Vector3.UP, k * PI), Vector3.ZERO)
		var lean := func(y: float, more: float) -> float: return DEEP + LEAN * (top - y) + more
		for e in [-1.0, 1.0]:                                                    # beside the arch
			var a: float = e * half
			var b := func(y: float, more: float) -> float: return e * (W + LEAN * (top - y) + more)
			s.sheet([[Vector3(a, down, lean.call(down, 0.24)), Vector3(b.call(down, 0.24), down, lean.call(down, 0.24))], [Vector3(a, 1.5, lean.call(1.5, 0.22)), Vector3(b.call(1.5, 0.22), 1.5, lean.call(1.5, 0.22))]], "stone", e < 0.0)
			s.sheet([[Vector3(a, 1.5, lean.call(1.5, 0.22)), Vector3(b.call(1.5, 0.22), 1.5, lean.call(1.5, 0.22))], [Vector3(a, 1.62, lean.call(1.6, 0.0)), Vector3(b.call(1.6, 0.0), 1.62, lean.call(1.6, 0.0))]], "trim_stone", e < 0.0)
			s.sheet([1.6, spring, top - 0.3].map(func(y): return [Vector3(a, y, lean.call(y, 0.0)), Vector3((a + b.call(y, 0.0)) * 0.5, y, lean.call(y, 0.0)), Vector3(b.call(y, 0.0), y, lean.call(y, 0.0))]), "brick", e < 0.0)
			for q in 6: var y := spring * (q + 0.5) / 6.0; s.box(Vector3(0.62 if q % 2 else 0.44, spring / 6.0 - 0.02, 0.5), Vector3(a + e * (0.29 if q % 2 else 0.20), y, lean.call(y, 0.10)), "quoin")
		var low_ := []; var high_ := []
		for i in n + 1: var c: Vector2 = arch.call(float(i) / n); low_.append(Vector3(c.x, c.y, lean.call(c.y, 0.0))); high_.append(Vector3(c.x, top - 0.3, lean.call(top - 0.3, 0.0)))
		s.sheet([low_, high_], "brick")
		for i in n:                                                              # a ring of cut stones
			var c0: Vector2 = arch.call((i + 0.03) / n); var c1: Vector2 = arch.call((i + 0.97) / n); var out := Vector2(c0.x + c1.x, c0.y + c1.y - spring * 2.0).normalized() * 0.24; s.beam(Vector3(c0.x + out.x, c0.y + out.y, lean.call(c0.y, 0.06)), Vector3(c1.x + out.x, c1.y + out.y, lean.call(c1.y, 0.06)), 0.50, 0.44, "quoin")
		s.box(Vector3(0.56, 0.66, 0.60), Vector3(0, crown + 0.27, lean.call(crown, 0.12)), "quoin")
		for q in [[top - 0.24, 0.04, 0.24, 0.14, "brick"], [top - 0.09, 0.06, 0.42, 0.17, "trim_stone"]]: s.beam(Vector3(-W - 0.16, q[0], DEEP + q[1]), Vector3(W + 0.16, q[0], DEEP + q[1]), q[2], q[3], q[4])
		s.box(Vector3(3.5, 0.78, 0.12), Vector3(0, top - 0.82, DEEP + 0.24), "sign"); for e in [-1.0, 1.0]: s.box(Vector3(3.62, 0.09, 0.18), Vector3(0, top - 0.82 + e * 0.40, DEEP + 0.25), "gold"); s.box(Vector3(0.09, 0.86, 0.18), Vector3(e * 1.77, top - 0.82, DEEP + 0.25), "gold")
		for e in [-1.0, 1.0]:                                                    # cloths down the front, and a lamp under each
			_cloth(s, r, Vector3(e * (half + 2.6), top - 0.35, DEEP + 0.10), 1.25, top * 0.52, "banner")
		_teeth(s, r, W, DEEP - 0.23, top, 0.0)
		s.at = was * Transform3D(Basis(Vector3.UP, PI * 0.5 + k * PI), Vector3.ZERO); _teeth(s, r, DEEP, W - 0.23, top, wide * 0.5 - 0.3)
		# steps up from the walk
		var many := maxi(1, ceili((top - high) / 0.26)); var room := wide - 0.95
		for i in many: var h := (top - high) * (many - i) / (many + 1.0); s.stand(Vector3(room, h, 0.42), Vector3(-0.09, high, W + 0.20 + i * 0.40), "flag")
		if top - high > 0.1: s.ramp(Vector3(-0.09, high, W + 0.4 + many * 0.40), Vector3(-0.09, top, W - 0.05), room)
	s.at = was
	# the way through: vault, walls, what you bump into
	for e in [-1.0, 1.0]:
		s.sheet([[Vector3(e * half, down, DEEP + 0.8), Vector3(e * half, down, -DEEP - 0.8)], [Vector3(e * half, spring, DEEP + 0.35), Vector3(e * half, spring, -DEEP - 0.35)]], "stone", e > 0.0); s.solid(Vector3(W - half, top - down, DEEP * 2.0 + 0.3), Vector3(e * (W + half) * 0.5, (top + down) * 0.5, 0)); s.solid(Vector3(half * 0.34, top - crown + 0.7, DEEP * 2.0), Vector3(e * half * 0.84, (top + crown - 0.7) * 0.5, 0))
	s.sheet([range(n + 1).map(func(i): var c: Vector2 = arch.call(float(i) / n); return Vector3(c.x, c.y, DEEP + 0.3)), range(n + 1).map(func(i): var c: Vector2 = arch.call(float(i) / n); return Vector3(c.x, c.y, -DEEP - 0.3))], "brick", true)
	s.solid(Vector3(way + 0.1, top - crown, DEEP * 2.0), Vector3(0, (top + crown) * 0.5, 0)); s.box(Vector3(W * 2.0 - 0.1, 0.10, DEEP * 2.0 - 0.1), Vector3(0, top - 0.045, 0), "flag")
	s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * 1.9), Vector3(0, crown + 0.02, 0.6)); s.loosen("lantern"); PIECES.draw(PIECES.pick("hanging", "gatehouse", r, "round_lantern", 0.0), s, Vector3.ONE, r, look.merged({"lantern": "red_lantern"}, true)); s.fixed(); s.at = was; s.lamp(Vector3(0, crown - 1.0, 0.6)); s.socket("arch", Vector3(0, 0, 0))
	if not doors: return
	for e in [-1.0, 1.0]:                                                        # the doors, standing open inside
		var tall := spring + 0.35; var x: float = e * (half - 0.13); var z := -DEEP + 0.7; s.box(Vector3(0.14, tall, half - 0.06), Vector3(x, tall * 0.5 + 0.05, z + half * 0.5), "door"); s.solid(Vector3(0.2, tall, half - 0.06), Vector3(x, tall * 0.5, z + half * 0.5)); s.post(Vector3(x, 0, z - 0.02), tall + 0.2, 0.10, "wood", 8)
		for q in [0.5, tall * 0.5, tall - 0.4]: s.box(Vector3(0.19, 0.16, half - 0.10), Vector3(x, q, z + half * 0.5), "bronze")
		if s.low: continue
		for j in 5: for i in 4: s.egg(Vector3(x - e * 0.08, 0.9 + j * (tall - 1.5) / 4.0, z + 0.35 + i * (half - 0.75) / 3.0), Vector3(0.05, 0.075, 0.075), "gold", Basis.IDENTITY, 7, 4)
		var ring := PackedVector3Array(); for i in 13: ring.append(Vector3(x - e * 0.13, 1.42 + cos(TAU * i / 12.0) * 0.17, z + half - 0.42 + sin(TAU * i / 12.0) * 0.17))
		s.tube(ring, 0.026, "bronze", 6); s.egg(Vector3(x - e * 0.10, 1.62, z + half - 0.42), Vector3(0.07, 0.13, 0.11), "bronze")      # (a ram, with a ring big enough for a hoof)


## A long cloth down the front of something, on a pole.
static func _cloth(s, _r, top: Vector3, wide: float, long: float, paint: String) -> void:
	s.beam(top - Vector3(wide * 0.62, 0, 0), top + Vector3(wide * 0.62, 0, 0), 0.07, 0.07, "gold"); s.hang(top.y, 0.0, 0.10); var n := 4 if s.low else 12
	var rows := range(n + 1).map(func(j): var v := float(j) / n; return [-0.5, -0.25, 0.0, 0.25, 0.5].map(func(u): return top + Vector3(u * wide, -v * long - (0.35 * (0.5 - absf(u)) * 2.0 if j == n else 0.0), 0.05 + 0.05 * sin(u * 9.0 + v * 4.0) * v + LEAN * v * long)))
	s.sheet(rows, paint, true)
	for u in [0, 4]:
		var f := PackedVector3Array(); for l in rows: f.append(l[u] + Vector3(0, 0, 0.01))
		s.tube(f, 0.028, "gold", 4)
	if not s.low:                                                                # a honey pot, sewn on in gold
		var c := top + Vector3(0, -long * 0.42, 0.10 + LEAN * long * 0.42); s.egg(c, Vector3(0.27, 0.25, 0.03), "gold", Basis.IDENTITY, 16, 6); s.box(Vector3(0.34, 0.09, 0.05), c + Vector3(0, 0.25, 0), "gold"); s.box(Vector3(0.44, 0.06, 0.05), c + Vector3(0, 0.33, 0), "gold"); s.egg(c + Vector3(0, -0.02, 0.02), Vector3(0.13, 0.11, 0.03), paint, Basis.IDENTITY, 12, 5)
	s.unhang()
