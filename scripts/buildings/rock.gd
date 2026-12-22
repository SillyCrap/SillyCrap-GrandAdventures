extends RefCounted
## Rock, and what's built of it. Everything here is made of the same thing: blocks, split along joints that all run the same
## way (as granite does), hard-faced with worn edges, each one shaded by the ones around it.
##
##   pile(s, blocks, finish)        any heap of blocks: a cliff, a lintel, a roof of flagstones. A block is [where, size, which shape]
##   crag(...)                      the mountain round a front that's cut into it (order: "cliff")
##   slabs, flat, beehive           the roofs that go with stone walls. (The curly tiled ones don't: those belong on timber.)
##   and the pieces that go in a stone wall: quoins, piers, deep little windows, arched doors.

const PIECES := preload("res://scripts/buildings/pieces.gd")
const KINDS := 14                             # how many different blocks there are
const EDGE := 26.0                            # how sharp their edges are
const LINES := {true: [-1.0, -0.80, -0.27, 0.27, 0.80, 1.0], false: [-1.0, -0.72, 0.72, 1.0]}

static var _shapes := {}


static func add() -> void:
	for q in [["wall", "hewn", _hewn], ["post", "quoins", _quoins], ["post", "pier", _pier], ["window", "deep", _window_deep], ["window", "arched", _window_arched], ["door", "arch", _door_arch], ["door", "stone", _door_stone]]:
		PIECES.register(q[0], q[1], q[2], {"weight": 0.0})


## One of the blocks, a metre each way: a box with its faces out of true and its corners knocked off.
static func _shape(k: int, fine: bool) -> Dictionary:
	var key := k * 2 + int(fine)
	if _shapes.has(key): return _shapes[key]
	var r := RandomNumberGenerator.new(); r.seed = hash("block %d" % k); var planes: Array[Vector3] = []
	for axis in 3:
		for e in [-1.0, 1.0]:
			var n := Vector3(r.randf_range(-0.10, 0.10), r.randf_range(-0.10, 0.10), r.randf_range(-0.10, 0.10)); n[axis] = e; n = n.normalized(); planes.append(n / (0.5 * r.randf_range(0.93, 1.0)))
	for i in 5 + k % 3:
		var n := Vector3(r.randf_range(0.35, 1.0) * (1 if r.randf() < 0.5 else -1), r.randf_range(0.2, 1.0) * (1 if r.randf() < 0.6 else -1), r.randf_range(0.35, 1.0) * (1 if r.randf() < 0.5 else -1))
		if r.randf() < 0.35: n[r.randi() % 3] *= 0.1
		n = n.normalized(); planes.append(n / ((absf(n.x) + absf(n.y) + absf(n.z)) * 0.5 * r.randf_range(0.74, 0.92)))
	var on: Array = LINES[fine]; var m := on.size(); var v := PackedVector3Array(); var nn := PackedVector3Array(); var flat_ := PackedFloat32Array(); var quads := PackedInt32Array()
	for axis in 3:
		for e in [-1.0, 1.0]:
			var first := v.size()
			for j in m:
				for i in m:
					var d := Vector3.ZERO; d[axis] = e; d[(axis + 1) % 3] = on[i]; d[(axis + 2) % 3] = on[j]
					var total := 0.0; var most := 0.0; var out := Vector3.ZERO
					for q in planes:
						var t := d.dot(q)
						if t > 0.0: var c := pow(t, EDGE); total += c; most = maxf(most, c); out += q * c / t
					v.append(d * pow(total, -1.0 / EDGE)); nn.append(out.normalized()); flat_.append(clampf((most / total - 0.5) * 2.0, 0.0, 1.0))
			for j in m - 1:
				for i in m - 1:
					var a := first + j * m + i
					quads.append_array(PackedInt32Array([a, a + 1, a + m + 1, a + m]) if e > 0.0 else PackedInt32Array([a + 1, a, a + m, a + m + 1]))
	_shapes[key] = {"v": v, "n": nn, "flat": flat_, "quads": quads}
	return _shapes[key]


## Draw a heap of blocks: [[Transform3D (no scale), size, which shape], ...]. What nobody could see is left out, and where
## they're close together it's dark. [hard]: you can stand on it.
static func pile(s, blocks: Array, finish := "cliff", hard := true, fine := true) -> void:
	var back := []; var boxes := []; var n := blocks.size(); var least := []; var deep_ := 0.62 if finish == "flag" else 0.40 if finish == "quoin" else 0.0; var wide_ := 0.05 if finish == "flag" else 0.24 if finish == "quoin" else 0.62     # (thin ones, lying on each other, keep out less of the light)
	for b in blocks:
		var t: Transform3D = b[0] * Transform3D(Basis.from_scale(b[1]), Vector3.ZERO); back.append(t.affine_inverse()); boxes.append((t * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)).grow(0.18)); least.append(minf(b[1].x, minf(b[1].y, b[1].z)))
	for i in n:
		var at: Transform3D = blocks[i][0]; var size: Vector3 = blocks[i][1]; var shape := _shape(posmod(blocks[i][2], KINDS), fine and not s.low); var near := []
		for j in n:
			if j != i and (boxes[i] as AABB).intersects(boxes[j]): near.append(j)
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var shade := PackedVector2Array(); var hidden := PackedByteArray()
		for k in shape.v.size():
			var q: Vector3 = at * (shape.v[k] * size); var dark := 1.0; var inside := 0
			for j in near:
				var l: Vector3 = back[j] * q; var far := maxf(absf(l.x), maxf(absf(l.y), absf(l.z))) * 2.0
				if far < 0.88: inside = 1
				dark = minf(dark, lerpf(deep_, 1.0, smoothstep(0.90, 1.0 + wide_ / least[j], far)))
			v.append(q); nn.append((at.basis * (shape.n[k] / size)).normalized()); shade.append(Vector2(shape.flat[k], dark)); hidden.append(inside)
		var tv := PackedVector3Array(); var tn := PackedVector3Array(); var tu := PackedVector2Array(); var qs: PackedInt32Array = shape.quads
		for k in range(0, qs.size(), 4):
			var a := qs[k]; var b := qs[k + 1]; var c := qs[k + 2]; var d := qs[k + 3]
			if hidden[a] + hidden[b] + hidden[c] + hidden[d] == 4: continue
			for w in [a, c, b, a, d, c]: tv.append(v[w]); tn.append(nn[w]); tu.append(shade[w])
		s.facets(tv, tn, tu, finish)
		if hard and not s.low and least[i] > 0.3:
			var corners := PackedVector3Array()
			for x in [-0.46, 0.46]:
				for y in [-0.47, 0.47]:
					for z in [-0.46, 0.46]: corners.append(at * (Vector3(x, y, z) * size))
			s.hull(corners)


## A block: [box] is where it stands (its foot in the middle of the bottom), leaning with the joints of the rock.
static func _block(foot: Vector3, size: Vector3, r: RandomNumberGenerator, lean := Basis.IDENTITY, loose_ := 0.05) -> Array:
	var turn := lean * Basis(Vector3.UP, r.randf_range(-loose_, loose_) * 2.0) * Basis(Vector3.BACK, r.randf_range(-loose_, loose_))
	return [Transform3D(turn, foot + Vector3(0, size.y * 0.5, 0)), size, r.randi()]


# ------------------------------------------------------------------------------------------------- the mountain

## The cliff a front's been cut into. Columns of it either side, a brow hanging over the front to keep the weather off, the
## rest stepping back up the hill, and what's fallen off it lying at the foot. [top]: how high the front is.
static func crag(s, p: Dictionary, w: float, d: float, top: float) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash("crag %d" % p.seed); var out: float = p.cliff; var half := w * 0.5; var front := d * 0.5; var low: float = p.base - p.legs - 0.5; var blocks := []
	var lean := Basis(Vector3.UP, r.randf_range(-0.10, 0.10)) * Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)); var both: bool = p.through; var rear := -front if both else -front - 0.4
	for face in ([1.0, -1.0] if both else [1.0]):
		var side := Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI), Vector3.ZERO); var mine := []
		for e in [-1.0, 1.0]:                                                  # the columns, from the front outwards: each a bit lower and further back
			var x := 0.0
			while x < out:
				var wide := r.randf_range(0.95, 1.75); var gone := (x + wide * 0.5) / out; var high: float = lerpf(top + 0.9 + out * 0.35, top * 0.42, pow(minf(gone, 1.0), 1.5)) * r.randf_range(0.86, 1.10); var y := low
				var z: float = front + r.randf_range(0.35, 0.70) - pow(gone, 1.7) * d * 0.55; var deep := r.randf_range(1.9, 2.8)
				while y < high - 0.3:
					var tall := minf(r.randf_range(1.5, 3.3), high - y + 0.2); var in_ := 0.30 * (y - low) / top * r.randf()
					mine.append(_block(Vector3(e * (half + 0.10 + x + wide * 0.5), y - 0.15, z - in_ - deep * 0.5), Vector3(wide + 0.22, tall + 0.25, deep), r, lean, 0.035)); y += tall
				x += wide
		var y1 := top; var across := half + 0.55; var over := 1.0
		for row in 3:                                                         # the brow, and two courses going back up from it: long low ones, broken up by a tall one here and there
			var x := -across + (0.0 if row == 0 else r.randf_range(-0.5, 0.7)); var tall := r.randf_range(1.0, 1.3) * (1.0 if row == 0 else 0.8)
			while x < across - 0.2:
				var wide := minf(r.randf_range(1.9, 4.2) if row != 1 else r.randf_range(1.2, 2.6), across - x + 0.3); var up := 1.0 if r.randf() < 0.7 else r.randf_range(1.35, 1.8); var lift := r.randf_range(0.0, 0.16) if row == 0 else r.randf_range(-0.45, 0.0)
				mine.append(_block(Vector3(x + wide * 0.5, y1 + lift - (0.0 if row == 0 else 0.2), front + over * r.randf_range(0.70, 1.20) - 1.5), Vector3(wide + 0.24, tall * up + 0.2, 3.0), r, lean, 0.045)); x += wide
			y1 += tall; across *= r.randf_range(0.82, 0.95); over -= r.randf_range(1.0, 1.5)
		for q in mine: q[0] = side * q[0]; blocks.append(q)
	var z := front - 2.6                                                       # and behind: big ones, down the sides and over the top
	while z > rear - 0.6 and not both or both and z > -front + 2.2:
		for e in [-1.0, 1.0]:
			var wide := out * r.randf_range(0.62, 0.95); blocks.append(_block(Vector3(e * (half + 0.12 + wide * 0.5), low, z), Vector3(wide, (top - low) * r.randf_range(0.72, 1.04), 2.9), r, lean, 0.05))
		var x := -half
		while x < half:
			var wide := r.randf_range(2.2, 3.4); blocks.append(_block(Vector3(x + wide * 0.5, top - 0.1, z), Vector3(wide + 0.3, r.randf_range(0.9, 1.9), 3.0), r, lean, 0.05)); x += wide
		z -= 2.5
	if not both:
		var x := -half - out * 0.4
		while x < half + out * 0.4:
			var wide := r.randf_range(2.0, 3.2); blocks.append(_block(Vector3(x + wide * 0.5, low, -front - 0.95), Vector3(wide + 0.3, (top - low) * r.randf_range(0.75, 1.05), 1.6), r, lean, 0.04)); x += wide
	pile(s, blocks)
	var bits := []                                                             # what's come off it
	for e in [-1.0, 1.0]:
		for i in 5:
			var b := r.randf_range(0.28, 0.85) * (1.0 if i < 2 else 0.6); bits.append(_block(Vector3(e * (half + 0.55 + out * r.randf_range(0.05, 0.95)), -0.12, front + r.randf_range(0.55, 1.5) - 0.3 * i * 0.3), Vector3(b * 1.2, b * 0.8, b), r, Basis.IDENTITY, 0.5))
	pile(s, bits, "cliff", true, false)
	if s.snow > 0.05 and s.cover == "snow":                                    # snow, where it's flat enough to lie
		for q in blocks:
			var size: Vector3 = q[1]; var up: Vector3 = q[0] * Vector3(0, size.y * 0.47, 0)
			if up.y > top * 0.35 and not blocks.any(func(o): return o != q and absf((o[0] as Transform3D).origin.x - up.x) < o[1].x * 0.42 and absf((o[0] as Transform3D).origin.z - up.z) < o[1].z * 0.42 and (o[0] as Transform3D).origin.y + o[1].y * 0.5 > up.y + 0.25):
				s.cushion(Vector2(size.x * 0.88, size.z * 0.88), up, s.snow * 0.42, Basis(Vector3.UP, (q[0] as Transform3D).basis.get_euler().y))
	var under: float = top + s.thick(); var here: Transform3D = s._now          # (lanterns hang from the underside of the brow)
	for face in ([1.0, -1.0] if both else [1.0]):
		var a := Vector3(-half * face, under, (front + 0.9) * face); var b := Vector3(half * face, under, (front + 0.9) * face)
		s.slopes.append([here * a, here * b, here * Vector3(b.x, under, 0), here * Vector3(a.x, under, 0), func(u: float, t: float) -> Vector3: return here * (a.lerp(b, u) * Vector3(1, 1, 1.0 - t))])


## A walkway along the front of an upper floor: planks on beams that go back into the rock.
static func gallery(s, rail: Dictionary, w: float, z: float, y: float, r, look: Dictionary) -> void:
	var deep := 1.25; var n := maxi(2, int(w / 1.5))
	for i in n + 1:
		var x := (float(i) / n - 0.5) * (w - 0.3); s.box(Vector3(0.17, 0.20, deep + 0.75), Vector3(x, y - 0.16, z + deep * 0.5 - 0.28), "wood")
		if not s.low: s.beam(Vector3(x, y - 1.05, z + 0.05), Vector3(x, y - 0.24, z + deep - 0.15), 0.11, 0.13, "wood")
	if s.low: s.box(Vector3(w, 0.07, deep), Vector3(0, y - 0.03, z + deep * 0.5), "wood")
	else:
		var many := int(w / 0.27)
		for i in many: s.box(Vector3(w / many - 0.016, 0.06, deep + r.randf_range(-0.05, 0.10)), Vector3((i + 0.5) / many * w - w * 0.5, y - 0.03 + r.randf_range(-0.006, 0.006), z + deep * 0.5), "wood")
	s.solid(Vector3(w, 0.14, deep), Vector3(0, y - 0.07, z + deep * 0.5))
	if rail.is_empty(): return
	var was: Transform3D = s.at
	for i in n: s.at = was * Transform3D(Basis.IDENTITY, Vector3((i + 0.5) / n * w - w * 0.5, y, z + deep - 0.06)); PIECES.draw(rail, s, Vector3(w / n, 0.85, 0.1), r, look)
	for e in [-1.0, 1.0]: s.at = was * Transform3D(Basis(Vector3.UP, e * PI * 0.5), Vector3(e * (w * 0.5 - 0.05), y, z + deep * 0.5)); PIECES.draw(rail, s, Vector3(deep, 0.85, 0.1), r, look)
	s.at = was


# ------------------------------------------------------------------------------------------------- stone roofs

## Flagstones, laid like slates from the eaves up, each row lapping over the last; a row of rocks along the ridge to hold them.
## Straight, and not steep. Returns its slopes (corners, for the snow to lie on).
static func slabs(s, w: float, d: float, y: float, up: float, over: float, reach: float, r) -> Array:
	var hw := w * 0.5 + over; var hd := d * 0.5 + reach; var drop := up * reach / (d * 0.5); var lo := y - drop + 0.10; var top := y + up + 0.10; var out := []
	for e in [1.0, -1.0]:
		var turn := Basis(Vector3.UP, 0.0 if e > 0.0 else PI); var a := turn * Vector3(-hw, lo, hd); var b := turn * Vector3(hw, lo, hd); var c := turn * Vector3(hw, top, 0); var f := turn * Vector3(-hw, top, 0)
		s.quad(a, b, c, f, "under"); s.open = false; var down := Vector3(0, 0.14, 0); s.quad(b - down, a - down, f - down, c - down, "under"); s.quad(a - down, b - down, b, a, "wood"); s.open = true
		out.append([a + Vector3(0, 0.12, 0), b + Vector3(0, 0.12, 0), c + Vector3(0, 0.12, 0), f + Vector3(0, 0.12, 0)])
		var slope := Vector3(0, top - lo, -hd); var long := slope.length(); var rows := maxi(2, int(long / 0.62)); var blocks := []; var lie := turn * Basis(Vector3.RIGHT, atan2(top - lo, hd))
		if not s.low:
			for j in rows + 1:
				var x: float = -hw - r.randf_range(0.0, 0.25)
				while x < hw - 0.15:
					var wide: float = minf(r.randf_range(0.62, 1.35), hw + 0.22 - x); var t := (j + 0.30) / (rows + 0.6); var thick: float = r.randf_range(0.10, 0.17)
					var at := turn * (Vector3(x + wide * 0.5, lo, hd) + slope * t) + lie * Vector3(0, 0.06 + thick * 0.35, r.randf_range(-0.05, 0.05))
					blocks.append([Transform3D(lie * Basis(Vector3.RIGHT, 0.085) * Basis(Vector3.UP, r.randf_range(-0.06, 0.06)) * Basis(Vector3.BACK, r.randf_range(-0.025, 0.025)), at), Vector3(wide + 0.03, thick, long / (rows + 0.6) * 1.42), r.randi()]); x += wide
			pile(s, blocks, "flag", false, false)
		s.hull(PackedVector3Array([a, b, c, f, a - down * 1.6, b - down * 1.6, c - down * 1.6, f - down * 1.6].map(func(q): return q + Vector3(0, 0.10, 0))))
		for k in (0 if s.low else int(hw * 2.0 / 0.62)):                       # rafters, rough ones
			var u := (k + 0.5) / int(hw * 2.0 / 0.62); var foot := a.lerp(b, u) - down * 1.2; s.beam(foot + turn * slope * 0.32, foot - turn * slope * 0.02, 0.10, 0.11, "bark")
	var ridge := []; var x := -hw - 0.02
	while x < hw - 0.1:
		var wide: float = r.randf_range(0.42, 0.85); ridge.append(_block(Vector3(x + wide * 0.5, top - 0.06, 0), Vector3(wide + 0.05, r.randf_range(0.24, 0.34), 0.50), r, Basis.IDENTITY, 0.05)); x += wide
	pile(s, ridge, "flag", false, false)
	for e in [-1.0, 1.0]:                                                       # the ends
		var x_: float = e * w * 0.5; var q := [Vector3(x_, y - 0.12, d * 0.5), Vector3(x_, y - 0.12, -d * 0.5), Vector3(x_, top - 0.12, 0)]
		if e > 0: s.tri(q[0], q[1], q[2], "masonry")
		else: s.tri(q[1], q[0], q[2], "masonry")
		s.hull(PackedVector3Array([q[0], q[1], q[2], q[0] - Vector3(e * 0.2, 0, 0), q[1] - Vector3(e * 0.2, 0, 0), q[2] - Vector3(e * 0.2, 0, 0)]))
	return out


## A flat roof you can walk about on: poles poking out under it, beaten earth, a low wall round it with flagstones along the
## top and a horn of stone at each corner (it's the goats who like those).
static func flat(s, w: float, d: float, y: float, r) -> void:
	var hw := w * 0.5 + 0.10; var hd := d * 0.5 + 0.10; var high := 0.46
	s.box(Vector3(hw * 2.0, 0.22, hd * 2.0), Vector3(0, y + 0.11, 0), "earth"); s.solid(Vector3(hw * 2.0, 0.3, hd * 2.0), Vector3(0, y + 0.07, 0))
	if not s.low:
		var n := int(w / 0.62)
		for i in n:
			var x: float = ((i + 0.5) / n - 0.5) * w + r.randf_range(-0.06, 0.06)
			for e in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(x, y - 0.06, e * (hd - 0.4)), Vector3(x, y - 0.05, e * (hd + r.randf_range(0.22, 0.38)))]), 0.075, "bark", 7); s.turned(PackedVector2Array([Vector2(0.074, 0), Vector2(0, 0.001)]), Vector3(x, y - 0.05, e * (hd + 0.2)), "wood", 6)
	var caps := []
	for face in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * face); var long := hw if face % 2 == 0 else hd; var out := hd if face % 2 == 0 else hw
		s.box(Vector3(long * 2.0 + 0.24, high + 0.24, 0.28), turn * Vector3(0, y + (high + 0.24) * 0.5, out), "masonry", turn); s.solid(Vector3(long * 2.0, high, 0.28) if face % 2 == 0 else Vector3(0.28, high, long * 2.0), turn * Vector3(0, y + 0.2 + high * 0.5, out))
		var x := -long - 0.2
		while x < long + 0.1:
			var wide: float = r.randf_range(0.5, 1.0); caps.append([Transform3D(turn * Basis(Vector3.UP, r.randf_range(-0.04, 0.04)), turn * Vector3(x + wide * 0.5, y + high + 0.28, out)), Vector3(wide + 0.02, 0.13, 0.46), r.randi()]); x += wide
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]: caps.append(_block(Vector3(x * hw, y + high + 0.26, z * hd), Vector3(0.40, 0.42, 0.40), r, Basis.IDENTITY, 0.04)); caps.append(_block(Vector3(x * (hw + 0.02), y + high + 0.62, z * (hd + 0.02)), Vector3(0.25, 0.30, 0.25), r, Basis.IDENTITY, 0.08))
	pile(s, caps, "flag", false, false)
	if s.snow > 0.05: s.cushion(Vector2(hw * 2.0 - 0.3, hd * 2.0 - 0.3), Vector3(0, y + 0.21, 0), s.snow * 0.42)
	var here: Transform3D = s._now; var under: float = y - 0.05 + s.thick()     # (what hangs, hangs from the ends of the poles)
	s.slopes.append([here * Vector3(-hw, under, hd + 0.4), here * Vector3(hw, under, hd + 0.4), here * Vector3(hw, under, 0), here * Vector3(-hw, under, 0), func(u: float, t: float) -> Vector3: return here * Vector3(lerpf(-hw, hw, u), under, (hd + 0.4) * (1.0 - t))])


## Rings of stone, each a little further in than the last, till they meet. For a round one, [far] from the middle to a corner.
static func beehive(s, sides: int, far: float, y: float, r) -> void:
	var blocks := []; var n := 9; var tall := far * 0.95; var eave := []
	var line := PackedVector2Array()
	for j in 13: var t := j / 12.0; line.append(Vector2((far + 0.12) * cos(t * PI * 0.5) if j < 12 else 0.0, sin(pow(t, 0.92) * PI * 0.5) * tall))
	s.turned(line, Vector3(0, y, 0), "masonry", sides * 2 if s.low else 40)
	for j in (0 if s.low else n):
		var t := (j + 0.1) / n; var at := (far + 0.10) * cos(t * PI * 0.5); var up := sin(pow(t, 0.92) * PI * 0.5) * tall; var many := maxi(4, int(TAU * at / 0.95)); var turn: float = r.randf() * TAU
		if at < 0.3: break
		for i in many:
			var a := turn + TAU * i / many; var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.10 - 0.55 * t); blocks.append([Transform3D(b, Vector3(sin(a) * at, y + up + 0.06, cos(a) * at)), Vector3(TAU * at / many * r.randf_range(0.86, 1.02), 0.19 * r.randf_range(0.8, 1.25), 0.56), r.randi()])
	pile(s, blocks, "flag", false, false)
	for i in sides * 2: var a := TAU * i / (sides * 2.0); eave.append([Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (far + 0.14) + Vector3(0, y - 0.02, 0)), Vector3(TAU * far / sides / 2.0 * 1.12, 0.15, 0.72), r.randi()])
	pile(s, eave, "flag", false, false)
	pile(s, [_block(Vector3(0, y + tall - 0.08, 0), Vector3(0.62, 0.30, 0.62), r), _block(Vector3(0, y + tall + 0.18, 0), Vector3(0.32, 0.40, 0.32), r)], "flag", false, false)
	for j in 5:
		var t0 := j / 5.0; var t1 := (j + 1) / 5.0; var ring := PackedVector3Array()
		for i in 10: var a := TAU * i / 10.0; ring.append(Vector3(sin(a) * far * cos(t0 * PI * 0.5), y + sin(t0 * PI * 0.5) * tall, cos(a) * far * cos(t0 * PI * 0.5))); ring.append(Vector3(sin(a) * maxf(0.2, far * cos(t1 * PI * 0.5)), y + sin(t1 * PI * 0.5) * tall, cos(a) * maxf(0.2, far * cos(t1 * PI * 0.5))))
		s.hull(ring)


# ------------------------------------------------------------------------------------------------- what goes in the walls

static func _hewn(s, size: Vector3, _r, _look) -> void:
	s.stand(size, Vector3.ZERO, "masonry"); s.solid(size, Vector3(0, size.y * 0.5, 0))


## The corner of a stone wall: long stones and short ones, turn and turn about.
static func _quoins(s, size: Vector3, r, _look) -> void:
	var y := 0.0; var i: int = r.randi() % 2; var blocks := []
	while y < size.y - 0.08:
		var tall: float = minf(r.randf_range(0.28, 0.44), size.y - y); var long: float = r.randf_range(0.62, 0.86); blocks.append(_block(Vector3(0, y, 0), Vector3(long if i % 2 == 0 else 0.46, tall + 0.03, 0.46 if i % 2 == 0 else long), r, Basis.IDENTITY, 0.015)); y += tall; i += 1
	pile(s, blocks, "quoin", false, false)


## A pillar left standing when the rest of the rock was cut away: wide at the foot, and again where it meets the roof.
static func _pier(s, size: Vector3, r, _look) -> void:
	var w := size.x * 1.35; var h := size.y; var rings := [[1.42, 0.0], [1.36, 0.30], [1.02, 0.46], [0.92, h * 0.5], [1.0, h - 0.62], [1.40, h - 0.24], [1.52, h]]
	for k in rings.size() - 1:
		var a: float = w * 0.5 * rings[k][0]; var b: float = w * 0.5 * rings[k + 1][0]; var y0: float = rings[k][1]; var y1: float = rings[k + 1][1]; var ca := a * 0.34; var cb := b * 0.34
		var lo := [Vector2(-a + ca, a), Vector2(a - ca, a), Vector2(a, a - ca), Vector2(a, -a + ca), Vector2(a - ca, -a), Vector2(-a + ca, -a), Vector2(-a, -a + ca), Vector2(-a, a - ca)]; var hi := [Vector2(-b + cb, b), Vector2(b - cb, b), Vector2(b, b - cb), Vector2(b, -b + cb), Vector2(b - cb, -b), Vector2(-b + cb, -b), Vector2(-b, -b + cb), Vector2(-b, b - cb)]
		for i in 8: var j := (i + 1) % 8; s.quad(Vector3(lo[i].x, y0, lo[i].y), Vector3(lo[j].x, y0, lo[j].y), Vector3(hi[j].x, y1, hi[j].y), Vector3(hi[i].x, y1, hi[i].y), "hewn")
	if not s.low: pile(s, [_block(Vector3(0, -0.05, 0), Vector3(w * 1.62, 0.20, w * 1.62), r, Basis.IDENTITY, 0.02)], "quoin", false, false)


## A wall with an arch through it: [wide], from [sill] up to [spring], and [rise] more in the middle.
static func _arch(s, size: Vector3, wide: float, sill: float, spring: float, rise: float) -> void:
	var side := (size.x - wide) * 0.5; var n := 5 if s.low else 14; var z := size.z * 0.5; var hw := wide * 0.5
	for k in [-1.0, 1.0]: s.stand(Vector3(side, size.y, size.z), Vector3(k * (size.x - side) * 0.5, 0, 0), "masonry")
	if sill > 0.0: s.stand(Vector3(wide, sill, size.z), Vector3.ZERO, "masonry")
	var pts := PackedVector2Array()
	for i in n + 1: var a := PI - PI * i / n; pts.append(Vector2(cos(a) * hw, spring + sin(a) * rise))
	for i in n:
		var a := pts[i]; var b := pts[i + 1]
		s.quad(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, size.y, z), Vector3(a.x, size.y, z), "masonry"); s.quad(Vector3(b.x, b.y, -z), Vector3(a.x, a.y, -z), Vector3(a.x, size.y, -z), Vector3(b.x, size.y, -z), "masonry")
		s.quad(Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z), "masonry")


## Stones round an arch, standing a little proud of the wall.
static func _voussoirs(s, wide: float, foot: float, spring: float, rise: float, z: float, r, big := 0.30) -> void:
	var blocks := []; var hw := wide * 0.5 + big * 0.42; var up := rise + big * 0.42; var n := maxi(5, int(wide / 0.34)) | 1; var y := foot
	for i in n:
		var a := PI - PI * (i + 0.5) / n; var at := Vector3(cos(a) * hw, spring + sin(a) * up, z); var along := Vector3(-sin(a) * hw, cos(a) * up, 0).normalized(); var key: bool = i == n / 2; var long := PI * 0.5 * (hw + up) / n
		blocks.append([Transform3D(Basis(along * -1.0, Vector3(along.y, -along.x, 0) * -1.0, Vector3.BACK), at), Vector3(long * 1.02, big * (1.35 if key else 1.0), 0.34 + (0.08 if key else 0.0)), r.randi()])
	while y < spring - 0.1:
		var tall: float = minf(r.randf_range(0.30, 0.50), spring - y)
		for e in [-1.0, 1.0]: blocks.append(_block(Vector3(e * (hw + 0.02), y, z), Vector3(big * r.randf_range(0.95, 1.35), tall + 0.02, 0.32), r, Basis.IDENTITY, 0.015))
		y += tall
	pile(s, blocks, "quoin", false, false)


## Small, and set deep: a stone over it, a stone under it, and a board on a hinge for when it blows.
static func _window_deep(s, size: Vector3, r, look) -> void:
	var wide := minf(size.x * 0.52, 1.10); var sill := 1.0 if look.get("storey", 0) == 0 else 0.8; var head := sill + minf(1.0, size.y - sill - 0.45); var side := (size.x - wide) * 0.5; var z := size.z * 0.5
	for k in [-1.0, 1.0]: s.stand(Vector3(side, size.y, size.z), Vector3(k * (size.x - side) * 0.5, 0, 0), "masonry")
	s.stand(Vector3(wide, sill, size.z), Vector3.ZERO, "masonry"); s.stand(Vector3(wide, size.y - head, size.z), Vector3(0, head, 0), "masonry")
	var glass: int = s.pane(Vector2(wide, head - sill), Vector3(0, (sill + head) * 0.5, -0.06), "paper" if r.randf() < look.get("lit", 0.7) else "paper_dark")
	PIECES._window_solid(s, size, look, Rect2(-wide * 0.5, sill - 0.1, wide, head - sill + 0.2), s.loose.size() + 1 if glass > 0 else 0)
	pile(s, [_block(Vector3(0, head - 0.02, z - 0.06), Vector3(wide + 0.62, 0.32, 0.36), r, Basis.IDENTITY, 0.015), _block(Vector3(0, sill - 0.17, z - 0.02), Vector3(wide + 0.40, 0.18, 0.44), r, Basis.IDENTITY, 0.01)], "quoin", false, false)
	if s.low: return
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, (sill + head) * 0.5, 0.0)); s.loosen("bars", {"pane": glass})
	for x in [-wide * 0.17, wide * 0.17]: PIECES._bar(s, Vector2(x, -(head - sill) * 0.5), Vector2(x, (head - sill) * 0.5), 0.05)
	PIECES._bar(s, Vector2(-wide * 0.5, 0), Vector2(wide * 0.5, 0), 0.05); s.fixed(); s.at = was
	var e: float = 1.0 if r.randf() < 0.5 else -1.0
	if side > wide * 0.42:                                                     # the shutter, folded back
		for b in 3: s.box(Vector3(wide * 0.155, head - sill - 0.06, 0.05), Vector3(e * (wide * 0.5 + 0.08 + wide * 0.165 * (b + 0.5)), (sill + head) * 0.5, z + 0.05), "door")
		for y in [0.25, 0.75]: s.box(Vector3(wide * 0.50, 0.08, 0.04), Vector3(e * (wide * 0.5 + 0.08 + wide * 0.25), lerpf(sill, head, y), z + 0.09), "wood")


static func _window_arched(s, size: Vector3, r, look) -> void:
	var wide := minf(size.x * 0.60, 1.45); var sill := 0.9 if look.get("storey", 0) == 0 else 0.7; var rise := wide * 0.36; var spring := minf(sill + 0.95, size.y - rise - 0.35); var tall := spring + rise - sill
	_arch(s, size, wide, sill, spring, rise)
	var glass: int = s.pane(Vector2(wide, tall), Vector3(0, sill + tall * 0.5, -0.05), "paper" if r.randf() < look.get("lit", 0.7) else "paper_dark")
	PIECES._window_solid(s, size, look, Rect2(-wide * 0.5, sill - 0.1, wide, tall + 0.1), s.loose.size() + 1 if glass > 0 else 0)
	_voussoirs(s, wide, sill, spring, rise, size.z * 0.5 - 0.06, r, 0.24); pile(s, [_block(Vector3(0, sill - 0.17, size.z * 0.5), Vector3(wide + 0.62, 0.18, 0.42), r, Basis.IDENTITY, 0.01)], "quoin", false, false)
	if s.low: return
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, sill, 0.0)); s.loosen("bars", {"pane": glass})
	for i in 4: var x := (i / 3.0 - 0.5) * wide * 0.94; PIECES._bar(s, Vector2(x, 0), Vector2(x, spring - sill + rise * sqrt(maxf(0.0, 1.0 - pow(x / wide * 2.0, 2.0)))), 0.05)
	for y in [0.30, 0.72]: PIECES._bar(s, Vector2(-wide * 0.5, y * (spring - sill)), Vector2(wide * 0.5, y * (spring - sill)), 0.05)
	PIECES._bar(s, Vector2(-wide * 0.5, spring - sill), Vector2(wide * 0.5, spring - sill), 0.05); s.fixed(); s.at = was


static func _planks(s, w: float, h: float) -> void:
	if s.low:
		s.box(Vector3(w, h, 0.08), Vector3(w * 0.5, h * 0.5, 0), "door")
		return
	for i in 4: s.box(Vector3(w / 4.0 - 0.012, h - 0.02 * (i % 2), 0.07), Vector3((i + 0.5) * w / 4.0, h * 0.5, 0), "door")
	for y in [0.16, 0.50, 0.84]:
		for z in [-0.045, 0.045]: s.box(Vector3(w * 0.90, 0.09, 0.035), Vector3(w * 0.5, h * y, z), "dark")
	s.box(Vector3(0.05, 0.17, 0.20), Vector3(w - 0.11, h * 0.46, 0), "bronze")


## An arched way in, big enough for anybody, with plank doors and a fan of boards over them.
static func _door_arch(s, size: Vector3, r, look) -> void:
	var way: Vector2 = PIECES._way(size, look); var spring := minf(way.y, size.y - 0.5); var rise := minf(way.x * 0.36, size.y - 0.16 - spring); var hw := way.x * 0.5
	_arch(s, size, way.x, 0.0, spring, rise); s.socket("door", Vector3(0, 0, 0.5))
	for k in [-1.0, 1.0]: var side := (size.x - way.x) * 0.5; s.solid(Vector3(side, size.y, size.z), Vector3(k * (size.x - side) * 0.5, size.y * 0.5, 0))
	_voussoirs(s, way.x, 0.0, spring, rise, size.z * 0.5 - 0.05, r)
	s.box(Vector3(way.x, 0.14, 0.16), Vector3(0, spring - 0.02, 0), "wood")
	if not s.low:
		for i in 7: var x := (i + 0.5) / 7.0 * way.x - hw; var h := rise * sqrt(maxf(0.0, 1.0 - pow(absf(x) / hw, 2.0))) + 0.06; s.box(Vector3(way.x / 7.0 - 0.012, h, 0.06), Vector3(x, spring + h * 0.5, -0.02), "door")
	PIECES._leaves(s, size, way.x, spring - 0.06, look, func(w: float, h: float): _planks(s, w, h))


## A square way in: big stones up the sides, a bigger one across the top.
static func _door_stone(s, size: Vector3, r, look) -> void:
	var way: Vector2 = PIECES._way(size, look); var side := (size.x - way.x) * 0.5; var blocks := []; var z := size.z * 0.5 - 0.08
	for k in [-1.0, 1.0]:
		s.stand(Vector3(side, size.y, size.z), Vector3(k * (size.x - side) * 0.5, 0, 0), "masonry"); s.solid(Vector3(side, size.y, size.z), Vector3(k * (size.x - side) * 0.5, size.y * 0.5, 0)); var y := 0.0
		while y < way.y - 0.1: var tall: float = minf(r.randf_range(0.45, 0.85), way.y - y); blocks.append(_block(Vector3(k * (way.x * 0.5 + 0.13), y, z), Vector3(r.randf_range(0.28, 0.42), tall + 0.02, 0.38), r, Basis.IDENTITY, 0.012)); y += tall
	s.stand(Vector3(way.x, size.y - way.y, size.z), Vector3(0, way.y, 0), "masonry"); blocks.append(_block(Vector3(0, way.y - 0.02, z), Vector3(way.x + 0.95, minf(0.42, size.y - way.y), 0.46), r, Basis.IDENTITY, 0.01))
	pile(s, blocks, "quoin", false, false); s.socket("door", Vector3(0, 0, 0.5))
	PIECES._leaves(s, size, way.x, way.y - 0.04, look, func(w: float, h: float): _planks(s, w, h))
