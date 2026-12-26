extends RefCounted
## The city in the valley south of Lantern Town: what you see from the lookout at the end of Canal Street. A hill in terraces that wraps round
## you like the seats of a theatre, a town wall with its gate, streets, stairs, pagodas, and pinnacles of rock on both sides. Nobody walks there
## (the world ends at z 110), so it's all made lean: a few hundred triangles to a house, the same finishes as the towns (building.gdshader),
## no bodies, no lamps.
##
## It's worked out beforehand: assets/land/valley_city.res. After changing anything in here:
##   godot --headless --path . --script res://tools/land/bake_city.gd        then tests/valley_city_qa.gd
## A new kind of house is a line in HOMES. Where they stand is worked out in homes(): rows along the terraces, wherever there's room.

const FILE := "res://assets/land/valley_city.res"
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const BOX := Rect2(-150, 102, 300, 210)
const MID := 7.0                                  # the gate, the stairs and the great pagoda are in line here
const WIDE := 84.0                                # and this far out to either side there are houses
const FOOT := -23.5
const BANDS := [[128.0, -18.0, 11.0], [155.0, -11.0, 14.0], [182.0, -3.0, 17.0], [209.0, 6.0, 20.0], [236.0, 15.5, 23.0], [262.0, 25.5, 25.0]]      # each terrace: where its front is in the middle, how high, how far it comes forward at the sides
const TOWERS := [[7.0, 283.0, 1.75, 7], [-46.0, 193.0, 1.30, 5], [56.0, 217.0, 1.25, 5], [-33.0, 246.0, 1.05, 4], [44.0, 162.0, 1.05, 3], [-61.0, 139.0, 0.95, 3]]      # x, z, how big, storeys
const LOOK := {"style": "house", "place": "snowfield", "snow": 0.3, "age": 0.6, "seed": 4}
## wide, deep, storeys, roof, tiles, walls, how often; and what's special about it
const HOMES := [
	{"w": 10.4, "d": 6.4, "up": 1, "roof": "gable", "tiles": "grey", "wall": "d8cbb2", "often": 3},
	{"w": 8.6, "d": 7.0, "up": 2, "roof": "hip", "tiles": "grey", "wall": "e6dcc6", "often": 4},
	{"w": 9.4, "d": 7.2, "up": 2, "roof": "gable", "tiles": "slate", "wall": "cdb291", "often": 3, "awning": "b8322a"},
	{"w": 6.8, "d": 6.6, "up": 3, "roof": "hip", "tiles": "green", "wall": "d9c4a0", "often": 2, "red": true},
	{"w": 12.6, "d": 7.6, "up": 2, "roof": "hip", "tiles": "red", "wall": "e2d4b8", "often": 2, "wing": true},
	{"w": 11.4, "d": 8.0, "up": 3, "roof": "hip", "tiles": "slate", "wall": "bfae96", "often": 2, "red": true, "balcony": true},
	{"w": 7.6, "d": 6.2, "up": 1, "roof": "hip", "tiles": "red", "wall": "e8dfcf", "often": 2, "awning": "3a6d92"},
	{"w": 8.2, "d": 6.8, "up": 2, "roof": "gable", "tiles": "green", "wall": "c9b8a4", "often": 2, "balcony": true},
	{"w": 7.8, "d": 6.0, "up": 2, "roof": "gable", "tiles": "grey", "wall": "b79a78", "often": 0, "legs": 10.0, "balcony": true},
]
static var old: Callable                          # how high next door's land is (only the bake asks)


static func there() -> bool: return ResourceLoader.exists(FILE)


static var _noise: FastNoiseLite
static func lumps(x: float, y := 0.0) -> float:
	if _noise == null: _noise = FastNoiseLite.new(); _noise.seed = 61; _noise.frequency = 1.0; _noise.fractal_octaves = 3
	return _noise.get_noise_2d(x, y)


# ---- the hill

## Where terrace [k] begins, and how high it is there. Both wander a bit, except by the stairs in the middle.
static func front(k: int, x: float) -> float:
	var u := (x - MID) / 85.0; if k == 0: u = maxf(absf(u) - 0.36, 0.0) * 1.56          # (straight, where the gate is)
	return BANDS[k][0] - BANDS[k][2] * u * u + lumps(x * 0.021, k * 7.0 + 3.0) * 9.0 * smoothstep(7.0, 26.0, absf(x - MID)) * (0.35 if k == 0 else 1.0)
static func level(k: int, x: float) -> float: return BANDS[k][1] + lumps(x * 0.016, k * 9.0 + 40.0) * (0.0 if k == 0 else 5.0) * smoothstep(8.0, 30.0, absf(x - MID))


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 33, "step": 2.0, "wear": 0.22, "blocky": 0.7, "mend": _mend, "meets": _meets, "stone": Color(0.93, 0.98, 1.05), "mist": 0.0, "snow_line": -1.0,
		"place": {"snow": 0.8, "cold": 0.6, "green": 0.22, "wet": 0.05, "water": 0.4},
		"scatter": {"pine": {"per": 0.008, "size": [0.25, 0.6]}, "tall pine": {"per": 0.0045, "size": [0.35, 0.7]}, "leaning pine": {"per": 0.012}, "crag": false, "spire": false, "boulder": {"share": 0.4}, "bank stone": false, "slab": false, "willow": false, "blossom": false, "leafy": false, "bamboo": false, "bush": false, "dry bush": false, "vines": false,
			"cornice": false, "snow bank": false, "drift": false, "icicles": false, "grass": false, "winter grass": false, "flowers": false, "plumes": false, "fern": false, "reeds": false, "stones": false, "pebbles": false, "cobbles": false, "litter": false, "log": false, "stump": false, "snag": false},
		"with": [{"add": "river", "through": [Vector2(-3.2, 106.6), Vector2(-6.5, 111.0), Vector2(-14.0, 115.5), Vector2(-32.0, 116.5), Vector2(-52.0, 113.0), Vector2(-74.0, 110.0), Vector2(-96.0, 108.0)], "wander": 0.8, "wide": 7.4, "deep": 1.2, "source": 0.8, "frozen": 0.35, "sheets": 6,
			"levels": [[Vector2(-3.2, 106.6), -21.95], [Vector2(-46.0, 114.4), -35.0]]}]}


static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); return lerpf(terrace(p), crag(p), beside(p))


## How much it's rock, and not town any more: 0 to 1, going out to the sides.
static func beside(p: Vector2) -> float: return smoothstep(WIDE + 3.0, WIDE + 13.0, absf(p.x - MID) + lumps(p.y * 0.035, p.x * 0.01 + 8.0) * 9.0)


static func terrace(p: Vector2) -> float:
	var y := FOOT + lumps(p.x * 0.05, p.y * 0.05) * 1.2
	for k in BANDS.size(): var past := p.y - front(k, p.x); y = lerpf(y, level(k, p.x) + 0.035 * clampf(past, 0.0, 26.0) + lumps(p.x * 0.08, p.y * 0.08) * 0.3, smoothstep(-1.4, 1.4, past))
	y = maxf(y, lerpf(-22.9, BANDS[0][1] - 0.5, clampf((p.y - 109.5) / 12.5, 0.0, 1.0)) - 5.0 * smoothstep(3.4, 8.0, absf(p.x - MID)))      # (under the stairs up to the gate)
	y += 5.0 * smoothstep(17.0, 10.0, p.distance_to(Vector2(TOWERS[0][0], TOWERS[0][1])))                       # (the great pagoda has a mound of its own)
	return lerpf(y, -48.0, smoothstep(293.0, 311.0, p.y + lumps(p.x * 0.04, 90.0) * 9.0))


## The rain only wears the rock: the terraces are kept up.
static func _mend(p: Vector2, h: float) -> float: return lerpf(terrace(p), lerpf(h, crag(p), 0.6), beside(p))


## The pinnacles at both ends: split granite like Huangshan's, one behind the other.
static func crag(p: Vector2) -> float:
	var tall := 0.0; var side := absf(p.x - MID)
	for q in [[-103.0, 148.0, 44.0, 13.0], [-118.0, 168.0, 72.0, 17.0], [-102.0, 192.0, 58.0, 12.0], [-120.0, 212.0, 104.0, 18.0], [-103.0, 236.0, 76.0, 13.0], [-120.0, 258.0, 124.0, 19.0], [-100.0, 282.0, 92.0, 15.0], [117.0, 142.0, 40.0, 13.0], [127.0, 164.0, 78.0, 17.0], [112.0, 190.0, 56.0, 12.0], [129.0, 210.0, 100.0, 18.0], [115.0, 235.0, 74.0, 13.0], [130.0, 256.0, 118.0, 18.0], [111.0, 280.0, 88.0, 14.0]]:
		var near := p + Vector2(lumps(p.x * 0.07, p.y * 0.07 + q[1]), lumps(p.x * 0.07 + 30.0, p.y * 0.07 + q[1])) * 8.0
		for k in 5:      # each is a bundle: one tall one with lower ones leaning on it, every one with a top of its own for the snow and a pine
			var on: Vector2 = Vector2(q[0], q[1]) + Vector2.from_angle(k * 2.4 + q[1]) * (0.0 if k == 0 else q[3] * (0.55 + 0.12 * k)); var wide: float = q[3] * [0.72, 0.58, 0.52, 0.46, 0.42][k]
			tall = maxf(tall, q[2] * [1.0, 0.80, 0.58, 0.42, 0.26][k] * smoothstep(wide, wide * 0.55, near.distance_to(on)))
	return lerpf(-41.0, -26.0, smoothstep(118.0, 170.0, p.y) * smoothstep(148.0, 120.0, side)) + tall + absf(lumps(p.x * 0.06 + 20.0, p.y * 0.06)) * 14.0 * smoothstep(146.0, 126.0, side)


static func _meets(p: Vector2) -> Vector2:
	if not old.is_valid(): return Vector2.ZERO
	return Vector2(old.call(p.x, minf(p.y, 107.0)) + lerpf(-0.9, 0.16, smoothstep(102.4, 104.6, p.y)), 1.0 - smoothstep(110.0, 121.0, p.y))


# ---- the streets

## Where the houses stand: [which of HOMES, Transform3D, tint]. In rows along each terrace, both sides of its street; an alley now and then.
static func homes(ground: Callable) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = 19; var out := []; var bag := []; for i in HOMES.size(): for k in HOMES[i].often: bag.append(i)
	for k in BANDS.size():
		var next: float = BANDS[k + 1][0] if k + 1 < BANDS.size() else 286.0
		for row in 3:
			var x := MID - WIDE + r.randf() * 4.0; var since := 0
			while x < MID + WIDE:
				var i: int = bag[r.randi() % bag.size()]; var h: Dictionary = HOMES[i]; var at: float = x + h.w * 0.5; x += h.w + (r.randf_range(2.6, 4.2) if since > 3 and r.randf() < 0.5 else r.randf_range(0.5, 1.3)); since = 0 if since > 3 else since + 1
				var z: float = front(k, at) + [6.2, 15.4, 23.2][row] + r.randf_range(-0.5, 0.5); var lean := (front(k, at + 3.0) - front(k, at - 3.0)) / 6.0; var turn := PI + atan(-lean) + r.randf_range(-0.05, 0.05) + (PI if row == 1 and r.randf() < 0.5 else 0.0)
				if k + 1 < BANDS.size() and z + h.d * 0.5 + 0.9 > front(k + 1, at): continue
				if z > next + 2.0 or at > MID + WIDE - 3.0: continue
				if absf(at - MID) < h.w * 0.5 + (5.4 if row > 0 or k > 0 else 6.5): continue                       # (the way up the middle)
				if TOWERS.any(func(t): return absf(at - t[0]) < 4.6 * t[2] + h.w * 0.5 and absf(z - t[1]) < 4.6 * t[2] + h.d * 0.5): continue
				var pose := Transform3D(Basis(Vector3.UP, turn), Vector3(at, 0, z)); var low := INF; var high := -INF
				for c in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1), Vector3.ZERO]: var q: Vector3 = pose * (c * Vector3(h.w * 0.5, 0, h.d * 0.5)); var y: float = ground.call(q.x, q.z); low = minf(low, y); high = maxf(high, y)
				if high - low > 1.7: continue
				pose.origin.y = high + 0.05; out.append([i, pose, Color.from_hsv(r.randf_range(0.04, 0.13), r.randf_range(0.0, 0.10), r.randf_range(0.86, 1.0))])
	# and a few on legs, out over the edge, where it's bare rock underneath
	for k in range(1, BANDS.size()):
		var x := MID - WIDE + r.randf() * 14.0
		while x < MID + WIDE - 5.0:
			var h: Dictionary = HOMES[8]; if absf(x - MID) > 13.0 and not walled(k, x):
				var z := front(k, x) - 1.6; var pose := Transform3D(Basis(Vector3.UP, PI + atan(-(front(k, x + 3.0) - front(k, x - 3.0)) / 6.0)), Vector3(x, level(k, x) + 0.2, z))
				var deep := INF
				for c in [Vector3(3.4, 0, 2.7), Vector3(0, 0, 2.7), Vector3(-3.4, 0, 2.7)]: var foot: Vector3 = pose * c; deep = minf(deep, ground.call(foot.x, foot.z))
				if deep > pose.origin.y - h.legs + 0.2 and not TOWERS.any(func(t): return absf(x - t[0]) < 4.6 * t[2] + 4.0 and absf(z - t[1]) < 4.6 * t[2] + 3.0): out.append([8, pose, Color.from_hsv(0.08, 0.05, r.randf_range(0.88, 1.0))])
			x += r.randf_range(9.0, 15.0)
	return out


## Is there a stone wall under the edge there, or is it left as rock?
static func walled(k: int, x: float) -> bool: return absf(x - MID) < 16.0 or lumps(x * 0.030, k * 13.0 + 70.0) > -0.06


# ---- drawing (all of it with shape.gd, near the ground's own metres)

static func _tiles(s, a: Vector3, b: Vector3, c: Vector3, d: Vector3, lift := 0.35) -> void:
	var rows := []; var lay := []; var wide := (b - a).length(); var long := ((c + d) * 0.5).distance_to((a + b) * 0.5)
	for j in 3:
		var t := j / 2.0; var line := PackedVector3Array(); var on := PackedVector2Array()
		for i in 3: var u := i / 2.0; var q := a.lerp(b, u).lerp(d.lerp(c, u), t); q.y += lift * (absf(u - 0.5) * 2.0) * (1.0 - t) * (1.0 - t) - 0.22 * long * 0.35 * sin(t * PI) * 0.6; line.append(q); on.append(Vector2(u * wide / 0.42, t * long))
		rows.append(line); lay.append(on)
	s.sheet(rows, "roof", false, lay); var e := Vector3(0, -0.24, 0); for i in 2: s.quad(rows[0][i] + e, rows[0][i + 1] + e, rows[0][i + 1], rows[0][i], "snow")
	s.quad(d + e, c + e, b + e, a + e, "under")


## A hipped roof: [w] by [d] at the eaves, [iw] by [id] at the top.
static func _hip(s, w: float, d: float, y: float, iw: float, id: float, up: float, lift := 0.35) -> void:
	var o := [Vector3(w, 0, d) * 0.5, Vector3(w, 0, -d) * 0.5, Vector3(-w, 0, -d) * 0.5, Vector3(-w, 0, d) * 0.5]; var i := [Vector3(iw, 0, id) * 0.5, Vector3(iw, 0, -id) * 0.5, Vector3(-iw, 0, -id) * 0.5, Vector3(-iw, 0, id) * 0.5]
	for k in 4: var n := (k + 1) % 4; _tiles(s, o[k] + Vector3(0, y, 0), o[n] + Vector3(0, y, 0), i[n] + Vector3(0, y + up, 0), i[k] + Vector3(0, y + up, 0), lift)


## One storey: walls, the panelling under the windows, posts, windows. [bays] windows on the front and the back. [plain]: without the lattice, for further off.
static func _storey(s, w: float, d: float, y: float, high: float, bays: int, door: bool, red: bool, plain := false) -> void:
	s.box(Vector3(w, high, d), Vector3(0, y + high * 0.5, 0), "wall"); var wood := "post" if red else "wood"
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5); var long := w if side % 2 == 0 else d; var out := (d if side % 2 == 0 else w) * 0.5 + 0.03; var n := bays if side % 2 == 0 else maxi(1, bays - 1); var each := long / n
		var pane := func(x0: float, x1: float, y0: float, y1: float, z: float, finish: String): s.quad(turn * Vector3(x0, y0, z), turn * Vector3(x1, y0, z), turn * Vector3(x1, y1, z), turn * Vector3(x0, y1, z), finish)
		pane.call(-long * 0.5, long * 0.5, y, y + 0.75, out, wood); pane.call(-long * 0.5, long * 0.5, y + high - 0.34, y + high, out, "trim")
		for k in n + 1: var x := clampf(-long * 0.5 + k * each, -long * 0.5 + 0.13, long * 0.5 - 0.13); pane.call(x - 0.13, x + 0.13, y, y + high, out + 0.03, "post")
		for k in n:
			var x := -long * 0.5 + (k + 0.5) * each; var half := minf(each * 0.5 - 0.42, 0.85); var lit := (k * 7 + side * 3 + int(y * 5.0) + bays) % 5 < 2; var y0 := y + 0.98; var y1 := y + high - 0.68
			if door and side == 0 and k == n / 2: pane.call(x - 0.95, x + 0.95, y, y + 2.25, out + 0.02, "dark"); pane.call(x - 0.80, x + 0.80, y, y + 2.10, out + 0.04, "door"); continue
			if not plain: pane.call(x - half - 0.12, x + half + 0.12, y0 - 0.12, y1 + 0.12, out + 0.02, "wood")
			pane.call(x - half, x + half, y0, y1, out + 0.05, "paper" if lit else "paper_dark")
			if plain: continue
			for t in [-0.34, 0.34]: pane.call(x + t * half - 0.035, x + t * half + 0.035, y0, y1, out + 0.07, "wood")
			pane.call(x - half, x + half, (y0 + y1) * 0.5 - 0.035, (y0 + y1) * 0.5 + 0.035, out + 0.07, "wood")


static func _home(s, _r: RandomNumberGenerator, _look: Dictionary, _p: Dictionary, h: Dictionary) -> void:
	var w: float = h.w; var d: float = h.d; var y := 0.42; var bays := maxi(2, roundi(w / 2.9))
	if h.has("legs"):
		for x in [-0.42, 0.0, 0.42]: for z in [0.44, -0.1]: s.beam(Vector3(x * w, -h.legs * (1.0 if z > 0.0 else 0.5), z * d), Vector3(x * w, 0.2, z * d), 0.26, 0.26, "bark")
		for x in [-0.42, 0.42]: s.beam(Vector3(x * w, -h.legs * 0.62, 0.44 * d), Vector3(x * w, -0.1, -0.3 * d), 0.18, 0.18, "bark")
		s.beam(Vector3(-0.42 * w, -h.legs * 0.62, 0.44 * d), Vector3(0.0, -0.1, 0.44 * d), 0.16, 0.16, "bark"); s.beam(Vector3(0.42 * w, -h.legs * 0.62, 0.44 * d), Vector3(0.0, -0.1, 0.44 * d), 0.16, 0.16, "bark"); s.box(Vector3(w + 0.8, 0.3, d + 0.9), Vector3(0, 0.27, 0.1), "floor")
	else: s.box(Vector3(w + 0.6, 2.6, d + 0.6), Vector3(0, y - 1.3, 0), "stone"); s.box(Vector3(2.4, 0.5, 1.4), Vector3(0, -0.05, d * 0.5 + 0.8), "trim_stone")
	for k in h.up:
		var high := 3.0 if k == 0 else 2.65; _storey(s, w - k * 0.5, d - k * 0.5, y, high, bays, k == 0, h.get("red", false), h.get("plain", false)); y += high
		if k == 0 and h.has("awning"): s.quad(Vector3(-w * 0.42, y - 0.95, d * 0.5 + 1.5), Vector3(w * 0.42, y - 0.95, d * 0.5 + 1.5), Vector3(w * 0.42, y - 0.25, d * 0.5), Vector3(-w * 0.42, y - 0.25, d * 0.5), "banner")
		if k == 1 and h.get("balcony", false): var z := d * 0.5 + 0.35; s.box(Vector3(w - 0.2, 0.16, 1.2), Vector3(0, y - high + 0.02, z), "floor"); s.box(Vector3(w - 0.2, 0.09, 0.08), Vector3(0, y - high + 0.95, z + 0.55), "post"); s.box(Vector3(w - 0.2, 0.42, 0.04), Vector3(0, y - high + 0.42, z + 0.55), "wood")
		if k + 1 < h.up: _hip(s, w - k * 0.5 + 1.7, d - k * 0.5 + 1.7, y - 0.12, w - k * 0.5 - 0.5, d - k * 0.5 - 0.5, 0.72, 0.28)
		if k < (1 if h.get("plain", false) else 2): for x in [-w * 0.36, w * 0.36]: s.egg(Vector3(x, y - 0.75, d * 0.5 + 0.6), Vector3(0.26, 0.30, 0.26), "red_lantern", Basis.IDENTITY, 5, 3)
	var tw: float = w - (h.up - 1) * 0.5; var td: float = d - (h.up - 1) * 0.5; var up := td * 0.36
	if h.roof == "hip": _hip(s, tw + 2.0, td + 2.0, y - 0.1, tw * 0.52, 0.16, up + 0.3, 0.5); s.box(Vector3(tw * 0.52 + 0.4, 0.40, 0.34), Vector3(0, y + up + 0.32, 0), "ridge"); s.box(Vector3(tw * 0.52 + 0.3, 0.13, 0.46), Vector3(0, y + up + 0.56, 0), "snow")
	else:
		var hw := tw * 0.5 + 0.55; var hd := td * 0.5 + 0.95; var top := y + up + 0.35; var e := y - 0.12
		_tiles(s, Vector3(-hw, e, hd), Vector3(hw, e, hd), Vector3(hw, top, 0), Vector3(-hw, top, 0), 0.16); _tiles(s, Vector3(hw, e, -hd), Vector3(-hw, e, -hd), Vector3(-hw, top, 0), Vector3(hw, top, 0), 0.16)
		for q in [1.0, -1.0]: var x: float = tw * 0.5 * q; s.tri(Vector3(x, y, td * 0.5 * q), Vector3(x, y, -td * 0.5 * q), Vector3(x, top - 0.35, 0), "wall")
		s.box(Vector3(hw * 2.0 + 0.2, 0.42, 0.34), Vector3(0, top + 0.10, 0), "ridge"); s.box(Vector3(hw * 2.0, 0.13, 0.46), Vector3(0, top + 0.36, 0), "snow")
	if h.w > 9.0: s.box(Vector3(0.7, 1.9, 0.7), Vector3(tw * 0.30, y + up * 0.72 + 0.6, -td * 0.18), "brick"); s.box(Vector3(0.9, 0.16, 0.9), Vector3(tw * 0.30, y + up * 0.72 + 1.6, -td * 0.18), "snow")


static func _tower(s, _r: RandomNumberGenerator, _look: Dictionary, _p: Dictionary, tiers: int) -> void:
	s.box(Vector3(8.6, 3.0, 8.6), Vector3(0, -0.7, 0), "stone"); s.box(Vector3(8.0, 0.25, 8.0), Vector3(0, 0.9, 0), "trim_stone"); var y := 1.0
	for i in tiers:
		var w := 6.0 - i * 0.44; var high := 2.9 - i * 0.13; _storey(s, w, w, y, high, 3 if i < 4 else 2, i == 0, true); y += high
		var over := 2.1 - i * 0.07; var last := i == tiers - 1; _hip(s, w + over * 1.5, w + over * 1.5, y - 0.15, 0.3 if last else w - 0.4, 0.3 if last else w - 0.4, 2.5 if last else 0.85, 0.55)
		for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: s.egg(Vector3(q.x, 0, q.y) * (w + over * 1.4) * 0.5 + Vector3(0, y - 0.35, 0), Vector3(0.20, 0.26, 0.20), "red_lantern", Basis.IDENTITY, 5, 3)
		if not last: y += 0.62; s.box(Vector3(w + 0.5, 0.14, w + 0.5), Vector3(0, y - 0.05, 0), "floor")
	s.turned(PackedVector2Array([Vector2(0.55, 0), Vector2(0.62, 0.25), Vector2(0.30, 0.5), Vector2(0.52, 0.85), Vector2(0.42, 1.2), Vector2(0.16, 1.45), Vector2(0.12, 2.2), Vector2(0.02, 3.4)]), Vector3(0, y + 2.25, 0), "gold", 7)


## The stairs up the middle from one terrace to the next, with a wall on either side; and smaller ones further out.
static func _stairs(s, _r: RandomNumberGenerator, _look: Dictionary, _p: Dictionary, high: float, long: float, wide: float) -> void:
	var n := ceili(high / 0.55); for i in n: s.box(Vector3(wide, 0.55 + 1.6, long / n + 0.02), Vector3(0, (i + 1) * high / n - 1.08, -long + (i + 0.5) * long / n), "trim_stone")
	for q in [-1.0, 1.0]:
		var x: float = q * (wide * 0.5 + 0.35); s.beam(Vector3(x, 0.1, -long - 0.6), Vector3(x, high + 0.1, 0.3), 0.7, 1.9, "stone"); s.beam(Vector3(x, 1.12, -long - 0.6), Vector3(x, high + 1.12, 0.3), 0.92, 0.16, "snow")
		for t in [0.0, 0.5, 1.0]: var at := Vector3(x, high * t, -long * (1.0 - t)); s.box(Vector3(0.95, 3.2, 0.95), at + Vector3(0, 0.5, 0), "trim_stone"); s.egg(at + Vector3(0, 2.55, 0), Vector3(0.42, 0.50, 0.42), "lantern", Basis.IDENTITY, 6, 4)


## A gate of honour over the street: red posts, three roofs.
static func _arch(s, _r: RandomNumberGenerator, _look: Dictionary, _p: Dictionary) -> void:
	for x in [-5.2, -2.9, 2.9, 5.2]: var tall := 5.4 if absf(x) < 3.0 else 4.2; s.box(Vector3(0.55, tall + 1.0, 0.55), Vector3(x, tall * 0.5 - 0.5, 0), "post"); s.box(Vector3(1.0, 1.4, 1.3), Vector3(x, 0.2, 0), "trim_stone")
	s.box(Vector3(6.6, 0.9, 0.5), Vector3(0, 5.1, 0), "trim"); s.box(Vector3(3.4, 0.7, 0.6), Vector3(0, 5.1, 0), "gold")
	for q in [[0.0, 5.7, 8.0], [-4.3, 4.3, 3.6], [4.3, 4.3, 3.6]]: s.at = Transform3D(Basis.IDENTITY, Vector3(q[0], 0, 0)); s.box(Vector3(q[2] - 1.2, 0.5, 0.5), Vector3(0, q[1] - 0.1, 0), "trim"); _hip(s, q[2], 2.6, q[1], q[2] * 0.6, 0.15, 1.0, 0.4); s.box(Vector3(q[2] * 0.6 + 0.3, 0.3, 0.3), Vector3(0, q[1] + 1.05, 0), "gold")
	s.at = Transform3D.IDENTITY


## The stone walls under the terraces: coursed stone leaning back, buttresses, cellar windows, a parapet with lamps.
static func _walls(s, r: RandomNumberGenerator, _look: Dictionary, _p: Dictionary, ground: Callable) -> void:
	for k in range(1, BANDS.size()):
		var x := MID - WIDE - 4.0; var since := 0
		while x < MID + WIDE + 4.0:
			var to := x + 4.0; if not (walled(k, x) and walled(k, to)): x = to; continue
			var a := Vector3(x, level(k, x), front(k, x) - 1.7); var b := Vector3(to, level(k, to), front(k, to) - 1.7); var way := (b - a).normalized(); var out := Vector3(way.z, 0, -way.x).normalized()
			var low := minf(ground.call(x, a.z - 2.2), ground.call(to, b.z - 2.2)) - 1.0; var fa := a + out * 0.9; fa.y = low; var fb := b + out * 0.9; fb.y = low; var long := a.distance_to(b)
			s.another(); s.sheet([PackedVector3Array([fb, fa]), PackedVector3Array([b, a])], "stone", false, [PackedVector2Array([Vector2(x, 0), Vector2(x + long, 0)]), PackedVector2Array([Vector2(x, a.y - low), Vector2(x + long, a.y - low)])])
			s.beam(a + Vector3(0, 0.45, 0), b + Vector3(0, 0.45, 0), 0.5, 1.0, "stone"); s.beam(a + Vector3(0, 1.0, 0) + out * 0.05, b + Vector3(0, 1.0, 0) + out * 0.05, 0.8, 0.18, "snow"); s.beam(a + Vector3(0, -0.12, 0) + out * 0.16, b + Vector3(0, -0.12, 0) + out * 0.16, 0.42, 0.24, "trim_stone")
			if since % 2 == 0: var foot := a + out * 0.9; foot.y = low; s.beam(foot, a + Vector3(0, 0.9, 0) + out * 0.25, 0.9, 1.0, "trim_stone"); s.box(Vector3(0.7, 0.9, 0.7), a + Vector3(0, 1.35, 0), "trim_stone"); s.egg(a + Vector3(0, 2.1, 0), Vector3(0.30, 0.36, 0.30), "lantern", Basis.IDENTITY, 6, 3)
			elif a.y - low > 5.0 and r.randf() < 0.55:
				var mid := (a + b) * 0.5 + out * 0.36; mid.y = a.y - 2.9; var face := Basis(-way, Vector3.UP, out)
				for q in [[0.95, 1.0, 0.0, "dark"], [0.75, 0.82, 0.06, "paper"]]: s.quad(mid + face * Vector3(-q[0], -q[1], q[2]), mid + face * Vector3(q[0], -q[1], q[2]), mid + face * Vector3(q[0], q[1], q[2]), mid + face * Vector3(-q[0], q[1], q[2]), q[3])
				s.box(Vector3(2.4, 0.25, 0.5), mid + out * 0.15 + Vector3(0, 1.15, 0), "trim_stone", face)
			x = to; since += 1


# ---- making it, and putting it up

## [design] drawn, the lean version of it, without its material (put_up gives it back).
static func _drawn(key: String, order_: Dictionary, draw: Callable) -> ArrayMesh:
	return _bare((MAKER.own("valley city " + key, order_.merged(LOOK), draw, 60.0).get_node("Far") as MeshInstance3D).mesh)


static func _bare(m: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new(); for k in m.get_surface_count(): out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(k), [], {}, m.surface_get_format(k) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return out


## Everything that stands on the hill: {"homes": [mesh, MultiMesh buffer, the mesh for phones] each, "one": [[mesh, Transform3D] …]}
static func things(ground: Callable) -> Dictionary:
	var where := homes(ground); var all := []; var one := []
	for i in HOMES.size():
		var h: Dictionary = HOMES[i]; var at := where.filter(func(q): return q[0] == i); if at.is_empty(): continue
		var look := {"tiles": h.tiles, "colours": {"wall": Color(h.wall)}, "finishes": {"banner": Color(h.get("awning", "b8261e"))}}; var meshes := [_drawn("home %d" % i, look, _home.bind(h)), _drawn("plain home %d" % i, look, _home.bind(h.merged({"plain": true})))]
		for back in 2:                                                              # (the back rows are plainer)
			var buf := PackedFloat32Array()
			for q in at: if (q[1].origin.z > 196.0) == (back == 1): var t: Transform3D = q[1]; for row in 3: buf.append_array([t.basis.x[row], t.basis.y[row], t.basis.z[row], t.origin[row]]); if row == 2: buf.append_array([q[2].r, q[2].g, q[2].b, 1.0])
			if not buf.is_empty(): all.append([meshes[0] if back == 0 else meshes[1], buf, meshes[1]])
	for t in TOWERS: one.append([_drawn("tower %d" % t[3], {"tiles": "gold" if t[3] == 7 else "green" if t[3] == 5 else "grey", "colours": {"wall": Color("a8372a")}}, _tower.bind(t[3])), Transform3D(Basis.from_scale(Vector3.ONE * t[2]), Vector3(t[0], ground.call(t[0], t[1]) + 0.2, t[1]))])
	for k in range(1, BANDS.size()):
		var up: float = BANDS[k][1] - BANDS[k - 1][1] - 0.6; var long := up * 1.35; one.append([_drawn("stairs %d" % k, {"tiles": "gold"}, _stairs.bind(up, long, 5.0)), Transform3D(Basis.IDENTITY, Vector3(MID, BANDS[k][1] - up + 0.1, BANDS[k][0] + 0.4))])
		if k % 2 == 1: one.append([_drawn("arch", {"tiles": "gold"}, _arch), Transform3D(Basis.IDENTITY, Vector3(MID, BANDS[k][1] + 0.1, BANDS[k][0] + 3.6))])
	one.append([_drawn("stairs 0", {"tiles": "gold"}, _stairs.bind(4.7, 12.4, 5.0)), Transform3D(Basis.IDENTITY, Vector3(MID, BANDS[0][1] - 4.6, 122.3))])
	one.append([_drawn("walls", {"tiles": "grey"}, _walls.bind(ground)), Transform3D.IDENTITY])
	var line := []; for x in [-79.0, -52.0, -22.0, 36.0, 64.0, 90.0]: line.append(Vector3(x, BANDS[0][1], front(0, x) - 0.6))
	var hold := Node3D.new(); load("res://scripts/buildings/rampart.gd").put(hold, line, {"closed": false, "high": 3.6, "towers": [0, 1, 2, 3, 4, 5], "gates": [{"at": Vector2(MID, lerpf(line[2].z, line[3].z, 0.5))}], "place": LOOK.place, "bed": func(x: float, z: float) -> float: return ground.call(x, z) - 1.0})
	for n in hold.find_children("Far", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY; var up: Node = n; while up != hold: at = up.transform * at if up is Node3D else at; up = up.get_parent()
		one.append([_bare(n.mesh), at])
	hold.free(); return {"homes": all, "one": one, "many": where.size()}


## This decorative city has no traversable streaming requirement. Keep its
## original near/plain hill cell pairs resident, with one common distance
## origin per pair and conservative frustum bounds. The buried terrain
## occlusion proxy of Lantern Town must not make the distant hill disappear
## while its buildings remain. Only its own ground meshes bypass occlusion;
## normal depth testing, frustum culling and near/plain LOD stay enabled.
static func _keep_vista_ground(land: Node3D, cells: Array) -> int:
	# Skin.show publishes near and far consecutively. Some baked pairs
	# deliberately share the exact same mesh resource, so a mesh-keyed
	# dictionary would silently lose one of the two nodes.
	var nodes: Array[MeshInstance3D] = []
	for c in land.get_children():
		if c is MeshInstance3D and c.mesh != null:
			nodes.append(c)
	if nodes.size() != cells.size() * 2:
		return 0
	var pairs := 0
	for i in cells.size():
		var q: Array = cells[i]
		var near := nodes[i * 2]
		var far := nodes[i * 2 + 1]
		if q.size() < 2 or near.mesh != q[0] or far.mesh != q[1]:
			continue
		var bounds := near.mesh.get_aabb().merge(far.mesh.get_aabb())
		near.custom_aabb = bounds
		far.custom_aabb = bounds
		near.ignore_occlusion_culling = true
		far.ignore_occlusion_culling = true
		pairs += 1
	return pairs


## The houses and landmark meshes belong to the same scenic skyline as
## the hill. A coarse terrain occluder must not erase either half of that
## vista. Use exact transformed baked bounds rather than relying on a
## MultiMesh AABB inferred before publication. This also keeps the authored
## front/back batches together under WorldBudget.tidy. Frustum and ordinary
## depth culling remain active, and none of these meshes casts a shadow.
static func _home_bounds(mesh: Mesh, buffer: PackedFloat32Array) -> AABB:
	var bounds := AABB()
	var shape := mesh.get_aabb()
	for k in range(0, buffer.size(), 16):
		var at := Transform3D(
			Vector3(buffer[k], buffer[k+4], buffer[k+8]),
			Vector3(buffer[k+1], buffer[k+5], buffer[k+9]),
			Vector3(buffer[k+2], buffer[k+6], buffer[k+10]),
			Vector3(buffer[k+3], buffer[k+7], buffer[k+11]))
		var box := at * shape
		bounds = box if k == 0 else bounds.merge(box)
	return bounds


static func _keep_vista_building(node: GeometryInstance3D, bounds: AABB) -> void:
	node.custom_aabb = bounds
	node.ignore_occlusion_culling = true


static func put_up() -> Node3D:
	var it: Resource = load(FILE); var root := Node3D.new(); root.name = "ValleyCity"; var land: Node3D = it.build(); land.name = "Hill"; root.add_child(land); var paint: Material = MAKER.surface(MAKER.roll(LOOK))
	_keep_vista_ground(land, it.cells)
	for body in land.find_children("*", "CollisionObject3D", true, false): body.free()                              # (nobody gets there)
	for k in it.notes.homes.size():
		var q: Array = it.notes.homes[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = q[2] if load("res://scripts/visual/how_fine.gd").lite else q[0]; mm.instance_count = q[1].size() / 16; mm.buffer = q[1]
		var bounds := _home_bounds(mm.mesh, mm.buffer)
		mm.custom_aabb = bounds
		var n := MultiMeshInstance3D.new(); n.name = "Homes%d" % k; n.multimesh = mm; n.material_override = paint; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_keep_vista_building(n, bounds)
		root.add_child(n)
	for k in it.notes.one.size():
		var q: Array = it.notes.one[k]; var n := MeshInstance3D.new(); n.name = "Piece%d" % k; n.mesh = q[0]; n.transform = q[1]; n.material_override = paint; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_keep_vista_building(n, n.mesh.get_aabb())
		root.add_child(n)
	load("res://scripts/land/features/water.gd").rebuilt(it.notes.water, root); root.set_meta("homes", it.notes.many)
	if not load("res://scripts/visual/how_fine.gd").lite: _smokes(it.notes.homes, root)
	return root


## Somebody's cooking: smoke from a few of the chimneys (only the wide houses have one), one to a stretch of the front rows.
static func _smokes(all: Array, root: Node3D) -> void:
	var plume = load("res://scripts/props/smoke_plume.gd"); plume.KINDS["far chimney"] = plume.KINDS.chimney.merged({"from": 0.30, "up": 1.1, "grow": 0.16, "life": 10.0, "many": 22, "thick": 0.55, "seen": 260.0}, true); var taken := []
	for q in all:
		var box: AABB = q[0].get_aabb(); if box.size.x < 11.6 or box.position.y < -5.0: continue
		var buf: PackedFloat32Array = q[1]; var top := Vector3((box.size.x - 2.0) * 0.30, box.end.y, -(box.size.z - 2.0) * 0.18)
		for k in range(0, buf.size(), 16):
			var at := Vector3(buf[k] * top.x + buf[k + 2] * top.z + buf[k + 3], top.y + buf[k + 7], buf[k + 8] * top.x + buf[k + 10] * top.z + buf[k + 11])
			if at.z > 215.0 or taken.size() >= 5 or taken.any(func(p): return p.distance_to(at) < 34.0): continue
			taken.append(at); root.add_child(plume.new().build(at, "far chimney"))
