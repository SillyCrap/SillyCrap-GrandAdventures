extends RefCounted
## A wind-and-rain bridge: a roofed walk from one rock to another, on logs that are stacked out from either side, each layer a step further, till the last ones meet in the middle.
## Benches along both sides with their backs to the drop, lanterns down the middle, and a little tower on top where the roof's highest.
##
##   const COVERED := preload("res://scripts/buildings/covered_bridge.gd")
##   COVERED.put(parent, Vector3(70, 27, -250), Vector3(82, 27, -256), {"names": ["TO THE FALLS", "TO THE CITY"]})
##
## The two ends are the middle of its floor, in the parent's metres, both about as high (it has no steps). What an order can say:
##   wide  3.6 between the posts, benches and all      bay  from post to post, about (2.1)      seed 1      place "marsh" (buildings/places.gd)      name
##   names over its two gates      tower false leaves that off      tiles "grey" "green" "gold"      benches false: a plain rail (narrow ones)
## You can't walk off it; you can climb on a bench and jump.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const HIGH := 3.05                                # to the underside of the beams


static func put(parent: Node, from: Vector3, to: Vector3, o := {}) -> Node3D:
	var way := Vector2(to.x - from.x, to.z - from.z); var long := way.length(); way /= long; var wide: float = o.get("wide", 3.6)
	var node := MAKER.own("covered bridge %d" % hash([snappedf(long, 0.01), snappedf(to.y - from.y, 0.01), wide, o.get("bay", 2.1), o.get("tower", true), o.get("benches", true)]), {"style": "dock", "place": o.get("place", "marsh"), "seed": o.get("seed", 1), "tiles": o.get("tiles", "grey"), "colours": o.get("colours", preload("res://scripts/world/wind_bridge.gd").RED), "age": 0.4}, _draw.bind(long, to.y - from.y, wide, o), 120.0)
	node.name = o.get("name", "CoveredBridge"); node.position = (from + to) * 0.5; node.rotation.y = atan2(-way.y, way.x); parent.add_child(node); var names: Array = o.get("names", ["", ""])
	for e in 2:
		if names[e] == "": continue
		var l := Label3D.new(); l.text = names[e]; l.font_size = 64; l.pixel_size = minf(0.0062, 1.9 / maxf(ThemeDB.fallback_font.get_string_size(names[e], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 1.0)); l.outline_size = 0; l.modulate = Color("f2dca6"); l.double_sided = false; l.visibility_range_end = 45.0
		l.position = Vector3((e * 2 - 1) * (long * 0.5 + 0.535), HIGH - 0.02 + (e - 0.5) * (to.y - from.y), 0); l.rotation.y = PI * 0.5 * (e * 2 - 1); node.add_child(l)
	return node


## Along x, with its middle at nothing.
static func _draw(s, r: RandomNumberGenerator, look: Dictionary, p, long: float, rise: float, wide: float, o: Dictionary) -> void:
	var half := wide * 0.5 + 0.12; var hl := long * 0.5; var n := maxi(2, roundi(long / float(o.get("bay", 2.1)))); if n % 2 == 0: n += 1                         # (an odd number: the tower stands over the middle one)
	var bay := long / n; var sides := 6 if s.low else 11; var seats: bool = o.get("benches", true); var on := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y + rise * x / long, z)
	s.floor_y = -20.0; s.storey = 100.0
	# what carries it: three trees from end to end, and under them the stacks
	for z: float in [-half * 0.82, 0.0, half * 0.82]: s.tube(PackedVector3Array([on.call(-hl - 1.0, -0.36, z), on.call(0, -0.33, z), on.call(hl + 1.0, -0.36, z)]), 0.20, "bark", sides)
	for e: float in [-1.0, 1.0]:
		var layers := 5
		for k in layers:
			var out := hl * (0.60 - 0.60 * (k + 0.4) / layers); var y := -0.76 - 0.47 * k; s.another()
			for z: float in [-half * 0.80, -half * 0.27, half * 0.27, half * 0.80]:
				var tip: Vector3 = on.call(e * (hl - out) + r.randf_range(-0.08, 0.08), y, z); var back: Vector3 = on.call(e * (hl + 1.5), y - 0.05, z); s.tube(PackedVector3Array([back, tip]), 0.185, "bark", sides)
				if not s.low: s.tube(PackedVector3Array([tip, tip - Vector3(e * 0.05, 0, 0)]), PackedFloat32Array([0.150, 0.146]), "red_paint", sides)                      # (their ends are painted, against the wet)
				if s.snow > 0.05 and not s.low: s.cushion(Vector2(0.55, 0.26), tip + Vector3(e * 0.30, 0.15, 0), 0.05 + 0.08 * s.snow)
			var at := e * (hl - out + 0.42); s.tube(PackedVector3Array([on.call(at, y + 0.235, -half - 0.34), on.call(at, y + 0.235, half + 0.34)]), 0.12, "bark", sides)
		for z: float in [-half * 0.80, half * 0.80]: s.beam(on.call(e * hl * 0.52, -0.92, z), on.call(e * (hl + 0.5), -0.92 - hl * 0.62, z), 0.26, 0.28, "bark")
		s.box(Vector3(1.1, 5.6, half * 2.0 + 0.24), on.call(e * (hl + 0.62), -2.92, 0), "rubble")
	# the floor, and the boards that keep the rain off the logs
	if s.low: s.beam(on.call(-hl - 1.2, -0.06, 0), on.call(hl + 1.2, -0.06, 0), half * 2.0 + 0.3, 0.12, "floor")
	else:
		var x := -hl - 1.2
		while x < hl + 1.2: var w := r.randf_range(0.26, 0.34); s.another(); s.beam(on.call(x + w * 0.5, -0.05 - r.randf() * 0.008, -half - 0.15), on.call(x + w * 0.5, -0.05 - r.randf() * 0.008, half + 0.15), w - r.randf_range(0.010, 0.022), 0.10, ["floor", "floor", "wood"][r.randi() % 3]); x += w
	s.ramp(on.call(-hl - 1.25, 0.0, 0), on.call(hl + 1.25, 0.0, 0), half * 2.0 + 0.2)
	for e: float in [-1.0, 1.0]:
		s.beam(on.call(-hl - 0.3, -0.14, e * (half + 0.2)), on.call(hl + 0.3, -0.14, e * (half + 0.2)), 0.10, 0.34, "trim")
		var rows := []; var under := []; var lay := []
		for j in 3:
			var t := j / 2.0; var a := PackedVector3Array(); var b := PackedVector3Array(); var c := PackedVector2Array()
			for i in n + 1: var x := (float(i) / n - 0.5) * (long + 0.5) * e; var q: Vector3 = on.call(x, lerpf(-0.74, -0.18, t), e * lerpf(half + 0.86, half + 0.22, t)); a.append(q); b.append(q - Vector3.UP * 0.07); c.append(Vector2(x * 0.7, t * 0.6))
			rows.append(a); under.append(b); lay.append(c)
		s.sheet(rows, "roof", false, lay); s.sheet(under, "under", true)
		if s.snow > 0.05: s.cushion(Vector2(long * 0.96, 0.66), on.call(0, -0.42, e * (half + 0.56)), s.snow * 0.20, Basis(Vector3.RIGHT, e * 0.72))
	# posts, benches with their backs to the drop, and what's over your head
	for i in n + 1:
		var x := -hl + bay * i
		for e: float in [-1.0, 1.0]:
			s.another(); s.beam(on.call(x, -0.4, e * half), on.call(x, HIGH + 0.02, e * half), 0.20, 0.20, "post"); s.solid(Vector3(0.24, HIGH, 0.24), on.call(x, HIGH * 0.5, e * half)); s.box(Vector3(0.29, 0.16, 0.29), on.call(x, 0.08, e * half), "bronze")
			s.beam(on.call(x, HIGH - 0.75, e * (half - 0.02)), on.call(x, HIGH - 0.10, e * (half - 0.62)), 0.09, 0.12, "trim")
		s.beam(on.call(x, HIGH - 0.02, -half - 0.45), on.call(x, HIGH - 0.02, half + 0.45), 0.16, 0.24, "trim")
	for e: float in [-1.0, 1.0]:
		s.beam(on.call(-hl - 0.35, HIGH - 0.10, e * half), on.call(hl + 0.35, HIGH - 0.10, e * half), 0.14, 0.24, "trim2")
		for i in n:
			var x := -hl + bay * (i + 0.5); var w := bay - 0.24; s.another()
			if not s.low:                                                         # fretwork under the beam
				for y: float in [0.36, 0.58]: s.box(Vector3(w, 0.04, 0.05), on.call(x, HIGH - y, e * half), "trim2")
				for j in 9: s.box(Vector3(0.032, 0.22, 0.045), on.call(x + (j / 8.0 - 0.5) * w * 0.98, HIGH - 0.47, e * half), "trim2")
			var top: Vector3 = on.call(x, 1.02, e * (half + (0.30 if seats else 0.0)))
			if seats:
				s.box(Vector3(w + 0.1, 0.07, 0.46), on.call(x, 0.44, e * (half - 0.22)), "floor"); s.solid(Vector3(bay, 0.48, 0.44), on.call(x, 0.24, e * (half - 0.22)))
				for j in 2: s.box(Vector3(0.07, 0.42, 0.34), on.call(x + (j - 0.5) * w * 0.8, 0.21, e * (half - 0.20)), "wood")
				for j in (4 if s.low else 11): var u := (j / (3.0 if s.low else 10.0) - 0.5) * w * 0.97; s.tube(PackedVector3Array([on.call(x + u, 0.46, e * (half + 0.02)), on.call(x + u, 0.72, e * (half + 0.10)), on.call(x + u, 1.02, e * (half + 0.30))]), 0.026, "red_paint", 5)
			else: for j in 7: s.box(Vector3(0.04, 0.9, 0.04), on.call(x + (j / 6.0 - 0.5) * w * 0.95, 0.52, e * half), "red_paint")
			s.box(Vector3(w + 0.22, 0.08, 0.11), top, "wood"); s.solid(Vector3(bay, 1.15, 0.16), on.call(x, 0.58, e * (half + 0.08)))
			if s.snow > 0.05 and not s.low and r.randf() < 0.75: s.cushion(Vector2(w * r.randf_range(0.5, 0.9), 0.12), top + Vector3.UP * 0.04, 0.03 + 0.05 * s.snow)
	for i in n:                                                                  # a lantern in every other bay
		if i % 2 == 0: continue
		var x := -hl + bay * (i + 0.5); var here: Transform3D = s.at; s.beam(on.call(x, HIGH + 0.04, -half), on.call(x, HIGH + 0.04, half), 0.12, 0.14, "trim"); s.at = here * Transform3D(Basis.IDENTITY, on.call(x, HIGH - 0.04, 0)); PIECES._hanging_round_lantern(s, Vector3.ONE * 0.9, r, look); s.at = here; s.lamp(on.call(x, HIGH - 0.6, 0))
	# the roof
	var deep := half * 2.0 + 0.5; var up := deep * 0.40; var y := HIGH + 0.10
	for q in ([[0.0, long]] if absf(rise) < 0.4 else [[-long * 0.25, long * 0.5], [long * 0.25, long * 0.5]]):          # (on a slope it goes up in two)
		var here: Transform3D = s.at; var lift: float = rise * q[0] / long; s.at = here * Transform3D(Basis.IDENTITY, Vector3(q[0], lift, 0)); MAKER._gable(s, q[1] + 0.2, deep + 1.3, y, up, 0.42, 0.22)
		var crest := PackedVector3Array(); for i in 9: var t := i / 4.0 - 1.0; crest.append(Vector3(t * (q[1] * 0.5 + 0.5), y + up + 0.17 + 0.14 * t * t, 0))
		for i in 8: s.beam(crest[i] - Vector3.UP * 0.04, crest[i + 1] - Vector3.UP * 0.04, 0.24, 0.30, "cap")
		s.tube(PackedVector3Array(Array(crest).map(func(c): return c + Vector3.UP * 0.17)), 0.10, "ridge", 6)
		if s.snow > 0.05: MAKER._ridge_snow(s, PackedVector3Array(Array(crest).map(func(c): return c + Vector3.UP * 0.17)), 0.07)
		s.at = here
	for e: float in [-1.0, 1.0]:                                                        # its gates: a beam with a name on it
		s.box(Vector3(0.16, 0.56, half * 2.0 - 0.3), on.call(e * (hl + 0.42), HIGH - 0.02, 0), "door"); for q: float in [-0.29, 0.29]: s.box(Vector3(0.20, 0.06, half * 2.0 - 0.16), on.call(e * (hl + 0.42), HIGH - 0.02 + q, 0), "gold")
		for z: float in [-1.0, 1.0]:
			var here: Transform3D = s.at; s.at = here * Transform3D(Basis.IDENTITY, on.call(e * (hl + 0.62), HIGH - 0.02, z * (half + 0.12))); s.beam(Vector3(-e * 0.5, 0.05, 0), Vector3(e * 0.05, 0.05, 0), 0.06, 0.07, "wood"); PIECES._hanging_round_lantern(s, Vector3.ONE * 0.8, r, look); s.at = here
	if o.get("tower", true):
		var a := bay + 0.5; var b := half * 1.45; var t1 := y + up * 0.52; var riser := up * 0.48 + 0.95
		for q in [[a, b, t1, riser], [a * 0.66, b * 0.66, t1 + riser + 0.52, 0.72]]:       # two boxes with windows all round, a skirt of tiles over each, the last one with a point to it
			s.box(Vector3(q[0], q[3] + 0.3, q[1]), Vector3(0, q[2] + q[3] * 0.5, 0), "wall")
			for k in 4:
				var turn := Basis(Vector3.UP, PI * 0.5 * k); var w: float = q[0] if k % 2 == 0 else q[1]; var d: float = (q[1] if k % 2 == 0 else q[0]) * 0.5; var top: float = q[2] + q[3]; var pane := minf(0.62, q[3] * 0.62)
				s.box(Vector3(w * 0.74, pane, 0.05), turn * Vector3(0, 0, d + 0.02) + Vector3.UP * (top - pane * 0.5 - 0.12), "paper", turn)
				if not s.low:
					for j in 5: s.box(Vector3(0.035, pane, 0.05), turn * Vector3((j / 4.0 - 0.5) * w * 0.74, 0, d + 0.05) + Vector3.UP * (top - pane * 0.5 - 0.12), "trim2", turn)
					for j in 2: s.box(Vector3(w * 0.78, 0.04, 0.06), turn * Vector3(0, 0, d + 0.05) + Vector3.UP * (top - 0.12 - pane * j), "trim2", turn)
				s.box(Vector3(0.12, q[3] + 0.3, 0.12), turn * Vector3(w * 0.5, 0, d) + Vector3.UP * (q[2] + q[3] * 0.5), "post")
		MAKER._hipped(s, a, b, t1 + riser, a * 0.66, b * 0.66, 0.56, 0.30, 0.62); var last := t1 + riser + 0.52 + 0.72; MAKER._hipped(s, a * 0.66, b * 0.66, last, 0.05, 0.05, 1.05, 0.30, 0.52)
		s.turned(PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.24, 0.10), Vector2(0.10, 0.20), Vector2(0.21, 0.38), Vector2(0.17, 0.52), Vector2(0.06, 0.60), Vector2(0.10, 0.72), Vector2(0.03, 0.86), Vector2(0.0, 1.06)]), Vector3(0, last + 0.96, 0), "gold", 8 if s.low else 14)
