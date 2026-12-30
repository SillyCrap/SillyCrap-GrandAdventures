extends RefCounted
## A moon bridge: one round arch over a gorge, as high as it's wide, laid of dressed stone, with a walk over the top that goes up and comes down again.
##
##   const MOON := preload("res://scripts/buildings/moon_bridge.gd")
##   MOON.put(parent, Vector3(-94.6, 71.2, -431.4), Vector3(-112.6, 71.6, -437), {"arch": 7.2, "spring": 63.4, "foot": [59.0, 59.0]})
##
## The two ends are the middle of its deck, in the parent's metres. What an order can say:
##   wide 4.8, walls and all      rise 1.3 how much higher the middle is      arch how far from the middle its opening goes (at the most)      spring how high up the arch begins (the parent's metres)
##   foot [at the start, at the end] how far down its two ends go      seed      place      name      moss 0..1
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const STONE := {"stone": Color("6d757c"), "trim_stone": Color("7e868b"), "quoin": Color("8c9399"), "hewn": Color("7c848b"), "flag": Color("8d9297"), "masonry": Color("565c62")}
const ROADS := preload("res://scripts/land/bridge.gd")


static func put(parent: Node, from: Vector3, to: Vector3, o := {}) -> Node3D:
	var way := Vector2(to.x - from.x, to.z - from.z); var long := way.length(); way /= long; var mid := (from + to) * 0.5; var foot: Array = o.get("foot", [mid.y - 12.0, mid.y - 12.0]); var q := {"arch": 7.0, "rise": 1.3, "wide": 4.8}.merged(o, true)
	var spring: float = o.get("spring", mid.y - q.arch - 1.2) - mid.y; var feet := [foot[0] - mid.y, foot[1] - mid.y]
	var dry = o.get("place", "snowfield"); if dry is Dictionary: dry = dry.merged({"mud": 0.0}, true)       # (mud's splashed up from nought, and most of this hangs below that)
	var node := MAKER.own("moon bridge %d" % hash([snappedf(long, 0.01), snappedf(to.y - from.y, 0.01), q.arch, q.rise, q.wide, snappedf(spring, 0.01), feet]), {"style": "temple", "place": dry, "seed": o.get("seed", 1), "colours": o.get("colours", STONE)}, func(s, r, _look, p): _draw(s, r, p, long, to.y - from.y, q, spring, feet), 170.0)
	node.name = o.get("name", "MoonBridge"); node.position = mid; node.rotation.y = atan2(-way.y, way.x); parent.add_child(node); return node


## Along x, with the middle of its deck's ends at nothing.
static func deck(x: float, long: float, climb: float, rise: float) -> float: var u := clampf(2.0 * x / long, -1.0, 1.0); return climb * x / long + rise * (1.0 - u * u) * (1.0 - 0.25 * u * u)


static func _draw(s, r: RandomNumberGenerator, p, long: float, climb: float, q: Dictionary, spring: float, feet: Array) -> void:
	var hl := long * 0.5; var half: float = q.wide * 0.5; var a: float = q.arch; var top: float = q.rise - 0.95; var tall := top - spring; var n := 24
	s.floor_y = -60.0; s.storey = 100.0
	var pts := PackedVector3Array(); for i in n + 1: var x := lerpf(-hl, hl, float(i) / n); pts.append(Vector3(x, deck(x, long, climb, q.rise), 0))
	# the opening: how high it is over x
	var soffit := func(x: float) -> float: return spring + tall * sqrt(maxf(1.0 - x * x / (a * a), 0.0)) if absf(x) < a else -INF
	var many := 12 if s.low else 26; var arch := []
	for i in many + 1: var g := PI * i / many; arch.append(Vector2(-cos(g) * a, spring + sin(g) * tall))
	# its underside: rows of long stones from one side to the other, broken in different places (and something dark behind the joints)
	var under := []; for c in arch: var o := Vector2(c.x / a, (c.y - spring) / tall).normalized() * 0.09; under.append([Vector3(c.x + o.x, c.y + o.y, -half + 0.2), Vector3(c.x + o.x, c.y + o.y, half - 0.2)])
	s.sheet(under, "masonry")
	for i in many:
		var c0: Vector2 = arch[i]; var c1: Vector2 = arch[i + 1]; var g := PI * (i + 0.5) / many; var out := Vector2(-cos(g) * tall, sin(g) * a).normalized(); var gap := (c1 - c0).normalized() * 0.014; var z := -half + 0.16
		while z < half - 0.17:
			var w := minf(half - 0.16 - z, r.randf_range(0.8, 1.5)); if half - 0.16 - z - w < 0.35: w = half - 0.16 - z
			var up := out * (0.13 + r.randf_range(-0.025, 0.02)); s.another(); s.beam(Vector3(c0.x + gap.x + up.x, c0.y + gap.y + up.y, z + w * 0.5), Vector3(c1.x - gap.x + up.x, c1.y - gap.y + up.y, z + w * 0.5), w - 0.03, 0.26, "hewn"); z += w
	for e: float in [-1.0, 1.0]:
		var low: float = feet[0 if e < 0 else 1]; var inn := []
		inn.append([Vector3(e * a, low, half - 0.04), Vector3(e * a, low, -half + 0.04)]); inn.append([Vector3(e * a, spring, half - 0.04), Vector3(e * a, spring, -half + 0.04)]); s.sheet(inn, "masonry", e > 0)
		for z: float in [-1.0, 1.0]:                                        # (a face on each side, set back a little: the stones stand out of it)
			var rows := []; var m := 8
			for i in m + 1:
				var x := lerpf(0.0, hl + 1.6, float(i) / m) * e; var y1 := deck(clampf(x, -hl, hl), long, climb, q.rise) - 0.12; var y0 := low if absf(x) >= a else float(soffit.call(x)); rows.append([Vector3(x, y1, z * (half - 0.10)), Vector3(x, lerpf(y1, y0, 0.5), z * (half - 0.10)), Vector3(x, y0, z * (half - 0.10))])
			s.sheet(rows, "masonry", e * z < 0)
			s.sheet([[Vector3(e * a, spring + 0.6, z * (half - 0.11)), Vector3(e * a, low, z * (half - 0.11))], [Vector3(e * (hl + 1.6), spring + 0.6, z * (half - 0.11)), Vector3(e * (hl + 1.6), low, z * (half - 0.11))]], "masonry", e * z > 0)
		# (what a goat bumps into down there)
		var thick := hl + 1.6 - a; s.solid(Vector3(thick, spring - low + 1.4, q.wide), Vector3(e * (a + thick * 0.5), (spring + 1.4 + low) * 0.5, 0))
	if not s.low:
		# dressed stones in courses, none quite as long or as flush as the next
		for z: float in [-1.0, 1.0]:
			var y: float = minf(feet[0], feet[1])
			while y < q.rise:
				var high := r.randf_range(0.40, 0.52); var x := -hl - 1.6 - r.randf() * 0.6
				while x < hl + 1.6:
					var w := r.randf_range(0.75, 1.35); var x0 := maxf(x, -hl - 1.6); var x1 := minf(x + w, hl + 1.6); x += w; var c := (x0 + x1) * 0.5; var y0 := y; var y1 := y + high
					if y1 < feet[0 if c < 0 else 1] or x1 - x0 < 0.2: continue
					y1 = minf(y1, deck(clampf(c, -hl, hl), long, climb, q.rise) - 0.16)
					if y1 < spring and absf(x0) < a and absf(x1) < a: continue
					if y0 < spring and absf(c) < a + (x1 - x0) * 0.5:                # (cut off at the pier's edge)
						if c > 0: x0 = maxf(x0, a)
						else: x1 = minf(x1, -a)
					var need: float = maxf(maxf(soffit.call(x0), soffit.call(x1)), soffit.call(c))
					if y1 > spring and need > -INF: y0 = maxf(y0, need + 0.42)
					if x1 - x0 < 0.16 or y1 - y0 < 0.10: continue
					s.another(); var out := r.randf_range(-0.035, 0.05); s.box(Vector3(x1 - x0 - 0.028, y1 - y0 - 0.026, 0.24), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z * (half - 0.12 + out)), "quoin")
				y += high
	# the ring: wedge stones, every other one longer and further out, and a big one at the top with a face on it
	for z: float in [-1.0, 1.0]:
		for i in many:
			var c0: Vector2 = arch[i]; var c1: Vector2 = arch[i + 1]; var g := PI * (i + 0.5) / many; var out := Vector2(-cos(g) * tall, sin(g) * a).normalized(); var deep := 0.72 if i % 2 else 0.54; var wide := 0.42 if i % 2 else 0.36; var o := out * (deep * 0.5 - 0.02); var m0 := c0 + o * 1.0; var m1 := c1 + o * 1.0; var gap := (m1 - m0).normalized() * 0.022
			s.another(); s.beam(Vector3(m0.x + gap.x, m0.y + gap.y, z * (half + 0.02)), Vector3(m1.x - gap.x, m1.y - gap.y, z * (half + 0.02)), wide, deep, "hewn" if i % 2 else "quoin")
		if not s.low: s.egg(Vector3(0, top + 0.34, z * (half + 0.12)), Vector3(0.34, 0.40, 0.22), "stone"); s.egg(Vector3(0, top + 0.20, z * (half + 0.28)), Vector3(0.17, 0.15, 0.17), "stone"); for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.16, top + 0.62, z * (half + 0.16)), Vector3(e * 0.38, top + 0.82, z * (half + 0.16)), Vector3(e * 0.56, top + 0.66, z * (half + 0.18)), Vector3(e * 0.52, top + 0.42, z * (half + 0.22))]), 0.07, "stone", 7)
	# a course that stands out under the deck, and the deck
	for z: float in [-1.0, 1.0]:
		for i in n: s.beam(pts[i] + Vector3(0, -0.22, z * (half + 0.03)), pts[i + 1] + Vector3(0, -0.22, z * (half + 0.03)), 0.36, 0.20, "stone")
	ROADS._slabs(s, r, pts, half - 0.30); ROADS._walls(s, r, pts, half, "stone", p)
	for i in pts.size() - 1:                                                 # (the railing stands on a kerb: no daylight under it)
		for e: float in [-1.0, 1.0]: s.beam(pts[i] + ROADS._side(pts, i) * e * (half - 0.16) + Vector3.UP * 0.02, pts[i + 1] + ROADS._side(pts, i + 1) * e * (half - 0.16) + Vector3.UP * 0.02, 0.36, 0.40, "stone")
