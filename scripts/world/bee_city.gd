extends RefCounted
## Bee-lantis itself: a hill town in the sky on one great rock, in three terraces up to the Queen's palace, and the small islands round it. Honey wells up in the palace, comes down from
## basin to basin through the middle of town, and runs off over the rim. The rock's sculpted (tools/land/sculpt_isles.py); everything on it reads its numbers from there: plan().
## Heights and places are in the city's own metres (scripts/bee_latis_arrival.gd puts it up). The houses: bee_homes.gd.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const LIQUID := preload("res://scripts/liquid/liquid.gd")
const BOWL := preload("res://scripts/world/bee_bowl.gd")
const GATE := preload("res://scripts/world/royal_gate.gd")
const HOMES := preload("res://scripts/world/bee_homes.gd")
const SPAN := preload("res://scripts/land/bridge.gd")
const HOW := preload("res://scripts/visual/how_fine.gd")
const AT := "res://assets/models/bee_isles/"
## How bees build: honey-coloured stone, dark red lacquer, sea-green tiles, gold on whatever sticks up.
const LOOK := {"style": "temple", "seed": 12, "snow": 0.0, "age": 0.35, "rich": 1.0, "tiles": "green", "place": {"wet": 0.0}, "finishes": {"stone": Color("c4a678"), "trim_stone": Color("dcc59a"), "flag": Color("c9b083"), "quoin": Color("d8c193"), "kerb": Color("b89a68"), "post": Color("8e2f1c"), "trim": Color("a23c20"), "trim2": Color("2f6a6e"), "gold": Color("dda23a"), "honey": Color("cf7f18"), "door": Color("5b2416"), "wall": Color("ecd6a4"), "roof": Color("3f7f7a"), "ridge": Color("b88732"), "cap": Color("c99a48"), "under": Color("7a4a26"), "wood": Color("7a5230"), "floor": Color("94683c")}}
const ROADS := {"stones": "comb", "size": 1.15, "gap": 0.045, "amber": 0.05, "place": "valley", "colours": {"flag": Color("cbb48a"), "quoin": Color("dcc8a0"), "amber": Color("c9a05e")}}
## The fountains: x, which terrace, z, and which way they face.
const TAPS := [[-10.0, 2, -73.4, 90.0], [10.0, 2, -73.4, -90.0], [-12.6, 1, -59.6, 40.0], [12.6, 1, -59.6, -40.0]]
static var _plan := {}


static func plan() -> Dictionary:
	if _plan.is_empty(): _plan = load(AT + "plan.res").get_meta("plan")
	return _plan


## The floor's height at a spot in town (the big island only).
static func level(x: float, z: float) -> float:
	var p := plan(); if Vector2(x, z).distance_to(Vector2(p.third[0], p.third[1])) < p.third[2]: return p.levels[2]
	return p.levels[1] if Vector2(x, z).distance_to(Vector2(p.second[0], p.second[1])) < p.second[2] else p.levels[0]


static func build(city: Node3D) -> Node3D:
	var all := Node3D.new(); all.name = "BeeCity"; city.add_child(all); _rock(all); _walls(all); _rails(all); _stairs(all); _paving(all); _honey(all); _homes(all); _spans(all); all.add_child(load("res://scripts/world/bee_folk.gd").new().build()); return all


# ------------------------------------------------------------------ who lives where

const BEES := {"wall": Color("ecd6a4"), "post": Color("8e2f1c"), "trim": Color("a23c20"), "trim2": Color("2f6a6e"), "door": Color("5b2416"), "roof": Color("3f7f7a"), "ridge": Color("b88732"), "cap": Color("c99a48"), "stone": Color("c4a678"), "trim_stone": Color("dcc59a"), "wood": Color("7a5230"), "floor": Color("94683c"), "gold": Color("dda23a"), "cloth": Color("c8861e"), "banner": Color("b8341e"), "brick": Color("b98f5e")}

static func _home(all: Node3D, name: String, key: String, draw: Callable, at: Vector3, deg: float, seed_ := 1, far := 150.0) -> Node3D:
	var it := MAKER.own("bee %s %d" % [key, seed_], LOOK.merged({"seed": seed_}, true), draw, far); it.name = name; it.position = at; it.rotation.y = deg_to_rad(deg); all.add_child(it); return it


static func _house(all: Node3D, name: String, order: Dictionary, at: Vector3, deg: float) -> Node3D:
	var it := MAKER.make({"tiles": "green", "place": "valley", "snow": 0.0, "age": 0.25, "rich": 0.8, "lit": 0.85, "green": 0.7, "garden": 0.0, "colours": BEES}.merged(order, true)); it.name = name; it.position = at; it.rotation.y = deg_to_rad(deg); all.add_child(it); return it


static func _homes(all: Node3D) -> void:
	var L: Array = plan().levels; var I: Dictionary = plan().isles
	_home(all, "Lookout", "lookout", HOMES.lookout, Vector3.ZERO, 0.0, 2); _home(all, "CityGate", "gate", HOMES.gate.bind(3.35), Vector3(2.44, L[0], -41.95), 0.0)
	var palace := _home(all, "Palace", "palace", HOMES.palace, Vector3(0, L[2], -82.9), 0.0, 3); var tower := _house(all, "PalaceTower", {"style": "pagoda", "seed": 4, "storeys": 6, "sides": 8, "bay": 1.95, "shrink": 0.075, "high": 2.55, "balcony": false, "base": 0.3, "lit": 0.95, "rich": 1.0, "walk_in": false}, Vector3(0, L[2] + 12.8, -82.9), 0.0)
	palace.set_meta("tower", tower)
	# the lowest terrace: hives along the wall, a tower of comb at either end
	for q in [["HiveWest", Vector3(-12.3, L[0], -53.4), 16.0, 2.5, 7.4, 1, {}], ["HiveEast", Vector3(12.5, L[0], -53.6), -14.0, 2.7, 8.2, 2, {"belt": 0.46}]]: _home(all, q[0], "hive", HOMES.hive.bind(q[3], q[4], q[6]), q[1], q[2], q[5])
	for q in [["CombWest", Vector3(-20.7, L[0] - 0.1, -52.6), 57.0, 1.9, 3, 5], ["CombEast", Vector3(20.9, L[0] - 0.1, -53.0), -57.0, 2.0, 4, 6]]: _home(all, q[0], "comb", HOMES.comb_tower.bind(q[3], q[4]), q[1], q[2], q[5])
	# the middle one: shops round the basin, the big wind hive
	_house(all, "HoneyShop", {"style": "shop", "seed": 21, "trade": "honey", "storeys": 2, "bays": 3, "deep": 2, "shape": "plain", "name": "ROYAL JELLY"}, Vector3(-15.0, L[1], -66.4), 90.0)
	_house(all, "Teahouse", {"style": "teahouse", "seed": 8, "trade": "weed", "storeys": 2, "bays": 3, "deep": 2, "shape": "plain", "name": "THE BUZZ"}, Vector3(15.0, L[1], -66.4), -90.0)
	_home(all, "WindHive", "hive", HOMES.hive.bind(2.9, 9.4, {"belt": 0.52, "mill": true, "hat": 0.8, "windows": [[0.22, 5, 0.42], [0.34, 6, 0.36], [0.70, 5, 0.42]]}), Vector3(-17.8, L[1], -74.0), 70.0, 5); _home(all, "HiveEastUp", "hive", HOMES.hive.bind(2.5, 7.0, {}), Vector3(18.0, L[1], -74.2), -70.0, 6)
	# up by the palace
	for q in [["CombPalaceWest", Vector3(-10.6, L[2], -77.4), 25.0, 1.55, 3, 7], ["CombPalaceEast", Vector3(10.6, L[2], -77.4), -25.0, 1.55, 3, 8]]: _home(all, q[0], "comb", HOMES.comb_tower.bind(q[3], q[4], 0.0, 2.6), q[1], q[2], q[5])
	# the small islands
	for q in [["FarWestPagoda", "far_west", {"seed": 14, "storeys": 6, "bay": 1.55}, 40.0], ["FarEastPagoda", "far_east", {"seed": 15, "storeys": 5, "bay": 1.6}, -40.0], ["BackPagoda", "back", {"seed": 16, "storeys": 6, "bay": 1.25}, -10.0], ["SidePagoda", "side", {"seed": 17, "storeys": 4, "bay": 0.95}, -60.0]]:
		var i: Array = I[q[1]]; _house(all, q[0], {"style": "pagoda", "sides": 8, "shrink": 0.09, "high": 2.4, "balcony": false, "walk_in": false, "base": 0.4, "lit": 0.9}.merged(q[2], true), Vector3(i[0], i[1] - 0.05, i[2]), q[3])
	_home(all, "NearHive", "hive", HOMES.hive.bind(1.3, 3.9, {"hat": 0.6, "windows": [[0.64, 4, 0.30]]}), Vector3(I.near_west[0], I.near_west[1] - 0.05, I.near_west[2]), 35.0, 9); _home(all, "NearComb", "comb", HOMES.comb_tower.bind(1.35, 2, 0.0, 2.5), Vector3(I.near_east[0], I.near_east[1] - 0.05, I.near_east[2]), -40.0, 10)
	for name in ["west", "east"]: var i: Array = I[name]; _house(all, name.capitalize() + "BellCourt", {"style": "pavilion", "sides": 8, "bays": 1, "deep": 1, "bay": 6.0, "high": 3.6, "storeys": 1, "seed": 6, "open": true, "walk_in": false, "base": 0.12, "ways": [0, 2, 6]}, Vector3(i[0], i[1] - 0.02, i[2]), 0.0)


# ------------------------------------------------------------------ what it stands on

static func _rock(all: Node3D) -> void:
	var it: Resource = load("res://assets/land/high_mountain.res"); var warm := (it.land().skin() as ShaderMaterial).duplicate() as ShaderMaterial; warm.set_shader_parameter("snowy", 0.0); warm.set_shader_parameter("lush", 0.9); warm.set_shader_parameter("stone", Color(1.20, 1.06, 0.84))
	var wax := ShaderMaterial.new(); wax.shader = load("res://shaders/bee_wax.gdshader"); wax.set_shader_parameter("billow", load("res://assets/textures/weather/smoke_billow.png")); var body := StaticBody3D.new(); body.name = "Isles"; body.add_to_group("land"); all.add_child(body)
	for name in ["great", "small", "wax"]:
		for q in load(AT + name + ("_light" if HOW.lite else "") + ".res").get_meta("blocks"): var m := MeshInstance3D.new(); m.name = name.capitalize(); m.mesh = q[0]; m.material_override = wax if name == "wax" else warm; body.add_child(m); if name == "wax" or HOW.lite: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # (nothing to fall on but clouds)
	for name in ["great_solid", "small_solid"]: var s := CollisionShape3D.new(); s.shape = load(AT + name + ".res"); body.add_child(s)


# ------------------------------------------------------------------ lines on the plan

static func _circle(mid: Vector2, r: float, many := 96, r2 := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array(); for k in many: var a := TAU * k / many; out.append(mid + Vector2(cos(a) * r, sin(a) * (r2 if r2 > 0.0 else r)))
	return out


static func rim(inwards := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array(); for q in plan().rim: out.append(Vector2(q[0], q[1]))
	return Geometry2D.offset_polygon(out, -inwards, Geometry2D.JOIN_ROUND)[0] if inwards else out


## What's left of [from] without [bits].
static func _less(from: Array, bits: Array) -> Array:
	for bit in bits:
		var next := []; for one in from: next.append_array(Geometry2D.clip_polygons(one, bit).filter(func(q): return not Geometry2D.is_polygon_clockwise(q)))
		from = next
	return from


static func _box(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array: return PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])


## The way the honey takes on a terrace (0 the lowest), [more] metres wider all round.
static func wet(terrace: int, more := 0.0) -> Array:
	var p := plan(); var b: Array = p.basins[2 - terrace]; var out := [_circle(Vector2(b[0], b[1]), b[2] + more, 40, b[3] + more)]
	if terrace == 0:
		for side in [-1.0, 1.0]:
			var line := PackedVector2Array(); for q in p.channel: line.append(Vector2(q[0] * side, q[1]))
			out.append(Geometry2D.offset_polyline(line, p.channel_wide + more, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT)[0])
	else: var s: Array = p.spills[2 - terrace]; out.append(_box(-s[3] - more, s[3] + more, s[0], s[1]))
	return out


## The stairs' footprints. [n]: 0 the lower pair, 1 the upper.
static func _steps(n: int, more := 0.0) -> Array:
	var q: Array = plan().stairs[n]; var w: float = plan().stair * 0.5 + more; return [_box(q[0] - w, q[0] + w, q[2], q[1]), _box(-q[0] - w, -q[0] + w, q[2], q[1])]


static func _paving(all: Node3D) -> void:
	var p := plan(); var t2 := _circle(Vector2(p.second[0], p.second[1]), p.second[2] + 0.30); var t3 := _circle(Vector2(p.third[0], p.third[1]), p.third[2] + 0.30); var in_ := rim(0.75)
	var parts := [_less([in_], [t2] + wet(0, 0.42) + _steps(0)), _less(Geometry2D.intersect_polygons(in_, _circle(Vector2(p.second[0], p.second[1]), p.second[2] - 0.55)), [t3] + wet(1, 0.42) + _steps(0) + _steps(1)), _less(Geometry2D.intersect_polygons(in_, _circle(Vector2(p.third[0], p.third[1]), p.third[2] - 0.55)), wet(2, 0.42) + _steps(1) + [_box(-6.4, 6.4, -96.0, -77.2)])]
	for k in 3:
		var y: float = p.levels[k] - 0.02; var b: Array = p.basins[2 - k]
		for one in parts[k]: if absf(PAVING._area(one)) > 3.0: PAVING.square(all, one, func(_x, _z): return y, ROADS.merged({"name": "Paving", "seed": 3 + k, "ring": Vector2(b[0], b[1]), "rings": [9.8]}))
	for name in ["west", "east", "far_west", "far_east", "back", "side", "near_west", "near_east"]: var i: Array = p.isles[name]; PAVING.square(all, _circle(Vector2(i[0], i[2]), i[5] - 0.15, 24), func(_x, _z): return i[1] - 0.07, ROADS.merged({"name": "Paving", "seed": 9, "ring": Vector2(i[0], i[2]), "rings": [i[5] * 0.55]}))


# ------------------------------------------------------------------ bridges

## Where the way in runs, smooth: through ROUTE (scripts/grand_bee_latis_arrival.gd), a point every metre or so.
static func arrival() -> PackedVector3Array:
	var c := Curve3D.new(); c.bake_interval = 0.2; var way: Array = load("res://scripts/grand_bee_latis_arrival.gd").ROUTE
	for i in way.size(): var slope: Vector3 = (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]) / 6.0; c.add_point(way[i], -slope, slope)
	var many := roundi(c.get_baked_length() / 1.0); var out := PackedVector3Array(); for k in many + 1: out.append(c.sample_baked(c.get_baked_length() * k / many, true))
	return out


## Up (or down) from [a] to [b], level at both ends.
static func _rising(a: Vector3, b: Vector3) -> PackedVector3Array:
	var many := roundi(a.distance_to(b)); var out := PackedVector3Array(); for k in many + 1: var t := float(k) / many; out.append(Vector3(lerpf(a.x, b.x, t), lerpf(a.y, b.y, lerpf(t, smoothstep(0.0, 1.0, t), 0.6)), lerpf(a.z, b.z, t)))
	return out


static func _spans(all: Node3D) -> void:
	var I: Dictionary = plan().isles; var L: Array = plan().levels
	_viaduct(all, "ArrivalSpan", arrival(), 4.1)
	for q in [["west", -1.0], ["east", 1.0]]: var i: Array = I[q[0]]; _viaduct(all, q[0].capitalize() + "Bridge", _rising(Vector3(q[1] * 9.9, L[0], -43.75), Vector3(i[0] - q[1] * 5.7, i[1], -43.7)), 3.3)
	for q in [["far_west", -1.0], ["far_east", 1.0]]: var i: Array = I[q[0]]; _viaduct(all, q[0].capitalize().replace(" ", "") + "Bridge", _rising(Vector3(q[1] * 24.2, L[0], -68.0), Vector3(i[0] - q[1] * 5.0, i[1], i[2] + 3.0)), 3.3)
	for q in [[Vector2(7.65, -43.75), 0.0, 3.5, 2.5], [Vector2(5.55, -46.45), 48.0, 3.7, 2.9]]:                      # over the honey: one on the way to the bell courts, one on the way up to the palace
		for side in [-1.0, 1.0]: var it := MAKER.own("bee hump %.1f" % q[2], LOOK, HOMES.hump.bind(q[2], q[3], 0.40), 90.0); it.name = "Hump"; it.position = Vector3(q[0].x * side, L[0], q[0].y); it.rotation.y = deg_to_rad(q[1] * side); all.add_child(it)
	var over := MAKER.own("bee hump 4.0", LOOK, HOMES.hump.bind(4.0, 2.2, 0.44), 90.0); over.name = "HumpMiddle"; over.position = Vector3(0, L[1], -56.35); all.add_child(over)                        # (and from one half of the middle terrace to the other)


## Stone arches on tall piers that go down into the clouds, with lanterns on the piers. (Its walls and floor are the land tool's: scripts/land/bridge.gd.)
static func _viaduct(all: Node3D, name: String, pts: PackedVector3Array, wide: float) -> void:
	var from := pts[0]; var line := PackedVector3Array(); for p in pts: line.append(p - from)
	var many := maxi(1, roundi((pts.size() - 1) / 8.0)); var at := PackedInt32Array(); for k in many + 1: at.append(roundi(float(k) / many * (pts.size() - 1)))
	var feet := PackedFloat32Array(); for k in at.size(): feet.append(line[at[k]].y - 0.4 if k in [0, at.size() - 1] else -30.0 - from.y)
	var draw := func(s, r, look, p) -> void:
		SPAN._stone(s, r, look, p, line, at, feet, wide, [])
		for k in range(1, at.size() - 1):
			for e in [-1.0, 1.0]:
				var side: Vector3 = SPAN._side(line, at[k]) * e; var foot := line[at[k]] + side * (wide * 0.5 + 0.05); s.beam(foot - Vector3.UP * 1.2, foot + Vector3.UP * 3.1, 0.20, 0.20, "post"); s.beam(foot + Vector3.UP * 3.0 + side * 0.35, foot + Vector3.UP * 3.0 - side * 0.75, 0.13, 0.15, "trim"); s.beam(foot + Vector3.UP * 2.35, foot + Vector3.UP * 2.95 - side * 0.55, 0.08, 0.08, "gold")
				dipper(s, foot + Vector3.UP * 3.05, 0.42); HOMES._lantern(s, r, look, foot + Vector3.UP * 2.92 - side * 0.66, 1.15)
			if k % 2: s.lamps.append([line[at[k]] + Vector3.UP * 2.6, 1.2, 7.0])
	var it := MAKER.own("bee viaduct %s" % name, LOOK, draw, 130.0); it.name = name; it.position = from; all.add_child(it)


# ------------------------------------------------------------------ walls and railings

## Lines cut into runs of [long] metres or so, with a point every [step], so what's out of sight isn't drawn.
static func _runs(line: PackedVector2Array, step: float, long: float) -> Array:
	var run := 0.0; for i in line.size() - 1: run += line[i].distance_to(line[i + 1])
	var many := maxi(1, roundi(run / step)); var each := maxi(1, roundi(long / step)); var pts := PackedVector2Array(); var i := 0; var done := 0.0
	for k in many + 1:
		var want := run * k / many; while i < line.size() - 2 and done + line[i].distance_to(line[i + 1]) < want: done += line[i].distance_to(line[i + 1]); i += 1
		pts.append(line[i].lerp(line[i + 1], clampf((want - done) / maxf(line[i].distance_to(line[i + 1]), 0.0001), 0.0, 1.0)))
	var out := []; var from := 0
	while from < many:
		var to := mini(from + each, many); if many - to < each / 2: to = many
		out.append(pts.slice(from, to + 1)); from = to
	return out


## The bits of [line] that lie clear of all [gaps] ([middle, how far]).
static func _clear(line: PackedVector2Array, gaps: Array) -> Array:
	var holes := gaps.map(func(g): return _circle(g[0], g[1], 24)); var bits := [line]
	for h in holes:
		var next := []; for b in bits: next.append_array(Geometry2D.clip_polyline_with_polygon(b, h))
		bits = next
	return bits


static func _arc(c: Array, r: float, within: PackedVector2Array) -> Array:
	var line := PackedVector2Array(); for k in 241: var a := -PI * 0.5 + TAU * k / 240.0; line.append(Vector2(c[0] + cos(a) * r, c[1] + sin(a) * r))
	return Geometry2D.intersect_polyline_with_polygon(line, within)


static func _walls(all: Node3D) -> void:
	var p := plan(); var n := 0
	for k in 2:
		var c: Array = p.second if k == 0 else p.third; var s: Array = p.stairs[k]; var foot: float = p.levels[k]; var top: float = p.levels[k + 1]; var out: float = c[2] + 0.12
		for bit in _arc(c, out, rim(0.2)):
			for piece in _less_line(bit, _steps(k, 0.12) + [_box(-p.spills[1 - k][3] - 0.2, p.spills[1 - k][3] + 0.2, -90.0, 0.0)]):
				for run in _runs(piece, 1.62, 13.0): n += 1; _put(all, "bee wall %d" % n, run, _wall.bind(top - foot), foot, Vector2(c[0], c[1]))


static func _less_line(line: PackedVector2Array, bits: Array) -> Array:
	var out := [line]
	for b in bits:
		var next := []; for one in out: next.append_array(Geometry2D.clip_polyline_with_polygon(one, b))
		out = next
	return out


static func _put(all: Node3D, name: String, run: PackedVector2Array, draw: Callable, y: float, inner: Vector2, far := 90.0) -> void:
	var mid := (run[0] + run[-1]) * 0.5; var local := PackedVector2Array(); for q in run: local.append(q - mid)
	var it := MAKER.own(name + str(hash(run)), LOOK, draw.bind(local, inner - mid), far); it.name = name.capitalize().replace(" ", ""); it.position = Vector3(mid.x, y, mid.y); all.add_child(it)


## [frame] with x along a-b, z out from [inner].
static func _facing(a: Vector2, b: Vector2, inner: Vector2) -> Transform3D:
	var mid := (a + b) * 0.5; var out := (b - a).orthogonal().normalized(); if out.dot(mid - inner) < 0.0: out = -out
	var z := Vector3(out.x, 0, out.y); return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(mid.x, 0, mid.y))


## What holds a terrace up: courses of stone with cells of comb let into it, some of them lit from inside, and a coping.
static func _wall(s, r: RandomNumberGenerator, _look, _p, pts: PackedVector2Array, inner: Vector2, high: float) -> void:
	for i in pts.size() - 1:
		s.at = _facing(pts[i], pts[i + 1], inner); var w := pts[i].distance_to(pts[i + 1]); s.another(); s.box(Vector3(w + 0.05, high + 0.3, 0.50), Vector3(0, high * 0.5 - 0.15, -0.10), "stone"); s.box(Vector3(w + 0.06, 0.42, 0.66), Vector3(0, 0.10, -0.08), "trim_stone")
		s.box(Vector3(w + 0.06, 0.16, 0.74), Vector3(0, high - 0.02, -0.06), "trim_stone"); if s.low: continue
		s.box(Vector3(w + 0.05, 0.10, 0.60), Vector3(0, high - 0.36, -0.05), "gold")
		if i % 3 == 0: s.box(Vector3(0.52, high - 0.5, 0.24), Vector3(-w * 0.5, high * 0.5 - 0.1, 0.20), "trim_stone"); s.box(Vector3(0.66, 0.22, 0.34), Vector3(-w * 0.5, high - 0.52, 0.20), "gold")
		else:
			for q in [[0.0, high * 0.50, 0.60], [-0.52, high * 0.50 - 0.90, 0.34], [0.52, high * 0.50 - 0.90, 0.34]]: GATE._cell(s, Vector3(q[0], q[1], 0.24), q[2], 0.14, ["lit", "wax", "wax", "empty"][r.randi() % 4], "trim_stone")
	s.at = Transform3D.IDENTITY


static func _rails(all: Node3D) -> void:
	var p := plan(); var n := 0; var edge := rim(0.42); edge.append(edge[0]); var end := Vector2(7.65, -42.6)
	var gaps := [[Vector2(2.44, -41.4), 3.1], [Vector2(10.6, -43.75), 1.75], [Vector2(-10.6, -43.75), 1.75], [end, 1.2], [Vector2(-end.x, end.y), 1.2], [Vector2(24.7, -68.0), 1.9], [Vector2(-24.7, -68.0), 1.9], [Vector2(21.0, -53.0), 2.1], [Vector2(-20.8, -52.6), 2.0]]
	for piece in _clear(edge, gaps):
		var part := PackedVector2Array([piece[0]]); for i in range(1, piece.size()):                                  # (it steps up where the terraces run out to the rim)
			if not is_equal_approx(level(piece[i].x, piece[i].y), level(piece[i - 1].x, piece[i - 1].y)): n += _rail_runs(all, part, n); part = PackedVector2Array()
			part.append(piece[i])
		n += _rail_runs(all, part, n)
	for k in 2:                                                                                                    # and along the top of every terrace
		var t: Array = p.second if k == 0 else p.third
		for bit in _arc(t, t[2] - 0.18, rim(0.42)): for piece in _less_line(bit, _steps(k, 0.0) + [_box(-p.spills[1 - k][3] - 0.1, p.spills[1 - k][3] + 0.1, -90.0, 0.0)]): n += _rail_runs(all, piece, n, p.levels[k + 1])
	for q in [["west", [Vector2(1, 0), Vector2(-1, 0.0)]], ["east", [Vector2(-1, 0)]], ["far_west", [Vector2(0.86, 0.5)]], ["far_east", [Vector2(-0.86, 0.5)]]]:
		var i: Array = p.isles[q[0]]; var mid := Vector2(i[0], i[2]); var ring := _circle(mid, i[5] - 0.25, 72); ring.append(ring[0])
		for piece in _clear(ring, q[1].map(func(d): return [mid + d * (i[5] - 0.25), 1.75])): n += _rail_runs(all, piece, n, i[1] - 0.05)


static func _rail_runs(all: Node3D, line: PackedVector2Array, n: int, y := INF) -> int:
	if line.size() < 2 or line[0].distance_to(line[-1]) < 0.4: return 0
	var k := 0; var m := line[line.size() / 2]; if y == INF: y = level(m.x, m.y)
	for run in _runs(line, 1.55, 12.5): k += 1; _put(all, "bee rail %d" % (n + k), run, _rail, y, Vector2(0, -66), 80.0)
	return k


## Posts with a honey dipper on top, and comb in between.
static func _rail(s, _r, _look, _p, pts: PackedVector2Array, inner: Vector2) -> void:
	for i in pts.size():
		var at := Vector3(pts[i].x, 0, pts[i].y); s.at = Transform3D.IDENTITY; s.stand(Vector3(0.26, 1.02, 0.26), at + Vector3(0, -0.12, 0), "trim_stone")
		if not s.low: s.box(Vector3(0.34, 0.07, 0.34), at + Vector3(0, 0.90, 0), "trim_stone"); s.turned(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.05, 0.06), Vector2(0.115, 0.08), Vector2(0.115, 0.11), Vector2(0.075, 0.125), Vector2(0.135, 0.145), Vector2(0.135, 0.18), Vector2(0.08, 0.195), Vector2(0.125, 0.215), Vector2(0.125, 0.25), Vector2(0.07, 0.265), Vector2(0.09, 0.285), Vector2(0.07, 0.32), Vector2(0.0, 0.34)]), at + Vector3(0, 0.93, 0), "gold", 10)
		if i == pts.size() - 1: break
		s.at = _facing(pts[i], pts[i + 1], inner); var w := pts[i].distance_to(pts[i + 1]); s.box(Vector3(w, 0.09, 0.15), Vector3(0, 0.80, 0), "post"); s.box(Vector3(w, 0.10, 0.12), Vector3(0, 0.12, 0), "post"); s.solid(Vector3(w + 0.1, 1.5, 0.22), Vector3(0, 0.6, 0))
		if s.low: s.box(Vector3(w, 0.5, 0.03), Vector3(0, 0.46, 0), "gold"); continue
		for q in [[-0.46, 0.46], [0.0, 0.46], [0.46, 0.46]]:
			for side in [1.0, -1.0]:
				var was: Transform3D = s.at; if side < 0.0: s.at = was * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
				GATE._frame(s, Vector3(q[0] * side, q[1], 0), 0.295, 0.215, -0.005, 0.035, "gold"); s.at = was
	s.at = Transform3D.IDENTITY


static func _stairs(all: Node3D) -> void:
	var p := plan()
	for k in 2:
		var q: Array = p.stairs[k]
		for side in [-1.0, 1.0]: var it := MAKER.own("bee stairs %d" % k, LOOK, _flight.bind(q[1] - q[2], q[4] - q[3], p.stair), 100.0); it.name = "Stairs"; it.position = Vector3(side * q[0], q[3], q[1]); all.add_child(it)


## Up towards -z: [long] metres, [high], [wide]. Worn steps, a wall each side that climbs with it, a dipper on each end.
static func _flight(s, r: RandomNumberGenerator, _look, _p, long: float, high: float, wide: float) -> void:
	var many := roundi(high / 0.178); var down := Vector3(0, high, -long - 0.10).normalized() * 0.35; s.ramp(Vector3(0, 0.02, 0.10) - down, Vector3(0, high + 0.02, -long), wide); s.ramp(Vector3(0, high + 0.02, -long + 0.02), Vector3(0, high - 0.05, -long - 0.7), wide)      # (both ends run on into the floor: no lip to catch a hoof)
	for i in many: s.another(); var z := -long * i / many; s.box(Vector3(wide, high * (i + 1) / many + 0.3 - high * maxi(i - 2, 0) / many, long / many + 0.05), Vector3(0, (high * (i + 1) / many + high * maxi(i - 2, 0) / many - 0.3) * 0.5, z - long / many * 0.5), "trim_stone" if s.low or r.randf() < 0.75 else "stone")
	for side in [-1.0, 1.0]:
		var x: float = side * (wide * 0.5 + 0.10); var a := Vector3(x, 0.62, 0.25); var b := Vector3(x, high + 0.62, -long - 0.05); s.solid(Vector3(0.36, high + 1.3, 0.5), Vector3(x, high * 0.5, 0.25))
		for part in [[0.36, 0.16, 0.66, "trim_stone"], [0.30, 1.30, 0.0, "stone"]]: s.beam(a + Vector3.UP * (part[2] - 0.62), b + Vector3.UP * (part[2] - 0.62), part[0], part[1], part[3])
		for i in 5: var t := (i + 0.5) / 5.0; s.solid(Vector3(0.34, 1.9, long / 5.0 + 0.2), Vector3(x, high * t + 0.1, -long * t))
		for q in [Vector3(x, 0, 0.42), Vector3(x, high, -long - 0.22)]:
			s.stand(Vector3(0.52, 1.10, 0.52), q + Vector3(0, -0.15, 0), "trim_stone"); s.box(Vector3(0.62, 0.10, 0.62), q + Vector3(0, 0.98, 0), "trim_stone"); s.solid(Vector3(0.5, 1.6, 0.5), q + Vector3(0, 0.7, 0)); dipper(s, q + Vector3(0, 1.02, 0), 0.52)


## A honey dipper standing on its end, [big] metres tall, in gold.
static func dipper(s, foot: Vector3, big: float) -> void:
	var line := PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.10, 0.14)]); const N := 5
	for k in N: var t := (k + 0.5) / N; var w := 0.12 + 0.20 * sin(PI * (0.12 + 0.80 * t)); var y := 0.18 + 0.15 * k; line.append_array(PackedVector2Array([Vector2(w * 0.55, y), Vector2(w * 0.94, y + 0.02), Vector2(w, y + 0.05), Vector2(w * 0.94, y + 0.09), Vector2(w * 0.55, y + 0.115)]))
	line.append_array(PackedVector2Array([Vector2(0.07, 0.95), Vector2(0.0, 1.0)])); for i in line.size(): line[i] *= big
	s.turned(line, foot, "gold", 8 if s.low else 16)


# ------------------------------------------------------------------ the honey

static func _honey(all: Node3D) -> void:
	var p := plan(); var L: Array = p.levels; var falls := []
	var bed := StandardMaterial3D.new(); bed.albedo_color = Color(1.0, 0.66, 0.20); bed.emission_enabled = true; bed.emission = Color(0.85, 0.42, 0.06); bed.emission_energy_multiplier = 1.3
	for k in 3:
		var b: Array = p.basins[2 - k]; var floor_ := MeshInstance3D.new(); floor_.name = "Bed"; var disc := CylinderMesh.new(); disc.top_radius = 1.0; disc.bottom_radius = 1.0; disc.height = 0.02; disc.radial_segments = 40; floor_.mesh = disc; floor_.material_override = bed; floor_.scale = Vector3(b[2] + 0.1, 1.0, b[3] + 0.1); floor_.position = Vector3(b[0], L[k] - 0.27, b[1]); all.add_child(floor_)
		var y: float = L[k] - 0.13; var o := _circle(Vector2(b[0], b[1]), b[2] + 0.10, 40, b[3] + 0.10); var pool: Node3D = LIQUID.pool({"kind": "honey", "outline": o, "at": Vector3(0, y, 0), "filled": true, "deep": p.cut, "seed": 5 + k}); pool.name = "Basin%d" % k; all.add_child(pool); var look: ShaderMaterial = (LIQUID.paint("honey") as ShaderMaterial).duplicate(); look.set_shader_parameter("lake", 1.0); look.set_shader_parameter("comes", Vector2(0, 1)); LIQUID.tell(look); (pool.get_child(0) as MeshInstance3D).material_override = look      # (young honey, straight out of the palace: gold, not red)
		var kerb := MAKER.own("bee kerb %d" % k, LOOK, _kerb.bind(k), 90.0); kerb.name = "Kerb"; kerb.position = Vector3(b[0], L[k], b[1]); all.add_child(kerb)
	for side in [-1.0, 1.0]:                                                                                       # out of the lowest basin, across the square and over the rim beside the gate
		var way := PackedVector3Array([Vector3(side * 0.9, L[0] - 0.20, -50.0), Vector3(side * 2.0, L[0] - 0.13, -49.2), Vector3(side * 3.2, L[0] - 0.15, -48.3)]); for q in p.channel.slice(1, 4): way.append(Vector3(q[0] * side, L[0] - 0.18, q[1]))
		for q in [[-41.9, -0.20], [-41.0, -0.28], [-40.3, -0.75], [-39.8, -1.9], [-39.5, -3.6]]: way.append(Vector3(7.65 * side, L[0] + q[1], q[0]))
		for i in 11: way.append(Vector3(7.65 * side, L[0] - 6.2 - 2.8 * i, -39.3 + 0.10 * i))
		var run := BOWL.flow(way, Vector3.ZERO, 2.1, 31 + int(side)); run.name = "HoneyStream" + ("East" if side > 0.0 else "West"); all.add_child(run)
	for q in [[p.spills[0], L[2], p.basins[1], L[1], 2.0], [p.spills[1], L[1], p.basins[2], L[0], 2.2]]:             # from basin to basin
		var z0: float = q[0][1] + 0.9; var top := Vector3(0, q[1] - 0.13, z0); var to := Vector3(0, q[3] - 0.18, q[2][1] - q[2][3] * 0.45); var edge := Vector3(0, q[1] - 0.17, (-65.95 if q[1] > 0.0 else -53.95) + 0.15); var way: PackedVector3Array = [Vector3(0, q[1] - 0.12, edge.z - 1.6), Vector3(0, q[1] - 0.11, edge.z - 0.7), edge, edge + Vector3(0, -0.28, 0.42), edge + Vector3(0, -1.1, 0.72), edge + Vector3(0, -2.2, 0.92), Vector3(0, q[3] - 0.10, edge.z + 1.05), Vector3(0, q[3] - 0.30, edge.z + 1.5)]
		var fall := BOWL.flow(way, Vector3(0, 0, 1), q[4], 41, 3.0); fall.name = "HoneyFall%d" % (falls.size() + 1); fall.material_override = fall.material_override.duplicate(); all.add_child(fall); var foot := Vector3(0, q[3] - 0.13, edge.z + 1.1)
		falls.append([fall.material_override, foot, q[1], q[4] * 0.5]); LIQUID.feet(fall, [foot + Vector3(-0.6, 0, 0.2), foot + Vector3(0.1, 0, 0.35), foot + Vector3(0.7, 0, 0.2)])      # (rings where it goes in)
	for q in TAPS:                                                                                                     # and four fountains of it: a hive on a post, with a spout
		var at := Vector3(q[0], L[q[1]] + 0.045, q[2]); var tap := MAKER.own("bee tap", LOOK, HOMES.tap, 60.0); tap.name = "HoneyTap"; tap.position = at; tap.rotation.y = deg_to_rad(q[3]); all.add_child(tap, true); var six := PackedVector2Array(); for k in 6: six.append(Vector2.from_angle(TAU * k / 6.0) * 0.80)
		var pool: Node3D = LIQUID.pool({"kind": "honey", "outline": six, "at": Vector3(0, 0.05, 0), "filled": true, "seed": 9}); var gold: ShaderMaterial = (pool.get_child(0) as MeshInstance3D).material_override.duplicate(); gold.set_shader_parameter("lake", 1.0); LIQUID.tell(gold); (pool.get_child(0) as MeshInstance3D).material_override = gold; tap.add_child(pool); tap.add_child(LIQUID.pour(Vector3(0, 2.60, 0), 0.05, 0.055))
	all.add_child(load("res://scripts/world/bee_honey.gd").new().build(p, falls))


## The lip round a basin: stone with a rim of gold.
static func _kerb(s, _r, _look, _p, k: int) -> void:
	var p := plan(); var b: Array = p.basins[2 - k]; var many := 44; var cuts: Array = [] if k == 0 else [[PI * 0.5, p.spills[2 - k][3] + 0.15]]; if k < 2: cuts.append([-PI * 0.5, 1.4])
	if k == 0: cuts.append([0.95, 1.35]); cuts.append([PI - 0.95, 1.35])
	for i in many:
		var a0 := TAU * i / many; var a1 := TAU * (i + 1) / many; var m := (a0 + a1) * 0.5; var at := Vector2(cos(m) * b[2], sin(m) * b[3]); if cuts.any(func(c): return at.distance_to(Vector2(cos(c[0]) * b[2], sin(c[0]) * b[3])) < c[1] + 0.12): continue
		var q := func(a: float, off: float) -> Vector2: return Vector2(cos(a) * (b[2] + off), sin(a) * (b[3] + off))
		s.another(); s.slab(PackedVector2Array([q.call(a0, 0.0), q.call(a1, 0.0), q.call(a1, 0.40), q.call(a0, 0.40)]), -0.5, 0.17, "trim_stone"); s.slab(PackedVector2Array([q.call(a0, -0.03), q.call(a1, -0.03), q.call(a1, 0.12), q.call(a0, 0.12)]), 0.10, 0.215, "gold")
