extends RefCounted
## What the shops sell, what's painted on their signs, and what they call themselves. To add a trade, add it to TRADES:
## its names, the things it sells (each is a function below: _honey_jar, _bottle...) and the picture on its sign.

const FINE := preload("res://scripts/visual/how_fine.gd")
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
	"greens": {"names": ["Turnip For What", "Root Causes", "Lettuce In", "Leek Expected"], "sells": ["turnips", "turnips", "cabbage", "leeks", "gourd", "apples"], "sign": "hoof"},
	"cloth": {"names": ["Material Goats", "Sew What", "Loose Threads", "Bolt From The Blue"], "sells": ["cloth_bolt", "cloth_bolt", "cloth_bolt", "scarf", "horn_cosies"], "sign": "hoof"},
}
## What only one stall in the world sells: not for any shop that picks its own trade.
const RARE := {"bells": {"names": ["Ring Any?"], "sells": ["bell", "bell", "cow_bell", "bell", "cow_bell"], "sign": "hoof"}}
const COVERS := ["red_paint", "blue_paint", "pink_paint", "gold", "green_glass", "cream"]


static func pick_name(trade: String, r: RandomNumberGenerator) -> String:
	var names: Array = TRADES.get(trade, TRADES.general).names
	return names[r.randi() % names.size()]


## Something this trade sells, standing at [at]. About 0.25 m of shelf each.
static func put(s, trade: String, at: Vector3, r) -> void:
	var sells: Array = TRADES.get(trade, RARE.get(trade, TRADES.general)).sells + (["lucky_cat"] if r.randf() < 0.25 else [])
	var here = load("res://scripts/buildings/goods.gd")
	s.loosen("clay"); Callable(here, "_" + sells[r.randi() % sells.size()]).call(s, at, r); s.fixed()


## Three shelves of it, against a wall [size] wide and high, facing +Z from the origin: boards at the back, a lip on the front so that nothing
## walks off, a scalloped cloth along each edge, and the thing has a top on it.
static func shelves(s, trade: String, size: Vector2, r) -> void:
	var half := size.x * 0.5; var cloth: String = ["cloth", "cloth_green", "cloth_blue", "cream"][r.randi() % 4]
	if not s.low:
		var x := -half + 0.05
		while x < half - 0.06: var w: float = minf(r.randf_range(0.13, 0.20), half - 0.04 - x); s.box(Vector3(w - 0.008, size.y * 0.80, 0.022), Vector3(x + w * 0.5, size.y * 0.56, 0.014 + r.randf() * 0.004), ["under", "under", "wood"][r.randi() % 3]); x += w
	for k in 3:
		var y := size.y * (0.30 + 0.25 * k)
		s.box(Vector3(size.x - 0.05, 0.035, 0.30), Vector3(0, y, 0.165), "door")
		if s.low:
			s.box(Vector3(size.x * 0.9, 0.2, 0.12), Vector3(0, y + 0.13, 0.15), ["honey", "cream", "green_glass"][k])
			continue
		s.box(Vector3(size.x - 0.04, 0.055, 0.020), Vector3(0, y + 0.006, 0.322), "wood")
		for e in [-1.0, 1.0]: s.beam(Vector3(e * (half - 0.05), y - 0.14, 0.04), Vector3(e * (half - 0.05), y - 0.02, 0.28), 0.035, 0.035, "wood")
		var n := maxi(4, int(size.x / 0.13)) * 4; var rows := [PackedVector3Array(), PackedVector3Array()]
		for i in n + 1: var t := float(i) / n; rows[0].append(Vector3((t - 0.5) * (size.x - 0.05), y - 0.02, 0.334)); rows[1].append(Vector3((t - 0.5) * (size.x - 0.05), y - 0.055 - 0.040 * absf(sin(t * n / 4.0 * PI)), 0.338 + 0.004 * sin(t * 40.0)))
		s.sheet(rows, cloth, true)
		var x := -half + 0.17
		while x < half - 0.12:
			if r.randf() < 0.92: put(s, trade, Vector3(x, y + 0.018, 0.165 + r.randf_range(-0.03, 0.03)), r)
			x += r.randf_range(0.215, 0.28)
	for side in [-1.0, 1.0]:
		s.stand(Vector3(0.055, size.y * 0.98, 0.33), Vector3(side * (half - 0.01), 0, 0.165), "wood")
		if not s.low: s.turned(PackedVector2Array([Vector2(0.035, 0), Vector2(0.050, 0.03), Vector2(0.045, 0.07), Vector2(0, 0.095)]), Vector3(side * (half - 0.01), size.y * 0.98, 0.29), "gold", 9)
	if s.low: return
	s.box(Vector3(size.x + 0.08, 0.05, 0.36), Vector3(0, size.y * 0.98, 0.17), "wood")
	var sill := size.y * 0.07; var room: float = clampf((size.y * 0.23 - 0.06) / 0.36, 0.8, 1.35); s.box(Vector3(size.x - 0.05, 0.035, 0.30), Vector3(0, sill, 0.165), "door")                                   # what's too heavy to lift goes at the bottom
	for i in int(size.x / 0.42): var q := Vector3(-half + 0.26 + i * 0.42, sill + 0.018, 0.18); var turn: Transform3D = s.at; s.at = turn * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * room), q); s.loosen("clay"); _honey_crock(s, Vector3.ZERO, r) if (i + int(size.x * 10.0)) % 2 else _jug(s, Vector3.ZERO, r); s.fixed(); s.at = turn


static func _lathe(s, at: Vector3, big: float, outline: Array, finish: String, sides := 9) -> void:
	var o := PackedVector2Array()
	for q in outline:
		o.append(Vector2(q[0], q[1]) * big)
	s.turned(o, at, finish, maxi(6, FINE.cuts(sides)))


## Something in a glass: [outline] is the outside of it, metres; [what] is in it, up to [level]. A bead of light runs round the top of what's in it.
static func _glassful(s, at: Vector3, b: float, outline: Array, glass: String, what: String, level: float, sides := 13) -> void:
	if s.low: _lathe(s, at, b, outline, "honey_lit" if what == "syrup" else "green_glass" if glass == "glass_green" else "brown_glass", 6); return
	if level > 0.0:
		var in_ := []; var top := 0.0
		for i in outline.size():
			var q: Array = outline[i]; if q[1] > level: break
			in_.append([maxf(q[0] - 0.006, 0.001), maxf(q[1], 0.008)]); top = q[0] - 0.006
			if i + 1 < outline.size() and outline[i + 1][1] > level: var n: Array = outline[i + 1]; top = lerpf(q[0], n[0], (level - q[1]) / maxf(n[1] - q[1], 0.0001)) - 0.006
		in_.append([top, level + 0.003]); in_.append([top - 0.007, level - 0.001]); in_.append([0.0, level - 0.002]); _lathe(s, at, b, in_, what, sides - 2)
	_lathe(s, at, b, outline, glass, sides)


## A label, stuck on: it goes round with the glass. [mark]: what's painted on it.
static func _label(s, at: Vector3, rad: float, low: float, high: float, half: float, mark := "comb", paper := "label", ink := "red_paint") -> void:
	if s.low: return
	var on := func(a: float, y: float, off: float) -> Vector3: return at + Vector3(sin(a) * (rad + off), y, cos(a) * (rad + off))
	var patch := func(a0: float, a1: float, y0: float, y1: float, off: float, finish: String) -> void:
		var rows := [PackedVector3Array(), PackedVector3Array()]; var n := maxi(2, int((a1 - a0) / 0.22))
		for i in n + 1: var a := lerpf(a0, a1, float(i) / n); rows[0].append(on.call(a, y0, off)); rows[1].append(on.call(a, y1, off))
		s.sheet(rows, finish)
	patch.call(-half, half, low, high, 0.0012, paper); var tall := high - low
	for y in [0.05, 0.86]: patch.call(-half * 0.94, half * 0.94, low + tall * y, low + tall * (y + 0.07), 0.0020, ink)
	var mid := (low + high) * 0.5
	match mark:
		"comb":                                                                   # three cells of comb
			for c in [[-0.5, -0.28], [0.5, -0.28], [0.0, 0.58]]:
				var r_ := tall * 0.17; var pts := []; for i in 7: var a := TAU * i / 6.0; pts.append(on.call((c[0] * r_ * 1.85 + sin(a) * r_) / rad, mid + c[1] * r_ * 1.9 + cos(a) * r_, 0.0024))
				var hub: Vector3 = on.call(c[0] * r_ * 1.85 / rad, mid + c[1] * r_ * 1.9, 0.0024); s.sheet([PackedVector3Array(pts), PackedVector3Array([hub, hub, hub, hub, hub, hub, hub])], "honey", true)
		"leaf":
			for h in 5: var a := (h - 2) * 0.62; var from: Vector3 = on.call(0.0, mid - tall * 0.16, 0.0024); s.leaf(from, on.call(sin(a) * tall * 0.42 / rad, mid - tall * 0.16 + cos(a) * tall * 0.44, 0.0026), tall * 0.13, "leaf")
		"xxx":
			for k in 3: for t in [-0.7, 0.7]: s.box(Vector3(0.0035, tall * 0.42, 0.001), on.call((k - 1) * half * 0.55, mid, 0.0024), ink, Basis(Vector3.UP, (k - 1) * half * 0.55) * Basis(Vector3.BACK, t))
		_: patch.call(-half * 0.6, half * 0.6, mid - tall * 0.05, mid + tall * 0.05, 0.0020, "dark")


static func _drip(s, at: Vector3, a: float, rad: float, from: float, to: float, finish := "syrup") -> void:
	if s.low: return
	var o := Vector3(sin(a), 0, cos(a)); s.tube(PackedVector3Array([at + o * (rad - 0.012) + Vector3(0, from + 0.004, 0), at + o * (rad + 0.003) + Vector3(0, from - 0.006, 0), at + o * (rad + 0.003) + Vector3(0, lerpf(from, to, 0.7), 0), at + o * (rad + 0.004) + Vector3(0, to, 0)]), PackedFloat32Array([0.008, 0.007, 0.005, 0.0085]), finish, 6)


## What's keeping it shut: a cork, a cloth tied down with string, or a tin lid.
static func _stopper(s, at: Vector3, b: float, rad: float, r) -> void:
	match r.randi() % 3:
		0:
			_lathe(s, at, b, [[rad - 0.008, -0.022], [rad - 0.002, 0.004], [rad + 0.001, 0.022], [rad - 0.006, 0.027], [0, 0.028]], "cork", 12)
		1:
			var c: String = ["red_paint", "cloth_blue", "cloth", "cloth_green"][r.randi() % 4]; var rows := []; var n := 6 if s.low else 24
			for q in [[0.0, 0.016], [0.7, 0.014], [1.03, 0.004], [1.06, -0.008], [1.24, -0.022], [1.34, -0.034]]:
				var line := PackedVector3Array(); for i in n + 1: var a := TAU * i / n; var frill := 1.0 + (0.055 * sin(a * 8.0) if q[0] > 1.1 else 0.0); line.append(at + Vector3(sin(a) * rad * q[0] * frill, q[1] + (0.004 * sin(a * 4.0 + 1.0) if q[0] > 1.1 else 0.0), cos(a) * rad * q[0] * frill) * b)
				rows.append(line)
			s.sheet(rows, c, true); s.sheet([rows[-2], rows[-1]], c)
			if not s.low:
				s.tube(PackedVector3Array(range(13).map(func(i): return at + Vector3(sin(TAU * i / 12.0) * rad * 1.07, -0.009, cos(TAU * i / 12.0) * rad * 1.07) * b)), 0.0035 * b, "rope", 4); for k in [-1.0, 1.0]: s.tube(PackedVector3Array([at + Vector3(0, -0.009, rad * 1.09) * b, at + Vector3(k * 0.022, -0.004, rad * 1.22) * b, at + Vector3(k * 0.028, -0.036, rad * 1.30) * b]), 0.003 * b, "rope", 4)
		_:
			_lathe(s, at, b, [[rad + 0.005, -0.018], [rad + 0.007, -0.014], [rad + 0.007, 0.006], [rad + 0.002, 0.011], [0, 0.012]], "gold" if r.randf() < 0.6 else "bronze", 14)


## Honey in a jar: you can see how much there is, the air in it, and where somebody's dribbled.
static func _honey_jar(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.85, 1.25); var squat: bool = r.randf() < 0.35; var turn: float = r.randf_range(-0.5, 0.5); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, turn), at)
	var o := [[0.0, 0.002], [0.070, 0.0], [0.084, 0.008], [0.090, 0.026], [0.090, 0.122], [0.082, 0.144], [0.066, 0.156], [0.064, 0.170], [0.069, 0.175]] if not squat else [[0.0, 0.002], [0.074, 0.0], [0.098, 0.018], [0.108, 0.050], [0.100, 0.090], [0.074, 0.112], [0.068, 0.124], [0.073, 0.129]]
	var top: float = o[-1][1]; _glassful(s, Vector3.ZERO, b, o, "glassware", "syrup", top * r.randf_range(0.62, 0.86)); _stopper(s, Vector3(0, top * b, 0), b, 0.071, r)
	_label(s, Vector3.ZERO, (0.1085 if squat else 0.0905) * b, (0.034 if squat else 0.040) * b, (0.074 if squat else 0.104) * b, 0.62, ["comb", "comb", "lines"][r.randi() % 3], "label", ["red_paint", "honey", "dark"][r.randi() % 3])
	if r.randf() < 0.6: _drip(s, Vector3.ZERO, r.randf_range(0.8, 1.5) * (1.0 if r.randf() < 0.5 else -1.0), (0.074 if squat else 0.090) * b, top * b * 0.90, top * b * r.randf_range(0.25, 0.6))
	s.at = was


static func _honey_crock(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.9, 1.2)
	_lathe(s, at, b, [[0.0, 0.002], [0.078, 0], [0.086, 0.006], [0.110, 0.036], [0.124, 0.074], [0.125, 0.105], [0.115, 0.145], [0.095, 0.178], [0.084, 0.195], [0.086, 0.206], [0.097, 0.214]] if not s.low else [[0.08, 0], [0.125, 0.07], [0.12, 0.15], [0.08, 0.2], [0.095, 0.215]], "jar", 16)
	if not s.low: _lathe(s, at, b, [[0.1165, 0.140], [0.1185, 0.143], [0.1140, 0.150]], "gold", 16)
	_lathe(s, at + Vector3(0, 0.20 * b, 0), b, [[0.10, -0.03], [0.085, 0.02], [0.04, 0.045], [0, 0.05]], "syrup", 12)                       # (brimming)
	for k in 3:
		var a: float = k * 1.1 - 1.3 + r.randf_range(-0.3, 0.3); var o := Vector3(sin(a), 0, cos(a)); var far: float = r.randf_range(0.05, 0.13)
		if not s.low: s.tube(PackedVector3Array([at + (o * 0.074 + Vector3(0, 0.222, 0)) * b, at + (o * 0.092 + Vector3(0, 0.217, 0)) * b, at + (o * 0.099 + Vector3(0, 0.206, 0)) * b, at + (o * 0.097 + Vector3(0, 0.188, 0)) * b, at + (o * 0.111 + Vector3(0, 0.165, 0)) * b, at + (o * 0.123 + Vector3(0, 0.140, 0)) * b, at + (o * 0.128 + Vector3(0, lerpf(0.140, far, 0.7), 0)) * b, at + (o * (0.128 if far > 0.07 else 0.121) + Vector3(0, far, 0)) * b]), PackedFloat32Array([0.006, 0.010, 0.011, 0.009, 0.008, 0.008, 0.008, 0.012]), "syrup", 7)


static func _comb(s, at: Vector3, r) -> void:
	s.box(Vector3(0.24, 0.02, 0.17), at + Vector3(0, 0.01, 0), "wood")
	for k in 5:
		_lathe(s, at + Vector3((k % 3 - 1) * 0.066 + (0.033 if k > 2 else 0.0), 0.02, -0.03 + 0.06 * (k / 3)), 1.0, [[0.036, 0], [0.036, 0.06], [0.028, 0.06], [0.024, 0.045], [0, 0.043]], "syrup", 6)


## Real bottles, with a bit left in each.
static func _bottle(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.85, 1.2); var glass: String = ["glass_green", "glass_brown", "glass_blue", "glassware"][r.randi() % 4]; var tall: bool = r.randf() < 0.6; var turn: float = r.randf_range(-0.6, 0.6)
	var o := [[0.0, 0.004], [0.044, 0.0], [0.051, 0.008], [0.052, 0.150], [0.044, 0.178], [0.022, 0.206], [0.018, 0.220], [0.018, 0.268], [0.024, 0.270], [0.024, 0.282]] if tall else [[0.0, 0.004], [0.046, 0.0], [0.062, 0.020], [0.068, 0.052], [0.060, 0.092], [0.034, 0.126], [0.021, 0.150], [0.020, 0.240], [0.027, 0.243], [0.027, 0.256]]
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, turn), at); var top: float = o[-1][1]
	_glassful(s, Vector3.ZERO, b, o, glass, "syrup" if glass == "glassware" else ["brew", "wine"][r.randi() % 2], r.randf_range(0.09, 0.16) if tall else r.randf_range(0.06, 0.11), 12)
	if r.randf() < 0.5: _lathe(s, Vector3(0, top * b, 0), b, [[0.0255 if tall else 0.0285, -0.040], [0.0265 if tall else 0.0295, -0.004], [0.022, 0.006], [0, 0.008]], "red_paint", 9); for k in 3: _drip(s, Vector3.ZERO, k * 2.1 + turn, 0.021 * b, (top - 0.035) * b, (top - 0.055 - 0.012 * k) * b, "red_paint")      # (sealed with wax)
	else: _lathe(s, Vector3(0, top * b, 0), b, [[0.015, -0.012], [0.018, 0.014], [0, 0.018]], "cork", 8)
	_label(s, Vector3.ZERO, (0.0525 if tall else 0.0685) * b, (0.045 if tall else 0.032) * b, (0.120 if tall else 0.068) * b, 0.85, ["xxx", "lines", "comb"][r.randi() % 3], ["label", "label", "gold"][r.randi() % 3], ["red_paint", "dark", "blue_paint"][r.randi() % 3])
	s.at = was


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


## For somebody larger.
static func _cow_bell(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.8, 1.15); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, r.randf_range(-0.6, 0.6)).scaled(Vector3(1.0, 1.0, 0.68) * b), at); s.turned(PackedVector2Array([Vector2(0.098, 0.0), Vector2(0.106, 0.012), Vector2(0.068, 0.165), Vector2(0.046, 0.195), Vector2(0.0, 0.20)]), Vector3.ZERO, "bronze", 7 if s.low else 12)
	s.tube(PackedVector3Array([Vector3(-0.035, 0.19, 0), Vector3(-0.03, 0.235, 0), Vector3(0.03, 0.235, 0), Vector3(0.035, 0.19, 0)]), 0.009, "dark", 5); s.box(Vector3(0.15, 0.022, 0.15), Vector3(0, 0.06, 0), "red_paint" if r.randf() < 0.5 else "gold"); s.at = was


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
	var b: float = r.randf_range(0.9, 1.3); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, r.randf_range(-0.6, 0.6)), at)
	if s.low: _lathe(s, Vector3.ZERO, b, [[0.082, 0], [0.086, 0.15], [0.05, 0.19], [0, 0.20]], "leaf2", 6); s.at = was; return
	for k in 9:                                                       # fat ones, packed in any old how
		var a := TAU * k / 5.0 + 0.4 * (k / 5); var ring := 0.046 if k < 5 else 0.034 if k < 8 else 0.0; var q := Vector3(cos(a) * ring, 0.014 + (0.0 if k < 5 else 0.050 if k < 8 else 0.092), sin(a) * ring) * b
		_lathe(s, q, b, [[0, -0.008], [0.026, 0.006], [0.031, 0.028], [0.022, 0.050], [0, 0.066]], "bud" if k % 3 else "leaf2", 7)
		for h in 5:
			var c := h * 1.35 + k; var o := Vector3(cos(c), 0, sin(c)); var foot := q + (o * 0.024 + Vector3(0, 0.010 + 0.010 * h, 0)) * b; s.leaf(foot, foot + (o * 0.014 + Vector3(0, 0.024, 0)) * b, 0.013 * b, "leaf" if h % 2 else "leaf2")
		if k % 2: s.leaf(q + Vector3(0.01, 0.05, 0.02) * b, q + Vector3(0.024, 0.066, 0.034) * b, 0.004 * b, "honey")
	_glassful(s, Vector3.ZERO, b, [[0.0, 0.003], [0.072, 0.0], [0.086, 0.010], [0.089, 0.030], [0.089, 0.138], [0.080, 0.154], [0.076, 0.166], [0.081, 0.171]], "glassware", "syrup", 0.013)
	if r.randf() < 0.5: _lathe(s, Vector3(0, 0.171 * b, 0), b, [[0.072, -0.018], [0.080, 0.002], [0.085, 0.022], [0.076, 0.028], [0.018, 0.030], [0.016, 0.040], [0.028, 0.054], [0.018, 0.068], [0, 0.071]], "cork", 13)
	else:                                                             # a lid with a wire to snap it down
		_lathe(s, Vector3(0, 0.171 * b, 0), b, [[0.082, 0.003], [0.083, 0.010], [0.058, 0.024], [0, 0.029]], "glassware", 13); s.tube(PackedVector3Array(range(15).map(func(i): return Vector3(sin(TAU * i / 14.0) * 0.082, 0.1725, cos(TAU * i / 14.0) * 0.082) * b)), 0.0045 * b, "red_paint", 5)
		s.tube(PackedVector3Array([Vector3(-0.026, 0.150, 0.080) * b, Vector3(-0.026, 0.178, 0.092) * b, Vector3(0, 0.196, 0.070) * b, Vector3(0.026, 0.178, 0.092) * b, Vector3(0.026, 0.150, 0.080) * b]), 0.003 * b, "bronze", 5)
	_drip(s, Vector3.ZERO, r.randf_range(0.7, 5.5), 0.0895 * b, 0.150 * b, 0.045 * b); _label(s, Vector3.ZERO, 0.0895 * b, 0.045 * b, 0.110 * b, 0.55, "leaf", "label", "leaf_dark"); s.at = was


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


## Turnips, purple at the shoulder, with their tops on: three and one on top.
static func _turnips(s, at: Vector3, r) -> void:
	for k in 4:
		var a: float = TAU * k / 3.0 + r.randf() * 0.4; var q := at + (Vector3(cos(a) * 0.066, 0.0, sin(a) * 0.066) if k < 3 else Vector3(0, 0.082, 0)); var b: float = r.randf_range(0.85, 1.1)
		_lathe(s, q, b, [[0.0, 0.0], [0.030, 0.008], [0.056, 0.036], [0.060, 0.058]], "cream", 10); _lathe(s, q, b, [[0.060, 0.058], [0.050, 0.082], [0.022, 0.094], [0, 0.093]], "wine", 10)
		if not s.low: for j in 4: var c: float = TAU * j / 4.0 + r.randf(); s.leaf(q + Vector3(0, 0.088 * b, 0), q + Vector3(cos(c) * 0.075, 0.175 * b, sin(c) * 0.075), 0.040, "leaf2" if j % 2 else "leaf")


static func _cabbage(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.9, 1.15); s.egg(at + Vector3(0, 0.075 * b, 0), Vector3(0.082, 0.078, 0.082) * b, "leaf2", Basis.IDENTITY, 10, 7)
	if not s.low: for k in 8: var a: float = TAU * k / 8.0 + 0.3 * (k % 2); var out := Vector3(cos(a), 0, sin(a)); s.leaf(at + out * 0.05 + Vector3(0, 0.012, 0), at + out * (0.105 if k % 2 else 0.085) * b + Vector3(0, (0.10 if k % 2 else 0.145) * b, 0), 0.105, "leaf" if k % 2 else "leaf2")


static func _leeks(s, at: Vector3, r) -> void:
	for k in 5:
		var x: float = (k - 2) * 0.030; var up: float = 0.018 + 0.022 * (k % 2); var a := at + Vector3(x, up, -0.10); var b := at + Vector3(x * 1.1 + r.randf_range(-0.01, 0.01), up + 0.01, 0.05)
		s.tube(PackedVector3Array([a, b]), 0.016, "cream", 7); for j in 3: s.leaf(b, b + Vector3((j - 1) * 0.028, 0.012 + 0.012 * j, 0.13), 0.030, "leaf" if j else "leaf2")
	s.tube(PackedVector3Array([at + Vector3(-0.085, 0.02, -0.03), at + Vector3(0, 0.066, -0.03), at + Vector3(0.085, 0.02, -0.03)]), 0.007, "rope", 5)


static func _gourd(s, at: Vector3, r) -> void:
	var b: float = r.randf_range(0.8, 1.1); _lathe(s, at, b, [[0.0, 0], [0.060, 0.010], [0.086, 0.055], [0.066, 0.105], [0.036, 0.130], [0.044, 0.155], [0.046, 0.175], [0.022, 0.200], [0.010, 0.225], [0, 0.226]], ["leaf2", "gold", "bamboo"][r.randi() % 3], 12)


## Rolls of cloth, stood on end in a crock.
static func _cloth_bolt(s, at: Vector3, r) -> void:
	for k in 3:
		var a: float = TAU * k / 3.0 + 0.5; var foot := at + Vector3(cos(a), 0, sin(a)) * 0.052; var tall: float = r.randf_range(0.24, 0.36); var top := foot + Vector3(cos(a) * 0.035, tall, sin(a) * 0.035); var c: String = ["cloth", "cloth_blue", "cloth_green", "pink_paint", "cream", "knit_gold", "banner"][r.randi() % 7]
		s.tube(PackedVector3Array([foot, foot.lerp(top, 0.5), top]), PackedFloat32Array([0.044, 0.047, 0.045]), c, 9); s.turned(PackedVector2Array([Vector2(0.044, 0), Vector2(0.018, 0.004), Vector2(0, 0.004)]), top - Vector3(0, 0.002, 0), "cream", 9)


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
