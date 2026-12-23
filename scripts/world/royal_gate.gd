extends RefCounted
## The way into Bee-lantis, as it stands in the back wall of the Queen's hall (bee_latis_gate.gd puts it there and knows when it opens): a doorway the shape of a cell of comb, big enough for a
## queen's whole court, under three golden roofs built right into the rock. Two leaves of sealed comb, a wax seal over where they meet, two bees with honey dippers standing guard, and fire.
## In the gate's own metres: x along it, y up from the sill, z out into the hall. The rock's right behind it.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const LIQUID := preload("res://scripts/liquid/liquid.gd")
const FIRE := preload("res://scripts/props/fire.gd")
const LOOK := {"style": "temple", "seed": 9, "snow": 0.0, "age": 0.5, "rich": 1.0, "tiles": "gold", "place": {"wet": 0.2}, "finishes": {"post": Color("8e2418"), "trim": Color("7a1f17"), "trim2": Color("23566a"), "stone": Color("8d8274"), "trim_stone": Color("b9a98c"), "gold": Color("d9a236"), "honey": Color("c67a16"), "door": Color("3a2115"), "bronze": Color("8a6a34"), "roof": Color("c08a2c"), "ridge": Color("96661e"), "cap": Color("8a6428")}}
const MID := Vector3(0, 1.975, 0)                  # the middle of the doorway, and how far its upright sides are from there
const HALF := 2.9
const DOOR := -1.2                                 # where the leaves are (z)


static func build(gate: Node3D) -> Dictionary:
	var made := {"front": MAKER.own("royal gate", LOOK, _front, 170.0)}; made.front.name = "RoyalGatehouse"; gate.add_child(made.front); var leaves := Node3D.new(); leaves.name = "SealedComb"; gate.add_child(leaves); made.leaves = leaves
	for side in [-1.0, 1.0]: var leaf := MAKER.own("royal leaf %d" % side, LOOK, _leaf.bind(side), 170.0); leaf.name = "LeafWest" if side < 0.0 else "LeafEast"; leaf.position.z = DOOR; leaves.add_child(leaf)
	made.seal = MAKER.own("royal seal", LOOK, _seal, 170.0); made.seal.name = "WaxSeal"; made.seal.position = Vector3(0, 2.55, DOOR + 0.16); gate.add_child(made.seal)
	for side in [-1.0, 1.0]:
		var fire: Node3D = FIRE.make(0.95, 1.15, 11.0); fire.name = "GateFire"; fire.position = Vector3(side * 5.9, 1.50, 2.4); gate.add_child(fire)
		for q in [[5.2, 0.9, 0.10], [7.0, 1.3, 0.14], [3.1, 0.6, 0.08]]: var run: Node3D = LIQUID.hang(Vector3(side * q[0], 7.72 if q[0] > 4.0 else 9.42, 2.75), q[1], q[2], int(q[0] * 10.0 + side)); if run: gate.add_child(run)
	for q in [[Vector3(0, 4.7, 3.4), Color(1.0, 0.72, 0.38), 2.4, 9.0], [Vector3(0, 8.4, 5.2), Color(1.0, 0.80, 0.52), 2.2, 11.0]]: var l := OmniLight3D.new(); l.light_color = q[1]; l.light_energy = q[2]; l.omni_range = q[3]; l.position = q[0]; gate.add_child(l)
	return made


# ------------------------------------------------------------------ cells

static func _at(mid: Vector3, big: float, k: int) -> Vector3: var a := PI / 6.0 + PI / 3.0 * k; return mid + Vector3(cos(a), sin(a), 0) * big


## A six-sided frame seen from the front: from [big] in to [small] (to its corners), sticking out from [back] to [front]; [only]: which of its sides.
static func _frame(s, mid: Vector3, big: float, small: float, back: float, front: float, finish: String, rim := "", only := [0, 1, 2, 3, 4, 5]) -> void:
	var f := Vector3(0, 0, front); var b := Vector3(0, 0, back)
	for k in only:
		var o := _at(mid, big, k); var p := _at(mid, big, k + 1); var i := _at(mid, small, k); var j := _at(mid, small, k + 1)
		s.quad(o + f, p + f, j + f, i + f, finish); s.quad(i + b, i + f, j + f, j + b, rim if rim else finish); s.quad(o + f, o + b, p + b, p + f, finish)


## One cell of comb: a rim, and what's in it: "wax" (sealed), "lit" (there's somebody in), "empty".
static func _cell(s, mid: Vector3, big: float, deep: float, what: String, rim := "gold") -> void:
	s.another(); var bed := Vector3(mid.x, mid.y, 0); _frame(s, bed, big * 0.97, big * 0.80, mid.z - deep, mid.z, rim); var lid := mid.z - deep * (0.9 if what == "empty" else 0.55); var out := 0.0 if what == "empty" else big * 0.13
	for k in 6: s.tri(bed + Vector3(0, 0, lid + out), _at(bed, big * 0.82, k) + Vector3(0, 0, lid), _at(bed, big * 0.82, k + 1) + Vector3(0, 0, lid), {"wax": "honey", "lit": "honey_lit", "empty": "dark"}[what])


## Comb over [box] (x, y): whole cells only.
static func _comb(s, r: RandomNumberGenerator, box: Rect2, z: float, big: float) -> void:
	var wide := big * sqrt(3.0); var rows := int((box.size.y - big * 0.5) / (big * 1.5)); var up := (box.size.y - rows * big * 1.5 - big * 0.5) * 0.5 + big
	for j in rows:
		var many := int(box.size.x / wide); if j % 2 and (many + 0.5) * wide > box.size.x: many -= 1
		for i in many: var die := r.randf(); _cell(s, Vector3(box.get_center().x + (i - (many - 1) * 0.5) * wide, box.position.y + up + j * big * 1.5, z), big, 0.16, "lit" if die < 0.16 else "empty" if die < 0.34 else "wax")


# ------------------------------------------------------------------ the front of it

static func _front(s, r: RandomNumberGenerator, look: Dictionary, _p) -> void:
	const TOP := 7.3; var c := 1.0 / cos(PI / 6.0)
	# the walls, right down into the rock, and what's over the doorway
	for side in [-1.0, 1.0]:
		s.box(Vector3(4.1, 10.4, 1.7), Vector3(side * 5.45, 2.2, -0.15), "stone"); s.solid(Vector3(4.5, 11.0, 1.9), Vector3(side * 5.2, 2.9, -0.05)); s.solid(Vector3(0.6, 6.0, 0.9), Vector3(side * 3.25, 2.7, -1.35))
		s.box(Vector3(4.3, 3.4, 0.5), Vector3(side * 5.55, -0.85, 0.85), "trim_stone"); s.box(Vector3(4.45, 0.16, 0.62), Vector3(side * 5.55, 0.88, 0.85), "cap")
		var q := [_at(MID, 3.4 * c, 1), _at(MID, 3.4 * c, 0 if side > 0.0 else 2), Vector3(side * 3.4, TOP + 0.2, 0), Vector3(0, TOP + 0.2, 0)]; if side < 0.0: q.reverse()
		var z := Vector3(0, 0, 0.7); s.quad(q[0] + z, q[1] + z, q[2] + z, q[3] + z, "stone")
		# inside, on the way through
		s.box(Vector3(1.5, 6.6, 3.4), Vector3(side * 2.67, 2.6, -3.45), "stone"); s.box(Vector3(0.30, 5.0, 0.30), Vector3(side * 1.86, 2.4, -1.95), "post")
	s.solid(Vector3(6.2, 3.4, 1.9), Vector3(0, 7.2, -0.05)); s.box(Vector3(5.4, 1.4, 3.4), Vector3(0, 5.7, -3.45), "stone"); s.beam(Vector3(-2.3, 4.85, -1.95), Vector3(2.3, 4.85, -1.95), 0.30, 0.34, "trim")
	# the doorway: stone, lacquer, gold
	_frame(s, MID, 3.85 * c, 3.40 * c, 0.4, 1.25, "trim_stone"); _frame(s, MID, 3.42 * c, 3.08 * c, 0.4, 1.02, "trim"); _frame(s, MID, 3.10 * c, HALF * c, -0.98, 1.14, "gold", "bronze")
	if not s.low:
		for k in 3: s.another(); var at := _at(MID, (3.63 if k != 1 else 3.32) * c, k); _cell(s, Vector3(at.x, at.y, 1.42), 0.42 if k != 1 else 0.36, 0.2, "lit" if k == 1 else "wax")
		for k in [0, 1, 2, 5]:
			for t in [0.25, 0.5, 0.75]: s.egg(_at(MID, 3.25 * c, k).lerp(_at(MID, 3.25 * c, k + 1), t) + Vector3(0, 0, 1.02), Vector3(0.075, 0.075, 0.05), "gold", Basis.IDENTITY, 8, 5)
	# four pillars, comb between them
	for side in [-1.0, 1.0]:
		for x in [4.35, 7.15]:
			var foot := Vector3(side * x, 0.42, 1.55); s.turned(PackedVector2Array([Vector2(0.66, -3.0), Vector2(0.66, 0.06), Vector2(0.60, 0.14), Vector2(0.64, 0.22), Vector2(0.62, 0.34), Vector2(0.50, 0.46), Vector2(0.45, 0.50), Vector2(0.0, 0.52)]), Vector3(foot.x, -0.05, foot.z), "trim_stone", 8 if s.low else 20)
			s.post(foot, TOP - 0.42, 0.40, "post", 8 if s.low else 20); s.solid(Vector3(0.9, 9.0, 0.9), Vector3(foot.x, 2.6, foot.z))
			if s.low: continue
			for y in [0.95, 6.45]: s.turned(PackedVector2Array([Vector2(0.40, 0.0), Vector2(0.455, 0.03), Vector2(0.455, 0.09), Vector2(0.425, 0.13), Vector2(0.425, 0.25), Vector2(0.455, 0.29), Vector2(0.455, 0.35), Vector2(0.40, 0.38)]), Vector3(foot.x, y, foot.z), "gold", 20)
			var vine := PackedVector3Array(); for k in 41: var t := k / 40.0; var a: float = t * TAU * 2.5 * side + x; vine.append(Vector3(foot.x + sin(a) * 0.415, 1.35 + t * 5.0, foot.z + cos(a) * 0.415))
			s.tube(vine, 0.045, "gold", 5)
			for k in 7: var a: float = (k + 0.5) / 7.0 * TAU * 2.5 * side + x; s.leaf(Vector3(foot.x + sin(a) * 0.42, 1.35 + (k + 0.5) / 7.0 * 5.0, foot.z + cos(a) * 0.42), Vector3(foot.x + sin(a + 0.6) * 0.62, 1.65 + (k + 0.5) / 7.0 * 5.0, foot.z + cos(a + 0.6) * 0.62), 0.18, "gold")
		if s.low: s.box(Vector3(2.0, 5.6, 0.1), Vector3(side * 5.75, 3.9, 0.72), "honey")
		else:
			_comb(s, r, Rect2(side * 5.75 - 1.0, 1.05, 2.0, 5.75), 0.95, 0.37)
			for q in [[Vector3(-1.02, 1.0, 0), Vector3(1.02, 1.0, 0)], [Vector3(-1.02, 6.85, 0), Vector3(1.02, 6.85, 0)], [Vector3(-1.02, 1.0, 0), Vector3(-1.02, 6.85, 0)], [Vector3(1.02, 1.0, 0), Vector3(1.02, 6.85, 0)]]: var o := Vector3(side * 5.75, 0, 0.92); s.beam(o + q[0], o + q[1], 0.14, 0.14, "trim")
	# beams and brackets, and the three roofs: one over each side, and a higher one over the middle with a lit gallery under it
	s.beam(Vector3(-7.75, TOP + 0.20, 1.55), Vector3(7.75, TOP + 0.20, 1.55), 0.46, 0.44, "trim"); s.beam(Vector3(-7.55, TOP - 0.14, 1.55), Vector3(7.55, TOP - 0.14, 1.55), 0.30, 0.24, "trim2"); s.box(Vector3(15.2, 0.5, 2.6), Vector3(0, TOP + 0.55, 0.25), "door")
	if not s.low:
		for k in 21: s.another(); var x := -7.2 + k * 0.72; _cell(s, Vector3(x, TOP + 0.20, 1.84), 0.17, 0.07, "wax")
		for k in 11: _bracket(s, Vector3(-7.2 + k * 1.44, TOP + 0.42, 1.55))
	for side in [-1.0, 1.0]:
		s.at = Transform3D(Basis.IDENTITY, Vector3(side * 5.95, TOP + 0.80, 0.35)); MAKER._hipped(s, 3.5, 3.0, 0.0, 2.2, 0.02, 1.55, 0.42, 1.05)
		var rise := Vector3(side * 5.95, TOP + 2.42, 0.35); s.at = Transform3D.IDENTITY; s.beam(rise - Vector3(1.15, 0, 0), rise + Vector3(1.15, 0, 0), 0.24, 0.34, "cap"); s.tube(PackedVector3Array([rise + Vector3(-1.3, 0.40, 0), rise + Vector3(-1.0, 0.22, 0), rise + Vector3(1.0, 0.22, 0), rise + Vector3(1.3, 0.40, 0)]), 0.10, "ridge", 6)
		for x in [1.25, 3.85]: s.post(Vector3(side * x, TOP + 0.70, 1.35), 1.62, 0.21, "post", 8 if s.low else 14)
		s.box(Vector3(2.4, 1.5, 0.1), Vector3(side * 2.55, TOP + 1.5, 1.08), "honey_lit" if s.low else "door")
		if not s.low: _comb(s, r, Rect2(side * 2.55 - 1.05, TOP + 0.80, 2.1, 1.45), 1.30, 0.26)
	s.box(Vector3(7.6, 1.7, 1.4), Vector3(0, TOP + 1.45, 0.35), "wall" if s.low else "door"); s.beam(Vector3(-4.2, TOP + 2.42, 1.35), Vector3(4.2, TOP + 2.42, 1.35), 0.40, 0.30, "trim")
	if not s.low:
		_cell(s, Vector3(0, TOP + 1.52, 1.36), 0.80, 0.25, "lit"); s.beam(Vector3(-4.0, TOP + 1.12, 1.72), Vector3(4.0, TOP + 1.12, 1.72), 0.07, 0.07, "gold")
		for k in 7: _bracket(s, Vector3(-3.9 + k * 1.3, TOP + 2.58, 1.35))
	s.at = Transform3D(Basis.IDENTITY, Vector3(0, TOP + 2.92, 0.45)); MAKER._hipped(s, 7.7, 3.1, 0.0, 5.4, 0.02, 1.75, 0.55, 1.15); s.at = Transform3D.IDENTITY
	var ridge := TOP + 4.75; s.beam(Vector3(-2.8, ridge, 0.45), Vector3(2.8, ridge, 0.45), 0.28, 0.38, "cap"); s.tube(PackedVector3Array([Vector3(-3.15, ridge + 0.55, 0.45), Vector3(-2.7, ridge + 0.26, 0.45), Vector3(0, ridge + 0.20, 0.45), Vector3(2.7, ridge + 0.26, 0.45), Vector3(3.15, ridge + 0.55, 0.45)]), 0.12, "ridge", 6)
	_skep(s, Vector3(0, ridge + 0.15, 0.95)); s.lamp(Vector3(0, TOP + 1.5, 2.6))
	for side in [-1.0, 1.0]:
		_guard(s, side); _bowl(s, Vector3(side * 5.9, 0, 2.4))
		if s.low: continue
		for x in [4.35, 7.9]: s.at = Transform3D(Basis.from_scale(Vector3.ONE * 1.75), Vector3(side * x, TOP + 0.62, 2.72)); s.hang(0.0, 0.0, 0.5); PIECES._hanging_round_lantern(s, Vector3.ONE, r, look.merged({"lantern": "red_lantern"}, true)); s.unhang(); s.at = Transform3D.IDENTITY
	if s.low: return
	# worn comb-shaped flags, out to where the bridge comes in
	for j in 9:
		for i in 5:
			var at := Vector3((i - 2 + (0.5 if j % 2 else 0.0)) * 1.16, 0, -0.55 + j * 1.0); if absf(at.x) > 2.75 or (j > 5 and r.randf() < 0.35 + 0.1 * (j - 5)): continue
			var line := PackedVector2Array(); for k in 6: var a := PI / 6.0 + PI / 3.0 * k; line.append(Vector2(at.x + cos(a) * 0.64, at.z + sin(a) * 0.64))
			s.another(); s.slab(line, -0.3, 0.012 + 0.03 * r.randf(), "trim_stone")


## What carries the eaves: three arms, each further out than the one under it.
static func _bracket(s, at: Vector3) -> void:
	for k in 3: s.box(Vector3(0.20 + 0.24 * k, 0.11, 0.20), at + Vector3(0, 0.07 + 0.145 * k, 0.10 + 0.13 * k), "trim2" if k % 2 == 0 else "trim"); s.box(Vector3(0.13, 0.10, 0.34 + 0.26 * k), at + Vector3(0, 0.07 + 0.145 * k, 0.13 * k), "gold" if k == 2 else "trim")


## An old straw hive in gold, up on the ridge, with a crown on.
static func _skep(s, foot: Vector3) -> void:
	var line := PackedVector2Array(); const N := 8
	for k in N:
		var t := float(k) / N; var wide := 0.62 * sqrt(maxf(1.0 - pow(t, 2.4), 0.0)) + 0.06
		for q in [[0.0, 0.0], [0.05, 0.035], [0.05, 0.085], [0.0, 0.12]]: line.append(Vector2(wide + q[0], (k * 0.12) + q[1]))
	line.append(Vector2(0.0, N * 0.12 + 0.03)); s.turned(line, foot, "gold", 8 if s.low else 20)
	if s.low: return
	s.egg(foot + Vector3(0, 0.32, 0.60), Vector3(0.15, 0.17, 0.10), "honey_lit", Basis.IDENTITY, 12, 8)
	for k in 5: var a := TAU * k / 5.0; var o := Vector3(sin(a), 0, cos(a)); s.tube(PackedVector3Array([foot + o * 0.20 + Vector3(0, 0.92, 0), foot + o * 0.27 + Vector3(0, 1.10, 0), foot + o * 0.24 + Vector3(0, 1.26, 0)]), PackedFloat32Array([0.05, 0.04, 0.012]), "gold", 6); s.egg(foot + o * 0.24 + Vector3(0, 1.28, 0), Vector3.ONE * 0.045, "honey_lit", Basis.IDENTITY, 7, 5)


## One of the Queen's guard, in stone, with stripes of gold leaf: sat up straight on her plinth, a honey dipper for a spear.
static func _guard(s, side: float, where := Vector3.INF) -> void:
	var foot := Vector3(side * 3.95, 0, 3.15) if where == Vector3.INF else where; s.box(Vector3(1.15, 2.0, 1.15), foot + Vector3(0, -0.82, 0), "trim_stone"); s.box(Vector3(0.95, 0.62, 0.95), foot + Vector3(0, 0.46, 0), "stone"); s.box(Vector3(1.10, 0.14, 1.10), foot + Vector3(0, 0.82, 0), "trim_stone"); s.solid(Vector3(1.15, 3.0, 1.15), foot + Vector3(0, 1.2, 0))
	s.at = Transform3D(Basis(Vector3.UP, -side * 0.28).scaled(Vector3.ONE * 1.25), foot + Vector3(0, 0.88, 0)); var n := 8 if s.low else 16; var lean := Basis(Vector3.RIGHT, -0.32)
	for k in 5: var t := k / 4.0; var wide: float = [0.20, 0.33, 0.37, 0.33, 0.24][k]; s.egg(Vector3(0, 0.16 + t * 0.52, -0.26 + 0.18 * t), Vector3(wide, 0.13, wide * 0.95), "gold" if k % 2 else "trim_stone", lean, n, 7)
	s.egg(Vector3(0, 0.92, 0.0), Vector3(0.29, 0.27, 0.26), "trim_stone", Basis.IDENTITY, n, 8); s.egg(Vector3(0, 1.30, 0.08), Vector3(0.25, 0.23, 0.22), "trim_stone", Basis.IDENTITY, n, 8)
	for e in [-1.0, 1.0]:
		s.egg(Vector3(e * 0.135, 1.32, 0.225), Vector3(0.090, 0.120, 0.075), "dark", Basis(Vector3.UP, e * 0.55), 12, 8); s.egg(Vector3(e * 0.115, 1.37, 0.292), Vector3(0.022, 0.030, 0.012), "gold", Basis.IDENTITY, 7, 5)
		if s.low: continue
		s.tube(PackedVector3Array([Vector3(e * 0.09, 1.48, 0.16), Vector3(e * 0.16, 1.66, 0.22), Vector3(e * 0.27, 1.70, 0.34)]), PackedFloat32Array([0.024, 0.018, 0.018]), "trim_stone", 6); s.egg(Vector3(e * 0.28, 1.70, 0.36), Vector3.ONE * 0.042, "gold", Basis.IDENTITY, 7, 5)
		s.tube(PackedVector3Array([Vector3(e * 0.20, 0.86, 0.14), Vector3(e * 0.34, 0.70, 0.36), Vector3(e * 0.12 + 0.06 * side, 0.74 + 0.13 * e, 0.50)]), PackedFloat32Array([0.07, 0.055, 0.05]), "trim_stone", 7)      # (hands on it)
		s.tube(PackedVector3Array([Vector3(e * 0.22, 0.40, 0.06), Vector3(e * 0.32, 0.36, 0.34), Vector3(e * 0.26, 0.05, 0.42), Vector3(e * 0.27, 0.03, 0.54)]), PackedFloat32Array([0.085, 0.07, 0.06, 0.06]), "trim_stone", 7)
		for q in [[1.32, 0.42, 0.44], [0.78, 0.18, 0.34]]:      # wings, folded back
			var root := Vector3(e * 0.12, 1.0, -0.20); var tip := Vector3(e * (0.42 + 0.2 * q[1]), q[0] + 0.28, -0.60); var rows := []
			for j in 7: var t := j / 6.0; var mid := root.lerp(tip, t); var w: float = q[2] * 0.5 * sqrt(maxf(sin(PI * lerpf(0.06, 0.97, pow(t, 0.75))), 0.0)); var flat := Vector3(e * 0.62, -0.55, -0.45).normalized(); rows.append(PackedVector3Array([mid - flat * w, mid + Vector3(e, 0.3, -0.6) * 0.02, mid + flat * w]))
			s.sheet(rows, "gold"); s.sheet(rows, "gold", true)
	if not s.low:
		s.tube(PackedVector3Array([Vector3(-0.085, 1.185, 0.262), Vector3(-0.04, 1.158, 0.285), Vector3(0.04, 1.158, 0.285), Vector3(0.085, 1.185, 0.262)]), 0.012, "dark", 5)      # (they've been told not to smile)
		for k in 11: var a := TAU * k / 11.0; s.egg(Vector3(sin(a) * 0.23, 1.10 + 0.012 * (k % 2), cos(a) * 0.20 + 0.02), Vector3(0.095, 0.075, 0.095), "trim_stone", Basis.IDENTITY, 8, 5)      # (fluff round the neck)
	s.turned(PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.23, 0.03), Vector2(0.21, 0.07), Vector2(0.12, 0.10), Vector2(0.0, 0.11)]), Vector3(0, 1.47, 0.06), "gold", n)
	var staff := Vector3(0.10 * side, 0.02, 0.52); s.tube(PackedVector3Array([staff, staff + Vector3(0, 1.62, 0)]), 0.032, "bronze", 6)
	for k in 5: var wide: float = [0.10, 0.145, 0.16, 0.145, 0.10][k]; s.turned(PackedVector2Array([Vector2(0.03, 0.0), Vector2(wide, 0.012), Vector2(wide, 0.045), Vector2(0.03, 0.057)]), staff + Vector3(0, 1.60 + k * 0.075, 0), "gold", 8 if s.low else 14)
	s.at = Transform3D.IDENTITY


## A bowl of fire on a pillar of cells.
static func _bowl(s, foot: Vector3) -> void:
	s.at = Transform3D(Basis.IDENTITY, foot); s.prism(6, 0.46, -2.4, 0.16, "trim_stone"); s.prism(6, 0.30, 0.16, 1.02, "stone", 0.25); s.prism(6, 0.36, 1.02, 1.14, "trim_stone"); s.solid(Vector3(0.75, 3.4, 0.75), Vector3(0, -0.2, 0))
	s.turned(PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.24, 0.03), Vector2(0.40, 0.13), Vector2(0.50, 0.27), Vector2(0.55, 0.38), Vector2(0.58, 0.41), Vector2(0.55, 0.44), Vector2(0.50, 0.40), Vector2(0.38, 0.30), Vector2(0.0, 0.28)]), Vector3(0, 1.12, 0), "bronze", 10 if s.low else 22)
	if not s.low:
		for k in 9: var a := k * 2.4; s.another(); s.egg(Vector3(sin(a) * 0.09 * sqrt(k), 1.47, cos(a) * 0.09 * sqrt(k)), Vector3(0.12, 0.08, 0.10), "dark" if k % 3 else "lantern", Basis(Vector3.UP, a), 7, 5)
	s.at = Transform3D.IDENTITY


# ------------------------------------------------------------------ the doors

## Half of the doors: comb in dark timber. The cells down the middle belong to one leaf or the other by turns, so they fit together like teeth.
static func _leaf(s, r: RandomNumberGenerator, _look, _p, side: float) -> void:
	s.box(Vector3(3.2, 6.2, 0.18), Vector3(side * 1.6, 2.75, -0.18), "door"); const BIG := 0.46; var wide := BIG * sqrt(3.0)
	if s.low: s.box(Vector3(3.1, 6.0, 0.06), Vector3(side * 1.6, 2.75, -0.08), "honey"); return
	for j in 9:
		for i in 5:
			var x := side * (i + (0.5 if j % 2 else 0.0)) * wide; if i == 0 and j % 2 == 0 and (j / 2) % 2 != (0 if side > 0.0 else 1): continue
			var at := Vector3(x, 0.05 + j * BIG * 1.5, 0.05); if absf(at.x) > 3.0: continue
			var die := r.randf(); _cell(s, at, BIG, 0.16, "lit" if die < 0.10 else "empty" if die < 0.20 else "wax", "bronze")
	for y in [0.75, 4.35]: s.beam(Vector3(side * 0.45, y, 0.09), Vector3(side * 3.1, y, 0.09), 0.10, 0.26, "bronze"); for k in 4: s.egg(Vector3(side * (0.7 + k * 0.62), y, 0.14), Vector3(0.07, 0.07, 0.05), "gold", Basis.IDENTITY, 8, 5)


## Her seal over where the leaves meet, on two chains, and the board that says what it takes. (y 0 is the middle of it.)
static func _seal(s, _r, _look, _p) -> void:
	_frame(s, Vector3.ZERO, 1.28, 1.04, -0.12, 0.20, "gold"); for k in 6: s.tri(Vector3(0, 0, 0.13), _at(Vector3(0, 0, 0.05), 1.06, k), _at(Vector3(0, 0, 0.05), 1.06, k + 1), "red_paint")
	if s.low: return
	for k in 6: s.egg(_at(Vector3(0, 0, 0.20), 1.16, k), Vector3(0.10, 0.10, 0.06), "honey_lit", Basis.IDENTITY, 9, 6)
	for k in 14: var a := k * 0.449 + 0.2; s.egg(Vector3(cos(a) * 0.80, sin(a) * 0.80, 0.08), Vector3(0.17, 0.13, 0.05), "red_paint", Basis(Vector3.BACK, a), 8, 5)      # (it was pressed in while it was soft)
	for q in [[-0.40, 0.13, "gold"], [-0.26, 0.21, "dark"], [-0.12, 0.25, "gold"], [0.02, 0.24, "dark"], [0.17, 0.21, "gold"]]: s.egg(Vector3(0, q[0], 0.13), Vector3(q[1], 0.10, 0.11), q[2], Basis.IDENTITY, 14, 6)
	s.egg(Vector3(0, 0.38, 0.14), Vector3(0.16, 0.14, 0.11), "gold", Basis.IDENTITY, 14, 7)
	for e in [-1.0, 1.0]:
		for q in [[Vector3(0.10, 0.16, 0.14), Vector3(0.80, 0.42, 0.17), 0.30], [Vector3(0.10, 0.02, 0.14), Vector3(0.66, -0.16, 0.16), 0.22]]: var from: Vector3 = q[0] * Vector3(e, 1, 1); var to: Vector3 = q[1] * Vector3(e, 1, 1); s.egg(from.lerp(to, 0.52), Vector3(from.distance_to(to) * 0.52, q[2] * 0.5, 0.035), "gold", Basis(Vector3.BACK, atan2(to.y - from.y, to.x - from.x)), 14, 6)
		s.tube(PackedVector3Array([Vector3(e * 0.06, 0.48, 0.16), Vector3(e * 0.14, 0.62, 0.17), Vector3(e * 0.24, 0.64, 0.17)]), 0.022, "gold", 5)
		for up in [-1.0, 1.0]:      # the chains, link by link
			var from := Vector3(e * 0.95, up * 0.62, 0.08); var to := Vector3(e * 2.75, up * 1.75 - 0.35, 0.06); var many := 13
			for k in many:
				var t := (k + 0.5) / many; var mid := from.lerp(to, t) - Vector3(0, 0.55 * t * (1.0 - t), 0); var along := (to - from).normalized(); var off := along.cross(Vector3.BACK) if k % 2 else Vector3.BACK; var link := PackedVector3Array()
				for m in 9: var a := TAU * m / 8.0; link.append(mid + along * cos(a) * 0.115 + off * sin(a) * 0.062)
				s.tube(link, 0.020, "bronze", 5)
	for q in [[-0.40, 0.55], [0.0, 0.70], [0.40, 0.55]]: s.tube(PackedVector3Array([Vector3(q[0] * 0.55, 0.62 + 0.05 * q[1], 0.16), Vector3(q[0] * 0.7, 0.62 + 0.3 * q[1], 0.16)]), PackedFloat32Array([0.05, 0.015]), "gold", 6)
	for e in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.75, -0.72, 0.10), Vector3(e * 0.86, -1.22, 0.14)]), 0.018, "rope", 5)
	s.box(Vector3(2.35, 0.40, 0.07), Vector3(0, -1.40, 0.14), "door", Basis(Vector3.BACK, 0.02)); for y in [-1.19, -1.61]: s.beam(Vector3(-1.2, y, 0.16), Vector3(1.2, y, 0.16), 0.05, 0.05, "bronze")
