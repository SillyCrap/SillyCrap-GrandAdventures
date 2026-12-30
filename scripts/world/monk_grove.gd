extends RefCounted
## The monks' forest: what stands, sits, hangs and smokes in it. (monk_halls.gd has the buildings, monk_folk.gd the monks.)
## The censer in the yard, and what it does to you; the sign that says QUIET; the stone goats, and the very big one they cut out of the gorge; the stones in the bamboo with the wisdom on; the bath;
## the wild bees; the flags and the lanterns.

const LAND := preload("res://scripts/world/monk_land.gd")
const HALLS := preload("res://scripts/world/monk_halls.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const JOINS := preload("res://scripts/buildings/joins.gd")
const STONE := preload("res://scripts/world/old_stone.gd")
const ROCKS := preload("res://scripts/land/rocks.gd")
const PLACE := HALLS.PLACE
const WARM := HALLS.WARM

const CENSER := Vector2(-74.0, -421.6)
const GONG := Vector3(-82.6, 28.0, -431.4)                      # x, which way (degrees), z
## The stone goats: a row of them along the foot of the hall's wall, looking down at whoever's on the stairs. The fifth place is taken by somebody else (monk_folk.gd).
const ROW := [Vector2(-69.4, -446.6), Vector2(-67.6, -447.0), Vector2(-65.8, -447.2), Vector2(-64.0, -447.3), Vector2(-62.2, -447.2), Vector2(-60.4, -447.0), Vector2(-58.6, -446.8)]
const TAKEN := 4
## And others, wherever somebody thought of it: where, which way, how tall, how mossy.
const ALONE := [[Vector2(-91.6, -441.6), 210.0, 1.2, 0.75], [Vector2(-108.4, -424.6), 80.0, 1.5, 0.8], [Vector2(-104.6, -416.0), 150.0, 0.9, 0.9], [Vector2(-90.4, -467.4), 150.0, 1.1, 0.5], [Vector2(-109.4, -474.4), 60.0, 1.2, 0.8], [Vector2(-35.6, -433.0), 0.0, 1.0, 0.3], [Vector2(-119.8, -437.0), 20.0, 1.3, 0.5], [Vector2(-52.4, -420.6), 20.0, 0.9, 0.35]]
## The one in the gorge: his foot, which way he looks, how tall.
const BIG := [Vector3(-114.4, 58.1, -422.3), 84.0, 10.4]
## The turtle with the stone on it, at the end of the bridge.
const TURTLE := [Vector2(-87.4, -422.4), 82.0, 1.25]
const FIRST := "THE WATER WAS HOT\nWHEN WE GOT HERE.\nWE TOOK THIS\nAS A SIGN."
## In the bamboo: where, which way, and what it says.
const WISDOM := [[Vector2(-12.6, -441.2), 62.0, "BE THE MOUNTAIN.\n(IT IS ALSO COLD.)"], [Vector2(-3.8, -446.4), -84.0, "THE BOWL IS EMPTY.\nFIND THE OTHER BOWL."], [Vector2(-12.0, -447.4), 40.0, "HE WHO GIGGLES LAST\nHAS THE HONEY."], [Vector2(-11.6, -454.6), 150.0, "THIS STONE\nHAS NOTHING TO SAY."], [Vector2(-3.4, -437.8), -70.0, "YOU ARE HERE.\nWELL DONE."]]
## Under which tree's boughs the wild bees live: which old tree, which of its places to hang something, how long the rope.
const HIVES := [[0, 1], [1, 2], [7, 1], [4, 1], [9, 2]]
## Flags, from where to where: ["tree", which, hanging place], or a house and where on it, or just where.
const FLAGS := [[["tree", 0, 0], ["house", "Gate", Vector3(-3.4, 3.7, 0.9)]], [["tree", 3, 1], ["tree", 0, 3]], [["tree", 4, 0], ["tree", 5, 0]], [["house", "Pagoda", Vector3(0, 13.0, 3.4)], ["house", "Hall", Vector3(-4.0, 11.4, -1.0)]], [["house", "Pagoda", Vector3(0.6, 16.0, 3.0)], ["house", "Library", Vector3(2.4, 7.6, 1.0)]],
	[["house", "Hall", Vector3(6.8, 5.6, 4.6)], ["house", "BellHouse", Vector3(-1.6, 4.4, 0.4)]], [["tree", 1, 1], ["house", "Hall", Vector3(-6.6, 5.6, 4.6)]], [["tree", 6, 0], ["tree", 4, 2]]]
const BATH_STONES := 19
## Where the big one under the trees sits, and which way he looks (monk_forest_guru.gd).
const HIM := [Vector2(-19.5, -425.0), Vector2(-19.27563, -428.3193)]


static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	var at := func(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, ground.call(p.x, p.y) + up, p.y)
	return [
		["Censer", func():
			var c := _own(parent, "monks' censer", _censer, at.call(CENSER), 0.4, "Censer", 90.0); made["Censer"] = c; var smoke = load("res://scripts/props/smoke_plume.gd").new().build(Vector3(0, 1.98, 0), "queen's bowl"); c.add_child(smoke)
			for k in 3: c.add_child(load("res://scripts/props/smoke_plume.gd").new().build(Vector3([-0.75, 0.9, 0.1][k], 0.62, [0.75, 0.5, 1.02][k]), "incense"))
			var g := Giggles.new(); g.name = "Giggles"; g.plume = smoke; c.add_child(g); made["Giggles"] = g],
		["QuietGong", func(): var g: Node3D = load("res://scripts/props/quiet_gong.gd").new().build(at.call(Vector2(GONG.x, GONG.z)), deg_to_rad(GONG.y), PLACE); parent.add_child(g); made["QuietGong"] = g],
		["Goats", func(): _goats(parent, at, made)],
		["Big", func(): _big(parent, made)],
		["Turtle", func(): _turtle(parent, at, made)],
		["Wisdom", func(): for i in WISDOM.size(): var q: Array = WISDOM[i]; var n := _own(parent, "wise stone %d" % (i % 3), _stele.bind(1.25 + 0.2 * (i % 3), i), at.call(q[0], -0.05), deg_to_rad(q[1]), "Wisdom%d" % i, 60.0); _carved(n, q[2], Vector3(0, 0.80 + 0.12 * (i % 3), 0.121), 0.80); n.rotation.z = [0.05, -0.04, 0.02, -0.07, 0.03][i]],
		["Bath", func(): _bath(parent, ground, made)],
		["Hives", func():
			for i in HIVES.size(): var spot: Array = made.trees[HIVES[i][0]].get_meta("hang")[HIVES[i][1]]; var p: Vector3 = spot[0]; var clear: float = p.y - ground.call(p.x, p.z); var long := clampf(clear - 3.6, 0.35, 3.2); var h: Node3D = load("res://scripts/props/wild_hive.gd").new().build(p + Vector3.UP * 0.05, long, i, PLACE); parent.add_child(h); made["Hive%d" % i] = h],
		["Lanterns", func(): _lanterns(parent, ground, made)],
		["Flags", func():
			var all := Node3D.new(); all.name = "Flags"; parent.add_child(all); made["Flags"] = all
			for i in FLAGS.size(): all.add_child(JOINS.string(MAKER, _end(FLAGS[i][0], made), _end(FLAGS[i][1], made), "prayer_flags", 2 + i, {"place": PLACE}))],
		["End", func(): _end_of_the_path(parent, ground, made); _lip(parent, made); _over_the_stream(parent, made)],
		["Bell", func(): _evening_bell(parent, made)],
		["Sitting", func(): _before_him(parent, ground)],
	]


static func _own(parent: Node3D, key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 70.0, order := {}) -> Node3D:
	var o := {"style": "temple", "place": PLACE, "seed": 5, "age": 0.5, "lit": 1.0, "colours": {"dark": Color("0a0a0c"), "stone": Color("7d858b"), "hewn": Color("7c848b")}}; o.merge(order, true); var n := MAKER.own(key, o, draw, far); n.name = called; n.position = at; n.rotation.y = turn; parent.add_child(n); return n

## Letters cut into a stone, as big as fits: [wide] is how wide the longest line may get.
static func _carved(on: Node3D, text: String, at: Vector3, wide: float) -> void:
	var long := 0.0; for l in text.split("\n"): long = maxf(long, ThemeDB.fallback_font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	var size := minf(wide / maxf(long, 1.0), 0.0022)
	for k in 2: var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = size; l.outline_size = 0; l.modulate = [Color("dfe5e6"), Color("23282c")][k]; l.position = at + [Vector3(0.006, -0.007, -0.002), Vector3.ZERO][k]; l.render_priority = k; l.visibility_range_end = 24.0; l.double_sided = false; l.line_spacing = -6.0; on.add_child(l)

static func _end(q: Array, made: Dictionary) -> Vector3:
	if q[0] == "tree": return made.trees[q[1]].get_meta("hang")[q[2]][0]
	return (made[q[1]] as Node3D).transform * (q[2] as Vector3)


# ------------------------------------------------------------------------------------------- the yard

## As tall as a llama, three legs, and never out. What's in it is honey weed, and always has been.
static func _censer(s, _r, _look, _p) -> void:
	var n := 12 if s.low else 30; s.stand(Vector3(2.0, 0.26, 2.0), Vector3(0, -0.10, 0), "quoin"); s.solid(Vector3(1.3, 1.9, 1.3), Vector3(0, 0.95, 0))
	for k in 3: var a := TAU * k / 3.0 + 0.5; var d := Vector3(sin(a), 0, cos(a)); s.tube(PackedVector3Array([d * 0.62 + Vector3.UP * 0.12, d * 0.70 + Vector3.UP * 0.30, d * 0.58 + Vector3.UP * 0.56, d * 0.46 + Vector3.UP * 0.80]), 0.115, "bronze", 9); s.egg(d * 0.66 + Vector3.UP * 0.17, Vector3(0.18, 0.09, 0.20), "bronze", Basis(Vector3.UP, a))
	s.turned(PackedVector2Array([Vector2(0.0, 0.58), Vector2(0.38, 0.60), Vector2(0.62, 0.72), Vector2(0.74, 0.92), Vector2(0.75, 1.06), Vector2(0.66, 1.20), Vector2(0.64, 1.24), Vector2(0.72, 1.28), Vector2(0.80, 1.33), Vector2(0.80, 1.39), Vector2(0.70, 1.41), Vector2(0.62, 1.33), Vector2(0.0, 1.31)]), Vector3.ZERO, "bronze", n)
	s.turned(PackedVector2Array([Vector2(0.765, 0.97), Vector2(0.785, 0.99), Vector2(0.785, 1.05), Vector2(0.765, 1.07)]), Vector3.ZERO, "gold", n); s.egg(Vector3(0, 1.32, 0), Vector3(0.58, 0.07, 0.58), "gravel", Basis.IDENTITY, 14, 6)
	for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.72, 1.18, 0), Vector3(e * 0.96, 1.24, 0), Vector3(e * 1.02, 1.46, 0), Vector3(e * 0.94, 1.66, 0), Vector3(e * 0.76, 1.62, 0), Vector3(e * 0.74, 1.40, 0)]), 0.055, "bronze", 8)
	# the lid: up on its three pins, with a goat's horns on it
	for k in 3: var a := TAU * k / 3.0; s.beam(Vector3(sin(a) * 0.52, 1.32, cos(a) * 0.52), Vector3(sin(a) * 0.52, 1.60, cos(a) * 0.52), 0.06, 0.06, "bronze")
	s.turned(PackedVector2Array([Vector2(0.60, 1.58), Vector2(0.70, 1.61), Vector2(0.62, 1.68), Vector2(0.40, 1.76), Vector2(0.24, 1.86), Vector2(0.20, 1.92), Vector2(0.13, 1.94)]), Vector3.ZERO, "bronze", n)
	for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.16, 1.84, 0.05), Vector3(e * 0.30, 2.02, -0.02), Vector3(e * 0.44, 2.10, -0.14), Vector3(e * 0.56, 2.04, -0.26), Vector3(e * 0.58, 1.92, -0.32)]), 0.045, "gold", 8)
	# what people have brought: sticks in a tray of sand, honey, a bun
	for q in [Vector3(-0.75, 0.16, 0.75), Vector3(0.9, 0.16, 0.5), Vector3(0.1, 0.16, 1.02)]:
		s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.15, 0.10), Vector2(0.155, 0.15), Vector2(0.12, 0.15), Vector2(0.0, 0.13)]), q, "jar", 12)
		for k in 3: var o := Vector3(0.05 * (k - 1), 0.13, 0.03 * (k % 2)); s.beam(q + o, q + o + Vector3(0.03 * (k - 1), 0.33, 0.01), 0.014, 0.014, "red_paint"); s.box(Vector3(0.018, 0.02, 0.018), q + o + Vector3(0.03 * (k - 1), 0.335, 0.01), "ember" if false else "lantern")
	s.egg(Vector3(-0.35, 0.21, 0.92), Vector3(0.10, 0.075, 0.10), "cream"); s.egg(Vector3(-0.16, 0.20, 0.86), Vector3(0.09, 0.07, 0.09), "cream")


## Stand next to it for a bit and it's all rather funny.
class Giggles extends Node3D:
	const FAR := 2.9
	const SOON := 2.4
	var plume; var had := {}; var laughs := 0; var _t := 0.0
	func _physics_process(dt: float) -> void:
		_t += dt; if _t < 0.25: return
		for p in get_tree().get_nodes_in_group("pet"):
			var d: Vector3 = p.global_position - global_position; var in_: bool = Vector2(d.x, d.z).length() < FAR and absf(d.y) < 2.5; var q: float = had.get(p, 0.0)
			q = q + _t if in_ else maxf(q - _t * 0.5, minf(q, 0.0)); if q > SOON: q = -7.0; _laugh(p)
			had[p] = q
		_t = 0.0
	func _laugh(p: Node3D) -> void:
		laughs += 1; Anime.emote(p, "dizzy", 2.6); if plume: plume.surge(1.6)
		if p.has_method("play_sound"): p.play_sound("laugh", randf_range(0.92, 1.12))
		if "squash" in p: p.squash = 0.22


# ------------------------------------------------------------------------------------------- stone

static func _goats(parent: Node3D, at: Callable, made: Dictionary) -> void:
	made["Goats"] = []
	for i in ROW.size():
		if i == TAKEN: continue
		var tall: float = [1.05, 1.2, 1.0, 1.3, 1.1, 1.15, 0.95][i]; var g := STONE.figure(parent, "goat", _low(at, ROW[i], tall * 0.36), deg_to_rad([24.0, 14.0, 6.0, 0.0, -6.0, -10.0, -20.0][i]), tall, {"moss": 0.20 + 0.08 * (i % 3), "snow": 0.72, "dice": i * 0.61, "tilt": Vector2([0.03, -0.05, 0.02, 0.0, 0.0, -0.06, 0.08][i], 0.02), "name": "Goat%d" % i}); made.Goats.append(g)
	for i in ALONE.size():
		var q: Array = ALONE[i]; var g := STONE.figure(parent, "goat", _low(at, q[0], q[2] * 0.36), deg_to_rad(q[1]), q[2], {"moss": q[3], "snow": 0.7 if q[3] < 0.6 else 0.0, "dice": i * 0.37 + 0.2, "tilt": Vector2(0.05 * (i % 3 - 1), 0.03), "name": "Hermit%d" % i}); made.Goats.append(g)


## On the ground, and a bit into it: as deep as its lowest edge.
static func _low(at: Callable, p: Vector2, r: float) -> Vector3:
	var out: Vector3 = at.call(p)
	for k in 8: out.y = minf(out.y, (at.call(p + Vector2(r, 0).rotated(k * TAU / 8.0)) as Vector3).y)
	return out - Vector3.UP * 0.03


## They started on him nine hundred years ago. He'd only sat down for a minute.
static func _big(parent: Node3D, made: Dictionary) -> void:
	var tall: float = BIG[2]; var b := STONE.figure(parent, "goat_big", BIG[0], deg_to_rad(BIG[1]), tall, {"moss": 0.42, "soft": 1.0, "dice": 0.3, "pale": 0.62, "name": "BigGoat", "far": 190.0}); made["BigGoat"] = b
	# what people leave him: they have to get there first, over the stones in the stream
	var feet: Vector3 = BIG[0] + Vector3(sin(b.rotation.y), 0, cos(b.rotation.y)) * tall * 0.50; var gifts := _own(parent, "what they left the big goat", _gifts, Vector3(feet.x, LAND.ground_y(feet.x, feet.z), feet.z), b.rotation.y, "Gifts", 55.0, {"place": WARM}); made["Gifts"] = gifts


static func _gifts(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.stand(Vector3(2.6, 0.34, 0.8), Vector3(0, -0.06, 0), "hewn"); s.solid(Vector3(2.6, 0.6, 0.8), Vector3(0, 0.0, 0))
	for k in 5:
		var p := Vector3(-1.05 + 0.52 * k, 0.28, r.randf_range(-0.12, 0.12))
		if k % 2 == 0: s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.065, 0.16), Vector2(0.0, 0.17)]), p, "cream", 9); s.egg(p + Vector3(0, 0.215, 0), Vector3(0.018, 0.045, 0.018), "lantern")
		elif k == 1: load("res://scripts/buildings/goods.gd")._honey_jar(s, p, r)
		else: s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.17, 0.09), Vector2(0.155, 0.10), Vector2(0.0, 0.05)]), p, "jar", 12); s.egg(p + Vector3(0.03, 0.10, 0.0), Vector3(0.07, 0.06, 0.07), "chilli"); s.egg(p + Vector3(-0.06, 0.10, 0.02), Vector3(0.06, 0.055, 0.06), "gold")


static func _turtle(parent: Node3D, at: Callable, made: Dictionary) -> void:
	var turn := deg_to_rad(TURTLE[1]); var tall: float = TURTLE[2]; var foot := _low(at, TURTLE[0], 1.0); var b := STONE.figure(parent, "turtle", foot, turn, tall, {"moss": 0.7, "dice": 0.8, "name": "OldTurtle"}); made["Turtle"] = b
	var n := _own(parent, "the first stone", _stele.bind(2.15, 7), foot + Vector3.UP * tall * 0.86, turn, "FirstStone", 80.0); _carved(n, FIRST, Vector3(0, 1.22, 0.121), 0.82); made["FirstStone"] = n


## A slab with a round head, and two of something round it that may have been dragons. [tall] over its foot.
static func _stele(s, r: RandomNumberGenerator, _look, _p, tall: float, dice: int) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var wide := 0.98 + 0.05 * (dice % 3); var line := PackedVector2Array(); var half := wide * 0.5
	line.append(Vector2(-half, 0)); line.append(Vector2(half, 0))
	for k in 9: var a := PI * k / 8.0; line.append(Vector2(cos(a) * half, tall - half * 0.7 + sin(a) * half * 0.7))
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO); s.slab(PackedVector2Array(Array(line).map(func(p): return Vector2(p.x, -p.y))), -0.115, 0.115, "hewn"); s.at = was
	s.stand(Vector3(wide + 0.34, 0.30, 0.56), Vector3(0, -0.12, 0), "hewn"); s.solid(Vector3(wide, tall, 0.26), Vector3(0, tall * 0.5, 0))
	if s.low: return
	for e: float in [-1.0, 1.0]:
		var up := tall - half * 0.62; s.tube(PackedVector3Array([Vector3(e * half * 0.96, up - 0.24, 0.10), Vector3(e * half * 0.98, up + 0.02, 0.12), Vector3(e * half * 0.66, up + half * 0.44, 0.13), Vector3(e * half * 0.24, up + half * 0.58, 0.13), Vector3(e * half * 0.10, up + half * 0.36, 0.13)]), 0.052, "hewn", 7); s.egg(Vector3(e * half * 0.13, up + half * 0.30, 0.14), Vector3(0.085, 0.07, 0.06), "hewn")
	for k in 3: s.egg(Vector3(r.randf_range(-half, half) * 0.8, r.randf_range(0.0, 0.16), 0.13), Vector3(r.randf_range(0.10, 0.22), 0.06, 0.04), "moss")
	if s.snow > 0.3: s.egg(Vector3(0, tall + 0.01, 0), Vector3(half * 0.62, 0.075, 0.13), "snow", Basis.IDENTITY, 12, 5)


# ------------------------------------------------------------------------------------------- the bath

static func _bath(parent: Node3D, ground: Callable, made: Dictionary) -> void:
	var line := PackedVector2Array(LAND.BATH); var mid := Vector2.ZERO; for p in line: mid += p / line.size()
	# round the edge, stones that a lot of people have sat on
	var all := StaticBody3D.new(); all.name = "BathStones"; parent.add_child(all); var r := RandomNumberGenerator.new(); r.seed = 41; var round_ := 0.0; for i in line.size(): round_ += line[i].distance_to(line[(i + 1) % line.size()])
	for k in BATH_STONES:
		var go := round_ * (k + r.randf_range(-0.2, 0.2)) / BATH_STONES; var i := 0
		while go > line[i].distance_to(line[(i + 1) % line.size()]): go -= line[i].distance_to(line[(i + 1) % line.size()]); i = (i + 1) % line.size()
		var p := line[i].move_toward(line[(i + 1) % line.size()], go); p += (p - mid).normalized() * r.randf_range(-0.1, 0.45); if p.distance_to(Vector2(LAND.STREAM[0].x, LAND.STREAM[0].z)) < 2.0: continue
		var big := r.randf_range(0.7, 1.25); var it: Node3D = ROCKS.one(ROCKS.boulder(k % 6, false), WARM, Vector4(r.randf(), 0.0, 0.5, 0.75)); it.transform = Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.1, 0.55, 0.9) * big), Vector3(p.x, LAND.BATH_Y - 0.12 * big, p.y)); all.add_child(it)
		var c := CollisionShape3D.new(); var ball := SphereShape3D.new(); ball.radius = 0.42 * big; c.shape = ball; c.position = it.position - Vector3.UP * 0.16 * big; all.add_child(c)
	made["BathStones"] = all
	# steam off it, and off the stream where it's still hot
	var steam: Dictionary = {"from": 0.75, "up": 0.30, "hot": 0.30, "cool": 0.10, "grow": 0.26, "mix": 0.10, "stir": 0.75, "life": 7.0, "many": 13, "thick": 0.075, "thin": 0.55, "wisp": 1.0, "seen": 60.0, "glow": 0.0, "self": 0.0, "tint": Color("e6ecee")}; var smoke = load("res://scripts/props/smoke_plume.gd"); smoke.KINDS["bath"] = steam; made["Steam"] = []
	for q in [Vector3(-101.4, LAND.BATH_Y + 0.05, -476.6), Vector3(-97.4, LAND.BATH_Y + 0.05, -473.0), Vector3(-97.2, 70.5, -459.0), Vector3(-98.4, 60.9, -446.4)]: var n = smoke.new().build(q, "bath"); parent.add_child(n); made.Steam.append(n)
	# where you leave your things; and what you're asked not to do
	var spot := Vector2(-92.6, -471.0); _own(parent, "bath rack", _rack, Vector3(spot.x, ground.call(spot.x, spot.y), spot.y), deg_to_rad(-62.0), "BathRack", 55.0, {"place": WARM})
	var here := Vector2(-91.4, -476.8); var n := _own(parent, "bath sign", _board.bind(1.75, 1.15, 1.45), Vector3(here.x, ground.call(here.x, here.y), here.y), deg_to_rad(38.0), "BathSign", 60.0, {"place": WARM}); made["BathSign"] = n
	_says(n, "THE BATH", Vector3(0, 1.80, 0.045), 0.0034); _says(n, "no hats · no diving\nno cannonballs · no hooves on the soap\nno \"it wasn't me\" (we saw the bubbles)", Vector3(0, 1.38, 0.045), 0.00135)
	# a tray that floats, with somebody's tea on it
	var tray := Floats.new(); tray.name = "TeaTray"; tray.position = Vector3(-99.0, LAND.BATH_Y, -475.0); parent.add_child(tray); made["TeaTray"] = tray; tray.add_child(MAKER.own("bath tray", {"style": "teahouse", "seed": 3, "place": WARM, "age": 0.2}, _tray, 40.0))


static func _says(on: Node3D, text: String, at: Vector3, size: float, tint := Color("f3dfb2")) -> void: load("res://scripts/world/pass_lights.gd")._says(on, text, at, size, tint, 30.0)

static func _board(s, _r, _look, _p, wide: float, high: float, up: float) -> void:
	for e: float in [-1.0, 1.0]: s.beam(Vector3(e * wide * 0.40, -0.3, -0.03), Vector3(e * wide * 0.40, up + high * 0.5 + 0.12, -0.03), 0.10, 0.10, "bark")
	s.box(Vector3(wide, high, 0.07), Vector3(0, up, 0), "wood"); for e: float in [-1.0, 1.0]: s.box(Vector3(wide + 0.10, 0.07, 0.11), Vector3(0, up + e * high * 0.5, 0), "trim")
	s.solid(Vector3(wide, up + high * 0.5, 0.2), Vector3(0, (up + high * 0.5) * 0.5, 0))


static func _rack(s, r: RandomNumberGenerator, _look, _p) -> void:
	for e: float in [-1.0, 1.0]: s.post(Vector3(e * 0.95, -0.1, 0), 1.75, 0.05, "bamboo", 8)
	for y in [0.95, 1.52]: s.tube(PackedVector3Array([Vector3(-1.12, y, 0), Vector3(1.12, y, 0)]), 0.035, "bamboo", 8)
	for k in 4: s.box(Vector3(0.36, 0.62, 0.05), Vector3(-0.72 + 0.47 * k, 1.22 - 0.02 * (k % 2), 0.0), ["cloth", "cream", "cloth_blue", "cream"][k], Basis(Vector3.BACK, r.randf_range(-0.03, 0.03)))      # (robes)
	s.solid(Vector3(2.1, 1.6, 0.2), Vector3(0, 0.8, 0)); s.box(Vector3(1.9, 0.07, 0.36), Vector3(0, 0.30, 0.30), "wood"); for e: float in [-1.0, 1.0]: s.box(Vector3(0.08, 0.30, 0.32), Vector3(e * 0.8, 0.14, 0.30), "bark")
	for k in 3: s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.155, 0.20), Vector2(0.135, 0.20), Vector2(0.12, 0.05), Vector2(0.0, 0.05)]), Vector3(-0.6 + 0.5 * k, 0.335, 0.30), "wood", 14)
	for k in 6: s.egg(Vector3(-0.85 + 0.34 * k + 0.04 * (k % 2), 0.045, 0.72), Vector3(0.055, 0.03, 0.10), "straw", Basis(Vector3.UP, r.randf_range(-0.4, 0.4)), 8, 5)      # (sandals. Five. It bothers everybody)


static func _tray(s, _r, _look, _p) -> void:
	s.floor_y = -20.0; s.storey = 100.0; s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.38, 0.09), Vector2(0.35, 0.09), Vector2(0.32, 0.035), Vector2(0.0, 0.035)]), Vector3.ZERO, "wood", 22)
	s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.105, 0.06), Vector2(0.09, 0.12), Vector2(0.03, 0.135), Vector2(0.02, 0.16), Vector2(0.0, 0.165)]), Vector3(-0.08, 0.035, 0.0), "jar", 14); s.tube(PackedVector3Array([Vector3(0.01, 0.09, 0.0), Vector3(0.07, 0.12, 0.0), Vector3(0.09, 0.155, 0.0)]), 0.014, "jar", 6)
	for q in [Vector3(0.16, 0.035, 0.12), Vector3(0.18, 0.035, -0.10)]: s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.045, 0.05), Vector2(0.038, 0.05), Vector2(0.0, 0.035)]), q, "cream", 10)


## Something that floats, slowly round and round, and bobs if you make waves.
class Floats extends Node3D:
	var _t := 0.0; var _from := Vector3.INF; var push := Vector3.ZERO; var off := Vector3.ZERO
	func _process(dt: float) -> void:
		dt = minf(dt, 0.05); if _from == Vector3.INF: _from = position
		_t += dt
		for p: Node3D in get_tree().get_nodes_in_group("pet"):
			var d := global_position - p.global_position; d.y = 0.0; if d.length() < 1.1: push += d.normalized() * dt * 4.0
		push *= 1.0 - minf(dt * 0.9, 1.0); off = (off + push * dt).limit_length(2.0); off -= off * dt * 0.03; position = _from + off + Vector3(sin(_t * 0.31) * 0.35, sin(_t * 1.7) * 0.018, cos(_t * 0.23) * 0.4); rotation = Vector3(sin(_t * 1.3) * 0.03, _t * 0.09, cos(_t * 1.6) * 0.03)


# ------------------------------------------------------------------------------------------- lanterns, and the end of the path

## Under the old trees, one here and one there; stone ones along the road.
static func _lanterns(parent: Node3D, ground: Callable, made: Dictionary) -> void:
	made["TreeLanterns"] = []; var order := {"style": "teahouse", "seed": 4, "place": PLACE, "lit": 1.0, "colours": {"lantern": Color("ffb640"), "red_lantern": Color("ff9a2e")}}
	for i in LAND.OLD.size():
		var spots: Array = made.trees[i].get_meta("hang"); var used := HIVES.filter(func(h): return h[0] == i).map(func(h): return h[1])
		for k in spots.size():
			if k in used or (i * 3 + k) % 2 or i in [8, 11]: continue
			var p: Vector3 = spots[k][0]; var clear: float = p.y - ground.call(p.x, p.z); if clear < 3.3: continue
			var long := clampf(clear - 2.9 - 0.5 * ((i + k) % 3), 0.3, 2.6); var n := MAKER.own("tree lantern %.1f" % snappedf(long, 0.3), order, _hung.bind(snappedf(long, 0.3)), 90.0); n.name = "TreeLantern"; n.position = p; parent.add_child(n); made.TreeLanterns.append(n)
	for q in [[Vector2(-59.6, -403.0), 0.0], [Vector2(-77.0, -416.2), 0.3], [Vector2(-88.6, -431.4), 0.6], [Vector2(-113.6, -434.6), 0.4], [Vector2(-125.6, -441.8), 0.2], [Vector2(-50.4, -455.8), 0.0], [Vector2(-60.6, -455.8), 0.0], [Vector2(-93.4, -478.6), 0.9], [Vector2(-24.4, -432.4), 0.5], [Vector2(-14.4, -425.2), 0.2]]:
		var n := MAKER.piece("street", "stone_lantern", Vector3(0.8, 1.5, 0.8), {"style": "temple", "seed": 3, "place": PLACE, "lit": 1.0}, 70.0); n.position = _low(func(p, up := 0.0): return Vector3(p.x, ground.call(p.x, p.y) + up, p.y), q[0], 0.35) + Vector3.UP * 0.04; n.rotation.y = q[1]; parent.add_child(n)


static func _hung(s, _r, look, _p, long: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0; s.tube(PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0, -long, 0)]), 0.012, "rope", 5); var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, -long, 0)); s.loosen("lantern"); load("res://scripts/buildings/pieces.gd")._hanging_round_lantern(s, Vector3.ONE, null, look); s.fixed(); s.at = was


## Down by the water: it goes over the edge there, and you'd better not.
static func _end_of_the_path(parent: Node3D, ground: Callable, made: Dictionary) -> void:
	var p := Vector2(-111.2, -407.4); var n := _own(parent, "end of the path", _board.bind(1.9, 0.86, 1.30), Vector3(p.x, ground.call(p.x, p.y), p.y), deg_to_rad(150.0), "EndOfThePath", 60.0, {"place": WARM}); made["EndOfThePath"] = n
	_says(n, "END OF THE PATH", Vector3(0, 1.46, 0.045), 0.0029); _says(n, "enlightenment is the other way.\nthis way is 18 metres. straight down.", Vector3(0, 1.12, 0.045), 0.0015)


## The last stones before it goes over: close enough together to stop whoever comes down with the water.
static func _lip(parent: Node3D, made: Dictionary) -> void:
	var all := StaticBody3D.new(); all.name = "LastStones"; parent.add_child(all); made["LastStones"] = all; var r := RandomNumberGenerator.new(); r.seed = 17; var mid := Vector2(-115.2, -411.5); var over := Vector2(0.76, 0.65)
	for k in 7:
		var p := mid + over * (k - 3) * 1.5 + Vector2(-0.65, 0.76) * r.randf_range(-0.25, 0.25); var big: float = [1.5, 1.3, 1.15, 1.0, 1.1, 1.35, 1.6][k]; var foot := minf(LAND.ground_y(p.x, p.y), 57.2)
		var it: Node3D = ROCKS.one(ROCKS.boulder(k % 6, false), WARM, Vector4(r.randf(), 0.0, 0.8, 0.8)); it.transform = Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(0.95, 1.05, 0.95) * big), Vector3(p.x, foot + 0.34 * big, p.y)); all.add_child(it)
		var c := CollisionShape3D.new(); var post := CylinderShape3D.new(); post.radius = 0.56 * big; post.height = 2.6; c.shape = post; c.position = Vector3(p.x, foot - 1.3 + 0.95 * big, p.y); all.add_child(c)


## Three flat ones, for whoever's bringing the big goat his supper.
static func _over_the_stream(parent: Node3D, made: Dictionary) -> void:
	made["Stepping"] = []; var a := Vector2(-105.6, -421.2); var b := Vector2(-109.2, -420.6)
	for k in 3:
		var p := a.lerp(b, k / 2.0) + Vector2(0, [0.1, -0.2, 0.12][k]); var n := _own(parent, "stepping stone %d" % k, _flat_stone.bind(k), Vector3(p.x, 58.32, p.y), k * 1.3, "SteppingStone", 50.0, {"place": WARM}); made.Stepping.append(n)


static func _flat_stone(s, r: RandomNumberGenerator, _look, _p, k: int) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var line := PackedVector2Array(); for i in 11: var a := TAU * i / 11.0; line.append(Vector2(cos(a), sin(a) * 0.86) * (0.62 + 0.06 * k) * r.randf_range(0.90, 1.08))
	s.slab(line, -1.1, 0.0, "hewn"); s.solid(Vector3(1.1, 1.2, 1.0), Vector3(0, -0.6, 0)); s.egg(Vector3(-0.28, -0.03, 0.2), Vector3(0.22, 0.05, 0.16), "moss")


## Rung at sunset, and whenever somebody leans on it. It's the only thing up here that's allowed to be loud, and nobody's told it that it needn't be.
static func _evening_bell(parent: Node3D, made: Dictionary) -> void:
	var home := made["BellHouse"] as Node3D; var b: Node3D = load("res://scripts/props/great_bell.gd").new().build(home.position, {"name": "EveningBell", "note": 0.74, "turn": home.rotation.y, "frame": ["evening bell's beam", _bell_beam], "order": {"style": "temple", "seed": 9, "place": PLACE, "snow": 0.0, "age": 0.6}}); parent.add_child(b); made["EveningBell"] = b
	var p := Vector2(-22.6, -462.8); var n := _own(parent, "evening bell's board", _board.bind(1.9, 0.86, 1.25), Vector3(p.x, LAND.ground_y(p.x, p.y), p.y), deg_to_rad(-64.0), "BellBoard", 50.0); made["BellBoard"] = n
	_says(n, "THE EVENING BELL", Vector3(0, 1.42, 0.045), 0.0023); _says(n, "once for supper · twice for bed\nthree times for \"who keeps ringing that\"", Vector3(0, 1.10, 0.045), 0.00125)


## The beam it hangs on, across the pavilion from post to post, and the log on two ropes they ring it with.
static func _bell_beam(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; s.beam(Vector3(-2.05, 3.02, 0), Vector3(2.05, 3.02, 0), 0.26, 0.30, "trim")
	for e: float in [-1.0, 1.0]: s.box(Vector3(0.10, 0.40, 0.42), Vector3(e * 1.98, 3.02, 0), "bronze"); s.beam(Vector3(e * 1.92, 2.45, 0), Vector3(e * 1.40, 2.94, 0), 0.12, 0.16, "trim")
	if not s.low:
		for k in 4: var x := -0.09 + 0.06 * k; s.tube(PackedVector3Array([Vector3(x, 3.19, -0.17), Vector3(x, 3.21, 0.0), Vector3(x, 3.19, 0.17), Vector3(x, 2.86, 0.16), Vector3(x, 2.82, 0.0), Vector3(x, 2.86, -0.16), Vector3(x, 3.19, -0.17)]), 0.028, "rope", 5)
	s.beam(Vector3(0, 3.24, -0.1), Vector3(0, 3.24, 1.92), 0.14, 0.16, "trim2")
	for z: float in [0.95, 1.72]: s.tube(PackedVector3Array([Vector3(0, 3.2, z), Vector3(0, 1.62, z)]), 0.02, "rope", 5)
	s.tube(PackedVector3Array([Vector3(0, 1.55, 0.80), Vector3(0, 1.55, 1.95)]), 0.13, "bark", 12); for z: float in [0.95, 1.72]: s.tube(PackedVector3Array([Vector3(0, 1.55, z - 0.05), Vector3(0, 1.55, z + 0.05)]), 0.145, "bronze", 12)


## What's been put down in front of the big one: a round of flags, two lots of incense, tea, and somebody's hat. (He's got one.)
static func _before_him(parent: Node3D, ground: Callable) -> void:
	var at: Vector2 = HIM[0]; var look: Vector2 = HIM[1] - at; var turn := atan2(look.x, look.y)
	load("res://scripts/buildings/paving.gd").square(parent, _round(at + look.normalized() * 0.7, 3.5), func(x: float, z: float) -> float: return ground.call(x, z), {"stones": "slabs", "name": "HisFlags", "seed": 12, "place": PLACE})
	var n := _own(parent, "before him", _put_down, Vector3(at.x, ground.call(at.x, at.y), at.y), turn, "PutDown", 55.0)
	for e: float in [-1.0, 1.0]: n.add_child(load("res://scripts/props/smoke_plume.gd").new().build(Vector3(e * 1.62, 0.66, 1.05), "incense"))


static func _round(mid: Vector2, r: float) -> PackedVector2Array: return PackedVector2Array(range(14).map(func(k): return mid + Vector2(r, 0).rotated(-TAU * k / 14.0)))


static func _put_down(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0
	for e: float in [-1.0, 1.0]:
		var q := Vector3(e * 1.62, 0.0, 1.05); s.stand(Vector3(0.62, 0.24, 0.62), q - Vector3.UP * 0.1, "hewn"); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.23, 0.12), Vector2(0.24, 0.20), Vector2(0.20, 0.20), Vector2(0.0, 0.16)]), q + Vector3.UP * 0.14, "bronze", 16)
		for k in 5: var o := Vector3(0.05 * (k - 2), 0.30, 0.04 * (k % 2)); s.beam(q + o, q + o + Vector3(0.02 * (k - 2), 0.34, 0.01), 0.014, 0.014, "red_paint")
	for k in 6: var a := (k - 2.5) * 0.24; var q := Vector3(sin(a) * 1.72, 0.03, cos(a) * 1.72); var tall := r.randf_range(0.08, 0.20); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.06, tall), Vector2(0.0, tall + 0.01)]), q, "cream", 9); s.egg(q + Vector3(0, tall + 0.05, 0), Vector3(0.016, 0.042, 0.016), "lantern")
	load("res://scripts/buildings/goods.gd")._honey_jar(s, Vector3(-0.92, 0.03, 1.62), r); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.17, 0.09), Vector2(0.155, 0.10), Vector2(0.0, 0.05)]), Vector3(0.98, 0.03, 1.58), "jar", 12); for k in 3: s.egg(Vector3(0.98 + 0.07 * (k - 1), 0.12 + 0.04 * (k % 2), 1.58), Vector3(0.06, 0.055, 0.06), ["gold", "chilli", "gold"][k])
	s.turned(PackedVector2Array([Vector2(0.0, 0.17), Vector2(0.03, 0.17), Vector2(0.30, 0.03), Vector2(0.31, 0.01), Vector2(0.0, 0.06)]), Vector3(1.36, 0.02, 1.92), "straw", 16)      # (the hat)
