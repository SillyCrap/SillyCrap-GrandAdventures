extends RefCounted
## A market stall: a counter with goods heaped up on it, an awning of striped cloth that moves in the wind, a lantern, baskets by its feet. For market
## streets, town squares, the end of a bridge: put a few in a row, each with another trade.
##
##   const STALL := preload("res://scripts/buildings/stall.gd")
##   STALL.put(parent, Transform3D(Basis(Vector3.UP, turn), foot), {"trade": "greens", "seed": 3})          (whoever's buying stands at +Z, the seller behind)
##
##   trade   anything in goods.gd (greens, cloth, honey, tea, noodles, hats, weed, ...)       wide   2.6
##   stripes [two finishes]       place   where (places.gd)       name   painted on the board, or none
## Its sockets: "seller" (where they stand), "buyer".

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const STRIPES := [["cloth", "cream"], ["cloth_blue", "cream"], ["knit_gold", "cloth"], ["cloth_green", "cream"], ["pink_paint", "cream"]]


static func put(parent: Node3D, at: Transform3D, o := {}) -> Node3D:
	var q := {"trade": "general", "seed": 1, "wide": 2.6, "stripes": STRIPES[int(o.get("seed", 1)) % STRIPES.size()], "name": ""}
	for k in q: q[k] = o.get(k, q[k])
	var n := MAKER.own("stall " + var_to_str(q), {"style": "shop", "seed": q.seed, "place": o.get("place", "valley"), "trade": q.trade}, _draw.bind(q), 70.0); n.name = "Stall_" + str(q.trade); n.transform = at; parent.add_child(n)
	if q.name != "":
		var l := Label3D.new(); l.name = "Name"; l.text = q.name; l.font_size = 48; l.outline_size = 8; l.modulate = Color("ffe0a0"); l.outline_modulate = Color("2a130a"); l.pixel_size = minf(0.0042, q.wide * 0.62 / (0.52 * 48.0 * str(q.name).length())); l.double_sided = false
		l.position = Vector3(0, 2.36, 1.325); l.visibility_range_end = 30.0; n.add_child(l)
	return n


static func _draw(s, r: RandomNumberGenerator, look: Dictionary, _p, q: Dictionary) -> void:
	var w: float = q.wide * 0.5; var deep := 0.62; var tops := {}
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var high := 2.30 if z > 0.0 else 2.62; var foot := Vector3(x * w, -0.12, z * deep); var top := Vector3(x * w * 0.98 + r.randf_range(-0.02, 0.02), high, z * deep * 0.98); s.tube(PackedVector3Array([foot, foot.lerp(top, 0.5) + Vector3(r.randf_range(-0.012, 0.012), 0, 0), top]), 0.043, "bamboo", 8); tops[Vector2(x, z)] = top
			for y in [0.6, 1.2, 1.8]: s.egg(foot.lerp(top, (y + 0.12) / (high + 0.12)), Vector3(0.049, 0.012, 0.049), "bamboo", Basis.IDENTITY, 8, 4)
	for z in [-1.0, 1.0]: s.tube(PackedVector3Array([tops[Vector2(-1, z)] + Vector3(-0.22, -0.03, 0), tops[Vector2(1, z)] + Vector3(0.22, -0.03, 0)]), 0.036, "bamboo", 8)
	for x in [-1.0, 1.0]: s.tube(PackedVector3Array([tops[Vector2(x, -1)] + Vector3(0, 0.0, -0.16), tops[Vector2(x, 1)] + Vector3(0, 0.02, 0.62) - Vector3(0, 0.17, 0)]), 0.032, "bamboo", 8); for z in [-1.0, 1.0]: _lash(s, tops[Vector2(x, z)] - Vector3(0, 0.03, 0))
	_awning(s, w + 0.26, tops[Vector2(1, -1)].y + 0.05, tops[Vector2(1, 1)].y - 0.10, -deep - 0.18, deep + 0.62, q.stripes)
	# the counter: a board on trestles with a cloth over the front of it, and the goods heaped on a step
	s.box(Vector3(w * 2.0 + 0.10, 0.05, 0.86), Vector3(0, 0.86, 0.18), "door"); s.box(Vector3(w * 2.0 - 0.1, 0.045, 0.36), Vector3(0, 1.06, -0.03), "wood"); s.box(Vector3(w * 2.0 - 0.14, 0.20, 0.03), Vector3(0, 0.96, 0.13), "under")
	for x in [-1.0, 1.0]: for z in [-0.12, 0.50]: s.beam(Vector3(x * (w - 0.16), -0.05, z), Vector3(x * (w - 0.22), 0.84, 0.18 + (z - 0.18) * 0.5), 0.055, 0.055, "wood")
	s.solid(Vector3(w * 2.0 + 0.1, 1.08, 0.86), Vector3(0, 0.54, 0.18)); s.curtain(w * 2.0 + 0.04, 0.50, Vector3(0, 0.88, 0.665), q.stripes[0])
	s.socket("seller", Vector3(0, 0, -0.95)); s.socket("buyer", Vector3(0, 0, 1.35))
	if s.low: s.box(Vector3(w * 1.8, 0.2, 0.5), Vector3(0, 1.0, 0.2), {"greens": "leaf2", "honey": "honey", "cloth": "cloth_blue"}.get(q.trade, "jar")); return
	var x := -w + 0.20
	while x < w - 0.14: GOODS.put(s, q.trade, Vector3(x, 0.885, 0.42 + r.randf_range(-0.05, 0.05)), r); x += r.randf_range(0.25, 0.31)
	x = -w + 0.22
	while x < w - 0.16: GOODS.put(s, q.trade, Vector3(x, 1.083, 0.0 + r.randf_range(-0.03, 0.03)), r); x += r.randf_range(0.26, 0.33)
	for k in 2:                                            # baskets by its feet, full
		var side: float = -1.0 if k else 1.0; var at := Vector3(side * (w + 0.36 - 0.10 * k), 0.0, 0.30 + 0.42 * k); var big: float = r.randf_range(0.24, 0.29); s.turned(PackedVector2Array([Vector2(big * 0.72, 0), Vector2(big * 0.95, 0.14), Vector2(big, 0.29), Vector2(big + 0.022, 0.31), Vector2(big, 0.335), Vector2(big - 0.03, 0.31), Vector2(big - 0.04, 0.20)]), at, "straw", 16)
		s.turned(PackedVector2Array([Vector2(big - 0.03, 0.23), Vector2(0, 0.26)]), at, "hay", 12); s.solid(Vector3(big * 1.7, 0.36, big * 1.7), at + Vector3(0, 0.18, 0))
		for j in 4: var a := TAU * j / 4.0 + k; GOODS.put(s, q.trade, at + Vector3(cos(a) * big * 0.42, 0.245, sin(a) * big * 0.42), r)
	var hook: Vector3 = tops[Vector2(1.0 if int(q.seed) % 2 else -1.0, 1)] + Vector3(0, -0.10, 0.42); var was: Transform3D = s.at; s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * 0.62), hook)
	s.hang(0.0, 0.0, 0.5); load("res://scripts/buildings/pieces.gd")._hanging_round_lantern(s, Vector3.ONE, r, look); s.unhang(); s.at = was
	if q.name != "": s.box(Vector3(w * 1.50, 0.26, 0.04), Vector3(0, 2.36, 1.29), "sign"); for e in [-1.0, 1.0]: s.box(Vector3(w * 1.56, 0.03, 0.055), Vector3(0, 2.36 + e * 0.14, 1.29), "gold")


## Rope, wound round where two canes cross.
static func _lash(s, at: Vector3) -> void:
	if s.low: return
	var p := PackedVector3Array(); for i in 22: var a := i * 0.95; p.append(at + Vector3(cos(a) * 0.056, (i % 11 - 5) * 0.011, sin(a) * 0.056)); s.tube(p, 0.010, "rope", 5)


## Striped cloth, sagging between its canes, with a scalloped edge hanging down at the front.
static func _awning(s, half: float, back: float, front: float, z0: float, z1: float, stripes: Array) -> void:
	var many := 3 if s.low else 9; var across := 2 if s.low else 6; var down := 3 if s.low else 9; var drop := 0.26; s.hang(back + 0.3, 0.02, 0.10)
	for k in many:
		var a := lerpf(-half, half, float(k) / many); var b := lerpf(-half, half, float(k + 1) / many)
		for side in [1.0, -1.0]:
			var rows := []; var lay := []
			for j in down + 3:
				var row := PackedVector3Array(); var uv := PackedVector2Array(); var t := minf(float(j) / down, 1.0); var hem := float(maxi(j - down, 0)) / 2.0
				for i in across + 1:
					var u := float(i) / across; var x := lerpf(a, b, u); var sag := -0.085 * sin(PI * t) * (0.55 + 0.45 * cos(x / half * PI * 0.5)) - 0.02 * absf(sin((x / half + 1.0) * PI)); var y := lerpf(back, front, t) + sag
					var z := lerpf(z0, z1, t) + 0.02 * hem; y -= hem * drop * (0.62 + 0.38 * sin(PI * u)); row.append(Vector3(x, y - (0.006 if side < 0.0 else 0.0), z)); uv.append(Vector2(x * 1.7, (t * (z1 - z0) + hem * drop) * 1.7))
				rows.append(row); lay.append(uv)
			s.sheet(rows, stripes[k % 2], side < 0.0, lay)
	s.unhang(); s.hull(PackedVector3Array([Vector3(-half, back, z0), Vector3(half, back, z0), Vector3(-half, front, z1), Vector3(half, front, z1), Vector3(-half, back - 0.12, z0), Vector3(half, back - 0.12, z0), Vector3(-half, front - 0.12, z1), Vector3(half, front - 0.12, z1)]))
	s.springy(Vector3(half * 2.0, 0.7, z1 - z0), Vector3(0, (back + front) * 0.5, (z0 + z1) * 0.5), 0.9, "cloth", Color("c8a06a"))      # (you can bounce on it)
