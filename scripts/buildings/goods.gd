extends RefCounted
## What the shops sell, what's painted on their signs, and what they call themselves. To add a trade, add it to TRADES:
## its names, the things it sells (each is a function below: _honey_jar, _bottle...) and the picture on its sign.

const TRADES := {
	"honey": {"names": ["The Dripping Comb", "Sticky Fingers", "Bee's Knees", "The Golden Drip", "Comb As You Are"], "sells": ["honey_jar", "honey_jar", "honey_crock", "comb"], "sign": "jar"},
	"booze": {"names": ["The Tipsy Yak", "Bottoms Up", "Last Orders", "The Legless Llama", "One More, Then Home"], "sells": ["bottle", "bottle", "jug", "mug"], "sign": "mug"},
	"magazines": {"names": ["Dirty Pages", "Goat Weekly", "Hooves & Horns", "Read It & Bleat", "The Top Shelf"], "sells": ["magazines", "magazines", "magazine_up"], "sign": "page"},
	"tea": {"names": ["Steep Mountain", "The Leaky Pot", "Tea & Sympathy", "The Hot Drop"], "sells": ["teapot", "trough_bowl", "tin", "tin"], "sign": "pot"},
	"noodles": {"names": ["Slurp", "The Wet Noodle", "Bowl Movements", "Face First"], "sells": ["bowl", "bowl", "steamer", "nosebag"], "sign": "bowl"},
	"hats": {"names": ["Mind Your Horns", "Ear Holes Extra", "Brolly Good Hats", "Horns & Hats"], "sells": ["hat_up", "hat_up", "horn_cosies", "bell", "scarf"], "sign": "brolly"},
	"boots": {"names": ["Sold In Fours", "Well Shod", "Cloven & Sons", "Hoof It"], "sells": ["boots", "boots", "polish", "shoes"], "sign": "hoof"},
	"hay": {"names": ["The Last Straw", "Hay Fever", "Bale Out", "Oats & Hoes"], "sells": ["bale", "bale", "nosebag", "apples"], "sign": "bale"},
	"weed": {"names": ["The High Goat", "Baa-ked Goods", "Best Buds", "The Grass Is Greener", "Honey, I'm High"], "sells": ["weed_jar", "weed_jar", "weed_jar", "blunts", "weed_plant", "water_pipe", "baked", "honey_jar"], "sign": "weed"},
	"general": {"names": ["Odds & Sods", "This & That", "Everything Must Go", "Junk, But Nice"], "sells": ["honey_jar", "bottle", "bell", "magazines", "steamer", "polish", "bale", "scarf"], "sign": "hoof"},
}
const COVERS := ["red_paint", "blue_paint", "pink_paint", "gold", "green_glass", "cream"]


static func pick_name(trade: String, r: RandomNumberGenerator) -> String:
	var names: Array = TRADES.get(trade, TRADES.general).names
	return names[r.randi() % names.size()]


## Something this trade sells, standing at [at]. About 0.25 m of shelf each.
static func put(s, trade: String, at: Vector3, r) -> void:
	var sells: Array = TRADES.get(trade, TRADES.general).sells + (["lucky_cat"] if r.randf() < 0.25 else [])
	var here = load("res://scripts/buildings/goods.gd")
	s.loosen("clay"); Callable(here, "_" + sells[r.randi() % sells.size()]).call(s, at, r); s.fixed()


## Three shelves of it, against a wall [size] wide and high, facing +Z from the origin.
static func shelves(s, trade: String, size: Vector2, r) -> void:
	for k in 3:
		var y := size.y * (0.30 + 0.25 * k)
		s.box(Vector3(size.x, 0.04, 0.30), Vector3(0, y, 0.15), "door")
		if s.low:
			s.box(Vector3(size.x * 0.9, 0.2, 0.12), Vector3(0, y + 0.13, 0.15), ["honey", "cream", "green_glass"][k])
			continue
		var x := -size.x * 0.5 + 0.16
		while x < size.x * 0.5 - 0.1:
			if r.randf() < 0.88:
				put(s, trade, Vector3(x, y + 0.02, 0.15 + r.randf_range(-0.03, 0.03)), r)
			x += r.randf_range(0.24, 0.32)
	for side in [-1.0, 1.0]:
		s.stand(Vector3(0.06, size.y * 0.98, 0.32), Vector3(side * size.x * 0.5, 0, 0.15), "wood")


static func _lathe(s, at: Vector3, big: float, outline: Array, finish: String, sides := 9) -> void:
	var o := PackedVector2Array()
	for q in outline:
		o.append(Vector2(q[0], q[1]) * big)
	s.turned(o, at, finish, sides)


static func _honey_jar(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.85, 1.25)
	_lathe(s, at, b, [[0.075, 0], [0.092, 0.02], [0.092, 0.14], [0.066, 0.17]], "honey_lit")
	_lathe(s, at + Vector3(0, 0.165 * b, 0), b, [[0.074, 0], [0.078, 0.035], [0, 0.045]], "gold" if r.randf() < 0.5 else "red_paint")
	s.box(Vector3(0.10, 0.07, 0.012) * b, at + Vector3(0, 0.08, 0.090) * b, "cream")


static func _honey_crock(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.9, 1.2)
	_lathe(s, at, b, [[0.08, 0], [0.125, 0.07], [0.12, 0.15], [0.08, 0.2], [0.095, 0.215]], "jar", 10)
	_lathe(s, at + Vector3(0, 0.20 * b, 0), b, [[0.10, -0.03], [0.085, 0.02], [0.04, 0.045], [0, 0.05]], "honey_lit")                       # (brimming)
	for k in 2:
		var a: float = r.randf_range(-1.0, 1.0)
		s.tube(PackedVector3Array([at + Vector3(sin(a) * 0.09, 0.2, cos(a) * 0.09) * b, at + Vector3(sin(a) * 0.125, 0.14, cos(a) * 0.125) * b, at + Vector3(sin(a) * 0.128, 0.09, cos(a) * 0.128) * b]), PackedFloat32Array([0.016, 0.014, 0.018]), "honey_lit", 5)


static func _comb(s, at: Vector3, r) -> void:
	s.box(Vector3(0.24, 0.02, 0.17), at + Vector3(0, 0.01, 0), "wood")
	for k in 5:
		_lathe(s, at + Vector3((k % 3 - 1) * 0.066 + (0.033 if k > 2 else 0.0), 0.02, -0.03 + 0.06 * (k / 3)), 1.0, [[0.036, 0], [0.036, 0.06], [0.02, 0.05]], "honey_lit", 6)


static func _bottle(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.85, 1.2); var glass: String = ["green_glass", "brown_glass", "blue_paint", "honey"][r.randi() % 4]
	_lathe(s, at, b, [[0.048, 0], [0.052, 0.02], [0.052, 0.16], [0.02, 0.215], [0.02, 0.28]] if r.randf() < 0.6 else [[0.05, 0], [0.066, 0.03], [0.062, 0.10], [0.022, 0.15], [0.022, 0.26]], glass, 8)
	_lathe(s, at + Vector3(0, 0.265 * b, 0), b, [[0.023, 0], [0.023, 0.03], [0, 0.03]], "red_paint" if r.randf() < 0.5 else "gold", 6)
	s.box(Vector3(0.07, 0.06, 0.012) * b, at + Vector3(0, 0.085, 0.050) * b, "cream")


static func _jug(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.9, 1.3)
	_lathe(s, at, b, [[0.07, 0], [0.11, 0.05], [0.115, 0.12], [0.05, 0.19], [0.045, 0.22], [0.06, 0.24]], "jar" if r.randf() < 0.6 else "blue_paint", 10)
	_lathe(s, at + Vector3(0, 0.215 * b, 0), b, [[0.065, 0], [0.06, 0.04], [0, 0.055]], "red_paint", 8)
	s.box(Vector3(0.085, 0.085, 0.012) * b, at + Vector3(0, 0.10, 0.112) * b, "red_paint", Basis(Vector3.BACK, PI * 0.25))                    # (the diamond on a wine jar)


## Two big loops, one each side, to get your hooves through.
static func _mug(s, at: Vector3, _r) -> void:
	_lathe(s, at, 1.0, [[0.065, 0], [0.068, 0.13]], "door", 9)
	_lathe(s, at + Vector3(0, 0.12, 0), 1.0, [[0.070, 0], [0.076, 0.025], [0.045, 0.05], [0, 0.055]], "cream", 9)
	for k in [-1.0, 1.0]:
		s.tube(PackedVector3Array([at + Vector3(k * 0.065, 0.115, 0), at + Vector3(k * 0.125, 0.10, 0), at + Vector3(k * 0.125, 0.035, 0), at + Vector3(k * 0.065, 0.02, 0)]), 0.013, "door", 5)


## Wide, low, and heavy enough not to chase round the floor.
static func _trough_bowl(s, at: Vector3, r) -> void:
	_lathe(s, at, 1.0, [[0.10, 0], [0.12, 0.012], [0.10, 0.065], [0.088, 0.065], [0.08, 0.04]], ["blue_paint", "red_paint", "cream"][r.randi() % 3], 12)
	_lathe(s, at + Vector3(0, 0.045, 0), 1.0, [[0.088, 0], [0, 0.004]], "honey" if r.randf() < 0.6 else "leaf", 10)


## Noodles. You put your face in.
static func _bowl(s, at: Vector3, r) -> void:
	_lathe(s, at, 1.0, [[0.07, 0], [0.075, 0.015], [0.125, 0.075], [0.13, 0.09]], "blue_paint" if r.randf() < 0.5 else "red_paint", 12)
	_lathe(s, at + Vector3(0, 0.07, 0), 1.0, [[0.12, 0], [0.07, 0.03], [0, 0.04]], "cream", 9)
	for k in 5:
		var a: float = r.randf() * TAU; var b := a + 1.6
		s.tube(PackedVector3Array([at + Vector3(cos(a) * 0.09, 0.09, sin(a) * 0.09), at + Vector3(cos(a + 0.8) * 0.05, 0.125, sin(a + 0.8) * 0.05), at + Vector3(cos(b) * 0.10, 0.092, sin(b) * 0.10)]), 0.010, "cream", 4)
	s.leaf(at + Vector3(0.0, 0.115, 0.02), at + Vector3(0.06, 0.13, 0.05), 0.04, "leaf")


## An umbrella you wear: ear holes, and a strap for under the chin.
static func umbrella_hat(s, at: Vector3, r, b := 1.0, which := 0) -> void:
	var c: String = ["red_paint", "honey", "blue_paint", "pink_paint", "leaf2"][(which * 2 + r.randi() % 2) % 5]; var n := 8 if s.low else 16
	_lathe(s, at, b, [[0.34, 0.0], [0.24, 0.085], [0.10, 0.145], [0.0, 0.16]], c, n); _lathe(s, at, b, [[0.0, 0.15], [0.10, 0.135], [0.24, 0.075], [0.34, -0.008]], c, n)
	if s.low:
		return
	_lathe(s, at, b, [[0.265, 0.07], [0.235, 0.092]], "cream", n); _lathe(s, at, b, [[0.03, 0.15], [0.02, 0.20], [0.0, 0.21]], "gold", 7)
	for k in 8:
		var a := TAU * k / 8.0; s.beam(at + Vector3(sin(a) * 0.335, -0.004, cos(a) * 0.335) * b, at + Vector3(0, 0.135, 0) * b, 0.009, 0.009, "bamboo")
	for k in [-1.0, 1.0]:
		_lathe(s, at + Vector3(k * 0.14, 0.108, 0.02) * b, b, [[0.055, 0], [0.050, 0.030], [0.036, 0.034]], "dark", 9)
	var strap := PackedVector3Array()
	for k in 9:
		var a := PI * k / 8.0; strap.append(at + Vector3(cos(a) * 0.13, 0.05 - sin(a) * 0.24, 0) * b)
	s.tube(strap, 0.009, "red_paint" if c != "red_paint" else "gold", 4)


static func _hat_up(s, at: Vector3, r) -> void:
	s.post(at, 0.16, 0.012, "wood", 5)
	umbrella_hat(s, at + Vector3(0, 0.13, 0), r, 0.42, r.randi() % 5)


## Knitted, for cold horns. A pair on a stand.
static func _horn_cosies(s, at: Vector3, r) -> void:
	var c: String = COVERS[r.randi() % COVERS.size()]
	s.box(Vector3(0.20, 0.02, 0.10), at + Vector3(0, 0.01, 0), "wood")
	for k in [-1.0, 1.0]:
		var pts := PackedVector3Array(); var w := PackedFloat32Array()
		for j in 6: var t := j / 5.0; pts.append(at + Vector3(k * (0.05 + 0.055 * sin(t * 2.6)), 0.02 + t * 0.19, -0.03 * t)); w.append(lerpf(0.034, 0.014, t))
		s.tube(pts, w, c, 7); s.turned(PackedVector2Array([Vector2(0, -0.022), Vector2(0.022, 0), Vector2(0, 0.022)]), pts[5], "cream", 6)
		s.tube(PackedVector3Array([pts[1], pts[2]]), PackedFloat32Array([0.034, 0.031]), "cream", 7)


static func _bell(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.8, 1.2)
	_lathe(s, at + Vector3(0, 0.02, 0), b, [[0.075, 0], [0.066, 0.03], [0.05, 0.11], [0.02, 0.135], [0, 0.135]], "gold" if r.randf() < 0.6 else "bronze", 10)
	var loop := PackedVector3Array()
	for k in 9: var a := PI * k / 8.0; loop.append(at + Vector3(cos(a) * 0.10, 0.12 + sin(a) * 0.12, 0) * b)
	s.tube(loop, 0.014, "red_paint", 5)


static func _scarf(s, at: Vector3, r) -> void:
	var c: String = COVERS[r.randi() % COVERS.size()]
	for k in 4: s.box(Vector3(0.21 - k * 0.012, 0.034, 0.17), at + Vector3(0, 0.018 + k * 0.035, 0), c if k % 2 else "cream", Basis(Vector3.UP, r.randf_range(-0.08, 0.08)))


## Boots, four to a set.
static func _boots(s, at: Vector3, r) -> void:
	var c: String = ["red_paint", "blue_paint", "honey", "pink_paint", "green_glass"][r.randi() % 5]
	for k in 4:
		var q := at + Vector3((k % 2 - 0.5) * 0.115, 0, (k / 2 - 0.5) * 0.12)
		_lathe(s, q, 1.0, [[0.050, 0], [0.050, 0.022]], "dark", 8); _lathe(s, q, 1.0, [[0.047, 0.02], [0.050, 0.05], [0.036, 0.085], [0.038, 0.16], [0.030, 0.16], [0.026, 0.12]], c, 8); _lathe(s, q, 1.0, [[0.040, 0.14], [0.044, 0.155], [0.040, 0.17]], "cream", 8)


static func _shoes(s, at: Vector3, r) -> void:
	s.stand(Vector3(0.22, 0.24, 0.02), at, "door")
	for k in 2:
		var loop := PackedVector3Array()
		for j in 9: var a := -0.7 + (PI + 1.4) * j / 8.0; loop.append(at + Vector3((k - 0.5) * 0.11 + cos(a) * 0.036, 0.13 - sin(a) * 0.048, 0.02))
		s.tube(loop, 0.010, "bronze" if k else "gold", 5)


static func _polish(s, at: Vector3, r) -> void:
	for k in 1 + r.randi() % 3:
		_lathe(s, at + Vector3(0, k * 0.05, 0), 1.0, [[0.068, 0], [0.068, 0.028], [0.072, 0.028], [0.072, 0.046], [0, 0.048]], ["red_paint", "dark", "blue_paint"][k], 11)


static func _bale(s, at: Vector3, r) -> void:
	s.box(Vector3(0.24, 0.13, 0.15), at + Vector3(0, 0.065, 0), "straw"); s.box(Vector3(0.02, 0.136, 0.156), at + Vector3(-0.06, 0.066, 0), "red_paint"); s.box(Vector3(0.02, 0.136, 0.156), at + Vector3(0.06, 0.066, 0), "red_paint")
	for k in 14:
		var q := at + Vector3(r.randf_range(-0.12, 0.12), r.randf_range(0.02, 0.14), 0.07); s.leaf(q, q + Vector3(r.randf_range(-0.05, 0.05), r.randf_range(-0.02, 0.05), 0.04), 0.008, "straw")


## Honey weed: fat buds, rolled in honey, in a jar with a hoof-sized stopper.
static func _weed_jar(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.9, 1.3)
	for k in (1 if s.low else 7):
		var a := TAU * k / 6.0; var q := at + Vector3(cos(a) * 0.045 if k < 6 else 0.0, 0.025 + 0.055 * (k % 2) + (0.055 if k == 6 else 0.0), sin(a) * 0.045 if k < 6 else 0.0) * b
		_lathe(s, q, b, [[0, -0.02], [0.034, 0.0], [0.038, 0.03], [0.018, 0.065], [0, 0.075]], "bud" if k % 3 else "leaf2", 6)
	_lathe(s, at, b, [[0.082, 0], [0.086, 0.012], [0.082, 0.02]], "smoke", 10)
	for k in (0 if s.low else 4):                                     # (the glass, just its edges)
		var a := TAU * k / 4.0 + 0.4; s.beam(at + Vector3(cos(a) * 0.084, 0.0, sin(a) * 0.084) * b, at + Vector3(cos(a) * 0.084, 0.17, sin(a) * 0.084) * b, 0.012, 0.006, "smoke")
	_lathe(s, at + Vector3(0, 0.165 * b, 0), b, [[0.086, 0], [0.088, 0.02], [0.05, 0.03], [0.055, 0.065], [0, 0.07]], "bark", 10)
	s.tube(PackedVector3Array([at + Vector3(0.05, 0.17, 0.075) * b, at + Vector3(0.055, 0.10, 0.09) * b, at + Vector3(0.055, 0.04, 0.09) * b]), PackedFloat32Array([0.013, 0.012, 0.018]), "honey_lit", 5)
	s.box(Vector3(0.06, 0.05, 0.01) * b, at + Vector3(-0.02, 0.09, 0.087) * b, "cream")


static func _blunts(s, at: Vector3, r) -> void:
	_lathe(s, at, 1.0, [[0.055, 0], [0.062, 0.09], [0.05, 0.09], [0.045, 0.02]], "red_paint", 9)
	for k in 6:
		var a := TAU * k / 6.0; var foot := at + Vector3(cos(a) * 0.025, 0.02, sin(a) * 0.025); var tip: Vector3 = foot + Vector3(cos(a) * 0.05, r.randf_range(0.17, 0.21), sin(a) * 0.05)
		s.tube(PackedVector3Array([foot, foot.lerp(tip, 0.7), tip]), PackedFloat32Array([0.011, 0.016, 0.013]), "honey", 6); s.box(Vector3.ONE * 0.016, tip, "bud")


static func _weed_plant(s, at: Vector3, r) -> void:
	_lathe(s, at, 1.0, [[0.05, 0], [0.075, 0.09], [0.08, 0.09], [0.08, 0.11], [0, 0.10]], "jar", 9)
	for j in (1 if s.low else 4):
		var y := 0.15 + j * 0.055; var a0: float = r.randf() * TAU; s.tube(PackedVector3Array([at + Vector3(0, 0.1, 0), at + Vector3(0, y, 0)]), 0.007, "leaf", 4)
		for h in 2:
			var c := a0 + h * PI; var hub := at + Vector3(cos(c) * 0.05, y, sin(c) * 0.05)
			for k in 5:
				var b := c + (k - 2) * 0.55; s.leaf(hub, hub + Vector3(cos(b), 0.12, sin(b)) * [0.05, 0.08, 0.10, 0.08, 0.05][k], 0.018, "leaf" if j % 2 else "leaf2")
	_lathe(s, at + Vector3(0, 0.30, 0), 1.0, [[0, -0.02], [0.028, 0.01], [0.02, 0.06], [0, 0.09]], "bud", 7)


## A water pipe with a mouthpiece wide enough for a muzzle.
static func _water_pipe(s, at: Vector3, r) -> void:
	var c: String = ["blue_paint", "green_glass", "pink_paint"][r.randi() % 3]
	_lathe(s, at, 1.0, [[0.07, 0], [0.085, 0.04], [0.06, 0.09], [0.032, 0.12], [0.032, 0.25], [0.055, 0.29], [0.045, 0.29], [0.026, 0.25]], c, 11)
	s.tube(PackedVector3Array([at + Vector3(0.05, 0.05, 0.03), at + Vector3(0.12, 0.14, 0.05)]), 0.011, "bronze", 5); _lathe(s, at + Vector3(0.12, 0.13, 0.05), 1.0, [[0.012, 0], [0.034, 0.035], [0.026, 0.035], [0, 0.02]], "gold", 8)
	_lathe(s, at + Vector3(0.12, 0.155, 0.05), 1.0, [[0.022, 0], [0.012, 0.015], [0, 0.018]], "bud", 6)


## Baaaked. One's plenty.
static func _baked(s, at: Vector3, r) -> void:
	_lathe(s, at, 1.0, [[0.04, 0], [0.12, 0.02], [0.125, 0.035], [0, 0.03]], "cream", 12)
	for k in 5:
		var a := TAU * k / 4.0; var q := at + (Vector3(cos(a) * 0.058, 0.03, sin(a) * 0.058) if k < 4 else Vector3(0, 0.055, 0))
		_lathe(s, q, 1.0, [[0.042, 0], [0.045, 0.012], [0.03, 0.024], [0, 0.026]], "jar", 9)
		for j in 3: s.box(Vector3.ONE * 0.012, q + Vector3(r.randf_range(-0.022, 0.022), 0.025, r.randf_range(-0.022, 0.022)), "bud" if j else "honey_lit")


## You wear it, and you eat out of it, and nobody talks to you until you've finished.
static func _nosebag(s, at: Vector3, _r) -> void:
	_lathe(s, at, 1.0, [[0.06, 0], [0.095, 0.05], [0.10, 0.15], [0.09, 0.17], [0.08, 0.15]], "bamboo", 10); _lathe(s, at + Vector3(0, 0.145, 0), 1.0, [[0.088, 0], [0.04, 0.03], [0, 0.035]], "straw", 8)
	var loop := PackedVector3Array()
	for k in 9: var a := PI * k / 8.0; loop.append(at + Vector3(cos(a) * 0.092, 0.16 + sin(a) * 0.13, 0))
	s.tube(loop, 0.009, "red_paint", 4)


static func _apples(s, at: Vector3, r) -> void:
	_lathe(s, at, 1.0, [[0.08, 0], [0.115, 0.08], [0.105, 0.08], [0.09, 0.04]], "bamboo", 11)
	for k in 6:
		var a := TAU * k / 5.0; var out := 0.055 if k < 5 else 0.0
		_lathe(s, at + Vector3(cos(a) * out, 0.05 + (0.045 if k == 5 else 0.0), sin(a) * out), 1.0, [[0, 0], [0.034, 0.018], [0.036, 0.04], [0.018, 0.062], [0, 0.056]], "red_paint" if k % 3 else "leaf2", 7)


static func _tin(s, at: Vector3, r) -> void:
	var c: String = COVERS[r.randi() % COVERS.size()]; var tall: float = r.randf_range(0.13, 0.22)
	_lathe(s, at, 1.0, [[0.065, 0], [0.065, tall], [0.068, tall], [0.068, tall + 0.03], [0.02, tall + 0.045], [0, tall + 0.045]], c, 10)
	s.box(Vector3(0.075, 0.055, 0.012), at + Vector3(0, tall * 0.5, 0.062), "cream")


static func _teapot(s, at: Vector3, r) -> void:
	var c: String = ["blue_paint", "cream", "jar", "green_glass"][r.randi() % 4]
	_lathe(s, at, 1.0, [[0.06, 0], [0.10, 0.04], [0.10, 0.09], [0.05, 0.135], [0.02, 0.145], [0.024, 0.165], [0, 0.175]], c, 11)
	s.tube(PackedVector3Array([at + Vector3(0.09, 0.05, 0), at + Vector3(0.14, 0.08, 0), at + Vector3(0.165, 0.135, 0)]), PackedFloat32Array([0.022, 0.016, 0.011]), c, 6)
	s.tube(PackedVector3Array([at + Vector3(-0.06, 0.12, 0), at + Vector3(-0.05, 0.21, 0), at + Vector3(0.05, 0.21, 0), at + Vector3(0.06, 0.12, 0)]), 0.009, "wood", 5)


static func _steamer(s, at: Vector3, r) -> void:
	for k in 1 + r.randi() % 3:
		_lathe(s, at + Vector3(0, k * 0.075, 0), 1.0, [[0.115, 0], [0.115, 0.066], [0.105, 0.066], [0.105, 0.03], [0, 0.03]] if k < 9 else [], "bamboo", 12)
	_lathe(s, at + Vector3(0, 0.075, 0), 1.0, [[0.04, -0.03], [0.05, 0.0], [0.0, 0.03]], "cream", 8)


## The lucky cat, waving the money in.
static func _lucky_cat(s, at: Vector3, r) -> void:
	var c := "gold" if r.randf() < 0.5 else "cream"
	_lathe(s, at, 1.0, [[0.07, 0], [0.085, 0.04], [0.06, 0.12], [0.0, 0.15]], c, 10)
	_lathe(s, at + Vector3(0, 0.12, 0.005), 1.0, [[0.0, 0], [0.055, 0.02], [0.065, 0.05], [0.045, 0.09], [0, 0.105]], c, 10)
	for k in [-1.0, 1.0]:
		s.tri(at + Vector3(k * 0.055, 0.19, 0), at + Vector3(k * 0.015, 0.215, 0), at + Vector3(k * 0.048, 0.255, 0), c); s.tri(at + Vector3(k * 0.015, 0.215, 0), at + Vector3(k * 0.055, 0.19, 0), at + Vector3(k * 0.048, 0.255, 0), c)
		s.box(Vector3(0.012, 0.012, 0.006), at + Vector3(k * 0.024, 0.178, 0.066), "dark")
	s.tube(PackedVector3Array([at + Vector3(0.06, 0.09, 0.02), at + Vector3(0.095, 0.15, 0.03), at + Vector3(0.09, 0.225, 0.035)]), PackedFloat32Array([0.02, 0.019, 0.026]), c, 6)
	_lathe(s, at + Vector3(0, 0.112, 0.003), 1.0, [[0.062, 0], [0.064, 0.016]], "red_paint", 10); s.box(Vector3(0.05, 0.062, 0.014), at + Vector3(-0.015, 0.055, 0.082), "honey")


## A stack of them, squared up by somebody who doesn't care.
static func _magazines(s, at: Vector3, r) -> void:
	for k in 3 + r.randi() % 5:
		s.box(Vector3(0.19, 0.016, 0.25), at + Vector3(0, 0.008 + k * 0.017, 0), COVERS[r.randi() % COVERS.size()], Basis(Vector3.UP, r.randf_range(-0.25, 0.25)))
	s.another()


## One stood up to catch your eye: a loud cover, a title, and somebody on the front with very little on.
static func _magazine_up(s, at: Vector3, r) -> void:
	var was: Transform3D = s.at
	s.at = was * Transform3D(Basis(Vector3.RIGHT, -0.22), at)
	var c: int = r.randi() % COVERS.size()
	s.stand(Vector3(0.20, 0.27, 0.012), Vector3.ZERO, COVERS[c])
	s.box(Vector3(0.17, 0.045, 0.018), Vector3(0, 0.235, 0), COVERS[(c + 2) % COVERS.size()])
	if not s.low:
		_lathe(s, Vector3(0, 0.05, 0.005), 1.0, [[0.045, 0], [0.03, 0.05], [0.042, 0.085], [0.0, 0.10]], "fur", 8)            # (a goat, reclining. It's that sort of magazine.)
		_lathe(s, Vector3(0.012, 0.145, 0.005), 1.0, [[0.0, 0], [0.03, 0.02], [0.028, 0.045], [0, 0.06]], "fur", 8)
		for k in [-1.0, 1.0]:
			s.beam(Vector3(0.012 + k * 0.012, 0.19, 0.01), Vector3(0.012 + k * 0.03, 0.222, 0.005), 0.007, 0.007, "cream")
	s.at = was


## The picture on a sign, about [big] across, facing +Z at the origin.
static func picture(s, what: String, big: float) -> void:
	var flat := func(points: Array, finish: String, z: float):             # a cut-out shape, fanned from its middle
		var mid := Vector2.ZERO
		for q in points: mid += Vector2(q[0], q[1]) / points.size()
		for i in points.size():
			var a: Array = points[i]; var b: Array = points[(i + 1) % points.size()]
			s.tri(Vector3(mid.x * big, mid.y * big, z), Vector3(a[0] * big, a[1] * big, z), Vector3(b[0] * big, b[1] * big, z), finish)
	match what:
		"jar":
			flat.call([[-0.30, -0.42], [0.30, -0.42], [0.38, -0.30], [0.38, 0.14], [0.24, 0.27], [-0.24, 0.27], [-0.38, 0.14], [-0.38, -0.30]], "honey_lit", 0.004)
			flat.call([[-0.27, 0.27], [0.27, 0.27], [0.27, 0.42], [-0.27, 0.42]], "red_paint", 0.006)
			flat.call([[-0.22, -0.22], [0.22, -0.22], [0.22, 0.05], [-0.22, 0.05]], "cream", 0.008)
		"mug":
			flat.call([[-0.28, -0.42], [0.18, -0.42], [0.22, 0.20], [-0.32, 0.20]], "honey_lit", 0.004)
			flat.call([[-0.36, 0.16], [0.26, 0.16], [0.30, 0.32], [0.10, 0.42], [-0.10, 0.36], [-0.30, 0.42], [-0.40, 0.28]], "cream", 0.008)
			for q in [[0.20, 0.08, 0.40, 0.06], [0.36, 0.06, 0.36, -0.24], [0.18, -0.22, 0.40, -0.22], [-0.28, 0.08, -0.46, 0.06], [-0.44, 0.06, -0.44, -0.24], [-0.26, -0.22, -0.46, -0.22]]:
				s.beam(Vector3(q[0] * big, q[1] * big, 0.01), Vector3(q[2] * big, q[3] * big, 0.01), 0.02, 0.07 * big, "honey")
		"brolly":
			flat.call([[-0.44, -0.02], [-0.34, 0.20], [-0.12, 0.34], [0.12, 0.34], [0.34, 0.20], [0.44, -0.02]], "red_paint", 0.004)
			flat.call([[-0.05, 0.34], [0.05, 0.34], [0.0, 0.44]], "gold", 0.006)
			for k in [-1.0, 1.0]:
				flat.call([[k * 0.20 - 0.07, 0.10], [k * 0.20 + 0.07, 0.10], [k * 0.26, 0.40]], "fur", 0.009)                    # (ears)
				s.beam(Vector3(k * 0.24 * big, -0.02 * big, 0.01), Vector3(0, -0.40 * big, 0.01), 0.012, 0.035 * big, "cream")
		"hoof":
			flat.call([[-0.30, -0.36], [-0.03, -0.36], [-0.03, 0.10], [-0.16, 0.26], [-0.27, 0.06]], "bronze", 0.004)
			flat.call([[0.03, -0.36], [0.30, -0.36], [0.27, 0.06], [0.16, 0.26], [0.03, 0.10]], "bronze", 0.004)
			flat.call([[-0.24, 0.16], [0.24, 0.16], [0.18, 0.42], [-0.18, 0.42]], "fur", 0.007)
		"bale":
			flat.call([[-0.42, -0.28], [0.42, -0.28], [0.42, 0.22], [-0.42, 0.22]], "straw", 0.004)
			for k in [-0.2, 0.2]:
				s.box(Vector3(0.05 * big, 0.52 * big, 0.012), Vector3(k * big, -0.03 * big, 0.008), "red_paint")
			for k in 7:
				s.beam(Vector3((k - 3) * 0.12 * big, 0.2 * big, 0.006), Vector3(((k - 3) * 0.14 + 0.05) * big, 0.38 * big, 0.006), 0.012, 0.022 * big, "straw")
		"weed":
			for k in 7:                                                # the leaf, dripping
				var a := (k - 3) * 0.62; var long: float = [0.24, 0.36, 0.46, 0.54, 0.46, 0.36, 0.24][k]; var out := Vector2(sin(a), cos(a)); var over := Vector2(out.y, -out.x) * long * 0.17; var root := Vector2(0, -0.10)
				var a1 := root + out * long * 0.45 + over; var tip := root + out * long; var a2 := root + out * long * 0.45 - over
				flat.call([[root.x, root.y], [a1.x, a1.y], [tip.x, tip.y], [a2.x, a2.y]], "leaf2" if k % 2 else "bud", 0.004 + 0.0015 * (k % 2))
			s.beam(Vector3(0, -0.10 * big, 0.008), Vector3(0.03 * big, -0.44 * big, 0.008), 0.012, 0.045 * big, "bud")
			for q in [[-0.20, 0.10, 0.20], [0.16, 0.16, 0.26], [0.02, 0.26, 0.16]]:
				s.tube(PackedVector3Array([Vector3(q[0] * big, q[1] * big, 0.014), Vector3(q[0] * big, (q[1] - q[2]) * big, 0.014)]), PackedFloat32Array([0.022 * big, 0.045 * big]), "honey_lit", 6)
		"page":
			flat.call([[-0.32, -0.42], [0.32, -0.42], [0.32, 0.42], [-0.32, 0.42]], "pink_paint", 0.004)
			flat.call([[-0.26, 0.20], [0.26, 0.20], [0.26, 0.36], [-0.26, 0.36]], "cream", 0.008)
			flat.call([[-0.12, -0.34], [0.14, -0.34], [0.09, -0.12], [0.16, 0.02], [0.02, 0.12], [-0.13, 0.02], [-0.07, -0.12]], "fur", 0.008)
			for k in [-1.0, 1.0]:
				s.beam(Vector3(k * 0.05 * big, 0.08 * big, 0.012), Vector3(k * 0.17 * big, 0.19 * big, 0.012), 0.012, 0.035 * big, "gold")
		"pot":
			flat.call([[-0.24, -0.36], [0.20, -0.36], [0.30, -0.12], [0.20, 0.12], [-0.24, 0.12], [-0.34, -0.12]], "blue_paint", 0.004)
			flat.call([[0.24, -0.16], [0.46, 0.12], [0.38, 0.16], [0.20, -0.02]], "blue_paint", 0.005)
			flat.call([[-0.16, 0.12], [0.12, 0.12], [0.02, 0.24], [-0.06, 0.24]], "gold", 0.006)
		_:
			flat.call([[-0.18, -0.38], [0.18, -0.38], [0.40, 0.02], [-0.40, 0.02]], "red_paint", 0.004)
			flat.call([[-0.36, 0.02], [0.36, 0.02], [0.24, 0.14], [0.04, 0.08], [-0.10, 0.17], [-0.28, 0.10]], "cream", 0.006)
			for k in 3:
				s.beam(Vector3((k - 1) * 0.16 * big, 0.20 * big, 0.012), Vector3(((k - 1) * 0.16 + 0.05) * big, 0.42 * big, 0.012), 0.012, 0.03 * big, "ice")
