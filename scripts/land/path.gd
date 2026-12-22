extends RefCounted
## A line over the land that things follow: a river, a road, a tunnel. It's kept as short straight pieces, each end with a level
## (metres up), and it can say very quickly how near a spot is to it.

const SHORT := 1.5                        # metres to a piece

var at := PackedVector2Array()
var y := PackedFloat32Array()             # the level at each point
var run := PackedFloat32Array()           # how far along each is
var _near := {}                           # square of ground -> the pieces that matter there
var _reach := 0.0


## A smooth line through [points] (Vector2, or Vector3 with a level you insist on). [wander] metres of wobble.
static func through(points: Array, wander := 0.0, seed_ := 0) -> RefCounted:
	var it = load("res://scripts/land/path.gd").new(); var p := PackedVector2Array()
	for q in points: p.append(Vector2(q.x, q.z) if q is Vector3 else q)
	if p.size() < 2: it.at = p; return it
	var noise := FastNoiseLite.new(); noise.seed = seed_; noise.frequency = 0.02; var line := PackedVector2Array()
	for i in p.size() - 1:
		var a := p[maxi(i - 1, 0)]; var b := p[i]; var c := p[i + 1]; var e := p[mini(i + 2, p.size() - 1)]; var n := maxi(1, ceili(b.distance_to(c) / SHORT))
		for k in n: line.append(b.cubic_interpolate(c, b - (c - b) if i == 0 else a, c + (c - b) if i == p.size() - 2 else e, float(k) / n))
	line.append(p[-1]); it.at = line; it._measure(); var long: float = it.run[-1]
	if wander > 0.0:
		var moved := line.duplicate()
		for i in line.size():
			var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized(); var s: float = it.run[i]; var ends := smoothstep(0.0, wander * 4.0, s) * smoothstep(0.0, wander * 4.0, long - s)
			moved[i] = line[i] + way.orthogonal() * noise.get_noise_1d(s) * wander * 1.8 * ends
		it.at = moved
	it.even(); return it


## Take the kinks out and make the pieces the same length again.
func even(rounds := 0) -> void:
	for k in rounds:
		var was := at.duplicate()
		for i in range(1, at.size() - 1): at[i] = was[i] * 0.5 + (was[i - 1] + was[i + 1]) * 0.25
	_measure(); var long := run[-1]; var n := maxi(1, roundi(long / SHORT)); var out := PackedVector2Array(); var k := 0
	for i in n + 1:
		var s := long * i / n
		while k < at.size() - 2 and run[k + 1] < s: k += 1
		out.append(at[k].lerp(at[k + 1], clampf((s - run[k]) / maxf(run[k + 1] - run[k], 0.0001), 0.0, 1.0)))
	at = out; _measure(); y.resize(at.size()); _near.clear()


func _measure() -> void:
	run.resize(at.size()); run[0] = 0.0
	for i in range(1, at.size()): run[i] = run[i - 1] + at[i].distance_to(at[i - 1])


func long() -> float: return run[-1] if run.size() else 0.0


## Everything within [reach] metres of it can be asked for with near().
func ready(reach: float) -> void:
	_reach = reach; _near.clear(); var cell := maxf(reach, 6.0)
	for i in at.size() - 1:
		var lo := (at[i].min(at[i + 1]) - Vector2.ONE * reach) / cell; var hi := (at[i].max(at[i + 1]) + Vector2.ONE * reach) / cell
		for gx in range(floori(lo.x), floori(hi.x) + 1):
			for gz in range(floori(lo.y), floori(hi.y) + 1):
				var key := Vector2i(gx, gz)
				if not _near.has(key): _near[key] = PackedInt32Array()
				_near[key].append(i)


## [how far off, which point (whole number and a bit), which side: + is left of the way it goes], or nothing if it's out of reach.
func near(p: Vector2) -> Vector3:
	var best := INF; var where := 0.0; var side := 1.0; var cell := maxf(_reach, 6.0); var some = _near.get(Vector2i(floori(p.x / cell), floori(p.y / cell)))
	if some == null: return Vector3(INF, 0, 1)
	for i: int in some:
		var a := at[i]; var ab := at[i + 1] - a; var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0); var off := p - a - ab * t; var d := off.length_squared()
		if d < best: best = d; where = i + t; side = signf(ab.x * off.y - ab.y * off.x)
	best = sqrt(best)
	return Vector3(best, where, side) if best <= _reach else Vector3(INF, 0, 1)


func level(where: float) -> float:
	var i := clampi(int(where), 0, y.size() - 2); return lerpf(y[i], y[i + 1], where - i)


func spot(where: float) -> Vector2:
	var i := clampi(int(where), 0, at.size() - 2); return at[i].lerp(at[i + 1], where - i)


func way(where: float) -> Vector2:
	var i := clampi(int(where), 0, at.size() - 2); return (at[mini(i + 2, at.size() - 1)] - at[maxi(i - 1, 0)]).normalized()


## How sharply it's bending there: + to the left, 1 is a turn as tight as its own reach.
func bend(where: float) -> float:
	var i := clampi(roundi(where), 3, at.size() - 4) if at.size() > 7 else -1
	return 0.0 if i < 0 else clampf((at[i] - at[i - 3]).angle_to(at[i + 3] - at[i]) * 1.4, -1.0, 1.0)


## The levels nearest to [raw] that never climb or fall faster than [steep] (a rise over a run). Cuts and fills come out about equal.
func grade(raw: PackedFloat32Array, steep: float, fixed := {}) -> void:
	var n := raw.size(); var lo := raw.duplicate(); var hi := raw.duplicate()
	for i in fixed: lo[i] = fixed[i]; hi[i] = fixed[i]
	for q in [lo, hi]:
		var s := 1.0 if q == lo else -1.0                                   # (the highest line under it all, and the lowest over it)
		for i in range(1, n): var most: float = q[i - 1] + s * steep * (run[i] - run[i - 1]); q[i] = minf(q[i], most) if s > 0.0 else maxf(q[i], most)
		for i in range(n - 2, -1, -1): var most: float = q[i + 1] + s * steep * (run[i + 1] - run[i]); q[i] = minf(q[i], most) if s > 0.0 else maxf(q[i], most)
		if s > 0.0: lo = q
		else: hi = q
	y.resize(n)
	for i in n: y[i] = (lo[i] + hi[i]) * 0.5
	for k in 6:
		var was := y.duplicate()
		for i in range(1, n - 1): if not fixed.has(i): y[i] = was[i] * 0.5 + (was[i - 1] + was[i + 1]) * 0.25
