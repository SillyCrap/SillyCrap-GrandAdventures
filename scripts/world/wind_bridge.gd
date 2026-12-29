extends RefCounted
## A long bridge that hangs: planks on two ropes as thick as your leg, slung from a gate at either end, with flags and lanterns along it. For where there's nothing to stand a pier on.
##
##   var line := WIND_BRIDGE.put(parent, from, to, {"wide": 4.6, "sag": 0.5, "names": ["EAST ISLAND", ""]})      gives the middle of what you walk on
##
## [parent] has to be something solid (a StaticBody3D or an AnimatableBody3D): the deck goes in as one shape, with no seams for square feet to catch on. "gates": [false, true] leaves
## the first one out, for a place that has its own. "low" 0.9 makes the gates that much lower, where something goes over them.
## "back" [3.36, 1.5] is how far behind each gate the ropes are tied down.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const PLACE := {"rock": 0.5, "snow": 0.4, "cold": 0.4, "wind": 0.8}
const RED := {"post": Color("a82a1f"), "trim": Color("8a2018"), "trim2": Color("2f6f7c"), "door": Color("3a2016")}
const EACH := 1.6                                                        # from hanger to hanger
const HIGH := 5.05                                                       # the big ropes: how high at the gates, and in the middle
const LOW := 1.45
const BACK := 3.36                # and behind the gate, to where the ropes are tied down


static func put(parent: CollisionObject3D, from: Vector3, to: Vector3, o := {}) -> PackedVector3Array:
	var wide: float = o.get("wide", 4.6); var low: float = o.get("low", 0.0); var sag: float = o.get("sag", 0.5); var long := Vector2(to.x - from.x, to.z - from.z).length(); var n := maxi(4, roundi(long / EACH)); var line := PackedVector3Array(); var here := PackedVector3Array()
	for i in n + 1: var t := float(i) / n; line.append(from.lerp(to, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)); here.append(line[-1] - from + Vector3.UP * 3.0)
	var order := {"style": "dock", "seed": o.get("seed", 1), "place": PLACE, "tiles": "grey"}
	var it := MAKER.own("wind bridge %s" % hash([here, wide, low] if low > 0.0 else [here, wide]), order, _span.bind(here, wide, HIGH - low), 150.0); it.name = "WindBridge"; it.position = from - Vector3.UP * 3.0; parent.add_child(it)
	_solid(parent, line, wide); var way := Vector3(to.x - from.x, 0, to.z - from.z).normalized(); var gates: Array = o.get("gates", [true, true]); var names: Array = o.get("names", ["", ""])
	for e in 2:
		if not gates[e]: continue
		var g := gate(wide, names[e], order.seed + e, low, o.get("back", [BACK, BACK])[e]); g.transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + (PI if e == 0 else 0.0)), (from if e == 0 else to)); parent.add_child(g)
	return line


## The gate the ropes go over: two posts on stone feet, two beams and a roof. It faces +Z, off the bridge; the ropes come from behind it. On its own for a quay to have one too.
static func gate(wide: float, called := "", seed_ := 1, low := 0.0, back := BACK) -> Node3D:
	var g := MAKER.own("wind bridge's gate %.2f" % wide + (" %.2f" % low if low > 0.0 else "") + (" tied %.2f" % back if back != BACK else ""), {"style": "dock", "seed": seed_, "place": PLACE, "tiles": "grey", "colours": RED, "age": 0.3}, _gate.bind(wide, low, back), 130.0); g.name = "WindBridgeGate"
	if called != "":
		for behind in 2:
			var l := Label3D.new(); l.text = called; l.font_size = 64; l.pixel_size = minf(0.0052, 1.72 / maxf(ThemeDB.fallback_font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 1.0)); l.outline_size = 0; l.modulate = Color("f2dca6"); l.position = Vector3(0, 4.02 - low, 0.085 * (1 - 2 * behind)); l.rotation.y = PI * behind; l.double_sided = false; l.visibility_range_end = 45.0; g.add_child(l)
	return g


static func _side(l: PackedVector3Array, i: int) -> Vector3: var way := l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]; way.y = 0.0; return way.normalized().cross(Vector3.UP)


static func _span(s, r: RandomNumberGenerator, look: Dictionary, p, l: PackedVector3Array, wide: float, high := HIGH) -> void:
	var half := wide * 0.5; var n := l.size() - 1; var out := half + 0.14; var rope := func(i: int, e: float, up: float) -> Vector3: return l[i] + _side(l, i) * e * out + Vector3.UP * up
	for i in n:                                                                 # planks: no two alike, and one or two that somebody's had to mend
		var a := l[i]; var b := l[i + 1]; var each := roundi(a.distance_to(b) / 0.32); var q := _side(l, i)
		if s.low: s.beam(a - Vector3.UP * 0.045, b - Vector3.UP * 0.045, wide, 0.09, "wood"); continue
		for k in each:
			var c := a.lerp(b, (k + 0.5) / each) - Vector3.UP * (0.045 + r.randf() * 0.014); s.another(); var x0: float = half + r.randf_range(-0.10, 0.10); var x1: float = half + r.randf_range(-0.10, 0.10); s.beam(c - q * x0, c + q * x1, a.distance_to(b) / each - r.randf_range(0.012, 0.03), 0.085, "wood" if r.randf() < 0.8 else "floor" if r.randf() < 0.7 else "under")
	for e in [-1.0, 1.0]:                                                       # what it lies on
		for x in [half - 0.22, half * 0.36]:
			var under := PackedVector3Array(); for i in range(0, n + 1, 2 if s.low else 1): under.append(l[i] + _side(l, i) * e * x - Vector3.UP * 0.20)
			s.tube(under, 0.085, "bark", 5 if s.low else 8)
	for i in range(0, n + 1, 2): s.tube(PackedVector3Array([l[i] - _side(l, i) * (out + 0.18) - Vector3.UP * 0.35, l[i] + _side(l, i) * (out + 0.18) - Vector3.UP * 0.35]), 0.095, "bark", 6 if s.low else 9)
	for e in [-1.0, 1.0]:
		var big := PackedVector3Array(); var hand := PackedVector3Array(); var knee := PackedVector3Array()
		for i in n + 1: var t := float(i) / n; var y := LOW + (high - LOW) * pow(2.0 * t - 1.0, 2.0); big.append(rope.call(i, e, y)); var give: float = (0.05 if i % 2 else 0.0); hand.append(rope.call(i, e, 0.98 - give)); knee.append(rope.call(i, e, 0.50 - give))
		s.tube(big, 0.085, "rope", 6 if s.low else 11); s.tube(hand, 0.042, "rope", 4 if s.low else 7)
		if not s.low: s.tube(knee, 0.030, "rope", 6)
		for i in range(1, n):
			if s.low and i % 2: continue
			s.tube(PackedVector3Array([big[i], rope.call(i, e, -0.35)]), 0.026, "rope", 4 if s.low else 6)
			if s.low: continue
			s.tube(PackedVector3Array([big[i] - (big[i + 1] - big[i]).normalized() * 0.10, big[i] + (big[i + 1] - big[i]).normalized() * 0.10]), 0.115, "straw", 8)                        # (lashed on)
			if i % 2 == 0: s.tube(PackedVector3Array([hand[i] + Vector3.UP * 0.06, hand[i] - Vector3.UP * 0.06]), 0.066, "straw", 7)
		for i in range(1, n - 1):                                                 # flags, on a line of their own under the rope, till there's no room for them over your head
			if big[i].y - l[i].y < 2.35: continue
			for k in 3:
				var at := big[i].lerp(big[i + 1], (k + 0.5) / 3.0) - Vector3.UP * 0.07; var way := (big[i + 1] - big[i]).normalized() * 0.17; var long := r.randf_range(0.34, 0.46); s.another(); s.hang(at.y, 0.30, 0.9)
				_flag(s, at, way, long, ["banner", "cloth_blue", "cream", "cloth_green", "petal"][(i * 3 + k) % 5]); s.unhang()
		for i in range(3, n - 1, 5):                                              # and a lantern now and then, outside the ropes where nobody walks into it
			var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, rope.call(i, e, big[i].y - l[i].y) + _side(l, i) * e * 0.22 - Vector3.UP * 0.06); PIECES._hanging_round_lantern(s, Vector3.ONE * 0.8, r, look); s.at = was
	if s.snow > 0.05 and not s.low:                                              # snow along the edges, where nobody treads
		s.drift = true
		for i in range(1, n, 2): for e in [-1.0, 1.0]: if r.randf() < 0.7: s.another(); s.cushion(Vector2(r.randf_range(0.4, 0.8), r.randf_range(0.9, 1.7)), l[i] + _side(l, i) * e * (half - 0.32), s.snow * 0.16)
		s.drift = false


static func _flag(s, at: Vector3, way: Vector3, long: float, finish: String) -> void:
	var rows := []
	for k in 4: var t := k / 3.0; rows.append(PackedVector3Array([at - way * (1.0 - 0.1 * t) - Vector3.UP * long * t, at - Vector3.UP * long * (t * 1.04), at + way * (1.0 - 0.1 * t) - Vector3.UP * long * t]))
	s.sheet(rows, finish); s.sheet(rows, finish, true)


static func _gate(s, r: RandomNumberGenerator, look: Dictionary, _p, wide: float, low := 0.0, back := BACK) -> void:
	var x := wide * 0.5 + 0.14; var off := 0.0 if back > 2.4 or back < 1.4 else 0.55      # (close by, the stones stand further out, clear of the legs. Closer still, and they're right behind them)
	for e in [-1.0, 1.0]:
		s.another(); s.box(Vector3(1.10, 1.9, 1.24), Vector3(e * (x + 0.10), -0.55, 0), "stone"); s.box(Vector3(1.26, 0.16, 1.40), Vector3(e * (x + 0.10), 0.44, 0), "trim_stone"); s.solid(Vector3(0.62, 6.0 - low, 0.62), Vector3(e * (x + 0.12), 2.9 - low * 0.5, 0)); s.solid(Vector3(1.10, 1.9, 1.24), Vector3(e * (x + 0.10), -0.55, 0))
		s.box(Vector3(0.50, 5.05 - low, 0.50), Vector3(e * (x + 0.12), 3.00 - low * 0.5, 0), "post"); s.box(Vector3(0.62, 0.30, 0.62), Vector3(e * (x + 0.12), 0.66, 0), "bronze"); s.box(Vector3(0.58, 0.12, 0.58), Vector3(e * (x + 0.12), 3.30 - low, 0), "bronze")
		s.beam(Vector3(e * (x - 0.1), 3.72 - low, 0), Vector3(e * (x - 0.82), 4.52 - low, 0), 0.16, 0.18, "trim")                                   # a knee up to the beam
		for z in [-1.0, 1.0]: s.beam(Vector3(e * (x + 0.12), 1.9, z * 0.24), Vector3(e * (x + 0.12), 0.40, z * 0.98), 0.17, 0.17, "post")          # and a leg each way, against the pull
		s.tube(PackedVector3Array([Vector3(e * x, HIGH + 0.02 - low, -0.75), Vector3(e * x, HIGH + 0.16 - low, -0.30), Vector3(e * x, HIGH + 0.20 - low, 0.0), Vector3(e * x, HIGH + 0.14 - low, 0.32), Vector3(e * (x + 0.02), 4.30 - low, minf(0.78, back * 0.4)), Vector3(e * (x + 0.10 + off * 0.6), 2.2, back * 0.61), Vector3(e * (x + 0.18 + off), 0.30, back - 0.16)]), 0.085, "rope", 6 if s.low else 11)      # the rope, over the top and down to its stone
		x += off; s.another(); s.egg(Vector3(e * (x + 0.20), 0.10, back), Vector3(0.66, 0.42, 0.58), "cliff", Basis(Vector3.UP, e * 0.4), 9, 7); s.solid(Vector3(1.0, 0.8, 0.9), Vector3(e * (x + 0.20), 0.1, back))
		s.tube(PackedVector3Array([Vector3(e * (x + 0.20) - 0.30, 0.30, back - 0.18), Vector3(e * (x + 0.20) - 0.24, 0.58, back - 0.14), Vector3(e * (x + 0.20), 0.62, back - 0.12), Vector3(e * (x + 0.20) + 0.24, 0.58, back - 0.14), Vector3(e * (x + 0.20) + 0.30, 0.30, back - 0.18)]), 0.10, "rope", 8); x -= off
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(e * (x + 0.12), 4.62 - low, 0.62)); PIECES._hanging_round_lantern(s, Vector3.ONE, r, look); s.at = was
	s.box(Vector3(wide + 1.9, 0.34, 0.36), Vector3(0, 4.66 - low, 0), "trim"); s.box(Vector3(wide + 1.3, 0.26, 0.30), Vector3(0, 5.42 - low, 0), "trim"); s.box(Vector3(wide + 0.5, 0.42, 0.12), Vector3(0, 5.05 - low, 0), "trim2")
	for k in 5: s.box(Vector3(0.16, 0.44, 0.30), Vector3((k - 2) * (wide + 0.2) / 5.0, 5.05 - low, 0), "gold" if k % 2 == 0 else "trim")
	PIECES._little_roof(s, wide + 3.0, 2.2, 5.62 - low); s.hang(4.5 - low, 0.05, 0.03)
	for e in [-1.0, 1.0]: s.box(Vector3(0.03, 0.26, 0.03), Vector3(e * 0.85, 4.38 - low, 0), "dark")
	s.box(Vector3(2.2, 0.50, 0.12), Vector3(0, 4.02 - low, 0), "door"); for y in [3.77 - low, 4.27 - low]: s.box(Vector3(2.32, 0.06, 0.16), Vector3(0, y, 0), "gold")
	s.unhang(); s.lamps.append([s.at * Vector3(0, 3.6 - low, 0.9), 0.9, 9.0])


## One closed skin for the planks, and a wall along either side.
static func _solid(parent: CollisionObject3D, l: PackedVector3Array, wide: float) -> void:
	var f := PackedVector3Array(); var h := wide * 0.5 + 0.10
	for i in l.size() - 1:
		var a := l[i]; var b := l[i + 1]; var p := _side(l, i) * h; var q := _side(l, i + 1) * h; const D := Vector3(0, -0.45, 0)
		if i == 0: a -= (b - a).normalized() * 0.5
		if i == l.size() - 2: b += (b - a).normalized() * 0.5
		f.append_array([a - p, b - q, b + q, a - p, b + q, a + p, a - p + D, b + q + D, b - q + D, a - p + D, a + p + D, b + q + D])
		for e in [-1.0, 1.0]:
			var u: Vector3 = a + _side(l, i) * e * (wide * 0.5 + 0.12); var v: Vector3 = b + _side(l, i + 1) * e * (wide * 0.5 + 0.12); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(0.14, 1.5, u.distance_to(v)); c.shape = x; c.transform = Transform3D(Basis.looking_at(v - u), (u + v) * 0.5 + Vector3.UP * 0.32); parent.add_child(c)
	var deck := CollisionShape3D.new(); deck.name = "WindBridgeDeck"; var solid := ConcavePolygonShape3D.new(); solid.backface_collision = true; solid.set_faces(f); deck.shape = solid; parent.add_child(deck)
