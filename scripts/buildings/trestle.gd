extends RefCounted
## A trestle: a bridge on timber legs as long as they have to be, each one standing on the ground that's really there, braced against the wind every few metres. For a road or a railway
## over a gorge you can see the bottom of.
##
##   const TRESTLE := preload("res://scripts/buildings/trestle.gd")
##   TRESTLE.put(parent, Vector3(36, 21.6, -245), Vector3(51, 21.6, -250), {"bed": func(x, z): return ground_y(x, z)})
##
## The two ends are the middle of what you walk on, in the parent's metres; it goes straight, and may slope. What an order can say:
##   bed    func(x, z) -> how high the ground is there, for its legs to stand on. It has to be given
##   wide   3.4      each  from one row of legs to the next, about (3.8)      seed 1      place "marsh" (buildings/places.gd)      name
##   lamps  a lantern on every so many posts, turn and turn about (3; 0 none)      rail  false leaves it off (a railway's has none)
## Its rail stops you walking off, and you can jump over it. What you walk on is one flat piece, with nothing for square feet to catch on.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const STOREY := 3.7                               # from one level of bracing to the next
const LEAN := 0.17                                # how far the outer legs spread, for every metre down
const POST := 1.95


static func put(parent: Node, from: Vector3, to: Vector3, o := {}) -> Node3D:
	var way := Vector2(to.x - from.x, to.z - from.z); var long := way.length(); way /= long; var wide: float = o.get("wide", 3.4); var bed: Callable = o.bed; var n := maxi(1, roundi(long / float(o.get("each", 3.8)))); var side := Vector2(-way.y, way.x); var rows := []
	for i in range(1, n):                                                        # [how far along, its four feet: how far out, how high the ground is there]
		var x := long * i / n; var top := lerpf(from.y, to.y, x / long); var at := Vector2(from.x, from.z) + way * x; var feet := []
		for z: float in [-wide * 0.5 + 0.10, -0.62, 0.62, wide * 0.5 - 0.10]:
			var out := z
			for k in 5: var g: float = bed.call(at.x + side.x * out, at.y + side.y * out); out = z + signf(z) * maxf(top - g, 0.0) * (LEAN if absf(z) > 1.0 else LEAN * 0.30)
			feet.append([out, snappedf(bed.call(at.x + side.x * out, at.y + side.y * out) - from.y, 0.05)])
		if minf(feet[1][1], feet[2][1]) < top - from.y - 1.1: rows.append([x, feet])
	var node := MAKER.own("trestle %d" % hash([long, to.y - from.y, wide, rows, o.get("lamps", 3), o.get("rail", true)]), {"style": "dock", "place": o.get("place", "marsh"), "seed": o.get("seed", 1)}, _draw.bind(long, to.y - from.y, wide, rows, o), 120.0)
	node.name = o.get("name", "Trestle"); node.position = from; node.rotation.y = atan2(-way.y, way.x); parent.add_child(node); return node


## Along +x from where it starts.
static func _draw(s, r: RandomNumberGenerator, look: Dictionary, p, long: float, rise: float, wide: float, rows: Array, o: Dictionary) -> void:
	var half := wide * 0.5; var sides := 5 if s.low else 9; var on := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, rise * x / long + y, z)
	s.floor_y = -60.0; s.storey = 100.0                                          # (it's one thing from top to bottom, not a storey: no dirt or snow creeps up its legs)
	# what you walk on
	if s.low: s.beam(on.call(-0.5, -0.04, 0), on.call(long + 0.5, -0.04, 0), wide + 0.3, 0.09, "wood")
	else:
		var x := -0.5
		while x < long + 0.5: var w := r.randf_range(0.24, 0.33); s.another(); var a := half + r.randf_range(0.05, 0.22); var b := half + r.randf_range(0.05, 0.22); var y := -0.045 - r.randf() * 0.012; s.beam(on.call(x + w * 0.5, y, -a), on.call(x + w * 0.5, y + r.randf_range(-0.008, 0.008), b), w - r.randf_range(0.012, 0.04), 0.085, ["floor", "floor", "wood", "under"][r.randi() % 4]); x += w
	for z: float in [-half + 0.22, -0.5, 0.5, half - 0.22]: s.beam(on.call(-0.9, -0.29, z), on.call(long + 0.9, -0.29, z), 0.20, 0.38, "bark")
	for e: float in [-1.0, 1.0]: s.beam(on.call(-0.4, 0.09, e * (half - 0.02)), on.call(long + 0.4, 0.09, e * (half - 0.02)), 0.17, 0.17, "wood")
	s.ramp(on.call(-0.8, 0.0, 0), on.call(long + 0.8, 0.0, 0), wide + 0.2)
	# its legs, on stone feet, with a sill across the top of them
	var tops := [-half + 0.10, -0.62, 0.62, half - 0.10]
	for q in rows:
		var x: float = q[0]; s.another(); s.beam(on.call(x, -0.66, -half - 0.55), on.call(x, -0.66, half + 0.55), 0.34, 0.36, "bark")
		for k in 4:
			var foot := Vector3(x, q[1][k][1], q[1][k][0]); var top: Vector3 = on.call(x, -0.8, tops[k]); var deep := top.y - foot.y; if deep < 0.3: continue
			var stout := 0.15 + 0.0035 * deep; var mid := top.lerp(foot, 0.5) + Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.05, 0.05)); s.tube(PackedVector3Array([top + Vector3.UP * 0.1, mid, foot - Vector3.UP * 0.4]), PackedFloat32Array([stout * 0.9, stout, stout * 1.12]), "bark", sides)
			if deep > 3.0:                                                      # (it doesn't stand in the wet)
				var high := 0.45 + 0.05 * minf(deep, 16.0); s.box(Vector3(0.92, high + 1.2, 0.92), foot + Vector3.UP * (high - 1.2) * 0.5, "rubble"); s.solid(Vector3(0.92, high + 1.2, 0.92), foot + Vector3.UP * (high - 1.2) * 0.5)
				if s.snow > 0.05: s.cushion(Vector2(0.98, 0.98), foot + Vector3.UP * high, 0.10 + 0.14 * s.snow)
		for e: float in [-1.0, 1.0]: s.beam(on.call(x, -0.78, e * (half + 0.42)), Vector3(x, _leg(q, 0 if e < 0 else 3, tops, on, -1.75).y, _leg(q, 0 if e < 0 else 3, tops, on, -1.75).z), 0.11, 0.13, "wood")      # (a knee under what sticks out)
		var y := -STOREY; var last := -0.85
		while y > -80.0:
			var a := _leg(q, 0, tops, on, y); var b := _leg(q, 3, tops, on, y); if a == Vector3.INF and b == Vector3.INF: break
			var u := _leg(q, 0, tops, on, last); var v := _leg(q, 3, tops, on, last)
			if a != Vector3.INF and b != Vector3.INF:
				for f in ([0.17] if s.low else [-0.17, 0.17]): s.beam(a + Vector3(f, 0, -0.35), b + Vector3(f, 0, 0.35), 0.09, 0.24, "wood")
				if s.snow > 0.05 and not s.low: s.cushion(Vector2(0.40, absf(b.z - a.z) * 0.8), (a + b) * 0.5 + Vector3.UP * 0.11, 0.05 + 0.10 * s.snow)
				s.beam(u + Vector3(0.19, 0, 0), b + Vector3(0.19, 0, 0), 0.06, 0.20, "wood"); s.beam(v - Vector3(0.19, 0, 0), a - Vector3(0.19, 0, 0), 0.06, 0.20, "wood")
			else:                                                               # (where the rock comes up on one side: whatever still fits)
				var k := 0 if b == Vector3.INF else 3; var c := a if b == Vector3.INF else b; var i := 1 if b == Vector3.INF else 2; var d := _leg(q, i, tops, on, last); if d != Vector3.INF and _leg(q, k, tops, on, last) != Vector3.INF: s.beam(d + Vector3(0.19, 0, 0), c + Vector3(0.19, 0, 0), 0.06, 0.20, "wood")
			last = y; y -= STOREY
	for i in rows.size() - 1:                                                    # and from each row to the next
		for k in [0, 3]:
			var y := -STOREY; var last := -0.85
			while y > -80.0:
				var a := _leg(rows[i], k, tops, on, y); var b := _leg(rows[i + 1], k, tops, on, y); var u := _leg(rows[i], k, tops, on, last); var v := _leg(rows[i + 1], k, tops, on, last); if a == Vector3.INF and b == Vector3.INF: break
				var out := Vector3(0, 0, -0.2 if k == 0 else 0.2)
				if a != Vector3.INF and b != Vector3.INF: s.beam(a + out, b + out, 0.09, 0.22, "wood")
				if u != Vector3.INF and b != Vector3.INF and (i + int(k == 3) + int(-y / STOREY)) % 2 == 0: s.beam(u + out, b + out, 0.07, 0.19, "wood")
				elif v != Vector3.INF and a != Vector3.INF: s.beam(v + out, a + out, 0.07, 0.19, "wood")
				last = y; y -= STOREY
	# the rail
	if o.get("rail", true):
		var n := maxi(2, roundi(long / POST)); var lamps: int = o.get("lamps", 3); var lit := 0
		for e: float in [-1.0, 1.0]:
			var z: float = e * (half + 0.12); var was_top := Vector3.INF
			for i in n + 1:
				var x := long * i / n; var hangs := lamps > 0 and (i + (1 if e > 0 else 1 + lamps / 2)) % lamps == 0 and i > 0 and i < n; var up := 2.25 if hangs else 1.12 + r.randf_range(-0.03, 0.05); s.another()
				var top: Vector3 = on.call(x + r.randf_range(-0.02, 0.02), up, z + r.randf_range(-0.03, 0.03)); s.beam(on.call(x, -0.75, z), top, 0.14, 0.14, "wood"); if s.snow > 0.05: s.cushion(Vector2(0.17, 0.17), top, 0.05 + 0.08 * s.snow)
				if hangs:
					var arm := top + Vector3(0, -0.16, -e * 0.52); s.beam(top + Vector3(0, -0.12, e * 0.14), arm + Vector3(0, 0.03, 0), 0.07, 0.08, "wood"); s.beam(top - Vector3.UP * 0.55, top + Vector3(0, -0.15, -e * 0.34), 0.05, 0.06, "wood"); lit += 1
					var here: Transform3D = s.at; s.at = here * Transform3D(Basis.IDENTITY, arm); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.36, 0.55, 0.36), r, look.merged({"lantern": "lantern" if lit % 2 else "red_lantern"}, true)); s.at = here; s.lamp(arm - Vector3.UP * 0.4)
				var knob: Vector3 = on.call(x, 1.0, z)
				if was_top != Vector3.INF:
					for h: float in [0.0, -0.50]: s.beam(was_top + Vector3(-0.08, h, 0), knob + Vector3(0.08, h, 0), 0.065, 0.13 if h == 0.0 else 0.11, "wood")
					if s.snow > 0.05 and not s.low and r.randf() < 0.8: s.cushion(Vector2(was_top.distance_to(knob) * r.randf_range(0.6, 0.9), 0.10), was_top.lerp(knob, 0.5) + Vector3.UP * 0.06, 0.03 + 0.06 * s.snow)
					s.ramp(was_top - Vector3.UP * 0.02, knob - Vector3.UP * 0.02, 0.22); s.ramp(was_top - Vector3.UP * 0.5, knob - Vector3.UP * 0.5, 0.22); s.solid(Vector3(was_top.distance_to(knob), 1.05, 0.12), was_top.lerp(knob, 0.5) - Vector3.UP * 0.45)
				was_top = knob
	if s.snow > 0.05 and not s.low:                                               # nobody treads along the edges
		s.drift = true
		for i in int(long / 1.1): for e: float in [-1.0, 1.0]: if r.randf() < 0.8: s.another(); s.cushion(Vector2(r.randf_range(0.8, 1.7), r.randf_range(0.35, 0.7)), on.call(0.6 + i * 1.1, 0.0, e * (half - 0.30)), s.snow * 0.15)
		s.drift = false


## Where one of its legs is at some height under the start; INF if that's in the ground.
static func _leg(q: Array, k: int, tops: Array, on: Callable, y: float) -> Vector3:
	var foot := Vector3(q[0], q[1][k][1], q[1][k][0]); var top: Vector3 = on.call(q[0], -0.8, tops[k]); if y < foot.y + 0.5 or foot.y > top.y - 0.6: return Vector3.INF
	return top.lerp(foot, clampf((top.y - y) / (top.y - foot.y), 0.0, 1.0))
