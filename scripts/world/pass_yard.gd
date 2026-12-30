extends RefCounted
## What stands about in Lantern Pass (docs/lantern-pass.md): the Wish Office's queue and what it's sent back, one half of a great many pairs of boots, everybody's hats, a bed that didn't sell,
## what they burn, and which way it is to anywhere.

const LAND := preload("res://scripts/world/saddle_land.gd")
const TOWN := preload("res://scripts/world/lantern_pass.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const JOINS := preload("res://scripts/buildings/joins.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const LIGHTS := "res://scripts/world/pass_lights.gd"
const PLACE := TOWN.PLACE
## Where Peddler Tso has his stall, on the square: x, which way, z.
const STAND := Vector3(-97.0, 180.0, -545.9)
## Out of the kit: [slot, which, x, z, which way, how big]
const THINGS := [
	["yard", "firewood", -114.6, -582.4, 185.0, 1.5], ["yard", "log_pile", -123.6, -562.4, 30.0, 1.5], ["yard", "barrels", -79.8, -571.4, 205.0, 1.5], ["yard", "crates", -103.4, -567.6, 188.0, 1.6], ["yard", "jars", -109.0, -567.0, 100.0, 1.4], ["yard", "hand_cart", -84.4, -578.6, 20.0, 1.7],
	["street", "snow_shovels", -101.9, -559.8, 8.0, 1.2], ["street", "bun_steamer", -89.9, -563.0, 60.0, 1.4], ["street", "sledge", -114.9, -556.6, 300.0, 1.5], ["street", "mahjong", -117.3, -580.6, 6.0, 1.6], ["street", "koi_jar", -92.7, -597.0, 0.0, 1.2], ["yard", "bottle_crates", -80.6, -566.0, 290.0, 1.3],
	["yard", "firewood", -105.4, -603.2, 95.0, 1.6], ["yard", "barrels", -108.4, -603.2, 20.0, 1.5], ["street", "umbrella_hats", -102.3, -583.2, 5.0, 1.4], ["yard", "wash_tub", -86.6, -589.4, 15.0, 1.0], ["street", "drum", -119.4, -596.6, 150.0, 1.3], ["yard", "crates", -72.4, -561.4, 112.0, 1.4],
]
const HATS := [["straw", 0.0], ["cloth", 1.0], ["cloth_blue", 2.0], ["fur", 3.0], ["cream", 0.0], ["cloth_green", 1.0], ["dark", 4.0], ["straw", 5.0], ["knit", 3.0], ["cloth", 4.0], ["gold", 2.0], ["wool", 3.0]]


static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	var at := func(x: float, z: float) -> Vector3: return Vector3(x, ground.call(x, z), z)
	return [
		["Things", func(): _things(parent, at, made)],
		["WishOffice", func(): _office(parent, at, made)],
		["Boots", func(): _boots(parent, at, made)],
		["Hats", func(): var n := _own(parent, "lost hats", _hats, at.call(-95.4, -583.0), deg_to_rad(8.0), "LostHats"); _says(n, "LOST HATS\nif it fits, it's yours.\nif it doesn't, it's his.", Vector3(0, 2.33, 0.05), 0.0018); made["LostHats"] = n],
		["ColdBed", func():
			var n := _own(parent, "cold bed", _bed, at.call(-90.4, -598.6), deg_to_rad(-22.0), "ColdBed"); _says(n, "BED WITH A VIEW\nhalf price", Vector3(0, 1.42, -0.93), 0.0022); made["ColdBed"] = n
			for q in [[Vector3(-107.2, 0, -598.6), Vector3(-104.6, 0, -604.2)]]:
				for e: Vector3 in q: _own(parent, "line post", _line_post, at.call(e.x, e.z), 0.0, "LinePost%d" % int(-e.z), 60.0)
				var line := JOINS.string(MAKER, at.call(q[0].x, q[0].z) + Vector3.UP * 2.3, at.call(q[1].x, q[1].z) + Vector3.UP * 2.3, "washing", 5, {"place": PLACE}); line.name = "Quilts"; parent.add_child(line)],
		["Which", func():
			var n := _own(parent, "pass signpost", _which, at.call(-88.6, -556.0), 0.0, "WhichWay", 80.0); made["WhichWay"] = n
			for k in WAYS.size():
				var q: Array = WAYS[k]; var arm := Node3D.new(); n.add_child(arm); arm.position.y = 2.62 - 0.36 * k; arm.rotation.y = q[1]
				for e in [0.0, PI]: var face := Node3D.new(); arm.add_child(face); face.rotation.y = e; _says(face, q[0], Vector3(0.62 if e == 0.0 else -0.62, 0.0, 0.032), 0.0021)],
		["Stall", func(): made["SmokeStall"] = STALL.put(parent, Transform3D(Basis(Vector3.UP, deg_to_rad(STAND.y)), at.call(STAND.x, STAND.z)), {"trade": "weed", "seed": 11, "wide": 2.8, "stripes": ["cloth_green", "cream"], "name": "SMOKE SIGNALS", "place": PLACE})],
		["TheyLied", func(): var n := _own(parent, "they lied", load(LIGHTS)._board.bind(1.9, 0.62, 1.62), at.call(-74.9, -569.0), deg_to_rad(-28.0), "TheyLied"); _says(n, "THEY LIED.\nwarm chestnuts. right here. - G.", Vector3(0, 1.62, 0.045), 0.0019); made["TheyLied"] = n],
	]


## What's left where the town used to be, on the way to the monks. (saddle_place.gd)
static func moved(parent: Node3D, at: Vector3, turn: float) -> Node3D:
	var n := _own(parent, "moved up", load(LIGHTS)._board.bind(2.7, 1.05, 1.75), at, turn, "MovedUp", 90.0); _says(n, "LANTERN PASS\nhas moved up. better view.", Vector3(0, 1.88, 0.045), 0.0030); _says(n, "(we took the lanterns. sorry.)", Vector3(0, 1.42, 0.045), 0.0017); return n


static func _own(parent: Node3D, key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 70.0, order := {}) -> Node3D: return load(LIGHTS)._own(parent, key, draw, at, turn, called, far, order)
static func _says(on: Node3D, text: String, at: Vector3, size: float, tint := Color("f3dfb2")) -> void: load(LIGHTS)._says(on, text, at, size, tint, 30.0)
## In front of a house: so far along it, so far out.
static func before(made: Dictionary, who: String, along: float, out: float) -> Vector3: var b: Node3D = made[who]; return b.transform * Vector3(along, 0, b.get_meta("size").z * 0.5 + out)


static func _things(parent: Node3D, at: Callable, made: Dictionary) -> void:
	for i in THINGS.size():
		var q: Array = THINGS[i]; var n := MAKER.piece(q[0], q[1], Vector3(q[5], 1.4, q[5] * 0.75), {"style": "shop", "seed": i + 2, "place": PLACE, "trade": "general"}, 60.0); n.name = "Pass_%s_%d" % [q[1], i]; n.position = at.call(q[2], q[3]); n.rotation.y = deg_to_rad(q[4]); parent.add_child(n); made[n.name] = n


# ------------------------------------------------------------------ the Wish Office

static func _office(parent: Node3D, at: Callable, made: Dictionary) -> void:
	var b: Node3D = made["Wishes"]; var turn := b.rotation.y; var p := before(made, "Wishes", -2.6, 1.5); var desk := _own(parent, "wish desk", _desk, at.call(p.x, p.z), turn, "WishDesk"); made["WishDesk"] = desk; _says(desk, "LODGE WISHES HERE\ncurrent wait: 40 years", Vector3(0, 1.98, -0.17), 0.0022); _says(desk, "OUT TO LUNCH\nsince spring", Vector3(0.52, 0.99, 0.36), 0.00085, Color("4a2413"))
	p = before(made, "Wishes", -0.7, 1.15); var crate := _own(parent, "returned wishes", _returned, at.call(p.x, p.z), turn - 0.2, "ReturnedWishes"); made["ReturnedWishes"] = crate; _says(crate, "RETURNED\nillegible · silly ·\nmore lanterns", Vector3(0, 0.44, 0.665), 0.0017)
	for q in [[0, -2.6, 2.25, -0.785], [1, -3.28, 2.93, -1.571], [2, -4.24, 2.93, 0.0]]:      # (round the corner and along the front: it's a street, people want to get by)
		p = before(made, "Wishes", q[1], q[2]); _own(parent, "queue post" if q[0] < 2 else "queue post, the last", _queue.bind(q[0] < 2), at.call(p.x, p.z), turn + q[3], "Queue%d" % q[0], 45.0)


static func _desk(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.box(Vector3(1.7, 0.09, 0.68), Vector3(0, 0.86, 0), "wood"); s.box(Vector3(1.56, 0.80, 0.06), Vector3(0, 0.42, 0.24), "red_paint"); for e in [-1.0, 1.0]: s.box(Vector3(0.08, 0.86, 0.58), Vector3(e * 0.76, 0.42, 0), "bark"); s.beam(Vector3(e * 0.78, 0.0, -0.22), Vector3(e * 0.78, 2.42, -0.22), 0.09, 0.09, "red_paint")
	s.box(Vector3(1.74, 0.62, 0.05), Vector3(0, 1.98, -0.21), "wood"); s.box(Vector3(1.94, 0.07, 0.30), Vector3(0, 2.36, -0.20), "trim"); s.egg(Vector3(0, 2.41, -0.20), Vector3(0.92, 0.07, 0.16), "snow", Basis(), 12, 5); s.solid(Vector3(1.7, 1.5, 0.66), Vector3(0, 0.75, 0))
	# slips, on spikes and off them; a stamp; the bell you're not to ring
	for q in [Vector2(-0.55, 0.0), Vector2(-0.30, -0.06)]:
		for k in 9: s.box(Vector3(0.17, 0.012, 0.12), Vector3(q.x, 0.915 + 0.016 * k, q.y), "paper", Basis(Vector3.UP, r.randf_range(-0.5, 0.5)))
		s.beam(Vector3(q.x, 0.9, q.y), Vector3(q.x, 1.13, q.y), 0.012, 0.012, "dark")
	s.turned(PackedVector2Array([Vector2(0.09, 0), Vector2(0.085, 0.03), Vector2(0.06, 0.07), Vector2(0.015, 0.085), Vector2(0.02, 0.11), Vector2(0, 0.12)]), Vector3(0.02, 0.905, 0.12), "gold", 11); s.post(Vector3(0.24, 0.905, -0.04), 0.05, 0.05, "red_paint", 9); s.post(Vector3(0.24, 0.955, -0.04), 0.09, 0.022, "wood", 7)
	s.box(Vector3(0.44, 0.24, 0.02), Vector3(0.52, 1.0, 0.345), "paper", Basis(Vector3.RIGHT, -0.12)); s.box(Vector3(0.44, 0.02, 0.05), Vector3(0.52, 0.89, 0.34), "wood")


## A crate of what came down again.
static func _returned(s, r: RandomNumberGenerator, _look, _p) -> void:
	for z: float in [-0.62, 0.62]: for k in 3: s.box(Vector3(1.7, 0.24, 0.05), Vector3(0, 0.16 + 0.27 * k, z), "wood")
	for x: float in [-0.83, 0.83]: for k in 3: s.box(Vector3(0.05, 0.24, 1.2), Vector3(x, 0.16 + 0.27 * k, 0), "wood")
	for x: float in [-0.8, 0.8]: for z: float in [-0.58, 0.58]: s.box(Vector3(0.09, 0.95, 0.09), Vector3(x, 0.42, z), "bark")
	s.solid(Vector3(1.74, 1.0, 1.3), Vector3(0, 0.5, 0)); var many := 9 if s.low else 17
	for k in many:
		var a := k * 2.4; var d := 0.62 * sqrt(float(k) / many); var p := Vector3(cos(a) * d * 1.05, 0.98 - 0.42 * d + r.randf_range(-0.04, 0.10), sin(a) * d * 0.72); if k > many - 4: p = Vector3([1.25, -1.15, 0.5, 1.1][many - 1 - k], 0.13, [0.3, 0.75, 1.05, -0.4][many - 1 - k])
		var turn := Basis.from_euler(Vector3(r.randf_range(-1.2, 1.2), r.randf() * 6.0, r.randf_range(-1.2, 1.2))); _flat(s, p, turn, r.randf_range(0.45, 0.9), ["paper", "cream", "red_lantern", "paper"][k % 4]); if not s.low: s.box(Vector3(0.13, 0.008, 0.08), p + Vector3(0.05, 0.20, 0.03), "red_paint", turn)
	s.egg(Vector3(-0.2, 1.02, -0.3), Vector3(0.5, 0.08, 0.24), "snow", Basis(), 10, 5)


## A paper lantern somebody's sat on. Or a post office has.
static func _flat(s, at: Vector3, turn: Basis, tall: float, paper: String) -> void:
	var was: Transform3D = s.at; s.at = was * Transform3D(turn.scaled(Vector3(0.95, tall, 0.8)), at); s.turned(PackedVector2Array([Vector2(0.185, -0.25), Vector2(0.232, -0.12), Vector2(0.275, 0.06), Vector2(0.268, 0.20), Vector2(0.16, 0.28), Vector2(0.0, 0.30)]), Vector3.ZERO, paper, 8 if s.low else 11); s.post(Vector3(0, -0.262, 0), 0.03, 0.195, "bamboo", 8 if s.low else 11); s.at = was


static func _queue(s, _r, _look, _p, on: bool) -> void:
	s.turned(PackedVector2Array([Vector2(0.17, 0), Vector2(0.15, 0.05), Vector2(0.04, 0.08), Vector2(0.035, 0.84), Vector2(0.06, 0.88), Vector2(0.05, 0.96), Vector2(0, 0.99)]), Vector3.ZERO, "gold", 9); var rope := PackedVector3Array(); for k in 7: var u := k / 6.0; rope.append(Vector3(0, 0.84 - 0.22 * sin(PI * u), 0.96 * u))
	if on: s.tube(rope, 0.026, "red_paint", 6)
	s.solid(Vector3(0.24, 1.0, 0.24), Vector3(0, 0.5, 0))


# ------------------------------------------------------------------ boots, hats, a bed

static func _boots(parent: Node3D, at: Callable, made: Dictionary) -> void:
	var p := before(made, "Boots", -2.9, 1.7); var n := _own(parent, "left boots", _left, at.call(p.x, p.z), made["Boots"].rotation.y + 0.25, "LeftBoots"); made["LeftBoots"] = n; _says(n, "LEFT BOOTS\nthe right ones went\nto the Spires", Vector3(0, 0.46, 0.565), 0.0016)


## One boot, toe to +z, standing here. (All of them left ones, if you look.)
static func _boot(s, big: float, leather: String, turn: Basis, at: Vector3) -> void:
	var was: Transform3D = s.at; s.at = was * Transform3D(turn.scaled(Vector3.ONE * big), at); s.turned(PackedVector2Array([Vector2(0.085, 0.05), Vector2(0.088, 0.20), Vector2(0.10, 0.34), Vector2(0.085, 0.345), Vector2(0.07, 0.22)]), Vector3(0, 0, -0.03), leather, 9); s.egg(Vector3(-0.012, 0.055, 0.09), Vector3(0.082, 0.065, 0.145), leather, Basis(Vector3.UP, -0.14), 9, 6)
	s.box(Vector3(0.15, 0.025, 0.30), Vector3(-0.005, 0.0, 0.055), "dark", Basis(Vector3.UP, -0.08)); s.post(Vector3(0, 0.325, -0.03), 0.05, 0.112, "fur", 9); s.at = was


static func _left(s, r: RandomNumberGenerator, _look, _p) -> void:
	for k in 4: var y := 0.10 + 0.19 * k; s.box(Vector3(1.5 + 0.04 * k, 0.17, 0.05), Vector3(0, y, 0.50 + 0.012 * k), "wood"); s.box(Vector3(1.5 + 0.04 * k, 0.17, 0.05), Vector3(0, y, -0.50 - 0.012 * k), "wood"); s.box(Vector3(0.05, 0.17, 1.0), Vector3(0.75 + 0.02 * k, y, 0), "wood"); s.box(Vector3(0.05, 0.17, 1.0), Vector3(-0.75 - 0.02 * k, y, 0), "wood")
	s.solid(Vector3(1.6, 0.95, 1.1), Vector3(0, 0.47, 0))
	var skins := ["bark", "cloth", "dark", "wood", "cloth_blue", "red_paint", "fur"]
	for k in (8 if s.low else 16): var a := k * 2.4; var d := 0.60 * sqrt(k / 16.0); _boot(s, r.randf_range(0.9, 1.25), skins[k % 7], Basis.from_euler(Vector3(r.randf_range(-1.5, 1.5), r.randf() * 6.0, r.randf_range(-0.9, 0.9))), Vector3(cos(a) * d, 0.80 - 0.30 * d, sin(a) * d * 0.62))
	_boot(s, 1.3, "bark", Basis(Vector3.UP, 0.6), Vector3(1.12, 0.03, 0.34)); _boot(s, 1.05, "cloth", Basis(Vector3.UP, -0.9) * Basis(Vector3.BACK, 1.5), Vector3(-1.10, 0.09, 0.5))


static func _hats(s, r: RandomNumberGenerator, _look, _p) -> void:
	for x: float in [-1.5, 1.5]: s.beam(Vector3(x, -0.3, 0), Vector3(x, 2.75, 0), 0.10, 0.10, "bark")
	for y in [0.82, 1.42]: s.box(Vector3(3.1, 0.14, 0.05), Vector3(0, y, 0.03), "wood")
	s.box(Vector3(1.9, 0.62, 0.05), Vector3(0, 2.33, 0.0), "wood"); s.box(Vector3(3.3, 0.07, 0.30), Vector3(0, 2.72, 0), "wood"); s.egg(Vector3(0.1, 2.77, 0), Vector3(1.55, 0.07, 0.16), "snow", Basis(), 14, 5); s.solid(Vector3(3.1, 2.6, 0.16), Vector3(0, 1.3, 0))
	for k in HATS.size():
		@warning_ignore("integer_division")
		var x := -1.22 + 0.488 * (k % 6); var y := 1.50 if k < 6 else 0.90; s.beam(Vector3(x, y, 0.05), Vector3(x, y + 0.03, 0.17), 0.03, 0.03, "bark"); if k == 8: continue      # (that one's his)
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, r.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, 0.95 + r.randf_range(-0.12, 0.12)), Vector3(x, y - 0.03, 0.11)); _hat(s, HATS[k][0], int(HATS[k][1])); s.at = was


static func _hat(s, cloth: String, kind: int) -> void:
	match kind:
		0: s.turned(PackedVector2Array([Vector2(0.27, 0), Vector2(0.20, 0.055), Vector2(0.10, 0.12), Vector2(0.0, 0.17)]), Vector3.ZERO, cloth, 14)
		1: s.turned(PackedVector2Array([Vector2(0.21, 0), Vector2(0.20, 0.015), Vector2(0.115, 0.02), Vector2(0.105, 0.14), Vector2(0.05, 0.16), Vector2(0, 0.15)]), Vector3.ZERO, cloth, 14); s.post(Vector3(0, 0.02, 0), 0.03, 0.119, "dark", 12)
		2: s.turned(PackedVector2Array([Vector2(0.13, 0), Vector2(0.135, 0.09), Vector2(0.10, 0.10), Vector2(0, 0.10)]), Vector3.ZERO, cloth, 12); s.egg(Vector3(0, 0.12, 0), Vector3(0.022, 0.022, 0.022), "red_paint", Basis(), 7, 5)
		3: s.egg(Vector3(0, 0.05, 0), Vector3(0.14, 0.13, 0.14), cloth, Basis(), 12, 7); s.post(Vector3(0, -0.01, 0), 0.055, 0.15, "fur", 11); s.egg(Vector3(0, 0.20, 0), Vector3(0.045, 0.045, 0.045), "cream", Basis(), 8, 6)
		4: s.turned(PackedVector2Array([Vector2(0.19, 0), Vector2(0.185, 0.015), Vector2(0.11, 0.02), Vector2(0.115, 0.27), Vector2(0, 0.275)]), Vector3.ZERO, cloth, 13); s.post(Vector3(0, 0.02, 0), 0.05, 0.114, "red_paint", 12)
		_: s.turned(PackedVector2Array([Vector2(0.34, -0.02), Vector2(0.25, 0.01), Vector2(0.12, 0.03), Vector2(0.10, 0.10), Vector2(0, 0.12)]), Vector3.ZERO, cloth, 14); s.post(Vector3(0, 0.03, 0), 0.03, 0.118, "cloth", 12)


static func _bed(s, _r, _look, _p) -> void:
	for x: float in [-0.70, 0.70]: s.beam(Vector3(x, 0, -0.98), Vector3(x, 1.72, -0.98), 0.10, 0.10, "red_paint"); s.beam(Vector3(x, 0, 0.98), Vector3(x, 0.72, 0.98), 0.10, 0.10, "red_paint"); s.box(Vector3(0.07, 0.16, 1.9), Vector3(x, 0.34, 0), "wood")
	s.box(Vector3(1.4, 0.62, 0.06), Vector3(0, 1.42, -0.98), "wood"); s.box(Vector3(1.4, 0.34, 0.06), Vector3(0, 0.46, 0.98), "wood"); s.box(Vector3(1.32, 0.06, 1.9), Vector3(0, 0.33, 0), "wood"); s.egg(Vector3(0, 0.44, 0), Vector3(0.68, 0.15, 0.97), "cream", Basis(), 14, 7)
	s.egg(Vector3(0, 0.52, 0.20), Vector3(0.74, 0.15, 0.78), "quilt", Basis(), 16, 8); s.egg(Vector3(-0.05, 0.60, -0.70), Vector3(0.36, 0.11, 0.20), "cloth", Basis(Vector3.UP, 0.15), 12, 6); s.egg(Vector3(0.22, 0.64, 0.62), Vector3(0.38, 0.06, 0.26), "snow", Basis(), 12, 5); s.egg(Vector3(0, 1.75, -0.98), Vector3(0.74, 0.05, 0.08), "snow", Basis(), 10, 5)
	s.solid(Vector3(1.4, 0.62, 1.96), Vector3(0, 0.31, 0)); s.solid(Vector3(1.5, 1.7, 0.12), Vector3(0, 0.85, -0.98)); s.egg(Vector3(0.95, 0.09, 0.3), Vector3(0.13, 0.05, 0.07), "cloth_blue", Basis(Vector3.UP, 1.3), 8, 5); s.egg(Vector3(0.98, 0.09, 0.08), Vector3(0.13, 0.05, 0.07), "cloth_blue", Basis(Vector3.UP, 1.7), 8, 5)      # (slippers)


static func _line_post(s, _r, _look, _p) -> void: s.post(Vector3(0, -0.4, 0), 2.9, 0.06, "bark", 7); s.beam(Vector3(-0.3, 2.34, 0), Vector3(0.3, 2.34, 0), 0.07, 0.07, "bark"); s.solid(Vector3(0.18, 2.4, 0.18), Vector3(0, 1.2, 0))


# ------------------------------------------------------------------ which way

## What it says, and which way it points (0 east, a quarter turn north).
const WAYS := [["THE SPIRES (cold)", 0.42], ["MONK FOREST (shh)", PI + 0.40], ["WIND-BELL (follow the noise)", PI - 0.62], ["A WARM BED (up)", PI * 0.5 + 0.4]]

static func _which(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.stand(Vector3(0.44, 0.24, 0.44), Vector3(0, -0.06, 0), "quoin"); s.post(Vector3(0, 0, 0), 2.95, 0.075, "bark", 8); s.egg(Vector3(0, 2.98, 0), Vector3(0.15, 0.09, 0.15), "snow", Basis(), 9, 5); s.solid(Vector3(0.26, 2.6, 0.26), Vector3(0, 1.3, 0)); var was: Transform3D = s.at
	for k in WAYS.size():
		s.at = was * Transform3D(Basis(Vector3.UP, WAYS[k][1]) * Basis(Vector3.BACK, r.randf_range(-0.04, 0.04)), Vector3(0, 2.62 - 0.36 * k, 0)); s.box(Vector3(1.32, 0.27, 0.045), Vector3(0.62, 0, 0), "wood"); var tip := PackedVector2Array([Vector2(1.28, -0.135), Vector2(1.46, 0.0), Vector2(1.28, 0.135)])
		s.quad(Vector3(tip[0].x, tip[0].y, 0.0225), Vector3(tip[1].x, tip[1].y, 0.0225), Vector3(tip[1].x, tip[1].y, 0.0225), Vector3(tip[2].x, tip[2].y, 0.0225), "wood"); s.quad(Vector3(tip[2].x, tip[2].y, -0.0225), Vector3(tip[1].x, tip[1].y, -0.0225), Vector3(tip[1].x, tip[1].y, -0.0225), Vector3(tip[0].x, tip[0].y, -0.0225), "wood")
		s.egg(Vector3(0.62, 0.15, 0), Vector3(0.60, 0.03, 0.045), "snow", Basis(), 10, 4)
	s.at = was
