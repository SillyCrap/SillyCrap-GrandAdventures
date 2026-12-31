extends Node3D
## Wind-Bell Fortress (docs/lantern-pass.md; docs/WIND_BELL_COW_FOLK.md): the cow folk's fort on the crag over Lantern Pass. saddle_land.gd is the ground, tools/land/sculpt_saddle.py the rock,
## wind_bell_folk.gd who lives in it. "Built by cows, run by cows, and defended by a great many bells. Nobody has ever sneaked up on it. Twice."
## Everything that goes up goes up on a ramp: a cow'll climb anything, but not stairs. This node sees to what the wind does here (_process): the mill, the churn, the sock, the goat.

const LAND := preload("res://scripts/world/saddle_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const RAMPART := preload("res://scripts/buildings/rampart.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const JOINS := preload("res://scripts/buildings/joins.gd")
const BELL := preload("res://scripts/props/great_bell.gd")
const PLACE := {"snow": 0.9, "cold": 1.0, "green": 0.03, "wet": 0.0, "mud": 0.0, "water": 0.0, "rock": 0.8, "wind": 0.9}
const G := LAND.CRAG                       # the yard
const HIGH := 3.6                          # and from there up to the walk
## The middle of the wall, all the way round. (The great bell stands on the tower at 3, what makes the most noise on the one at 1.)
const WALL := [Vector3(-88.8, G, -531.6), Vector3(-98.0, G, -537.0), Vector3(-108.0, G, -535.2), Vector3(-110.4, G, -524.6), Vector3(-110.0, G, -512.6), Vector3(-101.0, G, -507.6), Vector3(-89.2, G, -511.6)]
const GATE := Vector2(-88.98, -522.0)
const FIRE := Vector3(-98.6, G, -525.2)
const HOME := Vector2(-98.0, -515.1)       # the big house
const MILL := Vector2(-106.4, -516.2)
const HUB := 11.4                          # how high over the yard the sails turn
const STAND := Vector3(-93.8, 315.0, -529.0)       # Copper Nose's stall: x, which way, z
## Up to the walk, in the corner by the great bell: along the wall from its corner (2), and into the yard from it.
const RISE := {"foot": 5.0, "turn": 2.3, "head": 4.9, "outer": 2.55, "inner": 4.55, "wide": 1.95}
## Where it's flagged: what they keep swept.
const YARD := [Vector2(-91.2, -520.2), Vector2(-91.2, -524.0), Vector2(-93.0, -527.6), Vector2(-97.4, -530.4), Vector2(-102.0, -529.6), Vector2(-103.4, -525.6), Vector2(-104.6, -521.4), Vector2(-102.0, -519.6), Vector2(-96.4, -520.4)]
const SAILS := 8
var bell: Node3D; var wheel: Node3D; var rod: Node3D; var sock: Array[Node3D] = []; var goat: Node3D; var pole: Node3D
var _turned := 0.0; var _pace := 0.3; var _blow := Vector3(4, 0, 0); var _ask := 0.0; var _churn: AudioStreamPlayer3D


## Where the wish ferry comes alongside (pass_lights.gd): a gap in the battlements over the town. [out]: how far out from the wall's middle, besides half of it.
const LANDING := 6.2                       # metres from the corner at 1
static func landing(out := 0.0) -> Vector3: var way: Vector3 = (WALL[2] - WALL[1]).normalized(); return WALL[1] + way * LANDING + Vector3(way.z, 0, -way.x) * -1.0 * (1.5 + out) + Vector3.UP * HIGH
static func landing_turn() -> float: var way: Vector3 = (WALL[2] - WALL[1]).normalized(); return atan2(way.z, -way.x)
static func on(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, G + up, p.y)
## The corner the ramp's in: x along the wall back to its corner, z into the yard.
static func corner() -> Transform3D: var x: Vector3 = (WALL[2] - WALL[3]).normalized(); return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), WALL[2])


static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	var me: Node3D = load("res://scripts/world/wind_bell.gd").new(); me.name = "WindBellFortress"; parent.add_child(me); made["Fort"] = me
	return [["Rampart", func(): me._rampart(ground, made)], ["Hoofway", func(): me._hoofway(made)], ["GreatBell", func(): me._great_bell(made)], ["Keep", func(): me._keep(made)], ["Mill", func(): me._mill_up(made)], ["Noise", func(): me._noise(made)], ["Strings", func(): me._strings(made)], ["Yard", func(): me._yard(made)], ["Parapet", func(): me._parapets(ground, made)], ["Quiet", func(): me._quiet(ground, made)]]


func _own(key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 90.0, order := {}) -> Node3D:
	var o := {"style": "workshop", "place": PLACE, "seed": 6, "age": 0.5, "colours": {"hewn": Color("8b9095"), "quoin": Color("a3a59c"), "dark": Color("0a0a0c")}}; o.merge(order, true); var n := MAKER.own(key, o, draw, far); n.name = called; n.position = at; n.rotation.y = turn; add_child(n); return n

static func _says(on_: Node3D, text: String, at: Vector3, size: float, tint := Color("f3dfb2"), far := 34.0) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = size; l.outline_size = 0; l.modulate = tint; l.position = at; l.visibility_range_end = far; l.double_sided = false; on_.add_child(l)


# ------------------------------------------------------------------ the wall

func _rampart(ground: Callable, made: Dictionary) -> void:
	var up := corner() * Vector3(-RISE.head - 0.85, 0, 1.0); var bed := func(x: float, z: float) -> float: return maxf(ground.call(x, z), G - 3.6)
	made["Rampart"] = RAMPART.put(self, WALL, {"high": HIGH, "wide": 2.7, "seed": 7, "bed": bed, "cliff": true, "towers": [1, 3], "openings": [Vector2(up.x, up.z)], "landings": [Vector2(landing(-1.5).x, landing(-1.5).z)],
		"tops": [{"at": Vector2(WALL[3].x, WALL[3].z), "order": {"style": ""}}, {"at": Vector2(WALL[1].x, WALL[1].z), "over": -1.7, "order": {"style": "pavilion", "sides": 0, "bays": 1, "deep": 1, "bay": 2.9, "storeys": 1, "high": 2.7, "roof": "pyramid", "tiles": "red", "base": 0.0, "open": true, "seed": 5, "ways": [0, 1, 2, 3], "pieces": {"hanging": "bell"}}}], "place": PLACE, "flags": 7.5, "colours": {"brick": Color("868a8d"), "stone": Color("83888c")},
		"gates": [{"at": GATE, "wide": 3.8, "rise": 1.2, "name": "WIND-BELL FORTRESS", "hall": {"style": "gatehouse", "bays": 3, "bay": 2.0, "tiles": "grey", "high": 2.7, "pieces": {"hanging": "bell"}, "lit": 1.0}}]})


## Two lengths of ramp with a landing between them, on a scaffold: wide enough for somebody with hips.
func _hoofway(made: Dictionary) -> void:
	var at := corner(); made["Hoofway"] = _own("hoofway", _ramps, at.origin, 0.0, "Hoofway", 70.0); made["Hoofway"].transform = at


static func hoofway() -> Array:
	var q := corner(); var half: float = HIGH * (RISE.foot - RISE.turn) / (RISE.foot - RISE.turn + RISE.head - RISE.turn)
	return [Vector3(-RISE.foot - 0.8, 0.05, RISE.inner + 1.0), Vector3(-RISE.foot, 0.05, RISE.inner), Vector3(-RISE.turn, half, RISE.inner), Vector3(-RISE.turn + 1.0, half, RISE.inner), Vector3(-RISE.turn + 1.0, half, RISE.outer), Vector3(-RISE.turn, half, RISE.outer), Vector3(-RISE.head, HIGH, RISE.outer), Vector3(-RISE.head - 0.85, HIGH, RISE.outer), Vector3(-RISE.head - 0.85, HIGH, 0.0)].map(func(p): return q * p)


static func _ramps(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var W: float = RISE.wide; var half: float = HIGH * (RISE.foot - RISE.turn) / (RISE.foot - RISE.turn + RISE.head - RISE.turn); var a := Vector3(-RISE.foot, 0, RISE.inner); var b := Vector3(-RISE.turn, half, RISE.inner); var c := Vector3(-RISE.turn, half, RISE.outer); var d := Vector3(-RISE.head, HIGH, RISE.outer)
	for q in [[a, b], [c, d]]:
		var u: Vector3 = q[0]; var v: Vector3 = q[1]; var way := (v - u).normalized(); var up := way.cross(Vector3.BACK) if way.x > 0.0 else Vector3.BACK.cross(way); var turn := Basis(way, up, way.cross(up)); var long := u.distance_to(v); s.ramp(u, v, W)
		for z in [-0.72, 0.0, 0.72]: s.beam(u + Vector3(0, -0.20, z), v + Vector3(0, -0.20, z), 0.14, 0.18, "bark")
		var many := int(long / 0.29); for k in many: s.box(Vector3(long / many - 0.02, 0.07, W + r.randf_range(-0.05, 0.05)), u.lerp(v, (k + 0.5) / many) - up * 0.045, "floor", turn * Basis(Vector3.UP, r.randf_range(-0.012, 0.012)))
		if not s.low: for k in int(long / 0.72): s.box(Vector3(0.07, 0.055, W - 0.16), u.lerp(v, (k + 0.7) * 0.72 / long) + up * 0.012, "bark", turn)      # (something to put a hoof against)
	var land := Vector3(-RISE.turn + 1.0, half, (RISE.inner + RISE.outer) * 0.5); var broad: float = RISE.inner - RISE.outer + W
	for k in 7: s.box(Vector3(0.275, 0.07, broad), land + Vector3(-1.0 + (k + 0.5) * 0.286, -0.045, 0), "floor")
	s.solid(Vector3(2.0, 0.3, broad), land + Vector3(0, -0.15, 0)); var top := Vector3(-RISE.head - 0.87, HIGH, RISE.outer)
	for k in 6: s.box(Vector3(0.28, 0.07, W + 0.5), top + Vector3(-0.72 + k * 0.29, -0.045, -0.2), "floor")
	s.solid(Vector3(1.74, 0.3, W + 0.6), top + Vector3(0, -0.15, -0.25))
	# what holds it up
	for q in [[a.lerp(b, 0.45), 0.85], [a.lerp(b, 0.45), -0.85], [b + Vector3(1.85, 0, 0), 0.85], [b, 0.85], [c.lerp(d, 0.55), 0.85], [d + Vector3(-0.1, 0, 0), 0.85], [d + Vector3(-1.55, 0, 0), 0.85], [c + Vector3(1.85, 0, 0), 0.0]]:
		var foot: Vector3 = q[0] + Vector3(0, 0, q[1]); s.beam(Vector3(foot.x, -0.4, foot.z), Vector3(foot.x, foot.y + 1.02, foot.z) if q[1] > 0.0 else Vector3(foot.x, foot.y - 0.2, foot.z), 0.17, 0.17, "bark")
	s.beam(Vector3(b.x, 0.2, b.z + 0.86), Vector3(b.x + 1.85, half - 0.3, b.z + 0.86), 0.09, 0.09, "bark"); s.beam(Vector3(b.x + 1.85, 0.2, b.z + 0.86), Vector3(b.x, half - 0.3, b.z + 0.86), 0.09, 0.09, "bark"); s.beam(Vector3(d.x - 0.1, half + 0.9, d.z + 0.86), Vector3(d.x - 1.55, HIGH - 0.3, d.z + 0.86), 0.09, 0.09, "bark")
	# and what you hold on to: outside the lower length and its landing, and between that and the upper
	var e := W * 0.5 - 0.02
	for q in [[a, b, e], [b, b + Vector3(1.9, 0, 0), e], [c, d, e], [d, d + Vector3(-1.72, 0, 0), e]]:
		var u: Vector3 = q[0] + Vector3(0, 0, q[2]); var v: Vector3 = q[1] + Vector3(0, 0, q[2]); for y in [0.52, 0.98]: s.beam(u + Vector3.UP * y, v + Vector3.UP * y, 0.075, 0.09, "red_paint")
		var n := maxi(1, roundi(u.distance_to(v) / 1.2)); for k in n + 1: s.box(Vector3(0.10, 1.06, 0.10), u.lerp(v, float(k) / n) + Vector3.UP * 0.50, "red_paint")
		s.hull(PackedVector3Array([u, v, u + Vector3(0, 1.1, 0), v + Vector3(0, 1.1, 0), u + Vector3(0, 0, 0.08), v + Vector3(0, 0, 0.08), u + Vector3(0, 1.1, 0.08), v + Vector3(0, 1.1, 0.08)]))
	var x := b.x + 1.93; for y in [0.52, 0.98]: s.beam(Vector3(x, half + y, c.z - 0.9), Vector3(x, half + y, b.z + e), 0.075, 0.09, "red_paint")
	s.solid(Vector3(0.1, 1.2, broad), Vector3(x, half + 0.6, land.z)); x = d.x - 1.76
	for y in [0.52, 0.98]: s.beam(Vector3(x, HIGH + y, d.z - 0.5), Vector3(x, HIGH + y, d.z + e), 0.075, 0.09, "red_paint")
	s.solid(Vector3(0.1, 1.2, 1.5), Vector3(x, HIGH + 0.6, d.z + 0.2))


# ------------------------------------------------------------------ the bell

## Three tonnes of it on a frame, on the tower that looks down the road. (great_bell.gd: nobody plays it, you run into it.)
func _great_bell(made: Dictionary) -> void:
	bell = BELL.new().build(WALL[3] + Vector3.UP * HIGH, {"name": "GreatWindBell", "note": 0.62, "big": 1.8, "turn": deg_to_rad(101.0), "frame": ["wind-bell's gantry", _gantry], "order": {"style": "workshop", "seed": 5, "place": PLACE, "age": 0.6, "colours": {"dark": Color("2a231d")}}}); add_child(bell); made["GreatBell"] = bell
	var plate := _own("ring me", _plate.bind(1.5, 0.42), WALL[3] + bell.basis * Vector3(1.95, HIGH + 1.55, 0.95), bell.rotation.y, "RingMe", 30.0); _says(plate, "PLEASE DO NOT\nRUN INTO THE BELL.\nIT ENJOYS IT.", Vector3(0, 0, 0.035), 0.0019)


static func _plate(s, _r, _look, _p, wide: float, high: float) -> void: s.box(Vector3(wide * 0.62, high, 0.05), Vector3.ZERO, "wood"); s.box(Vector3(wide * 0.62 + 0.08, 0.05, 0.09), Vector3(0, high * 0.5, 0), "snow")


static func _gantry(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; const Y := 5.36
	for e: float in [-1.0, 1.0]:
		s.box(Vector3(0.66, 0.34, 3.30), Vector3(e * 2.02, 0.16, 0), "bark"); s.solid(Vector3(0.62, 3.2, 0.7), Vector3(e * 2.0, 1.6, 0))
		for z: float in [-1.0, 1.0]:
			s.beam(Vector3(e * 2.02, 0.2, z * 1.36), Vector3(e * 1.86, Y + 0.20, z * 0.24), 0.34, 0.36, "bark"); s.beam(Vector3(e * 1.98, 1.7, z * 0.98), Vector3(e * 1.98, 1.7, 0), 0.18, 0.22, "bark"); s.solid(Vector3(0.44, 1.2, 0.8), Vector3(e * 2.0, 0.6, z * 1.15))
			s.box(Vector3(0.42, 0.50, 0.10), Vector3(e * 2.02, 0.44, z * 1.52), "bronze")
		s.beam(Vector3(e * 1.9, 3.75, 0), Vector3(e * 0.92, Y - 0.1, 0), 0.20, 0.24, "bark"); s.box(Vector3(0.16, 0.44, 0.52), Vector3(e * 2.62, Y + 0.05, 0), "bronze")
		if not s.low:
			for k in 3:
				var coil := PackedVector3Array(); for j in 15: var a := TAU * j / 14.0; coil.append(Vector3(e * 1.86 + (k - 1) * 0.10, Y + 0.05 + sin(a) * 0.31, cos(a) * 0.33))
				s.tube(coil, 0.042, "rope", 5)
	s.beam(Vector3(-2.62, Y + 0.05, 0), Vector3(2.62, Y + 0.05, 0), 0.46, 0.50, "bark"); s.box(Vector3(4.7, 0.13, 0.42), Vector3(0, Y + 0.34, 0), "snow")
	for k in 5:
		var coil := PackedVector3Array(); for j in 13: var a := TAU * j / 12.0; coil.append(Vector3((k - 2) * 0.115, Y + 0.05 + sin(a) * 0.33, cos(a) * 0.35))
		if not s.low: s.tube(coil, 0.052, "rope", 5)
	for x in [-1.25, 1.25]: s.hang(Y - 0.2, 0.7, 0.4); s.tube(PackedVector3Array([Vector3(x, Y - 0.2, 0.1), Vector3(x + 0.04, Y - 1.5, 0.12)]), 0.022, "rope", 4); s.turned(PackedVector2Array([Vector2(0.03, 0.24), Vector2(0.07, 0.18), Vector2(0.085, 0.0), Vector2(0.0, -0.01)]), Vector3(x + 0.04, Y - 1.75, 0.12), "red_paint", 7); s.unhang()
	if r.randf() > 2.0: return


# ------------------------------------------------------------------ the big house

func _keep(made: Dictionary) -> void:
	var turn := deg_to_rad(198.7); var b: Node3D = MAKER.make({"style": "temple", "seed": 23, "shape": "plain", "bays": 3, "bay": 2.4, "deep": 2, "storeys": 3, "high": 2.9, "shrink": 0.10, "roof": "hip_gable", "tiles": "grey", "balcony": 1.0, "balcony_wide": 1.5, "walk_in": true, "lit": 1.0, "rich": 0.55, "garden": 0.0, "base": 0.16, "name": "KNOCK QUIETLY", "place": PLACE, "pieces": {"hanging": "bell", "path": "none"}, "has": {"yard": false, "street": false, "guard": false, "bank": false}, "stairs": false})
	b.name = "BellHall"; b.position = on(HOME, 0.05); b.rotation.y = turn; add_child(b); made["BellHall"] = b; var top: float = b.get_meta("size").y
	# on top of it: somebody has to look out, and nobody can hear him
	var crow := _own("crow's nest", _nest, b.position + Vector3.UP * (top - 1.05), turn, "Lookout", 130.0); _says(crow, "VERY LOUD", Vector3(0, 1.02, 0.985), 0.0042, Color("ffe6b0"), 60.0); made["Lookout"] = crow
	pole = Node3D.new(); pole.name = "Windsock"; pole.position = crow.position + Vector3.UP * 4.55; add_child(pole); var on_ := pole
	for k in 5:
		var n := Node3D.new(); n.position = Vector3(0.10 if k == 0 else 0.40, 0, 0); on_.add_child(n); sock.append(n); on_ = n; var bit := MAKER.own("windsock %d" % k, {"style": "workshop", "place": PLACE, "seed": 2, "snow": 0.0}, _sock.bind(k), 150.0); n.add_child(bit)


static func _nest(s, r: RandomNumberGenerator, look: Dictionary, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; s.box(Vector3(2.1, 1.7, 1.9), Vector3(0, 0.25, 0), "wood"); s.box(Vector3(2.3, 0.12, 2.1), Vector3(0, 1.14, 0), "trim"); s.box(Vector3(1.5, 0.42, 0.06), Vector3(0, 1.02 - 0.0, 0.95), "sign")
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.82, 0.82]: s.post(Vector3(x, 1.16, z), 1.62, 0.075, "red_paint", 8)
		s.beam(Vector3(x, 1.62, -0.82), Vector3(x, 1.62, 0.82), 0.07, 0.08, "red_paint")
	for z: float in [-0.82, 0.82]: s.beam(Vector3(-0.92, 1.62, z), Vector3(0.92, 1.62, z), 0.07, 0.08, "red_paint")
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, 2.78, 0)); MAKER._hipped(s, 2.35, 2.15, 0.0, 0.0, 0.05, 0.85, 0.24, 0.32); s.at = was
	var P = load("res://scripts/buildings/pieces.gd")
	for x: float in [-1.12, 1.12]: for z: float in [-1.02, 1.02]: s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3(x, 2.74, z)); s.hang(0.0, 0.0, 0.5); P._hanging_bell(s, Vector3.ONE, r, look); s.unhang()
	s.at = was; s.post(Vector3(0, 3.4, 0), 1.35, 0.035, "dark", 7); s.egg(Vector3(0, 4.80, 0), Vector3(0.07, 0.07, 0.07), "gold", Basis.IDENTITY, 8, 6)


static func _sock(s, _r, _look, _p, k: int) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var a := lerpf(0.21, 0.10, k / 5.0); var b := lerpf(0.21, 0.10, (k + 1) / 5.0); var n := 6 if s.low else 12; var rows := []
	for q in [[0.0, a], [0.20, (a + b) * 0.5 * 1.06], [0.415, b]]: rows.append(range(n + 1).map(func(i): var t: float = TAU * i / n; return Vector3(q[0], sin(t) * q[1], cos(t) * q[1])))
	var dye := "red_paint" if k % 2 == 0 else "cream"; s.sheet(rows, dye); s.sheet(rows, dye, true)
	if k == 0: s.tube(PackedVector3Array(range(n + 1).map(func(i): var t: float = TAU * i / n; return Vector3(0.0, sin(t) * 0.215, cos(t) * 0.215))), 0.014, "dark", 5); s.beam(Vector3(-0.10, 0, 0), Vector3(0.0, 0.2, 0), 0.02, 0.02, "dark"); s.beam(Vector3(-0.10, 0, 0), Vector3(0.0, -0.2, 0), 0.02, 0.02, "dark")


# ------------------------------------------------------------------ the mill: it churns

const FACES := 262.0                       # which way the sails look: into the wind
func _mill_up(made: Dictionary) -> void:
	var m := _own("wind-bell's mill", _mill, on(MILL), 0.0, "Mill", 150.0); made["Mill"] = m; var turn := deg_to_rad(FACES); var face := Vector3(sin(turn), 0, cos(turn))
	wheel = Node3D.new(); wheel.name = "WindWheel"; wheel.position = on(MILL, HUB) + face * 2.75; wheel.rotation.y = turn; add_child(wheel); made["WindWheel"] = wheel
	var sails := MAKER.own("wind-bell's sails", {"style": "workshop", "place": PLACE, "seed": 4, "snow": 0.0}, _sails, 170.0); sails.name = "Sails"; wheel.add_child(sails)
	goat = _own("weather goat", _weather_goat, on(MILL, HUB + 3.35), 0.0, "WeatherGoat", 120.0); made["WeatherGoat"] = goat
	var tub := _own("cloud churn", _tub, on(MILL + Vector2(2.7, -3.9)), deg_to_rad(150.0), "Churn", 60.0); _says(tub, "CLOUD BUTTER\nWHIPPED BY WEATHER", Vector3(0, 0.62, 0.575), 0.0023)
	rod = _own("cloud churn's rod", _dash, tub.position, 0.0, "Dasher", 60.0); made["Churn"] = tub; _churn = AudioStreamPlayer3D.new(); _churn.stream = load("res://scripts/synth.gd").glug() if load("res://scripts/synth.gd").has_method("glug") else null; _churn.bus = &"SFX"; _churn.unit_size = 3.0; _churn.max_distance = 16.0; _churn.volume_db = -14.0; tub.add_child(_churn)


## Stone as high as a cow, boards from there up, and a cap.
static func _mill(s, r: RandomNumberGenerator, look: Dictionary, _p) -> void:
	s.floor_y = -0.3; s.storey = 7.0; const N := 8; var turn := Basis(Vector3.UP, deg_to_rad(FACES)); s.prism(N, 2.55, -0.5, 1.7, "rubble", 2.34); s.prism(N, 2.46, 1.66, 1.86, "bark", 2.44)
	s.solid(Vector3(4.5, 14.0, 4.5), Vector3(0, 6.5, 0)); s.prism(N, 2.24, 1.8, HUB + 0.9, "wood", 1.52)
	for k in N:
		var a := TAU * (k + 0.5) / N; var out := Vector3(sin(a), 0, cos(a)); s.beam(out * 2.27 + Vector3.UP * 1.7, out * 1.54 + Vector3.UP * (HUB + 0.9), 0.15, 0.15, "bark")
		if not s.low: for j in 9: var y := 2.7 + j * 1.05; var wide := lerpf(2.24, 1.52, (y - 1.8) / (HUB - 0.9)); var b := TAU * k / N; var o := Vector3(sin(b), 0, cos(b)); s.box(Vector3(wide * 0.80, 0.045, 0.05), o * wide * cos(PI / N) * 1.005 + Vector3.UP * y, "bark", Basis(Vector3.UP, b))
	# round it, over your head, where you see to the sails from
	s.prism(16, 2.95, 6.0, 6.14, "floor", 2.95); for k in 16: var a := TAU * k / 16.0; var o := Vector3(sin(a), 0, cos(a)); s.box(Vector3(0.07, 0.95, 0.07), o * 2.84 + Vector3.UP * 6.6, "red_paint")
	for k in 8: var a := TAU * k / 8.0; var o := Vector3(sin(a), 0, cos(a)); s.beam(o * 1.95 + Vector3.UP * 5.0, o * 2.75 + Vector3.UP * 6.0, 0.10, 0.12, "bark")
	for y in [6.62, 7.02]: s.tube(PackedVector3Array(range(17).map(func(k): var a: float = TAU * k / 16.0; return Vector3(sin(a) * 2.84, y, cos(a) * 2.84))), 0.035, "red_paint", 5)
	# the cap, and what comes out of the front of it
	var was: Transform3D = s.at; s.at = was * Transform3D(turn, Vector3(0, HUB - 0.55, 0)); s.box(Vector3(2.5, 1.3, 3.5), Vector3(0, 0.55, 0.05), "wood"); for x in [-1.27, 1.27]: s.box(Vector3(0.12, 1.36, 0.16), Vector3(x, 0.55, 1.82), "trim")
	s.box(Vector3(1.1, 1.0, 0.06), Vector3(0, 0.55, 1.83), "dark"); s.tube(PackedVector3Array([Vector3(0, 0.55, -0.6), Vector3(0, 0.55, 2.62)]), 0.19, "bark", 10); s.at = was * Transform3D(turn, Vector3(0, HUB + 0.62, 0)); MAKER._hipped(s, 3.0, 4.0, 0.0, 1.5, 0.05, 1.15, 0.26, 0.40); s.at = was
	# the way in, and a window or two
	s.at = was * Transform3D(Basis(Vector3.UP, deg_to_rad(172.0)), Vector3.ZERO); s.box(Vector3(1.5, 2.2, 0.16), Vector3(0, 1.1, 2.33), "door"); for x in [-0.82, 0.82]: s.box(Vector3(0.18, 2.4, 0.26), Vector3(x, 1.15, 2.33), "bark")
	s.box(Vector3(1.9, 0.20, 0.32), Vector3(0, 2.40, 2.32), "bark"); s.box(Vector3(0.10, 0.10, 0.10), Vector3(0.52, 1.1, 2.45), "bronze")
	for q in [[172.0, 4.1], [82.0, 8.4], [262.0, 4.4], [352.0, 8.4], [172.0, 8.6]]: s.at = was * Transform3D(Basis(Vector3.UP, deg_to_rad(q[0])), Vector3.ZERO); var w := lerpf(2.24, 1.52, (q[1] - 1.8) / (HUB - 0.9)) * 0.93; s.box(Vector3(0.62, 0.72, 0.05), Vector3(0, q[1], w), "lantern"); s.box(Vector3(0.80, 0.10, 0.14), Vector3(0, q[1] - 0.41, w), "bark"); s.box(Vector3(0.80, 0.10, 0.14), Vector3(0, q[1] + 0.41, w), "bark"); s.box(Vector3(0.05, 0.72, 0.09), Vector3(0, q[1], w), "bark")
	s.at = was
	if not s.low: var P = load("res://scripts/buildings/pieces.gd"); for k in 8: var a := TAU * (k + 0.5) / 8.0; s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(1.0, 1.5)), Vector3(sin(a) * 2.86, 5.98, cos(a) * 2.86)); s.hang(0.0, 0.0, 0.5); P._hanging_bell(s, Vector3.ONE, r, look); s.unhang()
	s.at = was


## Eight sails on eight arms, laced on, each blown out a little. They turn about +Z.
static func _sails(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; const FAR := 4.5; var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO); s.prism(12, 0.42, -0.30, 0.34, "bark", 0.36); s.prism(12, 0.45, -0.12, 0.10, "bronze", 0.45); s.at = was; s.egg(Vector3(0, 0, 0.36), Vector3(0.24, 0.24, 0.16), "bronze", Basis.IDENTITY, 12, 6)
	for k in SAILS:
		s.at = was * Transform3D(Basis(Vector3.BACK, TAU * k / SAILS), Vector3.ZERO); s.beam(Vector3(0, 0.2, 0), Vector3(0, FAR + 0.25, 0), 0.13, 0.15, "bark"); var a := 1.45; var b := FAR; var wide := [0.42, 1.95]; var grid := []; var rows := 3 if s.low else 7; var cols := 3 if s.low else 6; var dye: String = ["cream", "cream", "cloth", "cream"][k % 4]
		for i in rows + 1:
			var t := float(i) / rows; var row := []
			for j in cols + 1: var u := float(j) / cols; row.append(Vector3(0.05 + lerpf(wide[0], wide[1], t) * u, lerpf(a, b - 0.55 * u, t) , 0.05 + 0.34 * sin(PI * u) * sin(PI * minf(t * 1.1, 1.0)) + 0.16 * u))
			grid.append(row)
		s.sheet(grid, dye); s.sheet(grid, dye, true); var tip: Vector3 = grid[-1][-1]; var low: Vector3 = grid[0][-1]
		s.beam(Vector3(0, b + 0.02, 0.03), tip + Vector3(0.05, 0.02, -0.02), 0.06, 0.07, "bark"); s.beam(Vector3(0, a - 0.02, 0.03), low + Vector3(0.05, 0, -0.02), 0.06, 0.07, "bark"); s.tube(PackedVector3Array([low, grid[rows / 2][-1], tip]), 0.018, "rope", 4)
		if not s.low: for i in 6: var y := lerpf(a + 0.1, b - 0.1, i / 5.0); s.tube(PackedVector3Array([Vector3(0.10, y, 0.06), Vector3(-0.09, y + 0.05, 0.09), Vector3(-0.09, y + 0.09, -0.08), Vector3(0.09, y + 0.05, -0.05)]), 0.014, "rope", 4)
		s.tube(PackedVector3Array([Vector3(0, FAR + 0.1, 0), Vector3(0, FAR + 0.1, 0).rotated(Vector3.BACK, TAU / SAILS)]), 0.013, "rope", 4)
		if k == 3: s.box(Vector3(0.5, 0.45, 0.02), Vector3(0.95, 3.2, 0.42), "quilt", Basis(Vector3.BACK, r.randf_range(-0.3, 0.3)))      # (mended. With somebody's quilt)
	s.at = was


## Cut out of copper: it looks where the wind comes from, and it isn't impressed.
static func _weather_goat(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; s.post(Vector3(0, -0.6, 0), 1.35, 0.03, "dark", 6); s.beam(Vector3(-0.75, 0.34, 0), Vector3(0.75, 0.34, 0), 0.03, 0.03, "dark"); s.egg(Vector3(0, 0.34, 0), Vector3(0.06, 0.06, 0.06), "gold", Basis.IDENTITY, 8, 6)
	var body := PackedVector2Array([Vector2(-0.52, 0.42), Vector2(-0.44, 0.42), Vector2(-0.40, 0.70), Vector2(-0.18, 0.76), Vector2(0.14, 0.74), Vector2(0.20, 0.42), Vector2(0.28, 0.42), Vector2(0.32, 0.82), Vector2(0.44, 1.00), Vector2(0.62, 0.95), Vector2(0.64, 0.88), Vector2(0.56, 0.84), Vector2(0.70, 0.98), Vector2(0.66, 1.08), Vector2(0.52, 1.16), Vector2(0.36, 1.12), Vector2(0.22, 1.02), Vector2(0.0, 0.98), Vector2(-0.36, 1.00), Vector2(-0.48, 1.10), Vector2(-0.54, 1.04), Vector2(-0.50, 0.92), Vector2(-0.54, 0.74)])
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO); s.slab(PackedVector2Array(Array(body).map(func(q): return Vector2(q.x, -q.y))), -0.018, 0.018, "copper"); s.at = was
	for k in 2: s.tube(PackedVector3Array([Vector3(0.50, 1.13, 0), Vector3(0.40, 1.34 - 0.03 * k, 0.02 * k), Vector3(0.20, 1.40 - 0.05 * k, 0.03 * k), Vector3(0.08, 1.28 - 0.04 * k, 0.03 * k)]), PackedFloat32Array([0.035, 0.03, 0.022, 0.008]), "copper", 6)


static func _tub(s, _r, _look, _p) -> void:
	s.turned(PackedVector2Array([Vector2(0.52, -0.1), Vector2(0.55, 0.0), Vector2(0.50, 0.5), Vector2(0.42, 1.12), Vector2(0.44, 1.14), Vector2(0.44, 1.20), Vector2(0.10, 1.24), Vector2(0.08, 1.24)]), Vector3.ZERO, "wood", 8 if s.low else 20); s.solid(Vector3(1.0, 1.3, 1.0), Vector3(0, 0.6, 0))
	for q in [[0.16, 0.553], [0.62, 0.495], [1.02, 0.448]]: s.turned(PackedVector2Array([Vector2(q[1] - 0.01, -0.03), Vector2(q[1] + 0.012, -0.028), Vector2(q[1] + 0.008, 0.03), Vector2(q[1] - 0.02, 0.032)]), Vector3(0, q[0], 0), "bronze", 8 if s.low else 20)
	s.box(Vector3(0.86, 0.32, 0.03), Vector3(0, 0.62, 0.55), "sign"); s.egg(Vector3(0.30, 0.02, 0.70), Vector3(0.34, 0.05, 0.22), "cream", Basis.IDENTITY, 10, 5); s.egg(Vector3(-0.36, 1.18, 0.20), Vector3(0.12, 0.06, 0.10), "cream", Basis.IDENTITY, 8, 5)

static func _dash(s, _r, _look, _p) -> void: s.post(Vector3(0, 0.8, 0), 2.3, 0.035, "bark", 7); s.box(Vector3(0.9, 0.08, 0.08), Vector3(0, 2.7, 0), "bark"); s.egg(Vector3(0, 1.30, 0), Vector3(0.10, 0.05, 0.10), "cream", Basis.IDENTITY, 8, 5)


# ------------------------------------------------------------------ what else makes a noise

## On the tower over the town: the guns, that fire snow; and by the wall, three bells that say do, re, moo.
func _noise(made: Dictionary) -> void:
	var up: Vector3 = WALL[1] + Vector3.UP * HIGH; var i := 0
	for q in [[Vector2(1.5, -2.0), 158.0], [Vector2(-2.4, -1.6), 214.0]]: var gun = load("res://scripts/props/snow_gun.gd").new().build(up + Vector3(q[0].x, 0, q[0].y), deg_to_rad(q[1]), PLACE); gun.name = "SnowGun%d" % i; add_child(gun); made[gun.name] = gun; i += 1
	var q := Transform3D(Basis(Vector3.UP, deg_to_rad(330.4)), on(Vector2(-92.0, -513.9), 0.0)); var rack := _own("do re moo", _rack, q.origin, q.basis.get_euler().y, "DoReMoo", 60.0); _says(rack, "DO        RE        MOO", Vector3(0, 2.62, 0.16), 0.0032); made["DoReMoo"] = rack
	for k in 3:
		var small: float = [0.62, 0.74, 0.92][k]; var b := BELL.new().build(q * Vector3((k - 1) * 1.28, 2.42 - 2.86 * small, 0), {"name": ["Do", "Re", "Moo"][k], "note": [1.68, 1.5, 1.12][k], "big": small, "turn": q.basis.get_euler().y, "frame": ["no frame", _nothing], "bronze": ["dinner bell", load("res://scripts/world/farm_place.gd")._cowbell], "order": {"style": "workshop", "seed": 3, "place": PLACE, "snow": 0.0}}); add_child(b); made[b.name] = b


static func _nothing(s, _r, _look, _p) -> void: s.box(Vector3(0.02, 0.02, 0.02), Vector3(0, 2.86, 0), "dark")

static func _rack(s, _r, _look, _p) -> void:
	for x: float in [-2.05, 2.05]: s.stand(Vector3(0.22, 2.75, 0.22), Vector3(x, -0.3, 0), "bark"); s.solid(Vector3(0.26, 2.6, 0.26), Vector3(x, 1.3, 0)); for z in [-1.0, 1.0]: s.beam(Vector3(x, 0.0, z * 0.6), Vector3(x, 1.0, 0), 0.11, 0.11, "bark")
	s.beam(Vector3(-2.35, 2.46, 0), Vector3(2.35, 2.46, 0), 0.20, 0.24, "bark"); s.box(Vector3(4.4, 0.10, 0.22), Vector3(0, 2.62, 0), "snow"); s.box(Vector3(3.6, 0.32, 0.05), Vector3(0, 2.62, 0.13), "sign")


## Bells on strings, from everything high to everything else that's high.
func _strings(made: Dictionary) -> void:
	var k := 0; var bell_top: Vector3 = WALL[3] + Vector3.UP * (HIGH + 5.2); var house: Node3D = made["BellHall"]; var eave: float = 7.4; var mill := on(MILL, 5.7)
	for q in [[bell_top + Vector3(0.6, 0, 1.2), mill + Vector3(-1.2, 0.8, -2.4)], [house.transform * Vector3(-4.4, eave, 2.9), WALL[1] + Vector3(0.6, HIGH + 3.0, 3.6)], [house.transform * Vector3(4.4, eave, 2.6), mill + Vector3(2.6, 0.8, 0.3)], [WALL[1] + Vector3(0.6, HIGH + 3.0, 3.6), Vector3(-89.6, G + HIGH + 5.6, -525.4)], [house.transform * Vector3(-4.4, eave, 2.4), Vector3(-89.8, G + HIGH + 5.6, -518.8)], [WALL[1] + Vector3(-3.4, HIGH + 3.0, 1.6), bell_top + Vector3(0.9, 0, -1.2)]]:
		var n := JOINS.string(MAKER, q[0], q[1], "bells" if k != 3 else "prayer_flags", 3 + k, {"place": PLACE}); n.name = "BellString%d" % k; add_child(n); made[n.name] = n; k += 1
	for q in [WALL[1] + Vector3(0.6, HIGH, 3.6), WALL[1] + Vector3(-3.4, HIGH, 1.6)]: _own("bell pole", _pole, q, 0.0, "BellPole", 90.0)

static func _pole(s, _r, _look, _p) -> void: s.post(Vector3(0, -0.2, 0), 3.5, 0.075, "red_paint", 8); s.solid(Vector3(0.18, 3.2, 0.18), Vector3(0, 1.6, 0)); s.turned(PackedVector2Array([Vector2(0.09, 0), Vector2(0.12, 0.05), Vector2(0.05, 0.16), Vector2(0, 0.22)]), Vector3(0, 3.3, 0), "gold", 8)


# ------------------------------------------------------------------ the yard

func _yard(made: Dictionary) -> void:
	made["BellStall"] = STALL.put(self, Transform3D(Basis(Vector3.UP, deg_to_rad(STAND.y)), Vector3(STAND.x, G, STAND.z)), {"trade": "bells", "seed": 4, "wide": 3.0, "stripes": ["red_paint", "cream"], "name": "BELLS. NO REFUNDS. WE'D HEAR.", "place": PLACE})
	load("res://scripts/buildings/paving.gd").square(self, PackedVector2Array(YARD), func(_x, _z): return G, {"name": "BellYard", "seed": 8, "stones": "slabs", "size": 1.1, "place": PLACE.merged({"snow": 0.45}, true), "missing": 0.12}); var i := 0
	for q in [["street", "hay_rack", Vector2(-91.2, -517.2), 262.0], ["street", "trough", Vector2(-103.6, -521.6), 60.0], ["yard", "jars", Vector2(-102.9, -518.7), 200.0], ["yard", "barrels", Vector2(-101.9, -530.6), 30.0], ["yard", "crates", Vector2(-90.9, -526.9), 250.0], ["yard", "firewood", Vector2(-103.6, -511.8), 190.0]]:
		var n := MAKER.piece(q[0], q[1], Vector3(1.6, 1.4, 1.0), {"style": "workshop", "seed": 9 + i, "place": PLACE}, 60.0); n.name = "Yard_" + q[1]; n.position = on(q[2]); n.rotation.y = deg_to_rad(q[3]); add_child(n); made[n.name] = n; i += 1
	# down by the street, before you start up
	var note := _own("extremely noisy", _warning, Vector3(-113.0, 0, -547.4) + Vector3.UP * (LAND.ground_y(-113.0, -547.4) - 0.05), deg_to_rad(206.0), "Warning", 60.0); _says(note, "CAUTION:\nEXTREMELY NOISY", Vector3(0, 1.58, 0.075), 0.0029); made["Warning"] = note


static func _warning(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; for x in [-0.72, 0.72]: s.post(Vector3(x, -0.5, 0), 2.7, 0.075, "bark", 8)
	s.box(Vector3(1.72, 0.80, 0.07), Vector3(0, 1.58, 0.02), "wood", Basis(Vector3.BACK, 0.03)); s.box(Vector3(1.86, 0.08, 0.20), Vector3(0, 2.05, 0.02), "snow", Basis(Vector3.BACK, 0.03)); s.solid(Vector3(1.6, 2.1, 0.18), Vector3(0, 1.0, 0))
	for k in 5: var x := -1.15 - k * 0.27; var h: float = 1.35 + r.randf_range(-0.12, 0.12); s.prism(7, 0.115, -0.5, h, "bark", 0.10); s.at = s.at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)); s.tube(PackedVector3Array([Vector3(x, -0.5, 0), Vector3(x, h, 0)]), 0.115, "bark", 7); s.tube(PackedVector3Array([Vector3(x, h, 0), Vector3(x, h + 0.28, 0)]), PackedFloat32Array([0.115, 0.01]), "wood", 7)


# ------------------------------------------------------------------ along the ramp, on the side where there's nothing

## Not where the terrace is: that has its own.
static func edges() -> Array:
	var out := [[]]
	for p: Vector3 in bend(LAND.HOOF, 2.62).slice(5, -4):
		var gap: bool = p.z > -503.6 and p.x > -109.4 and p.x < -95.2
		if not gap: out[-1].append(p)
		elif not out[-1].is_empty(): out.append([])
	return out


## [line], bent smooth, [by] metres to the side away from the crag, a point every metre and a half.
static func bend(line: Array, by: float) -> Array:
	var c := Curve3D.new(); c.bake_interval = 0.5
	for i in line.size(): var before: Vector3 = line[maxi(i - 1, 0)]; var after: Vector3 = line[mini(i + 1, line.size() - 1)]; var k := (after - before) / 6.0; c.add_point(line[i], -k, k)
	var out := []; var long := c.get_baked_length(); var n := int(long / 1.5)
	for i in n + 1: var at := c.sample_baked(long * i / n); var ahead := c.sample_baked(minf(long * i / n + 0.3, long)) - c.sample_baked(maxf(long * i / n - 0.3, 0.0)); var side := Vector2(ahead.x, ahead.z).normalized().orthogonal() * -by; out.append(Vector3(at.x + side.x, at.y, at.z + side.y))
	return out


func _parapets(ground: Callable, made: Dictionary) -> void:
	var i := 0
	for line in edges():
		for from in range(0, line.size() - 1, 6):
			var bit: Array = line.slice(from, from + 7); if bit.size() < 2: continue
			var at: Vector3 = bit[0]; at.y = ground.call(at.x, at.z); var lay := bit.map(func(p): return [Vector2(snappedf(p.x - at.x, 0.01), snappedf(p.z - at.z, 0.01)), snappedf(_beside(p, ground) - at.y, 0.02), snappedf(_low(p, ground) - at.y, 0.05)])
			made["Parapet%d" % i] = _own("parapet %d" % i, _wall.bind(lay, true), at, 0.0, "Parapet%d" % i, 80.0, {"seed": 3 + i}); i += 1

## How high the way is beside it, and how far down the outside goes.
static func _beside(p: Vector3, ground: Callable) -> float: return maxf(ground.call(p.x, p.z), p.y - 0.5)
static func _low(p: Vector3, ground: Callable) -> float:
	var y: float = ground.call(p.x, p.z)
	for k in 8: var a := TAU * k / 8.0; y = minf(y, ground.call(p.x + sin(a) * 0.6, p.z + cos(a) * 0.6))
	return maxf(y, p.y - 3.5) - 0.7


## A low wall of field stones with a coping, stood on a line that goes up and round: [[where, how high the way is, how far down it goes], ...].
static func _wall(s, r: RandomNumberGenerator, _look, _p, line: Array, teeth: bool) -> void:
	s.floor_y = -60.0; s.storey = 100.0; const HALF := 0.24; const TALL := 0.72; var side := []
	for i in line.size(): var way: Vector2 = (line[mini(i + 1, line.size() - 1)][0] - line[maxi(i - 1, 0)][0]).normalized(); side.append(way.orthogonal())
	var at := func(i: int, off: float, y: float) -> Vector3: var q: Vector2 = line[i][0] + side[i] * off; return Vector3(q.x, y, q.y)
	for i in line.size() - 1:
		var y0: float = line[i][1] + TALL; var y1: float = line[i + 1][1] + TALL; var l0: float = line[i][2]; var l1: float = line[i + 1][2]
		s.quad(at.call(i, HALF, l0), at.call(i, HALF, y0), at.call(i + 1, HALF, y1), at.call(i + 1, HALF, l1), "rubble"); s.quad(at.call(i + 1, -HALF, l1), at.call(i + 1, -HALF, y1), at.call(i, -HALF, y0), at.call(i, -HALF, l0), "rubble"); s.quad(at.call(i, -HALF, y0), at.call(i + 1, -HALF, y1), at.call(i + 1, HALF, y1), at.call(i, HALF, y0), "rubble")
		s.hull(PackedVector3Array([at.call(i, HALF, l0), at.call(i, -HALF, l0), at.call(i + 1, HALF, l1), at.call(i + 1, -HALF, l1), at.call(i, HALF, y0 + 0.45), at.call(i, -HALF, y0 + 0.45), at.call(i + 1, HALF, y1 + 0.45), at.call(i + 1, -HALF, y1 + 0.45)]))
		for k in (1 if s.low else 2):
			var t := 0.5 if s.low else 0.25 + 0.5 * k; var a: Vector3 = at.call(i, 0.0, y0); var b: Vector3 = at.call(i + 1, 0.0, y1); var way := (b - a).normalized(); var over := Basis(way, Vector3.UP, way.cross(Vector3.UP)).orthonormalized(); var long := a.distance_to(b) * (0.94 if s.low else 0.46); var tooth: bool = teeth and (i * 2 + k) % 2 == 0 and not s.low; var h: float = 0.46 if tooth else 0.13
			s.box(Vector3(long, h + r.randf_range(-0.02, 0.02), HALF * 2.0 + 0.12), a.lerp(b, t) + Vector3.UP * (h * 0.5 - 0.02), "hewn", over * Basis(Vector3.UP, r.randf_range(-0.03, 0.03)))
			s.egg(a.lerp(b, t) + Vector3.UP * (h + 0.0), Vector3(long * 0.50, 0.085, HALF + 0.05), "snow", over, 8, 5)
	for e in [0, line.size() - 1]:
		var y: float = line[e][1] + TALL; var l: float = line[e][2]; var j: int = 1 if e == 0 else -1
		if j > 0: s.quad(at.call(e, -HALF, l), at.call(e, -HALF, y), at.call(e, HALF, y), at.call(e, HALF, l), "rubble")
		else: s.quad(at.call(e, HALF, l), at.call(e, HALF, y), at.call(e, -HALF, y), at.call(e, -HALF, l), "rubble")


# ------------------------------------------------------------------ and Carl's Quiet Terrace. Under all of it

func _quiet(ground: Callable, made: Dictionary) -> void:
	var t := Node3D.new(); t.name = "CarlQuietTerrace"; add_child(t); made["CarlQuietTerrace"] = t; var rim := [Vector2(-108.9, -499.6), Vector2(-109.1, -494.9), Vector2(-105.3, -491.9), Vector2(-99.1, -491.7), Vector2(-95.5, -494.7), Vector2(-95.3, -499.4)]; var line := []
	for i in rim.size() - 1: var n := roundi(rim[i].distance_to(rim[i + 1]) / 1.4); for k in n: var q: Vector2 = rim[i].lerp(rim[i + 1], float(k) / n); line.append(Vector3(q.x, ground.call(q.x, q.y), q.y))
	line.append(Vector3(rim[-1].x, ground.call(rim[-1].x, rim[-1].y), rim[-1].y)); var at: Vector3 = line[0]
	made["QuietWall"] = _own("quiet wall", _wall.bind(line.map(func(p): return [Vector2(p.x - at.x, p.z - at.z), snappedf(p.y - at.y, 0.02), snappedf(_low(p, ground) - at.y, 0.05)]), false), at, 0.0, "QuietWall", 70.0, {"seed": 31})
	var put := func(key: String, draw: Callable, where: Vector2, turn: float, called: String) -> Node3D: var n := _own(key, draw, Vector3(where.x, ground.call(where.x, where.y), where.y), deg_to_rad(turn), called, 50.0); n.get_parent().remove_child(n); t.add_child(n); made[called] = n; return n
	put.call("quiet bench", _bench, Vector2(-102.2, -493.6), 180.0, "QuietBench"); put.call("quiet bed", _bed, Vector2(-106.6, -495.6), 70.0, "QuietBed"); var post: Node3D = put.call("quiet post", _post, Vector2(-108.4, -501.6), 335.0, "QuietPost")
	_says(post, "CARL'S QUIET TERRACE", Vector3(0, 1.62, 0.075), 0.0024); _says(post, "(QUIET NOT INCLUDED)", Vector3(0, 1.40, 0.075), 0.0016)


static func _bench(s, r: RandomNumberGenerator, _look, _p) -> void:
	for x in [-1.1, 1.1]: s.box(Vector3(0.34, 0.60, 0.50), Vector3(x, 0.12, 0), "hewn", Basis(Vector3.UP, r.randf_range(-0.1, 0.1)))
	s.box(Vector3(2.9, 0.11, 0.56), Vector3(0, 0.47, 0), "wood"); s.beam(Vector3(-1.3, 0.92, -0.30), Vector3(1.3, 0.92, -0.30), 0.09, 0.22, "wood"); for x in [-1.0, 1.0]: s.beam(Vector3(x, 0.45, -0.22), Vector3(x, 1.02, -0.32), 0.08, 0.09, "bark")
	s.solid(Vector3(2.9, 0.52, 0.56), Vector3(0, 0.26, 0)); s.box(Vector3(0.7, 0.07, 0.5), Vector3(0.8, 0.55, 0), "quilt"); s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.08, 0.03), Vector2(0.075, 0.13), Vector2(0.06, 0.13), Vector2(0.0, 0.10)]), Vector3(-0.7, 0.525, 0.06), "jar", 10)

## Hay, with a dent in it the size of somebody.
static func _bed(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.turned(PackedVector2Array([Vector2(1.25, -0.1), Vector2(1.18, 0.16), Vector2(0.98, 0.34), Vector2(0.72, 0.36), Vector2(0.45, 0.24), Vector2(0.0, 0.20)]), Vector3.ZERO, "hay", 9 if s.low else 22); s.solid(Vector3(1.9, 0.26, 1.9), Vector3(0, 0.13, 0))
	if not s.low: for k in 60: var a := r.randf() * TAU; var f := r.randf_range(0.75, 1.42); var p := Vector3(sin(a) * f, 0.30 * clampf((1.4 - f) * 3.0, 0.02, 1.0), cos(a) * f); s.leaf(p, p + Vector3(sin(a + r.randf_range(-1, 1)) * 0.22, r.randf_range(0.0, 0.14), cos(a + r.randf_range(-1, 1)) * 0.22), 0.02, "straw", 0.0)
	s.egg(Vector3(-0.72, 0.42, 0.0), Vector3(0.24, 0.12, 0.40), "knit_blue", Basis.IDENTITY, 12, 8)      # (his pillow)

static func _post(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; s.post(Vector3(0, -0.5, 0), 2.45, 0.075, "bark", 8); s.box(Vector3(1.75, 0.52, 0.07), Vector3(0, 1.52, 0.03), "wood", Basis(Vector3.BACK, -0.02)); s.box(Vector3(1.85, 0.07, 0.18), Vector3(0, 1.83, 0.03), "snow", Basis(Vector3.BACK, -0.02)); s.solid(Vector3(0.2, 2.0, 0.2), Vector3(0, 1.0, 0))
	# and his ear muffs, for when he's out
	s.beam(Vector3(0, 1.10, 0.06), Vector3(0, 1.12, 0.24), 0.03, 0.03, "bark"); s.tube(PackedVector3Array(range(9).map(func(k): var a: float = PI * k / 8.0; return Vector3(cos(a) * 0.17, 1.00 + sin(a) * 0.16, 0.19))), 0.014, "dark", 5); for x in [-0.17, 0.17]: s.egg(Vector3(x, 0.97, 0.19), Vector3(0.05, 0.085, 0.085), "pink_paint", Basis.IDENTITY, 10, 8)


# ------------------------------------------------------------------ what the wind does

func _process(dt: float) -> void:
	if wheel == null: return
	_ask -= dt
	if _ask <= 0.0: _ask = 0.25; var w := get_node_or_null("/root/Wind"); if w: _blow = w.at(wheel.global_position)
	var hard := Vector2(_blow.x, _blow.z).length(); _pace = lerpf(_pace, 0.12 + minf(hard * 0.11, 1.5), 1.0 - exp(-dt * 0.5)); var was := _turned; _turned += _pace * dt; wheel.rotation.z = -_turned
	if rod: rod.position.y = G + 0.26 * sin(_turned * 5.0)
	if _churn and _churn.stream and int(_turned * 5.0 / TAU) != int(was * 5.0 / TAU) and not _churn.playing: _churn.pitch_scale = 0.7 + 0.2 * _pace; _churn.play()
	var way := atan2(-_blow.z, _blow.x); var t := Time.get_ticks_msec() / 1000.0
	if pole: pole.rotation.y = lerp_angle(pole.rotation.y, way, 1.0 - exp(-dt * 1.6)); var sag := clampf(1.0 - hard / 9.0, 0.0, 1.0); for k in sock.size(): sock[k].rotation = Vector3(0, 0.10 * sin(t * (3.0 + hard * 0.4) - k * 0.9) * (0.4 + 0.1 * hard), -sag * (0.42 if k == 0 else 0.20) + 0.05 * sin(t * 4.1 - k * 0.8))
	if goat: goat.rotation.y = lerp_angle(goat.rotation.y, way + PI + 0.14 * sin(t * 1.3), 1.0 - exp(-dt * 0.9))
