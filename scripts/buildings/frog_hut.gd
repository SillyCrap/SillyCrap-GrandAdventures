extends RefCounted
## Where a frog like Ralph lives. The house looks like its owner, and like its owner it can hardly keep its eyes open: a fat round
## toad of clay with a wide mouth to walk in at, a tongue rolled out for a doormat, two lamps for eyes under heavy lids, and smoke
## coming out of its nose. On its head, lily pads or a hat of thatch with the corners turned up. Outside, a deck to lie about on: a
## hammock, cushions, a jar of honey with the lid off, honey weed in pots, more of it hung up to dry, and on a post by the steps a
## hand, to say hello with one finger.
##
##   add_child(BuildingMaker.make({"style": "frog", "seed": 3}))
##   add_child(BuildingMaker.make({"style": "frog", "kind": "shop", "size": 3.6, "roof": "thatch", "legs": 1.4}))
##
## What an order can say besides the usual (place, trade, name, colours, finishes):
##   kind   "hut", "shop" (a counter in one corner of its mouth), "lounge" (big, cushions round a smoking bowl), "rolling" (where they roll it)
##   size   from the middle to the wall, metres (2.8 to 4.8)      roof   "pads", "thatch"
##   lids   how far shut its eyes are, left and right: Vector2(0.5, 0.8)      legs   how far down its posts go
##   still, rods, lute   true, false: swamp people's things (what they make honey shine in, fishing rods, something to play on the porch)
##   joined   true: its deck comes up against a walk of the same height, so nothing sticks out over the edge in front
##   deck   how far out in front the deck comes      hammock   true, false     tongue, hand   true, false
##
## lounge() is only the lying about, to put down on a floor somewhere else.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const SMOKE := preload("res://scripts/props/smoke_plume.gd")

const TALL := 2.62               # the wall, without the brow
const THICK := 0.34
const FLOOR := 0.42              # the deck, over the ground
const PORTS := [PI + 0.30, PI - 0.30, 1.40]          # its round windows, which way they look
const HEAD := 2.32               # the roof of its mouth
const SKINS := [["8a9a4a", "5f7434"], ["a39a55", "766d38"], ["6f9360", "476a42"], ["b08a4e", "7f5c30"], ["7e8f6e", "55664a"], ["a8a062", "6c7a3a"]]
const SAYINGS := ["GO AWAY", "HOP OFF", "BACK IN 5 YEARS", "OUT TO LUNCH. SINCE MAY", "DON'T KNOCK", "WIPE YOUR HOOVES. THEN LEAVE", "NOBODY HOME. HEH", "NO FLIES", "BEWARE OF NOTHING", "SHHH"]


static func dir(a: float) -> Vector3: return Vector3(sin(a), 0, cos(a))


static func make(order := {}) -> Node3D:
	var o: Dictionary = order.duplicate(true); o["style"] = "frog"
	var r := RandomNumberGenerator.new(); r.seed = hash("frog %d" % int(o.get("seed", 0)))
	var kind: String = o.get("kind", "hut")
	var q := {"kind": kind, "size": snappedf(r.randf_range(3.1, 3.7), 0.05) if kind != "lounge" else 4.5, "roof": "pads" if r.randf() < 0.6 else "thatch",
		"lids": Vector2(snappedf(r.randf_range(0.35, 0.8), 0.05), snappedf(r.randf_range(0.35, 0.8), 0.05)), "legs": 0.0, "deck": 2.4, "rocker": false, "hammock": kind != "shop", "tongue": true, "hand": r.randf() < 0.6, "still": r.randf() < 0.45 and kind != "shop", "rods": r.randf() < 0.7, "lute": r.randf() < 0.6, "joined": false, "says": SAYINGS[r.randi() % SAYINGS.size()]}
	var skin: Array = SKINS[r.randi() % SKINS.size()]
	for k in q: q[k] = o.get(k, q[k])
	q["named"] = o.get("name", "") != ""
	o["finishes"] = {"toad": Color(skin[0]), "toad_dark": Color(skin[1]), "wall": Color(skin[0]), "lip": Color(skin[1]).lerp(Color("a8433a"), 0.35)}.merged(o.get("finishes", {}), true)
	o["tiles"] = "thatch"                                                          # (under the lily pads too)
	for k in ["kind", "size", "roof", "lids", "deck", "hammock", "tongue", "hand", "says", "still", "rods", "lute", "joined", "rocker"]: o.erase(k)
	o["trade"] = o.get("trade", "weed")
	var root := MAKER.own("frog hut " + var_to_str(q), o, func(s, r_, look: Dictionary, _p: Dictionary): _draw(s, r_, look, q), 90.0)
	root.name = "FrogHut"; root.set_meta("frog", q)
	var room := MAKER.own("frog room " + var_to_str(q), o, func(s, r_, look: Dictionary, _p: Dictionary): _room(s, r_, look, q), 45.0); room.name = "Room"; root.add_child(room)
	var at: Dictionary = root.get_meta("sockets").merged(room.get_meta("sockets")); root.set_meta("sockets", at); root.set_meta("route", PackedVector3Array([at.steps, at.door, at["in"]])); root.set_meta("triangles", root.get_meta("triangles") + room.get_meta("triangles"))
	for k in ["nose_0", "nose_1"]:                                              # it smokes
		var p := SMOKE.new().build(at[k], "nostril"); p.rotation = Vector3(1.05, 0.0, 0.0); root.add_child(p)
	if at.has("bowl"): root.add_child(SMOKE.new().build(at.bowl, "honey bowl"))
	if room.get_meta("sockets").has("bowl"): room.add_child(SMOKE.new().build(room.get_meta("sockets").bowl, "honey bowl"))
	for row in [["sign", q.says, 1.02, 0.0034, -0.25], ["board", o.get("name", ""), 2.3, 0.0078, 0.0]]:
		if not at.has(row[0]) or row[1] == "": continue
		var l := Label3D.new(); l.name = "Says" if row[0] == "sign" else "Name"; l.text = row[1]; l.font_size = 60; l.outline_size = 8; l.modulate = Color("ffe0a0"); l.outline_modulate = Color("2a130a"); l.pixel_size = minf(row[3], row[2] / (0.58 * 60.0 * row[1].length()))
		l.basis = Basis(Vector3.UP, row[4]) * Basis(Vector3.BACK, 0.05 if row[0] == "sign" else 0.0); l.position = at[row[0]] + l.basis.z * 0.012; l.visibility_range_end = 40.0; l.shaded = true; l.double_sided = false; root.add_child(l)
	return root


## Somewhere to sell tea from: a counter cut out of a log, pots on it, a lily pad on a stalk to keep the sun off, and a box to stand on.
## Its sockets: "counter" (whoever's selling, up on the box), "customer". +Z is the customer's side.
static func tea_stand(seed_ := 0, place: Variant = "marsh") -> Node3D:
	var root := MAKER.own("tea stand %d" % seed_, {"style": "frog", "seed": seed_, "place": place, "trade": "tea"}, func(s, r, _look, _p):
		s.stand(Vector3(1.55, 0.72, 0.44), Vector3.ZERO, "bark"); s.box(Vector3(1.75, 0.07, 0.62), Vector3(0, 0.755, 0.02), "door"); s.solid(Vector3(1.7, 0.8, 0.6), Vector3(0, 0.4, 0)); s.shade(Vector2(1.0, 0.45), Vector3.ZERO, 0.2)
		GOODS._teapot(s, Vector3(-0.50, 0.79, 0.02), r); for k in 3: GOODS.put(s, "tea", Vector3(-0.08 + 0.30 * k, 0.79, r.randf_range(-0.10, 0.08)), r)
		s.stand(Vector3(1.0, 0.30, 0.5), Vector3(0, 0, -0.80), "wood"); s.solid(Vector3(1.0, 0.30, 0.5), Vector3(0, 0.15, -0.80)); s.socket("counter", Vector3(0, 0.30, -0.80)); s.socket("customer", Vector3(0, 0, 1.2))
		var line := _smooth(PackedVector3Array([Vector3(-0.98, -0.3, -0.55), Vector3(-1.02, 0.9, -0.60), Vector3(-0.86, 1.85, -0.50), Vector3(-0.30, 2.34, -0.30)]), PackedFloat32Array([0.075, 0.062, 0.050, 0.035]), 6); s.tube(line[0], line[1], "toad_dark", 9); s.solid(Vector3(0.16, 2.0, 0.16), Vector3(-0.98, 0.9, -0.57))
		_leaf_pad(s, Transform3D(Basis(Vector3.RIGHT, 0.16) * Basis(Vector3.BACK, 0.10), Vector3(-0.26, 2.36, -0.28)), 1.32, 0.9, 0.24, "pad", true)
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(0.62, 2.12, 0.30)); _paper_lamp(s, "eye"); s.at = was; s.lamp(Vector3(0.62, 1.72, 0.30)), 80.0); root.name = "TeaStand"; return root


## The lying about without the house: cushions round a tray, for a floor [size] across.
static func lounge(size := 2.6, seed_ := 0, hammock := false, place: Variant = "marsh") -> Node3D:
	var root := MAKER.own("frog lounge %s %s" % [size, hammock], {"style": "frog", "seed": seed_, "trade": "weed", "place": place}, func(s, r, look: Dictionary, _p: Dictionary): _cushions(s, r, look, size); if hammock: s.at = Transform3D(Basis.IDENTITY, Vector3(-size * 0.5, 0, 0)); _hammock(s, r, Vector3(0, 0, -size * 0.62), Vector3(0, 0, size * 0.62), 1.75), 45.0)
	root.name = "Lounge"; root.add_child(SMOKE.new().build(root.get_meta("sockets").bowl, "honey bowl")); return root


# ---------------------------------------------------------------------------------------------- its shape

## It sits like they do, on its haunches: how much further out the wall is there.
static func _haunch(q: Dictionary, a: float, t: float) -> float: return 0.15 * q.size * exp(-pow((absf(wrapf(a, -PI, PI)) - 2.12) / 0.36, 2.0)) * pow(sin(PI * clampf(0.16 + t * 0.92, 0.0, 1.0)), 1.5)


## How wide its mouth is (half of it, as an angle).
static func _grin(q: Dictionary) -> float: return asin(minf((1.95 if q.kind == "shop" else 1.45) / q.size, 0.9))


## The roof of its mouth, looking [a] (above the deck).
static func _mouth(q: Dictionary, a: float) -> float: return HEAD * pow(maxf(0.0, 1.0 - pow(absf(a) / _grin(q), 3.2)), 1.0 / 2.6)


## How far out the wall is, [t] of the way up: it's got a belly.
static func _belly(q: Dictionary, t: float) -> float: return q.size * (0.97 + 0.10 * sin(PI * clampf(t * 0.9 + 0.02, 0.0, 1.0)) - 0.05 * t)


## The eaves: how far out, and how high. The corners stick out and turn up; so does its brow.
static func _corner(a: float) -> float: return pow(0.5 - 0.5 * cos(a * 6.0), 4.0)
static func _eave(q: Dictionary, a: float) -> float: return q.size + 0.72 + 0.42 * _corner(a)


## How high the roof is [t] of the way from the eaves (0) to the crown (1).
static func _roof(q: Dictionary, a: float, t: float) -> float:
	var brow := 0.36 * exp(-pow(wrapf(a, -PI, PI) / 0.62, 2.0)) * (1.0 - t); var k := 1.0 - t
	return FLOOR + TALL - 0.10 + brow + 0.42 * _corner(a) * k * k + q.size * 0.66 * (t * 0.62 + 0.38 * t * t) - 0.05 * sin(a * 2.0 + 1.0) * k


static func _on_roof(q: Dictionary, a: float, t: float) -> Vector3: return dir(a) * _eave(q, a) * (1.0 - 0.93 * t) + Vector3(0, _roof(q, a, t), 0)


## How far out the deck goes, looking [a]: a good way in front, further round on the hammock's side, and a ledge to walk round the back on.
static func _deck(q: Dictionary, a: float) -> float:
	a = wrapf(a, -PI, PI); var front := smoothstep(1.12, 0.62, absf(a)); var side := smoothstep(-1.95, -1.55, a) * smoothstep(-0.5, -0.9, a) if q.hammock else 0.0
	return q.size + 0.7 * _haunch(q, a, 0.36) + maxf(0.38, maxf(q.deck * front, 2.0 * side)) + 0.06 * sin(a * 9.0)


# ---------------------------------------------------------------------------------------------- the drawing

## A line with its corners rounded off, and how fat it is along the way: [points, fats].
static func _smooth(points: PackedVector3Array, fat: PackedFloat32Array, each: int) -> Array:
	var out := PackedVector3Array(); var wide := PackedFloat32Array(); var n := points.size()
	for i in n - 1:
		for k in each:
			var t := float(k) / each; out.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, n - 1)], t)); wide.append(lerpf(fat[i], fat[i + 1], t))
	out.append(points[-1]); wide.append(fat[-1]); return [out, wide]


## What's indoors is a thing by itself: nobody needs to see every jar from the other end of the bog.
static func _room(s, r: RandomNumberGenerator, look: Dictionary, q: Dictionary) -> void:
	s.floor_y = 0.0; s.storey = FLOOR + TALL; look.walk_in = true; look.fits = 2.25; look.round = true; look.lit = 1.0; look.trade = look.get("trade", "weed"); _inside(s, r, look, q); s.at = Transform3D.IDENTITY


static func _draw(s, r: RandomNumberGenerator, look: Dictionary, q: Dictionary) -> void:
	s.floor_y = 0.0; s.storey = FLOOR + TALL; look.walk_in = true; look.fits = 2.25; look.round = true; look.lit = 1.0; look.trade = look.get("trade", "weed")
	_floor(s, r, q); _wall(s, q); _lips(s, q); _hat(s, r, q)
	for k in 2: _eye(s, q, k)
	_nose(s, q)
	if q.tongue: _tongue(s, q)
	_deck_things(s, r, look, q); s.at = Transform3D.IDENTITY


static func _floor(s, r, q: Dictionary) -> void:
	var under: float = maxf(q.legs, 0.35); var most: float = q.size + 2.6; var n := 40
	for i in n:                                                                    # what carries you
		var pts := PackedVector3Array(); var a := TAU * i / n; var b := TAU * (i + 1) / n
		for c in [Vector3.ZERO, dir(a) * _deck(q, a), dir(b) * _deck(q, b)]: pts.append(c + Vector3(0, FLOOR, 0)); pts.append(c + Vector3(0, FLOOR - 0.24, 0))
		s.hull(pts)
	if s.low:
		var ring := PackedVector2Array()
		for i in 20: var a := TAU * i / 20.0; ring.append(Vector2(sin(a), cos(a)) * _deck(q, a))
		s.slab(ring, FLOOR - 0.16, FLOOR, "floor")
	else:
		var z := -most; var step := 0.225                                           # odd boards, cut to nobody's measurements
		while z < most:
			var from := INF; var x := -most
			while x <= most + 0.1:
				var p := Vector2(x, z + step * 0.5); var on: bool = p.length() < _deck(q, atan2(p.x, p.y))
				if on and from == INF: from = x
				elif not on and from < INF:
					var a: float = from - r.randf_range(0.0, 0.12); var b: float = x + r.randf_range(-0.06, 0.12)
					while a < b - 0.05:
						var bit: float = minf(r.randf_range(1.6, 3.2), b - a); s.open = Vector2(a + bit * 0.5, z).length() > q.size + 0.15; s.box(Vector3(bit - 0.012, 0.055, step - r.randf_range(0.010, 0.026)), Vector3(a + bit * 0.5, FLOOR - 0.028 + r.randf_range(-0.004, 0.004), z + step * 0.5), "floor", Basis(Vector3.UP, r.randf_range(-0.006, 0.006))); a += bit
					from = INF
				x += 0.08
			z += step
		s.open = true
		for k in 3: s.box(Vector3(q.size * 1.9, 0.14, 0.16), Vector3(0, FLOOR - 0.13, (k - 1) * q.size * 0.8), "wood")
	var posts := 7 if s.low else 13
	for i in posts:                                                                 # legs, or stones if it's low
		var a := TAU * (i + 0.5) / posts; var out: float = _deck(q, a) - 0.28; var foot := dir(a) * out
		if under > 0.7: s.tube(PackedVector3Array([foot + Vector3(0.05 * sin(i * 3.0), FLOOR - 0.05, 0.04 * cos(i * 5.0)), foot + Vector3(0, -under * 0.5, 0), foot + Vector3(0.08 * sin(i * 7.0), -under, 0.08 * cos(i * 4.0))]), 0.13, "bark", 7)
		else: s.turned(PackedVector2Array([Vector2(0.26, -under), Vector2(0.30, -0.02), Vector2(0.24, FLOOR - 0.12), Vector2(0, FLOOR - 0.10)]), foot, "stone", 8)
	var front: float = _deck(q, 0.0); var run := FLOOR * 2.6                                  # up from the walk
	if q.legs < 0.7 and not q.joined:
		s.ramp(Vector3(0, 0.0, front + run), Vector3(0, FLOOR, front - 0.05), 2.3)
		for k in 3: s.box(Vector3(2.1 + 0.2 * sin(k * 2.0), 0.07, run / 3.0 - 0.02), Vector3(0.05 * sin(k * 5.0), FLOOR * (0.83 - 0.31 * k), front + run * (k + 0.5) / 3.0), "floor", Basis(Vector3.RIGHT, atan2(FLOOR, run)) * Basis(Vector3.UP, 0.03 * sin(k * 3.0)))
	s.socket("door", Vector3(-0.9 if q.kind == "shop" else 0.0, FLOOR, q.size + 0.5)); s.socket("steps", Vector3(0, 0, front + run + 0.5)); s.socket("in", Vector3(0, FLOOR, 0.6))


## Clay, put on by hand by somebody who got bored: a belly, lumps, and a hole left for the mouth.
static func _wall(s, q: Dictionary) -> void:
	var n := 26 if s.low else 78; var m := 2 if s.low else 7; var out := []; var in_ := []; var grin := _grin(q)
	for j in m + 1:
		var t := float(j) / m; var line := PackedVector3Array(); var back := PackedVector3Array()
		for i in n + 1:
			var a := -PI + TAU * i / n; var foot := _mouth(q, a) if absf(a) < grin else 0.0; var top := _roof(q, a, 0.10) - FLOOR; var y := lerpf(foot, top, t); var up := y / TALL
			var lump: float = s.lumps.get_noise_3d(sin(a) * 8.0, y * 2.2, cos(a) * 8.0) * 0.22; var rad := _belly(q, up) + _haunch(q, a, up)
			line.append(dir(a) * (rad + THICK * 0.5 + lump) + Vector3(0, FLOOR + y - (0.06 if j == 0 and foot == 0.0 else 0.0), 0)); back.append(dir(a) * (rad - THICK * 0.5 + lump * 0.3) + Vector3(0, FLOOR + y, 0))
		out.append(line); in_.append(back)
	s.sheet(out, "toad"); s.open = false; s.sheet(in_, "toad", true); s.open = true
	if not s.low:
		for a: float in PORTS: _window(s, q, a)
	var bits := 22
	for i in bits:
		var a := lerpf(grin, TAU - grin, (i + 0.5) / bits); s.at = Transform3D(Basis(Vector3.UP, a), dir(a) * _belly(q, 0.4)); s.solid(Vector3((TAU - grin * 2.0) / bits * q.size + 0.16, TALL + 0.2, THICK), Vector3(0, FLOOR + TALL * 0.5, 0))
	s.at = Transform3D.IDENTITY; s.solid(Vector3(q.size * sin(grin) * 2.0, 0.5, 0.3), Vector3(0, FLOOR + HEAD + 0.36, q.size * 0.98))


## A round hole with paper on it, and a candle behind that nobody's blown out.
static func _window(s, q: Dictionary, a: float) -> void:
	var up := 1.46; var rad := 0.33; var on := func(b: float, y: float) -> Vector3: return dir(b) * (_belly(q, y / TALL) + _haunch(q, b, y / TALL) + THICK * 0.5) + Vector3(0, FLOOR + y, 0)
	var x_: Vector3 = (on.call(a + 0.11, up) - on.call(a - 0.11, up)).normalized(); var out: Vector3 = x_.cross(on.call(a, up + 0.3) - on.call(a, up - 0.3)).normalized(); s.at = Transform3D(Basis(x_, out.cross(x_), out), on.call(a, up) + out * 0.075)
	var ring := PackedVector3Array(); var rows := [PackedVector3Array(), PackedVector3Array()]
	for i in 21: var b := TAU * i / 20.0; var p := Vector3(sin(b), cos(b), 0) * rad; ring.append(p * 1.08 + Vector3(0, 0, 0.02)); rows[0].append(p + Vector3(0, 0, 0.01)); rows[1].append(Vector3(0, 0, 0.01))
	s.sheet(rows, "eye", true); s.sheet(rows, "eye"); s.tube(ring, 0.075, "lip", 7)
	for k in 3: var x := (k - 1) * 0.20; var h := sqrt(rad * rad - x * x); s.box(Vector3(0.022, h * 2.0, 0.022), Vector3(x, 0, 0.03), "bamboo"); s.box(Vector3(h * 2.0, 0.022, 0.022), Vector3(0, x, 0.03), "bamboo")
	s.at = Transform3D.IDENTITY


## Fat lips round the way in, and the corners of a smirk.
static func _lips(s, q: Dictionary) -> void:
	var grin := _grin(q); var line := PackedVector3Array(); var fat := PackedFloat32Array(); var on := func(a: float, y: float, out: float) -> Vector3: return dir(a) * (_belly(q, y / TALL) + out) + Vector3(0, FLOOR + y, 0)
	for t in [1.0, 0.72, 0.40, 0.14]: line.append(on.call(-grin - 0.03 - 0.19 * t, 0.17 + 0.36 * t * t, THICK * 0.5 + 0.05)); fat.append(lerpf(0.17, 0.045, t))      # (one side more than the other)
	var n := 8 if s.low else 15
	for i in n:
		var a := lerpf(-grin, grin, 0.5 - 0.5 * cos(PI * (i + 0.55) / (n + 0.1))); line.append(on.call(a, _mouth(q, a) + 0.04, 0.05)); fat.append(0.17 + 0.05 * sin(PI * i / (n - 1.0)))
	for t in [0.14, 0.40, 0.72, 1.0]: line.append(on.call(grin + 0.03 + 0.27 * t, 0.17 + 0.66 * t * t, THICK * 0.5 + 0.05)); fat.append(lerpf(0.17, 0.045, t))
	var done := _smooth(line, fat, 1 if s.low else 5); s.tube(done[0], done[1], "lip", 14)
	for k in 2: var tip: Vector3 = done[0][0 if k == 0 else -1]; s.turned(PackedVector2Array([Vector2(0, -0.05), Vector2(0.045, -0.02), Vector2(0.045, 0.02), Vector2(0, 0.05)]), tip, "lip", 8)
	if s.low: return
	for i in 15:                                                                   # strings of beads and reed, for a door
		var x := (i / 14.0 - 0.5) * 2.0; var a := x * grin * 0.90; var y := _mouth(q, a) + FLOOR; var long := y - FLOOR; long *= 0.42 + 0.20 * absf(sin(i * 2.4)) + 0.12 * absf(x)
		var top := dir(a) * (_belly(q, 0.8) - 0.10) + Vector3(0, y, 0); s.hang(top.y, 0.0, 0.40); s.tube(PackedVector3Array([top, top - Vector3(0, long, 0)]), 0.008, "rope", 3)
		for k in int(long / 0.15): s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.030, 0.034), Vector2(0, 0.068)]), top - Vector3(0, 0.10 + k * 0.15, 0), ["honey_lit", "bamboo", "leaf2", "bamboo", "red_paint"][(k + i) % 5], 6)
		s.unhang()


static func _hat(s, r, q: Dictionary) -> void:
	var n := 30 if s.low else 96; var m := 3 if s.low else 10; var pads: bool = q.roof == "pads"; var thick := 0.30
	var up := []; var lay := []; var below := []
	for j in m + 1:
		var line := PackedVector3Array(); var on := PackedVector2Array(); var l := PackedVector3Array(); var t := float(j) / m
		for i in n + 1: var a := TAU * i / n; var p := _on_roof(q, a, t); line.append(p); on.append(Vector2(a * q.size / 0.36, t * q.size * 1.2)); l.append(p - Vector3(0, thick, 0))
		up.append(line); lay.append(on); below.append(l)
	s.sheet(up, "roof", false, lay); s.open = false; s.sheet(below, "under", true); s.sheet([below[0], up[0]], "hay"); s.open = true
	for k in 12:                                                                   # (to land on)
		for ts in [[0.0, 0.5], [0.5, 1.0]]:
			var pts := PackedVector3Array()
			for a in [TAU * k / 12.0, TAU * (k + 0.5) / 12.0, TAU * (k + 1) / 12.0]:
				for t in ts: var p := _on_roof(q, a, t); pts.append(p); pts.append(p - Vector3(0, 0.22, 0))
			s.hull(pts)
	if pads:
		var rings := [[0.10, 15, 1.10], [0.27, 13, 1.12], [0.44, 11, 1.08], [0.62, 8, 1.0], [0.79, 6, 0.86]] if not s.low else [[0.08, 9, 1.35], [0.42, 7, 1.35], [0.74, 5, 1.1]]
		for j in rings.size():
			for i in rings[j][1]:
				var a: float = TAU * (i + 0.5 * (j % 2) + r.randf_range(-0.12, 0.12)) / rings[j][1]; var t := clampf(rings[j][0] + r.randf_range(-0.03, 0.03), 0.0, 1.0)
				if absf(absf(wrapf(a, -PI, PI)) - 0.60) < 0.36 and t > 0.10 and t < 0.68: continue                     # (not over its eyes)
				_pad(s, q, a, t, rings[j][2] * r.randf_range(0.80, 1.18) * q.size / 3.3, r, 0.05 + 0.035 * j + 0.03 * (i % 2))
		var top := _on_roof(q, 0.0, 1.0); top.x = 0.0; top.z = 0.0
		s.at = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.10), top + Vector3(0, 0.12, 0)); _lotus(s, 0.62); s.at = Transform3D.IDENTITY
	else:
		var top := _on_roof(q, 0.0, 1.0); top.x = 0.0; top.z = 0.0
		s.turned(PackedVector2Array([Vector2(0.46, -0.16), Vector2(0.40, 0.10), Vector2(0.20, 0.34), Vector2(0.24, 0.42), Vector2(0.20, 0.50), Vector2(0.07, 0.80), Vector2(0, 0.92)]), top, "ridge", 12); s.tube(PackedVector3Array(range(9).map(func(i): return top + dir(TAU * i / 8.0) * 0.22 + Vector3(0, 0.36, 0))), 0.035, "rope", 6)
	if s.low: return
	for k in 200:                                                 # (it's never been trimmed)
		var a: float = TAU * (k + r.randf()) / 200.0; var at := _on_roof(q, a, 0.004) - Vector3(0, r.randf_range(0.04, thick), 0); s.leaf(at, at + dir(a + r.randf_range(-0.5, 0.5)) * r.randf_range(0.02, 0.13) - Vector3(0, r.randf_range(0.10, 0.34), 0), r.randf_range(0.03, 0.06), "straw")
	for k in 12:                                                                   # poles holding it up, and they stick out
		var a := TAU * (k + 0.5) / 12.0; s.open = false; s.beam(_on_roof(q, a, 0.98) - Vector3(0, thick + 0.09, 0), _on_roof(q, a, 0.01) - Vector3(0, thick + 0.07, 0), 0.11, 0.13, "wood"); s.open = true


## One lily pad laid on the roof, [size] across: a notch, veins, a rim that's curling up as it dries.
static func _pad(s, q: Dictionary, a: float, t: float, size: float, r, over: float) -> void:
	var here := _on_roof(q, a, t); var down := (_on_roof(q, a, maxf(t - 0.12, 0.0)) - _on_roof(q, a, minf(t + 0.12, 1.0))).normalized(); var side := dir(a + PI * 0.5); side = (side - down * side.dot(down)).normalized(); var out := down.cross(side).normalized(); if out.y < 0.0: out = -out
	_leaf_pad(s, Transform3D(Basis(side, out, side.cross(out)), here + out * over + down * size * 0.10), size * 0.62, r.randf() * TAU, r.randf_range(0.03, 0.09), "pad" if r.randf() < 0.75 else "pad2", t < 0.2)


static func _leaf_pad(s, place: Transform3D, rad: float, turn: float, curl: float, finish: String, under := false) -> void:
	var n := 8 if s.low else 22; var rows := []; var lay := []; var was: Transform3D = s.at; s.at = was * place
	for j in ([0.0, 1.0] if s.low else [0.0, 0.5, 0.84, 1.0]):
		var line := PackedVector3Array(); var on := PackedVector2Array()
		for i in n + 1:
			var a := turn + 0.16 + (TAU - 0.32) * i / n; var wave := 1.0 + 0.035 * sin(a * 5.0 + turn * 3.0); var y: float = 0.02 + curl * pow(j, 6.0) * (0.7 + 0.5 * sin(a * 3.0 + turn)) - 0.045 * (1.0 - j)
			line.append(Vector3(sin(a) * rad * j * wave, y, cos(a) * rad * j * wave)); on.append(Vector2(sin(a), cos(a)) * j)
		rows.append(line); lay.append(on)
	s.sheet(rows, finish, true, lay)
	if under: s.sheet(rows, finish, false, lay)
	elif curl > 0.0 and not s.low: s.sheet([rows[-2], rows[-1]], finish, false, [lay[-2], lay[-1]])
	s.at = was


static func _lotus(s, big: float) -> void:
	for ring in ([[9, 0.95, 0.50, "petal"]] if s.low else [[9, 0.95, 0.50, "petal"], [8, 0.70, 0.80, "petal"], [6, 0.42, 1.0, "cream"]]):
		for i in ring[0]:
			var a: float = TAU * (i + ring[2]) / ring[0]; var o := dir(a); var side := dir(a + PI * 0.5); var wide: float = 0.30 * big; var line := []
			for t: float in [0.0, 0.25, 0.5, 0.75, 0.92, 1.0]:
				var w := wide * sin(PI * clampf(0.12 + t * 0.88, 0.0, 1.0)) * (1.0 if t < 1.0 else 0.05); var mid: Vector3 = (o * ring[1] * sin(t * 1.35) + Vector3(0, ring[2] * (0.10 + 0.85 * t * t), 0)) * big * 0.75; line.append(PackedVector3Array([mid - side * w + Vector3(0, 0.05 * big, 0), mid, mid + side * w + Vector3(0, 0.05 * big, 0)]))
			s.sheet(line, ring[3]); s.sheet(line, ring[3], true)
	s.turned(PackedVector2Array([Vector2(0.08, 0), Vector2(0.19, 0.22), Vector2(0.17, 0.27), Vector2(0, 0.26)]), Vector3(0, 0.08, 0), "gold", 10)


## An eye: a lamp the size of a cartwheel, with a slit in it, in a bulge on top of its head. The lid's come down on its own.
static func _eye(s, q: Dictionary, k: int) -> void:
	var side := -1.0 if k == 0 else 1.0; var rad: float = 0.70 * q.size / 3.3; var a := side * 0.60; var t := 0.30; var at := _on_roof(q, a, t) + Vector3(0, rad * 0.55, 0); var shut: float = q.lids.x if k == 0 else q.lids.y
	s.at = Transform3D(Basis(Vector3.UP, side * 0.30) * Basis(Vector3.RIGHT, -0.06), at); var n := 10 if s.low else 26; var m := 3 if s.low else 8
	var ball := func(rad_: float, from: float, to: float, finish: String, wide := 1.0) -> void:            # a piece of a ball, between two angles round the line through its ears: 0 in front, PI/2 on top
		var rows := []
		for j in m + 1:
			var b := lerpf(from, to, float(j) / m); var line := PackedVector3Array()
			for i in n + 1: var c := PI * i / n; line.append(Vector3(-cos(c) * rad_ * wide, sin(c) * sin(b) * rad_, sin(c) * cos(b) * rad_))
			rows.append(line)
		s.sheet(rows, finish)
	ball.call(rad, -1.25, PI + 0.6, "toad"); ball.call(rad * 1.0, PI + 0.5, TAU - 1.2, "toad")                                    # the socket
	var face := []; var lay := []                                                                       # the lamp: a round paper window with a dark slit across
	for j in (2 if s.low else 7):
		var c := lerpf(0.0, 0.92, float(j) / (1 if s.low else 6)); var line := PackedVector3Array(); var on := PackedVector2Array()
		for i in n + 1: var b := TAU * i / n; line.append(Vector3(-sin(c) * sin(b), sin(c) * cos(b), cos(c)) * rad * 1.035); on.append(Vector2(sin(b), cos(b)) * float(j))
		face.append(line); lay.append(on)
	s.sheet(face, "eye", false, lay); s.sheet(face, "eye", true, lay)
	var slit := []
	for j in 4:
		var line := PackedVector3Array(); var u := j / 3.0
		for i in n + 1: var b := TAU * i / n; var x := sin(b) * 0.44 * u; var y := -0.10 + signf(cos(b)) * pow(absf(cos(b)), 0.8) * 0.125 * u; line.append(Vector3(x, y, sqrt(1.0 - x * x - y * y)) * rad * 1.05)
		slit.append(line)
	s.sheet(slit, "dark"); s.sheet(slit, "dark", true)
	var rim := PackedVector3Array()
	for i in n + 1: var b := TAU * i / n; rim.append(Vector3(sin(0.95) * sin(b), sin(0.95) * cos(b), cos(0.95)) * rad * 1.02)
	s.tube(rim, rad * 0.10, "lip", 7)
	ball.call(rad * 1.13, lerpf(1.15, -0.18, shut), PI * 0.95, "toad_dark", 1.02); ball.call(rad * 1.12, -1.75, -0.78, "toad_dark", 1.02)                    # the lids
	var edge := PackedVector3Array()
	for i in n + 1: var c := PI * i / n; var b := lerpf(1.15, -0.18, shut); edge.append(Vector3(-cos(c) * rad * 1.15, sin(c) * sin(b) * rad * 1.13, sin(c) * cos(b) * rad * 1.13))
	s.tube(edge, rad * 0.075, "toad_dark", 6)
	s.lamps.append(s._now * Vector3(0, -rad * 0.3, rad * 1.9)); s.at = Transform3D.IDENTITY


static func _nose(s, q: Dictionary) -> void:
	for k in 2:
		var a := (k - 0.5) * 0.30; var at := _on_roof(q, a, 0.05) + Vector3(0, 0.02, 0); var tip := dir(a) * 0.20 + Vector3(0, 0.12, 0)
		s.tube(PackedVector3Array([at - tip * 0.8, at + tip * 0.3, at + tip]), PackedFloat32Array([0.19, 0.16, 0.12]), "toad", 9); s.tube(PackedVector3Array(range(9).map(func(i): return at + tip + (dir(a + PI * 0.5) * sin(TAU * i / 8.0) + Vector3(0, 0.86, 0) * cos(TAU * i / 8.0)) * 0.10)), 0.035, "toad_dark", 5)
		s.box(Vector3(0.13, 0.13, 0.02), at + tip * 1.0, "dark", Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.4)); s.socket("nose_%d" % k, at + tip * 1.15)


## Its tongue: out of its mouth, over the deck, down the steps and curled up at the end.
static func _tongue(s, q: Dictionary) -> void:
	var front: float = _deck(q, 0.0); var run := FLOOR * 2.6; var line: Array = [[q.size - 1.7, FLOOR], [q.size - 0.6, FLOOR], [q.size + 0.6, FLOOR], [front - 0.12, FLOOR]]
	if q.joined: line.append_array([[front + 0.35, FLOOR + 0.01], [front + 0.75, FLOOR + 0.02]])
	elif q.legs < 0.7: line.append_array([[front + 0.15, FLOOR * 0.92], [front + run * 0.55, FLOOR * 0.47], [front + run + 0.05, 0.05], [front + run + 0.45, 0.02], [front + run + 0.78, 0.05]])
	else: line.append_array([[front + 0.10, FLOOR - 0.03], [front + 0.17, FLOOR - 0.35], [front + 0.14, FLOOR - 0.62]])
	var rows := []; var lay := []; var gone := 0.0; var steps := []
	for i in line.size() - 1:
		for j in (1 if s.low else 5): steps.append(Vector2(line[i][0], line[i][1]).lerp(Vector2(line[i + 1][0], line[i + 1][1]), j / (1.0 if s.low else 5.0)))
	steps.append(Vector2(line[-1][0], line[-1][1]))
	for i in steps.size():
		var t := float(i) / (steps.size() - 1); var wide := 0.46 + 0.16 * sin(t * 2.6) + 0.10 * sin(t * PI) ; var l := PackedVector3Array(); var on := PackedVector2Array(); gone += 0.0 if i == 0 else steps[i].distance_to(steps[i - 1]); var sway := 0.10 * sin(t * 5.0); wide *= sqrt(clampf((1.02 - t) * 7.0, 0.0, 1.0))
		for u: float in ([-1.0, 0.0, 1.0] if s.low else [-1.0, -0.93, -0.6, -0.12, 0.0, 0.12, 0.6, 0.93, 1.0]):
			var y: float = 0.075 * pow(maxf(0.0, 1.0 - pow(absf(u), 5.0)), 0.6) - 0.035 * exp(-u * u * 90.0) + 0.004; l.append(Vector3(u * wide + sway, steps[i].y + y, steps[i].x)); on.append(Vector2(u * wide, gone))
		rows.append(l); lay.append(on)
	rows.reverse(); lay.reverse(); s.sheet(rows, "tongue", false, lay)


# ---------------------------------------------------------------------------------------------- what's lying about

static func _deck_things(s, r, look: Dictionary, q: Dictionary) -> void:
	var rad: float = q.size; var far := func(a: float, back: float) -> Vector3: return dir(a) * (_deck(q, a) - back) + Vector3(0, FLOOR, 0)
	var left := -0.62; var right := 0.60
	for a: float in [left, right]:                                                 # two posts, not quite upright, with a string of things to each
		var foot: Vector3 = far.call(a, 0.25); var top := foot + Vector3(0.10 * sin(a * 9.0), 2.62, 0.06); s.tube(PackedVector3Array([foot - Vector3(0, 0.3, 0), foot + Vector3(0.03, 1.2, 0), top]), PackedFloat32Array([0.085, 0.07, 0.06]), "post", 9); s.solid(Vector3(0.18, 2.6, 0.18), foot + Vector3(0, 1.3, 0))
		s.turned(PackedVector2Array([Vector2(0.06, 0), Vector2(0.12, 0.05), Vector2(0.11, 0.13), Vector2(0, 0.19)]), top, "gold", 8)
		var to := _on_roof(q, a * 1.35, 0.0) - Vector3(0, 0.16, 0); _washing_line(s, r, top - Vector3(0, 0.10, 0), to, "weed" if a < 0.0 or q.kind == "rolling" else "flies" if q.hand else "lanterns", look)
	if not q.named: _washing_line(s, r, far.call(left, 0.25) + Vector3(0.10 * sin(left * 9.0), 2.52, 0.06), far.call(right, 0.25) + Vector3(0.10 * sin(right * 9.0), 2.52, 0.06), "lanterns", look)
	if q.hammock:
		var a := far.call(-0.72, 0.30) as Vector3; var b := far.call(-1.66, 0.22) as Vector3; s.tube(PackedVector3Array([b - Vector3(0, 0.3, 0), b + Vector3(0, 1.95, 0)]), PackedFloat32Array([0.09, 0.07]), "bark", 8); s.solid(Vector3(0.18, 1.95, 0.18), b + Vector3(0, 0.97, 0)); s.tube(PackedVector3Array([a - Vector3(0, 0.3, 0), a + Vector3(0, 1.95, 0)]), PackedFloat32Array([0.09, 0.07]), "bark", 8); s.solid(Vector3(0.18, 1.95, 0.18), a + Vector3(0, 0.97, 0))
		_hammock(s, r, a, b, 1.62); s.socket("hammock", (a + b) * 0.5 + Vector3(0, 0.62, 0))
	if s.low: return
	var seat: Vector3 = far.call(right - 0.02, 1.15 if q.rocker else 0.85); s.at = Transform3D(Basis(Vector3.UP, 0.6), seat)
	if q.rocker: s.socket("rocker", Vector3.ZERO)                                    # (somebody brings a chair: bog_town.gd)
	else: _bean(s, 0.62, "pad2"); s.socket("seat", Vector3(0, 0.3, 0))
	s.at = Transform3D(Basis.IDENTITY, far.call(0.38, 0.55)); _stool(s, r)
	s.at = Transform3D(Basis(Vector3.UP, 0.3), far.call(0.86, 0.35)); _honey(s, 0.34)
	for a: float in ([-0.44, 0.92] if not q.still else [-0.44]):                                   # honey weed, in whatever would hold earth
		s.at = Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.35)), far.call(a, 0.22)); _plant(s, r)
	if q.still: s.at = Transform3D(Basis(Vector3.UP, 0.9), far.call(1.02, 0.62)); _still(s)
	if q.rods and (q.legs >= 0.7 or q.joined): s.at = Transform3D(Basis(Vector3.UP, -0.62), far.call(-0.50, 0.10)); _rods(s, r)
	if q.lute: s.at = Transform3D(Basis(Vector3.UP, -0.75) * Basis(Vector3.RIGHT, -0.30), dir(-0.68) * (rad + THICK * 0.5 + 0.42) + Vector3(0, FLOOR + 0.02, 0)); _lute(s)
	s.at = Transform3D(Basis(Vector3.UP, -0.35), dir(-0.95) * (rad + 0.85) + Vector3(0, FLOOR, 0)); _jugs(s, r)
	if q.hand:
		s.at = Transform3D(Basis(Vector3.UP, -0.25), (dir(0.30) * (_deck(q, 0.30) + 0.35) + Vector3(0.55, 0, 0) if not q.joined else dir(0.86) * (_deck(q, 0.86) + 0.18)) - Vector3(0, minf(q.legs, 1.2), 0)); _hello(s, FLOOR + minf(q.legs, 1.2))
	if q.kind == "shop": _counter(s, r, look, q)
	if q.named:
		var out := _on_roof(q, 0.0, 0.0); s.at = Transform3D(Basis.IDENTITY, out + Vector3(0, -0.12, 0.10)); s.hang(0.0, 0.0, 0.10)
		for x in [-0.95, 0.95]: s.tube(PackedVector3Array([Vector3(x, 0.05, 0), Vector3(x, -0.24, 0)]), 0.014, "rope", 4)
		s.box(Vector3(2.5, 0.42, 0.06), Vector3(0, -0.42, 0), "sign"); s.box(Vector3(2.58, 0.06, 0.09), Vector3(0, -0.21, 0), "gold"); s.box(Vector3(2.58, 0.06, 0.09), Vector3(0, -0.63, 0), "gold"); s.unhang(); s.socket("board", Vector3(0, -0.42, 0.035))


## A line with things on it from [a] to [b]: honey weed drying head down, or lanterns.
static func _washing_line(s, r, a: Vector3, b: Vector3, what: String, look: Dictionary) -> void:
	var pts := PackedVector3Array(); var n := 4 if s.low else 12; var long := a.distance_to(b); s.at = Transform3D.IDENTITY
	for i in n + 1: var t := float(i) / n; pts.append(a.lerp(b, t) - Vector3(0, 0.11 * long * 4.0 * t * (1.0 - t) * 0.5, 0))
	s.tube(pts, 0.012, "rope", 4); var every := 0.52 if what == "weed" else 0.95; var many := maxi(1, int((long - 0.3) / every))
	if what == "flies": many = int(long / 0.24)
	for i in many:
		var t := (i + 0.5) / many; var at := a.lerp(b, t) - Vector3(0, 0.11 * long * 4.0 * t * (1.0 - t) * 0.5, 0); s.at = Transform3D(Basis(Vector3.UP, r.randf() * TAU), at)
		if what == "lanterns": _paper_lamp(s, ["lantern", "eye", "red_lantern"][(i + int(long * 3.0)) % 3])
		elif s.low: continue
		elif what == "flies": _fly(s, r)
		else: _bunch(s, r)
	s.at = Transform3D.IDENTITY


static func _paper_lamp(s, finish: String) -> void:
	s.hang(0.0, 0.0, 0.35); s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.16, 0)]), 0.007, "dark", 3); s.turned(PackedVector2Array([Vector2(0.07, 0), Vector2(0.115, 0.012), Vector2(0.165, 0.045), Vector2(0.197, 0.090), Vector2(0.208, 0.14), Vector2(0.197, 0.190), Vector2(0.165, 0.235), Vector2(0.115, 0.268), Vector2(0.07, 0.28)]), Vector3(0, -0.44, 0), finish, 20)
	if not s.low:
		for y in [-0.17, -0.46]: s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0.0), Vector2(0.08, 0.03), Vector2(0, 0.03)]), Vector3(0, y, 0), "dark", 10)
		for k in 5: var a := TAU * k / 5.0; s.leaf(Vector3(0, -0.46, 0), Vector3(sin(a) * 0.03, -0.66, cos(a) * 0.03), 0.02, "honey")
	s.unhang()


## A bunch of honey weed hung up by its stalks: fans of leaf, fat buds, and a drip of honey off the end.
static func _bunch(s, r) -> void:
	var big: float = r.randf_range(0.85, 1.2); s.hang(0.0, 0.0, 0.45); s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.12, 0)]), 0.010, "rope", 4)
	for k in 3:
		var a: float = TAU * k / 3.0 + r.randf() * 0.6; var way := dir(a); var end := Vector3(0, -0.12, 0) + (way * 0.12 - Vector3(0, r.randf_range(0.30, 0.42), 0)) * big; s.tube(PackedVector3Array([Vector3(0, -0.10, 0), end.lerp(Vector3(0, -0.12, 0), 0.4), end]), 0.008, "leaf_dark", 4)
		for j in 2: _frond(s, Vector3(0, -0.12, 0).lerp(end, 0.40 + 0.36 * j), (dir(a + j * 1.3 - 0.6) * 0.75 - Vector3(0, 0.8, 0)).normalized(), 0.24 * big, "leaf" if (j + k) % 2 else "leaf_dark")
		_bud(s, end + Vector3(0, 0.03, 0), (way * 0.12 - Vector3(0, 1, 0)).normalized(), 0.22 * big, r)
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.010, 0.006), Vector2(0.013, 0.016), Vector2(0.004, 0.06)]), Vector3(0, -0.72 * big, 0), "honey_lit", 8); s.unhang()


## A dragonfly on a peg. For later.
static func _fly(s, r) -> void:
	var c: String = ["green_glass", "blue_paint", "chilli", "jade"][r.randi() % 4]; s.hang(0.0, 0.0, 0.6); s.box(Vector3(0.016, 0.055, 0.014), Vector3(0, -0.015, 0), "bamboo")
	s.tube(PackedVector3Array([Vector3(0, -0.03, 0), Vector3(0.004, -0.13, 0.004), Vector3(0, -0.23, 0.01)]), PackedFloat32Array([0.009, 0.007, 0.006]), c, 5); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.017, 0.012), Vector2(0.018, 0.035), Vector2(0.010, 0.055), Vector2(0, 0.06)]), Vector3(0, -0.29, 0.01), c, 6); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0.010), Vector2(0.016, 0.022), Vector2(0, 0.028)]), Vector3(0, -0.315, 0.01), "dark", 6)
	for k in [-1.0, 1.0]:
		for h in 2: s.leaf(Vector3(0, -0.255 + 0.02 * h, 0.01), Vector3(k * (0.13 - 0.02 * h), -0.245 + 0.075 * h, 0.02 - 0.03 * h), 0.032, "smoke")
	s.unhang()


## What the honey shine's made in: a copper pot on a fire, a worm of pipe, and a jug to catch it.
static func _still(s) -> void:
	s.shade(Vector2(0.7, 0.7), Vector3.ZERO, 0.3)
	for k in 9: var a := TAU * k / 9.0 + 0.2; s.turned(PackedVector2Array([Vector2(0.13, 0), Vector2(0.14, 0.09), Vector2(0.10, 0.17), Vector2(0, 0.19)]), Vector3(sin(a) * 0.34, 0, cos(a) * 0.34), "stone", 7)
	s.prism(10, 0.27, 0.03, 0.10, "red_lantern"); for k in 3: var a := k * 1.05; s.tube(PackedVector3Array([Vector3(sin(a) * 0.28, 0.10, cos(a) * 0.28), Vector3(-sin(a) * 0.25, 0.15, -cos(a) * 0.25)]), 0.045, "bark", 7)
	s.turned(PackedVector2Array([Vector2(0.12, 0.20), Vector2(0.30, 0.23), Vector2(0.38, 0.36), Vector2(0.39, 0.55), Vector2(0.33, 0.72), Vector2(0.20, 0.82), Vector2(0.13, 0.88), Vector2(0.14, 0.92), Vector2(0.21, 1.02), Vector2(0.22, 1.12), Vector2(0.14, 1.24), Vector2(0.06, 1.29), Vector2(0, 1.30)]), Vector3.ZERO, "copper", 22)
	for y in [0.40, 0.70]: s.tube(PackedVector3Array(range(25).map(func(i): return Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0)) * (0.392 if y < 0.5 else 0.352) + Vector3(0, y, 0))), 0.014, "bronze", 5)
	var worm := PackedVector3Array([Vector3(0.05, 1.27, 0), Vector3(0.22, 1.42, 0.0), Vector3(0.55, 1.36, 0.0), Vector3(0.80, 1.12, 0.0)])
	for i in 25: var a := i * 0.785; worm.append(Vector3(0.80 + 0.17 * sin(a), 1.02 - 0.024 * i, 0.17 * cos(a)))
	worm.append(Vector3(0.88, 0.40, 0.24)); worm.append(Vector3(0.90, 0.36, 0.38)); var line := _smooth(worm, PackedFloat32Array(range(worm.size()).map(func(_i): return 0.024)), 2); s.tube(line[0], line[1], "copper", 7)
	s.turned(PackedVector2Array([Vector2(0.24, 0), Vector2(0.28, 0.22), Vector2(0.24, 0.44), Vector2(0.21, 0.44), Vector2(0.21, 0.38)]), Vector3(0.80, 0, 0), "wood", 14); for y in [0.09, 0.35]: s.turned(PackedVector2Array([Vector2(0.272, 0), Vector2(0.283, 0.02), Vector2(0.272, 0.04)]), Vector3(0.80, y, 0), "bronze", 14)
	s.at = s.at * Transform3D(Basis.IDENTITY, Vector3(0.92, 0, 0.42)); _jug(s, 0.9); s.solid(Vector3(0.8, 1.1, 0.8), Vector3(-0.92, 0.55, -0.42)); s.solid(Vector3(0.5, 0.45, 0.5), Vector3(-0.12, 0.22, -0.42))


static func _jug(s, big: float) -> void:
	s.turned(PackedVector2Array([Vector2(0.095, 0) * big, Vector2(0.118, 0.02) * big, Vector2(0.125, 0.11) * big, Vector2(0.115, 0.19) * big, Vector2(0.075, 0.245) * big, Vector2(0.036, 0.27) * big, Vector2(0.036, 0.30) * big, Vector2(0.050, 0.31) * big, Vector2(0.048, 0.33) * big, Vector2(0.030, 0.33) * big]), Vector3.ZERO, "cream", 16); s.turned(PackedVector2Array([Vector2(0.126, 0.125) * big, Vector2(0.1255, 0.155) * big, Vector2(0.121, 0.185) * big]), Vector3.ZERO, "jar", 16)
	s.turned(PackedVector2Array([Vector2(0.026, 0.32) * big, Vector2(0.030, 0.365) * big, Vector2(0, 0.37) * big]), Vector3.ZERO, "bamboo", 8); s.tube(PackedVector3Array([Vector3(0.036, 0.285, 0) * big, Vector3(0.085, 0.30, 0) * big, Vector3(0.105, 0.25, 0) * big, Vector3(0.085, 0.215, 0) * big]), 0.011 * big, "cream", 6)
	for k in 3:                                                                    # XXX
		for t in [-0.7, 0.7]: s.box(Vector3(0.008, 0.052, 0.004) * big, Vector3((k - 1) * 0.052, 0.085, 0.1215 - 0.012 * absf(k - 1.0)) * big, "dark", Basis(Vector3.UP, (k - 1) * 0.42) * Basis(Vector3.BACK, t))


static func _jugs(s, r) -> void:
	var was: Transform3D = s.at
	for q in [[0.0, 0.0, 1.15], [0.30, 0.06, 0.95], [0.12, 0.30, 0.85]]: s.at = was * Transform3D(Basis(Vector3.UP, r.randf_range(-0.6, 0.6)), Vector3(q[0], 0, q[1])); s.shade(Vector2(0.16, 0.16), Vector3.ZERO, 0.10); _jug(s, q[2])
	s.at = was * Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.62, 0.115, 0.30)); _jug(s, 0.92); s.at = was; s.solid(Vector3(0.5, 0.35, 0.5), Vector3(0.15, 0.17, 0.12))


## Two fishing rods over the edge, and a bucket nobody's put anything in.
static func _rods(s, r) -> void:
	for k in 2:
		var x := (k - 0.5) * 0.34; var tip := Vector3(x * 2.4, 1.65 + 0.25 * k, 2.1); var line := _smooth(PackedVector3Array([Vector3(x, 0.02, -0.25), Vector3(x * 1.3, 0.62, 0.42), Vector3(x * 1.9, 1.28, 1.25), tip]), PackedFloat32Array([0.024, 0.019, 0.012, 0.005]), 5); s.tube(line[0], line[1], "bamboo", 7)
		s.tube(PackedVector3Array([Vector3(x * 1.25, 0.40, 0.17), Vector3(x * 1.25, 0, 0.17)]), 0.02, "bark", 5); s.hang(tip.y, 0.0, 0.25); s.tube(PackedVector3Array([tip, tip + Vector3(0.02, -2.2, 0.12)]), 0.004, "cream", 3); s.unhang()
		s.turned(PackedVector2Array([Vector2(0, -0.07), Vector2(0.045, -0.02), Vector2(0.045, 0.0)]), tip + Vector3(0.02, -2.0, 0.11), "cream", 9); s.turned(PackedVector2Array([Vector2(0.045, 0.0), Vector2(0.045, 0.02), Vector2(0, 0.07)]), tip + Vector3(0.02, -2.0, 0.11), "red_paint", 9)
	s.turned(PackedVector2Array([Vector2(0.13, 0), Vector2(0.17, 0.27), Vector2(0.15, 0.27), Vector2(0.12, 0.03), Vector2(0, 0.03)]), Vector3(0.48 + r.randf() * 0.1, 0, -0.16), "wood", 14)


## Round like the moon, four strings, played like a banjo.
static func _lute(s) -> void:
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.27, 0))
	s.turned(PackedVector2Array([Vector2(0, -0.045), Vector2(0.235, -0.045), Vector2(0.258, -0.03), Vector2(0.258, 0.03), Vector2(0.235, 0.045)]), Vector3.ZERO, "door", 28); s.turned(PackedVector2Array([Vector2(0.238, 0.045), Vector2(0.238, 0.050), Vector2(0, 0.050)]), Vector3.ZERO, "bamboo", 28); s.at = was
	s.box(Vector3(0.052, 0.52, 0.040), Vector3(0, 0.77, 0.022), "wood"); s.box(Vector3(0.080, 0.15, 0.035), Vector3(0, 1.08, 0.010), "door", Basis(Vector3.RIGHT, -0.25)); s.box(Vector3(0.13, 0.024, 0.02), Vector3(0, 0.14, 0.056), "wood")
	for k in 4: var x := (k - 1.5) * 0.011; s.box(Vector3(0.0028, 0.90, 0.0028), Vector3(x, 0.59, 0.064), "gold"); s.tube(PackedVector3Array([Vector3(-0.075 if k < 2 else 0.075, 1.06 + 0.05 * (k % 2), 0.01), Vector3(0, 1.06 + 0.05 * (k % 2), 0.01)]), 0.010, "cream", 5)
	for k in 7: s.box(Vector3(0.056, 0.007, 0.012), Vector3(0, 0.60 + 0.055 * k, 0.045), "bamboo")
	for x in [-0.12, 0.12]: s.turned(PackedVector2Array([Vector2(0.026, 0), Vector2(0, 0.001)]), Vector3(x, 0.32, 0.052), "dark", 8)


## One leaf of it: seven long fingers from [hub], going [way].
static func _frond(s, hub: Vector3, way: Vector3, big: float, finish: String) -> void:
	var side := way.cross(Vector3.UP).normalized(); var up := side.cross(way).normalized()
	for h in 7:
		var b := (h - 3) * 0.44; var long: float = [0.42, 0.68, 0.90, 1.0, 0.90, 0.68, 0.42][h] * big; s.leaf(hub, hub + (way * cos(b) + side * sin(b) - up * (0.10 + 0.05 * absf(h - 3))).normalized() * long, 0.15 * long + 0.006, finish)


## A bud, fat and sticky: little leaves folded over each other, a few ginger hairs, and it shines.
static func _bud(s, foot: Vector3, up: Vector3, big: float, r) -> void:
	var side := up.cross(Vector3(0.3, 0.2, 1.0)).normalized(); var other := up.cross(side)
	s.tube(PackedVector3Array([foot, foot + up * 0.35 * big, foot + up * 0.75 * big, foot + up * big]), PackedFloat32Array([0.10 * big, 0.21 * big, 0.17 * big, 0.02 * big]), "leaf", 7)
	for k in 15:
		var t := k / 15.0; var a := k * 2.4; var out := side * cos(a) + other * sin(a); var fat := sin(PI * lerpf(0.18, 0.92, t)) * 0.20 * big; var at := foot + up * t * 0.86 * big + out * fat * 0.7; s.leaf(at, at + (out * 0.55 + up).normalized() * 0.30 * big, 0.15 * big, ["leaf2", "leaf", "leaf2"][k % 3])
	for k in 5: var a := k * 1.9; var out := side * cos(a) + other * sin(a); var at := foot + up * (0.25 + 0.13 * k) * big + out * 0.17 * big; s.tube(PackedVector3Array([at, at + (out + up * 0.3) * 0.11 * big]), 0.008 * big, "honey", 3)


## Honey weed, growing in whatever would hold earth.
static func _plant(s, r) -> void:
	s.shade(Vector2(0.3, 0.3), Vector3.ZERO, 0.16); s.turned(PackedVector2Array([Vector2(0.13, 0), Vector2(0.18, 0.04), Vector2(0.215, 0.20), Vector2(0.20, 0.29), Vector2(0.225, 0.31), Vector2(0.225, 0.345), Vector2(0.185, 0.345), Vector2(0.18, 0.31)]), Vector3.ZERO, ["jar", "blue_paint"][r.randi() % 2], 16); s.prism(12, 0.185, 0.28, 0.315, "earth"); s.solid(Vector3(0.36, 0.34, 0.36), Vector3(0, 0.17, 0))
	s.root = 0.3; s.alive = true; var top := 1.15; s.grow(0.10); s.tube(PackedVector3Array([Vector3(0, 0.3, 0), Vector3(0.02, 0.7, 0.01), Vector3(0, top, 0)]), PackedFloat32Array([0.018, 0.014, 0.008]), "leaf", 5); s.unhang()
	for j in 5:
		var y := 0.42 + j * 0.15; var long := 0.36 - 0.045 * j
		for h in 3: var a: float = j * 1.1 + h * TAU / 3.0 + r.randf() * 0.3; var way := (dir(a) + Vector3(0, 0.35 + 0.12 * j, 0)).normalized(); _frond(s, Vector3(0, y, 0) + way * 0.12, way, long, "leaf" if (j + h) % 3 else "leaf_dark")
	_bud(s, Vector3(0, top - 0.08, 0), Vector3.UP, 0.30, r)
	for h in 3: var a := h * TAU / 3.0 + 0.5; _bud(s, dir(a) * 0.10 + Vector3(0, 0.82, 0), (dir(a) * 0.5 + Vector3.UP).normalized(), 0.18, r)
	s.alive = false


## A net slung between two posts, with somebody's shape left in it.
static func _hammock(s, r, a: Vector3, b: Vector3, high: float) -> void:
	var n := 6 if s.low else 26; var m := 2 if s.low else 10; var along := b - a; var side := along.cross(Vector3.UP).normalized(); var rows := []; var lay := []; var top := a + Vector3(0, high, 0); var span := along.length()
	for i in n + 1:
		var t := float(i) / n; var k := 0.16 + 0.68 * t; var line := PackedVector3Array(); var on := PackedVector2Array(); var wide := 0.62 * pow(sin(PI * lerpf(0.10, 0.90, t)), 0.7)
		for j in m + 1: var u := j * 2.0 / m - 1.0; line.append(top + along * k + side * u * wide - Vector3(0, 0.92 * sin(PI * k) * (1.0 - 0.34 * u * u) - 0.06 * sin(t * 9.0) * (1.0 - u * u), 0)); on.append(Vector2(u * wide, t * span * 0.7))
		rows.append(line); lay.append(on)
	var low_ := top.y - 0.92
	s.soft(low_ - 0.35, low_ + 0.25); s.springy(Vector3(1.2, 1.0, span * 0.6) if absf(along.z) > absf(along.x) else Vector3(span * 0.6, 1.0, 1.2), top + along * 0.5 - Vector3(0, 0.72, 0), 0.7)
	s.sheet(rows, "knit_green"); s.sheet(rows, "knit_green", true, lay)
	if not s.low: s.at = s.at * Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)), top + along * 0.30 - Vector3(0, 0.86, 0)); s.cushion_of(Vector2(0.55, 0.42), Vector3.ZERO, 0.20, "knit_gold", Basis(Vector3.RIGHT, 0.45)); s.at = Transform3D.IDENTITY
	s.firm()
	for q in [[a, rows[0], 0], [b, rows[-1], 1]]:
		for j in range(0, m + 1, 2): s.tube(PackedVector3Array([q[0] + Vector3(0, high + 0.06, 0), q[1][j]]), 0.010, "rope", 3)
		s.tube(PackedVector3Array(range(7).map(func(i): return q[0] + dir(TAU * i / 6.0) * 0.10 + Vector3(0, high + 0.06 + 0.01 * i, 0))), 0.022, "rope", 5)
	var m2 := top + along * 0.5 - Vector3(0, 1.02, 0); s.solids.append([s._now * Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)), m2), Vector3(0.8, 0.10, span * 0.42)])


## Something to sit in: a fat round cushion with a dent.
## A sack of beans that's been sat in: it's slumped, it's got a dent the shape of somebody, seams, and an ear to pull it about by. Its back's at -Z.
static func _bean(s, rad: float, finish: String) -> void:
	var cloth: String = {"pad2": "knit_green", "a": "knit_gold", "b": "knit_brown", "c": "knit", "d": "quilt"}.get(finish, finish); var n := 8 if s.low else 30; var m := 3 if s.low else 13; var rows := []; var lay := []; var high := rad * 1.28; var odd: float = s.lumps.get_noise_2d(s.at.origin.x * 9.0, s.at.origin.z * 9.0) * 6.0
	s.shade(Vector2(rad * 2.3, rad * 2.3), Vector3.ZERO, 0.32); s.soft(0.0, high * 0.8); s.springy(Vector3(rad * 2.0, 0.8, rad * 2.0), Vector3(0, 0.35, 0), 0.6)
	for j in m + 1:
		var t := float(j) / m; var line := PackedVector3Array(); var on := PackedVector2Array(); var up := sin(t * PI * 0.5); var out := rad * (1.06 * pow(cos(t * PI * 0.5), 0.62) + 0.07 * sin(t * 7.0) * (1.0 - t))
		for i in n + 1:
			var a := TAU * i / n; var o := dir(a); var back := -o.z; var crease := 0.016 * sin(a * 9.0 + odd) * exp(-pow((t - 0.12) / 0.14, 2.0)) + 0.012 * sin(a * 5.0 + t * 9.0 + odd) * (1.0 - t); var seam := -0.016 * exp(-pow(sin(a * 2.5 + 0.4) / 0.16, 2.0)) * (1.0 - t * 0.5)
			var p := o * (out + (crease + seam) * rad * 2.0) * Vector3(1.0, 1.0, 0.95); var tall := lerpf(0.56, 1.0, smoothstep(-0.35, 0.75, back + 0.35 * t * signf(back)))                    # (lower in front, where the legs go over)
			p.y = high * up * tall; p.z -= rad * 0.42 * t * t; var dent := exp(-(p.x * p.x + pow(p.z - rad * 0.20, 2.0)) / (rad * rad * 0.20)); p.y -= dent * rad * 0.30 * t
			line.append(p); on.append(Vector2(a * rad, t * rad * 1.7))
		rows.append(line); lay.append(on)
	s.sheet(rows, cloth, false, lay); var top: Vector3 = rows[-1][0]
	if not s.low: s.tube(PackedVector3Array([top + Vector3(-0.03, -0.02, 0), top + Vector3(-0.05, 0.06, -0.03), top + Vector3(0.02, 0.10, -0.05), top + Vector3(0.05, 0.04, -0.03), top + Vector3(0.03, -0.02, 0)]), 0.012, "rope", 5); s.turned(PackedVector2Array([Vector2(0.05, -0.02), Vector2(0.042, 0.012), Vector2(0, 0.022)]), top, "knit_cream", 10)
	s.firm(); s.solid(Vector3(rad * 1.4, 0.22, rad * 1.4), Vector3(0, 0.11, 0))


## A rug somebody plaited out of old scarves, round and round.
static func _rug(s, rad: float, r) -> void:
	if s.low: return
	var n := 40; var rings := maxi(5, int(rad / 0.115)); var some := ["knit", "knit_gold", "knit_green", "knit_cream", "knit_blue", "knit_brown"]; var from: int = r.randi() % 6
	for k in rings:
		var out := rad * (rings - k) / rings; var in_ := rad * (rings - k - 1) / rings; var rows := []; var lay := []
		for q in [[out, 0.004], [lerpf(out, in_, 0.18), 0.020], [lerpf(out, in_, 0.5), 0.026], [lerpf(out, in_, 0.82), 0.020], [in_, 0.006]]:
			var line := PackedVector3Array(); var on := PackedVector2Array()
			for i in n + 1: var a := TAU * i / n; var w: float = q[0] * (1.0 + 0.025 * sin(a * 3.0 + 1.0) + 0.012 * sin(a * 7.0)); line.append(Vector3(sin(a) * w, q[1], cos(a) * w)); on.append(Vector2(a * out, q[0]))
			rows.append(line); lay.append(on)
		s.sheet(rows, some[(from + (k * 5) / 2) % 6], false, lay)


## Something torn out of a magazine and stuck up with a tack: [what] it's a picture of.
static func _poster(s, r, what: int) -> void:
	var w: float = r.randf_range(0.36, 0.50); var h := w * 1.38; var ink: String = ["cloth_blue", "red_paint", "leaf_dark", "honey"][what % 4]; var t: float = r.randf_range(-0.09, 0.09); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, t), Vector3.ZERO)
	s.hang(h * 0.5, 0.0, 0.10); var rows := []
	for j in 5: var y := h * (j / 4.0 - 0.5); rows.append(PackedVector3Array(range(4).map(func(i): return Vector3(w * (i / 3.0 - 0.5), y, 0.012 + (0.035 if j == 0 and i == 3 else 0.012 if j == 0 else 0.0)))))
	s.sheet(rows, "label"); s.box(Vector3(w * 0.86, h * 0.70, 0.002), Vector3(0, h * 0.09, 0.0135), ink); s.box(Vector3(w * 0.62, 0.016, 0.002), Vector3(0, -h * 0.34, 0.0135), "dark"); s.box(Vector3(w * 0.44, 0.012, 0.002), Vector3(0, -h * 0.41, 0.0135), "dark")
	var disc := func(x: float, y: float, rx: float, ry: float, z: float, finish: String) -> void:
		var ring := PackedVector3Array(); var hub := PackedVector3Array(); for i in 17: ring.append(Vector3(x + sin(TAU * i / 16.0) * rx, y + cos(TAU * i / 16.0) * ry, z)); hub.append(Vector3(x, y, z))
		s.sheet([ring, hub], finish, true)
	var c := h * 0.07
	match what % 4:
		0:                                                                    # himself
			for k in [-1.0, 1.0]: disc.call(k * w * 0.17, c + h * 0.14, w * 0.115, w * 0.115, 0.0152, "leaf2")
			disc.call(0.0, c, w * 0.32, h * 0.155, 0.0156, "leaf2"); for k in [-1.0, 1.0]: disc.call(k * w * 0.17, c + h * 0.145, w * 0.078, w * 0.078, 0.0165, "gold"); disc.call(k * w * 0.17, c + h * 0.135, w * 0.055, w * 0.018, 0.0172, "dark"); disc.call(k * w * 0.05, c + h * 0.035, 0.007, 0.010, 0.0172, "dark")
			disc.call(0.0, c - h * 0.06, w * 0.20, h * 0.012, 0.0172, "dark")
		1:                                                                    # a sunset with a leaf on it
			disc.call(0.0, c, w * 0.30, w * 0.30, 0.0152, "gold"); for k in 7: var a := (k - 3) * 0.46; s.leaf(Vector3(0, c - h * 0.10, 0.017), Vector3(sin(a) * w * 0.30, c - h * 0.10 + cos(a) * h * 0.27 * [0.55, 0.8, 0.95, 1.0, 0.95, 0.8, 0.55][k], 0.017), w * 0.075, "leaf_dark")
		2:                                                                    # a lotus
			for k in 7: var a := (k - 3) * 0.38; s.leaf(Vector3(0, c - h * 0.08, 0.016 + 0.0004 * k), Vector3(sin(a) * w * 0.34, c - h * 0.08 + cos(a) * h * 0.24, 0.016 + 0.0004 * k), w * 0.16, "petal")
			disc.call(0.0, c - h * 0.12, w * 0.34, h * 0.035, 0.0152, "leaf2")
		_:                                                                    # the mountain, and what's at the top of it
			for q in [[-0.20, 0.20, 0.30], [0.18, 0.16, 0.24], [0.0, 0.26, 0.42]]: s.sheet([PackedVector3Array([Vector3((q[0] - q[1]) * w, c - h * 0.24, 0.0152 + 0.0003 * q[2]), Vector3((q[0] + q[1]) * w, c - h * 0.24, 0.0152 + 0.0003 * q[2])]), PackedVector3Array([Vector3(q[0] * w, c - h * 0.24 + q[2] * h, 0.0152 + 0.0003 * q[2]), Vector3(q[0] * w, c - h * 0.24 + q[2] * h, 0.0152 + 0.0003 * q[2])])], "wood")
			disc.call(w * 0.27, c + h * 0.17, w * 0.07, w * 0.07, 0.0152, "red_lantern")
	for x in [-w * 0.44, w * 0.44]: s.box(Vector3(0.018, 0.018, 0.010), Vector3(x, h * 0.47, 0.015), "gold")
	s.unhang(); s.at = was


## A stump with a bowl on it, and what's in the bowl. (It's lit.)
static func _stool(s, r) -> void:
	s.shade(Vector2(0.4, 0.4), Vector3.ZERO, 0.18); s.turned(PackedVector2Array([Vector2(0.24, 0), Vector2(0.20, 0.12), Vector2(0.21, 0.40), Vector2(0.20, 0.42)]), Vector3.ZERO, "bark", 10); s.prism(10, 0.20, 0.40, 0.43, "wood"); s.solid(Vector3(0.40, 0.43, 0.40), Vector3(0, 0.21, 0))
	s.turned(PackedVector2Array([Vector2(0.06, 0), Vector2(0.14, 0.05), Vector2(0.15, 0.07), Vector2(0.12, 0.05), Vector2(0, 0.03)]), Vector3(0, 0.43, 0), "green_glass", 12); s.tube(PackedVector3Array([Vector3(0.02, 0.475, 0.02), Vector3(0.17, 0.515, 0.10)]), PackedFloat32Array([0.017, 0.024]), "honey", 7); s.turned(PackedVector2Array([Vector2(0.024, 0), Vector2(0.018, 0.02), Vector2(0, 0.025)]), Vector3(0.17, 0.51, 0.10), "red_lantern", 7)
	s.socket("bowl", Vector3(0.17, 0.55, 0.10)); GOODS._blunts(s, Vector3(-0.09, 0.43, -0.10), r)


## [run]: it's run down the outside. (Without: the Queen's have real honey on them, queen_court.gd.)
const POT := [Vector2(0.60, 0), Vector2(0.80, 0.12), Vector2(0.95, 0.38), Vector2(1.0, 0.66), Vector2(0.97, 0.94), Vector2(0.84, 1.20), Vector2(0.66, 1.37), Vector2(0.61, 1.45), Vector2(0.67, 1.51), Vector2(0.69, 1.56), Vector2(0.63, 1.60), Vector2(0.55, 1.57), Vector2(0.52, 1.42)]
static func _honey(s, big: float, run := true) -> void:
	s.shade(Vector2(big, big), Vector3.ZERO, 0.2); s.turned(PackedVector2Array(POT.map(func(q): return q * big)), Vector3.ZERO, "jar", 26)
	s.prism(14, 0.55 * big, 1.40 * big, 1.46 * big, "syrup"); s.tube(PackedVector3Array([Vector3(0.1, 1.35, 0) * big, Vector3(0.75, 2.4, 0.2) * big]), 0.022, "wood", 6); s.solid(Vector3(1.8 * big, 1.5 * big, 1.8 * big), Vector3(0, 0.75 * big, 0))
	if not run: return
	for k in 5:                                                                    # it's run down the outside
		var a := 0.7 + k * 1.37; var out := dir(a) * big; var end: float = [0.62, 0.98, 0.42, 0.85, 1.05][k]; var line := _smooth(PackedVector3Array([out * 0.56 + Vector3(0, 1.58, 0) * big, out * 0.70 + Vector3(0, 1.57, 0) * big, out * 0.66 + Vector3(0, 1.38, 0) * big, out * 0.90 + Vector3(0, 1.16, 0) * big, out * (1.0 if end < 0.9 else 0.96) + Vector3(0, end, 0) * big]), PackedFloat32Array([0.03 * big, 0.065 * big, 0.055 * big, 0.050 * big, 0.085 * big]), 4); s.tube(line[0], line[1], "syrup", 9); s.turned(PackedVector2Array([Vector2(0, -0.11) * big, Vector2(0.060, -0.075) * big, Vector2(0.086, 0.0) * big, Vector2(0.058, 0.06) * big, Vector2(0, 0.08) * big]), line[0][-1], "syrup", 9)


## A frog's hand, whittled out of a stump. Round ends to its fingers. One of them's up.
static func _hello(s, foot: float) -> void:
	s.tube(PackedVector3Array([Vector3(0, -0.2, 0), Vector3(0.03, foot * 0.5 + 0.3, 0), Vector3(0, foot + 0.75, 0)]), PackedFloat32Array([0.13, 0.10, 0.12]), "bark", 9); s.solid(Vector3(0.25, foot + 1.3, 0.25), Vector3(0, (foot + 1.3) * 0.5, 0)); var up := foot + 0.72
	s.turned(PackedVector2Array([Vector2(0.09, 0), Vector2(0.13, 0.05), Vector2(0.21, 0.16), Vector2(0.245, 0.28), Vector2(0.21, 0.39), Vector2(0.12, 0.46), Vector2(0, 0.48)]), Vector3(0, up, 0), "toad", 18)
	var finger := func(pts: Array, fat: float) -> void:
		var l := PackedVector3Array(); var w := PackedFloat32Array()
		for p in pts: l.append(p + Vector3(0, up, 0)); w.append(fat * (1.0 if w.size() == 0 else 0.86))
		var line := _smooth(l, w, 5); s.tube(line[0], line[1], "toad", 10); s.turned(PackedVector2Array([Vector2(0, -0.095), Vector2(0.050, -0.080), Vector2(0.083, -0.045), Vector2(0.095, 0.0), Vector2(0.083, 0.045), Vector2(0.050, 0.080), Vector2(0, 0.095)]) , l[-1], "toad", 14)
	finger.call([Vector3(0, 0.34, 0.02), Vector3(0.012, 0.60, 0.03), Vector3(-0.004, 0.84, 0.01), Vector3(0, 1.08, 0.0)], 0.072)
	for x in [-0.16, 0.16]: finger.call([Vector3(x, 0.30, 0.02), Vector3(x * 1.12, 0.47, 0.09), Vector3(x * 1.08, 0.45, 0.23), Vector3(x, 0.30, 0.26)], 0.070)
	finger.call([Vector3(0.20, 0.10, 0.02), Vector3(0.29, 0.17, 0.13), Vector3(0.20, 0.21, 0.27), Vector3(0.04, 0.20, 0.30)], 0.066)
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0.0, foot + 0.30, 0.15)); s.box(Vector3(1.10, 0.34, 0.05), Vector3.ZERO, "sign"); s.box(Vector3(1.16, 0.05, 0.07), Vector3(0, 0.18, 0), "wood"); s.box(Vector3(1.16, 0.05, 0.07), Vector3(0, -0.18, 0), "wood"); s.socket("sign", Vector3(0, 0, 0.03)); s.at = was


## The shop's counter: half its mouth, with the goods on it.
static func _counter(s, r, look: Dictionary, q: Dictionary) -> void:
	var a: float = 0.31 * 3.3 / q.size; s.at = Transform3D(Basis(Vector3.UP, a * 0.9), dir(a) * (q.size + 0.05) + Vector3(0, FLOOR, 0)); s.stand(Vector3(1.75, 0.80, 0.42), Vector3.ZERO, "bark"); s.box(Vector3(1.95, 0.08, 0.62), Vector3(0, 0.84, 0.03), "door"); s.solid(Vector3(1.9, 0.9, 0.6), Vector3(0, 0.45, 0))
	for k in 5: GOODS.put(s, look.trade if k % 2 else "honey", Vector3((k - 2) * 0.36, 0.88, r.randf_range(-0.08, 0.12)), r)
	s.stand(Vector3(1.1, 0.36, 0.5), Vector3(0, 0, -0.85), "wood"); s.solid(Vector3(1.1, 0.36, 0.5), Vector3(0, 0.18, -0.85)); s.socket("counter", Vector3(0, 0.36, -0.85)); s.socket("customer", Vector3(0, 0, 1.1)); s.at = Transform3D.IDENTITY


static func _cushions(s, r, _look: Dictionary, size: float) -> void:
	var n := maxi(3, int(size * 1.7))
	s.at = Transform3D.IDENTITY; _stool(s, r)
	for k in n:
		var a: float = TAU * (k + 0.5) / n + r.randf_range(-0.12, 0.12); s.at = Transform3D(Basis(Vector3.UP, a + PI + r.randf_range(-0.3, 0.3)), dir(a) * size * 0.5); _bean(s, r.randf_range(0.42, 0.55), ["pad2", "a", "b", "c", "d"][(k + n) % 5]); s.socket("seat_%d" % k, Vector3(0, 0.3, 0))
	s.at = Transform3D.IDENTITY


# ---------------------------------------------------------------------------------------------- indoors

static func _inside(s, r, look: Dictionary, q: Dictionary) -> void:
	s.open = false; var rad: float = q.size - THICK * 0.5; var up := Vector3(0, FLOOR, 0); var grin := _grin(q) + 0.10
	var from := PackedVector3Array(); var to := PackedVector3Array()
	for i in 49: var a := -TAU * i / 48.0; from.append(dir(a) * rad + up + Vector3(0, 0.006, 0)); to.append(dir(a) * (rad - 0.7) + up + Vector3(0, 0.006, 0))
	s.shade_along(from, to)
	var on := func(a: float, y: float, off: float) -> Vector3: return dir(a) * (_belly(q, y / TALL) + _haunch(q, a, y / TALL) - THICK * 0.5 - off) + Vector3(0, FLOOR + y, 0)
	if s.low: _furniture(s, r, look, q); return
	var rows := []; var lay := []                                                 # reed matting round the bottom of the wall, a bamboo rail on top of it, and bamboo up to the roof
	for j in 6:
		var y := 0.02 + 1.02 * j / 5.0; var line := PackedVector3Array(); var l := PackedVector2Array()
		for i in 65: var a := lerpf(grin, TAU - grin, i / 64.0); line.append(on.call(a, y, 0.075 + 0.008 * sin(a * 23.0) + 0.05 * absf(s.lumps.get_noise_3d(sin(a) * 8.0, y * 2.2, cos(a) * 8.0)))); l.append(Vector2(a * rad, y) + Vector2(200, 200))
		rows.append(line); lay.append(l)
	s.sheet(rows, "mat", true, lay)
	for y in [1.05, 0.05]: s.tube(PackedVector3Array(range(33).map(func(i): return on.call(lerpf(grin, TAU - grin, i / 32.0), y, 0.095))), 0.030, "bamboo", 7)
	for k in 9:
		var a := lerpf(grin + 0.04, TAU - grin - 0.04, k / 8.0); if PORTS.any(func(w): return absf(wrapf(a - w, -PI, PI)) < 0.14): a += 0.20
		var top := _roof(q, a, 0.10) - FLOOR - 0.06; s.tube(PackedVector3Array(range(7).map(func(i): return on.call(a, lerpf(0.0, top, i / 6.0), 0.105))), 0.040, "bamboo", 8)
		for y in [0.62, 1.28, 1.90]: var c: Vector3 = on.call(a, y, 0.105); s.turned(PackedVector2Array([Vector2(0.041, -0.014), Vector2(0.047, -0.004), Vector2(0.047, 0.004), Vector2(0.041, 0.014)]), c, "straw", 8)
	for a: float in PORTS:                                                       # the windows, from in here: the daylight's in the paper
		var p: Vector3 = on.call(a, 1.46, 0.03); var x_: Vector3 = (on.call(a - 0.11, 1.46, 0.03) - on.call(a + 0.11, 1.46, 0.03)).normalized(); var out: Vector3 = x_.cross(on.call(a, 1.76, 0.03) - on.call(a, 1.16, 0.03)).normalized(); s.at = Transform3D(Basis(x_, out.cross(x_), out), p + out * 0.045)
		var ring := PackedVector3Array(); var pane := [PackedVector3Array(), PackedVector3Array()]
		for i in 21: var b := TAU * i / 20.0; var v := Vector3(sin(b), cos(b), 0) * 0.33; ring.append(v * 1.06 + Vector3(0, 0, 0.01)); pane[0].append(v); pane[1].append(Vector3.ZERO)
		s.sheet(pane, "paper", true); s.tube(ring, 0.045, "bamboo", 7)
		for k in 3: var x := (k - 1) * 0.20; var h := sqrt(0.33 * 0.33 - x * x); s.box(Vector3(0.020, h * 2.0, 0.020), Vector3(x, 0, 0.012), "bamboo"); s.box(Vector3(h * 2.0, 0.020, 0.020), Vector3(0, x, 0.012), "bamboo")
		s.box(Vector3(0.62, 0.035, 0.14), Vector3(0, -0.40, 0.05), "door"); GOODS._bottle(s, Vector3(-0.15, -0.382, 0.05), r); GOODS._weed_plant(s, Vector3(0.12, -0.382, 0.05), r)
	var free := [0.95, -1.10, 2.30, -2.30]; if q.kind in ["shop", "lounge"]: free = [1.02, -1.02]
	for k in free.size(): var a: float = free[k]; var y: float = 1.60 + 0.07 * sin(k * 3.0); var x_: Vector3 = (on.call(a - 0.08, y, 0.0) - on.call(a + 0.08, y, 0.0)).normalized(); var out: Vector3 = x_.cross(on.call(a, y + 0.3, 0.0) - on.call(a, y - 0.3, 0.0)).normalized(); s.at = Transform3D(Basis(x_, out.cross(x_), out), on.call(a, y, 0.0) + out * 0.045); _poster(s, r, k + int(q.size * 20.0))
	for k in 5: var a := 0.9 + k * 1.13; s.at = Transform3D(Basis(Vector3.UP, r.randf() * TAU), dir(a) * rad * (0.52 + 0.12 * (k % 2)) + Vector3(0, _roof(q, a, 0.42) - 0.42, 0)); _bunch(s, r)
	s.at = Transform3D(Basis.IDENTITY, up + Vector3(0, 0.004, -0.5 if q.kind == "lounge" else 0.1)); _rug(s, 2.2 if q.kind == "lounge" else 1.35, r); s.at = Transform3D.IDENTITY
	var middle := _on_roof(q, 0.0, 1.0).y - 0.35; s.at = Transform3D(Basis.IDENTITY, Vector3(0, middle, 0)); s.hang(0.0, 0.0, 0.06); s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -(middle - FLOOR - 2.75), 0)]), 0.012, "rope", 4); s.at = Transform3D(Basis.IDENTITY, Vector3(0, FLOOR + 2.75, 0)); s.unhang(); _paper_lamp(s, "eye"); s.lamps.append([Vector3(0, FLOOR + 2.0, 0), 2.1, 8.5]); for a in [PORTS[0], PORTS[1]]: s.lamps.append([dir(a) * (rad - 0.7) + Vector3(0, FLOOR + 1.5, 0), 0.55, 3.2])
	_furniture(s, r, look, q)


static func _furniture(s, r, look: Dictionary, q: Dictionary) -> void:
	var rad: float = q.size - THICK * 0.5; var up := Vector3(0, FLOOR, 0)
	match q.kind:
		"lounge":
			s.at = Transform3D(Basis.IDENTITY, up + Vector3(0, 0, -0.5)); var was: Transform3D = s.home; s.home = was * s.at; _cushions(s, r, look, 3.6); s.home = was
			s.at = Transform3D(Basis(Vector3.UP, 2.35 + PI), dir(2.35) * (rad - 0.10) + up); GOODS.shelves(s, "honey", Vector2(1.8, 2.0), r); s.solid(Vector3(1.8, 2.0, 0.4), Vector3(0, 1.0, 0.2))
			s.at = Transform3D(Basis(Vector3.UP, -2.35 + PI), dir(-2.35) * (rad - 0.10) + up); GOODS.shelves(s, "weed", Vector2(1.8, 2.0), r); s.solid(Vector3(1.8, 2.0, 0.4), Vector3(0, 1.0, 0.2))
		"rolling":
			s.at = Transform3D(Basis(Vector3.UP, 0.25), up + Vector3(0.7, 0, -0.8)); s.box(Vector3(2.1, 0.08, 0.95), Vector3(0, 0.62, 0), "door"); s.solid(Vector3(2.1, 0.66, 0.95), Vector3(0, 0.33, 0))
			for x in [-0.9, 0.9]: s.stand(Vector3(0.12, 0.6, 0.8), Vector3(x, 0, 0), "wood")
			for k in 9: s.tube(PackedVector3Array([Vector3(-0.8 + 0.09 * k, 0.685, 0.16), Vector3(-0.8 + 0.09 * k + 0.02, 0.69, 0.40)]), PackedFloat32Array([0.018, 0.026]), "honey", 6)
			for k in 4: s.box(Vector3(0.20, 0.004, 0.26), Vector3(0.25 + 0.14 * k, 0.665 + 0.004 * k, 0.20), "cream", Basis(Vector3.UP, 0.3 * k)); GOODS._weed_jar(s, Vector3(0.72 - 0.24 * k, 0.66, -0.25), r)
			s.at = Transform3D(Basis(Vector3.UP, 2.6 + PI), dir(2.6) * (rad - 0.10) + up); GOODS.shelves(s, "weed", Vector2(1.7, 2.0), r); s.solid(Vector3(1.7, 2.0, 0.4), Vector3(0, 1.0, 0.2))
			_washing_line(s, r, dir(-2.7) * (rad - 0.1) + up + Vector3(0, 2.35, 0), dir(-1.1) * (rad - 0.1) + up + Vector3(0, 2.35, 0), "weed", look); s.open = false
			s.at = Transform3D(Basis(Vector3.UP, 1.2), dir(-1.9) * (rad - 1.2) + up); _bean(s, 0.6, "b")
		"shop":
			for a: float in [2.5, -2.5]: s.at = Transform3D(Basis(Vector3.UP, a + PI), dir(a) * (rad - 0.10) + up); GOODS.shelves(s, "honey" if a > 0.0 else "weed", Vector2(1.8, 2.0), r); s.solid(Vector3(1.8, 2.0, 0.4), Vector3(0, 1.0, 0.2))
			s.at = Transform3D(Basis(Vector3.UP, PI), Vector3(0, FLOOR, -rad + 0.9)); _honey(s, 0.42)
		_:
			s.at = Transform3D(Basis(Vector3.UP, 0.9), dir(2.55) * (rad - 1.25) + up); PIECES._room_nest(s, Vector3.ONE, r, look)
			s.at = Transform3D(Basis(Vector3.UP, -1.55 + PI), dir(-1.55) * (rad - 0.10) + up); GOODS.shelves(s, "weed", Vector2(1.5, 1.9), r); s.solid(Vector3(1.5, 1.9, 0.4), Vector3(0, 0.95, 0.2))
			s.at = Transform3D(Basis(Vector3.UP, 0.6), dir(-2.6) * (rad - 1.1) + up); _bean(s, 0.6, "a"); s.at = Transform3D(Basis.IDENTITY, dir(3.14) * (rad - 1.9) + up + Vector3(-0.25, 0, 0)); _stool(s, r)
			s.at = Transform3D(Basis(Vector3.UP, 0.3), dir(1.45) * (rad - 0.45) + up); _honey(s, 0.30)
	s.at = Transform3D.IDENTITY; s.open = true
