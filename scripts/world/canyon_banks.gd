extends RefCounted
## Both sides of the chasm (docs/ice-canyon.md). South: the climbers' lodge, the supply yard, and the bell foundry on its shelf, where a founder who's stood too close to his own work
## for forty years casts one bell after another, and has a crane and a lift to lower them with. North: the yurts, a patchwork roof with hammocks under it, a garden that has no business
## growing there, and a stage that sticks out over the drop. canyon_place.gd puts it all up; canyon_folk.gd says who's about.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const LEDGE := preload("res://scripts/buildings/ledge.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const LAND := preload("res://scripts/world/canyon_land.gd")
const PLACE := {"rock": 0.6, "snow": 0.8, "cold": 0.9, "wind": 0.6, "green": 0.1}

const FOUNDRY := Vector3(23.6, 10.02, -101.2)                  # the middle of its floor. It faces north, over the drop
const WORKS := Vector2(9.6, 6.4)                                # how wide and deep it is,
const ROOF := 4.8                                               # and how high up you can stand on it
const BELL := Vector3(16.9, 10.0, -109.2)
const CAGE := Vector3(28.4, 9.98, -111.6)
const YURTS := [["YurtA", Vector3(-20.9, 10.22, -145.6), 3.0, 38.0, 3], ["YurtB", Vector3(-33.6, 12.62, -146.2), 3.4, 62.0, 8]]       # name, where, how big, which way the door is, dice
const CANOPY := Vector3(-33.6, 12.6, -139.4)
const STAGE := [Vector2(-23.4, -138.4), Vector2(-22.6, -134.0), Vector2(-26.6, -132.8), Vector2(-28.0, -138.2)]
const GARDEN := Vector3(-25.0, 10.2, -141.6)
const LODGE := Vector3(-14.6, 8.42, -105.4)


static func build(place: Node3D, live: bool) -> void:
	_foundry(place, live); _yurts(place, live); _south(place); _north(place)


static func on(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)


# ------------------------------------------------------------------------------------------- the foundry

static func _foundry(place: Node3D, live: bool) -> void:
	var f: Node3D = place._piece("bell foundry", _works, FOUNDRY, 180.0, "Foundry", 160.0, {"seed": 4, "tiles": "grey"})
	_says(f, "BELL FOUNDRY", Vector3(0, 3.62, WORKS.y * 0.5 + 0.36), 0.0060); _says(f, "SPEAK UP", Vector3(0, 3.16, WORKS.y * 0.5 + 0.36), 0.0030)
	place._piece("foundry stairs", preload("res://scripts/world/harbour_place.gd")._stairs.bind(2.8, ROOF, 5.6), Vector3(17.1, FOUNDRY.y, -99.4), 180.0, "FoundryStairs", 110.0)
	for q in [[Vector2(15.6, -99.4), Vector2(18.75, -98.0), [0, 1, 2], "FoundryLanding"], [Vector2(15.6, -98.0), Vector2(20.9, -96.2), [0], "FoundryTurn"]]: LEDGE.put(place, [q[0], Vector2(q[1].x, q[0].y), q[1], Vector2(q[0].x, q[1].y)], FOUNDRY.y + ROOF, {"open": q[2], "bed": func(x, z): return LAND.ground_y(x, z), "place": PLACE, "seed": 15, "name": q[3]})       # (up, round the corner, and onto the roof from behind)
	var bell: Node3D = load("res://scripts/props/great_bell.gd").new().build(BELL, {"note": 0.52, "turn": 0.0, "name": "FounderBell", "order": {"style": "temple", "seed": 6, "place": PLACE, "snow": 0.8}}); place.add_child(bell); place.made["Bell"] = bell; bell.rung.connect(_rung.bind(place))
	place._piece("foundry crane", _crane, Vector3(24.4, 10.0, -110.2), 180.0, "Crane", 130.0); place._piece("foundry lift", _cage, CAGE, 180.0, "Lift", 110.0)
	for q in [["dead bells", _failures, Vector3(20.4, 10.0, -106.6), 200.0, "Failures"], ["gong rack", _gongs, Vector3(28.8, 10.0, -105.9), 205.0, "Gongs"]]: place._piece(q[0], q[1], on(Vector2(q[2].x, q[2].z), -0.02), q[3], q[4], 70.0)
	_says(place.made["Failures"], "TOO FLAT", Vector3(-1.45, 0.42, 1.0), 0.0026); _says(place.made["Failures"], "TOO SHARP", Vector3(1.50, 0.42, 1.0), 0.0021)
	if live: var smoke: Node3D = load("res://scripts/props/smoke_plume.gd").new().build(f.transform * (f.get_meta("sockets", {}).get("smoke", Vector3(0, 9, 0)) as Vector3), "kiln"); place.add_child(smoke)


## Everybody's snow comes down when that one goes.
static func _rung(hard: float, _by, place: Node3D) -> void:
	if hard < 0.35 or not place.is_inside_tree(): return
	var here: Vector3 = place.to_global(BELL)
	var n := 0
	for things in place.get_tree().get_nodes_in_group("land_things"):
		if not place.is_ancestor_of(things): continue
		for i in things.around(here, 24.0 * clampf(hard, 0.4, 1.0)):            # (it goes out in a ring)
			var from: Vector3 = things.to_global((things.list[i][4] as Transform3D).origin) - here; from.y = 0.0; n += 1; if n > 18: return
			place.get_tree().create_timer(0.15 + from.length() / 30.0).timeout.connect(func() -> void: if is_instance_valid(things) and things.is_inside_tree(): things.knock(i, from.normalized() * 0.35))


static func _works(s, r: RandomNumberGenerator, look: Dictionary, p) -> void:
	var w := WORKS.x; var d := WORKS.y; var hw := w * 0.5; var hd := d * 0.5; const T := 0.55; const GAP := 3.2
	s.box(Vector3(w + 0.5, 0.6, d + 0.5), Vector3(0, -0.29, 0), "flag"); s.solid(Vector3(w + 0.5, 0.6, d + 0.5), Vector3(0, -0.31, 0))
	s.box(Vector3(w - 2.0 * T - 0.02, 0.1, d - 2.0 * T - 0.02), Vector3(0, -0.02, 0), "flag")      # (a floor of its own inside, or it snows on it)
	# walls of stone, thick at the foot; one side open to the yard under a beam
	for q in [[Vector3(-hw + T * 0.5, 0, 0), Vector3(T, 0, d)], [Vector3(hw - T * 0.5, 0, 0), Vector3(T, 0, d)], [Vector3(0, 0, -hd + T * 0.5), Vector3(w, 0, T)], [Vector3(-(hw + GAP * 0.5) * 0.5, 0, hd - T * 0.5), Vector3(hw - GAP * 0.5, 0, T)], [Vector3((hw + GAP * 0.5) * 0.5, 0, hd - T * 0.5), Vector3(hw - GAP * 0.5, 0, T)]]:
		var size: Vector3 = q[1]; s.box(Vector3(size.x, ROOF - 0.3, size.z), q[0] + Vector3.UP * (ROOF - 0.3) * 0.5, "rubble"); s.solid(Vector3(size.x, ROOF - 0.3, size.z), q[0] + Vector3.UP * (ROOF - 0.3) * 0.5); s.box(Vector3(size.x + 0.22, 0.7, size.z + 0.22), q[0] + Vector3.UP * 0.2, "cliff")
	for x in [-hw, hw]: for z in [-hd, hd]:
		for k in 6: s.another(); var b := 0.78 if k % 2 == 0 else 0.60; s.box(Vector3(b, 0.72, 1.38 - b), Vector3(x - signf(x) * (b * 0.5 - 0.09), 0.36 + k * 0.735, z - signf(z) * ((1.38 - b) * 0.5 - 0.09)), "quoin")
	s.box(Vector3(GAP, 1.05, T), Vector3(0, ROOF - 0.82, hd - T * 0.5), "rubble"); s.solid(Vector3(GAP, 1.05, T), Vector3(0, ROOF - 0.82, hd - T * 0.5)); s.beam(Vector3(-GAP * 0.5 - 0.5, 3.25, hd + 0.02), Vector3(GAP * 0.5 + 0.5, 3.25, hd + 0.02), 0.42, 0.40, "bark")
	for e in [-1.0, 1.0]: s.box(Vector3(0.34, 3.1, 0.62), Vector3(e * (GAP * 0.5 + 0.14), 1.52, hd - T * 0.5), "bark"); s.solid(Vector3(0.34, 3.1, 0.62), Vector3(e * (GAP * 0.5 + 0.14), 1.52, hd - T * 0.5)); s.beam(Vector3(e * (GAP * 0.5 + 0.1), 2.3, hd + 0.1), Vector3(e * (GAP * 0.5 - 0.75), 3.1, hd + 0.1), 0.18, 0.18, "bark")
	s.box(Vector3(4.4, 1.12, 0.08), Vector3(0, 3.42, hd + 0.28), "door"); for y in [2.86, 3.98]: s.box(Vector3(4.55, 0.08, 0.14), Vector3(0, y, hd + 0.28), "bronze")
	for x in [-3.35, 3.35]:                                                    # barred windows, with the fire behind them
		s.box(Vector3(1.05, 1.15, 0.05), Vector3(x, 2.05, hd + 0.02), "paper"); for k in 4: s.box(Vector3(0.05, 1.2, 0.07), Vector3(x - 0.39 + k * 0.26, 2.05, hd + 0.07), "dark"); s.box(Vector3(1.4, 0.2, 0.24), Vector3(x, 1.38, hd + 0.08), "trim_stone"); s.box(Vector3(1.5, 0.28, 0.2), Vector3(x, 2.76, hd + 0.06), "bark"); s.lamp(Vector3(x, 2.0, hd + 0.8))
	# the roof you can walk on: a floor of stone, a wall with teeth round it, and the way in from the stairs at one end
	s.box(Vector3(w + 0.3, 0.34, d + 0.3), Vector3(0, ROOF - 0.17, 0), "flag"); s.solid(Vector3(w + 0.3, 0.34, d + 0.3), Vector3(0, ROOF - 0.17, 0))
	for z in [-1.9, 0.0, 1.9]: s.beam(Vector3(-hw + 0.3, ROOF - 0.5, z), Vector3(hw - 0.3, ROOF - 0.5, z), 0.28, 0.34, "bark")
	var teeth := func(a: Vector3, b: Vector3) -> void:
		var n := maxi(1, roundi(a.distance_to(b) / 1.5)); var way := (b - a).normalized(); var turn := Basis(Vector3.UP, atan2(way.x, way.z)); var mid := (a + b) * 0.5; s.box(Vector3(0.38, 0.52, a.distance_to(b)), mid + Vector3.UP * 0.26, "rubble", turn); s.ramp(a + Vector3.UP * 0.95, b + Vector3.UP * 0.95, 0.36); s.ramp(a + Vector3.UP * 0.5, b + Vector3.UP * 0.5, 0.36)
		for k in n: var c := a.lerp(b, (k + 0.5) / n); s.another(); s.box(Vector3(0.44, 0.46, 0.86), c + Vector3.UP * 0.72, "quoin", turn); if p.snow > 0.05: s.cushion(Vector2(0.44, 0.84), c + Vector3.UP * 0.95, 0.08 + 0.10 * p.snow, turn)
	var x1 := hw - 0.05; var z1 := hd - 0.05                                    # (turned about, west is +x here: that's where the stairs come up, and the bridge from the needle)
	teeth.call(Vector3(-x1, ROOF, -z1), Vector3(-x1, ROOF, z1)); teeth.call(Vector3(-x1, ROOF, -z1), Vector3(x1 - 2.1, ROOF, -z1)); teeth.call(Vector3(-x1, ROOF, z1), Vector3(x1 - 0.9, ROOF, z1)); teeth.call(Vector3(x1, ROOF, -z1), Vector3(x1, ROOF, 0.7))
	if p.snow > 0.05: for q in [[-3.2, -1.9, 2.2, 1.6], [0.9, -2.2, 2.6, 1.0], [-3.6, 1.9, 1.6, 1.4], [2.9, 2.2, 1.8, 0.8]]: s.cushion(Vector2(q[2], q[3]), Vector3(q[0], ROOF, q[1]), 0.22)
	# the furnace: a brick belly in the back corner, open in front, and its stack up through the roof
	var at := Vector3(-2.7, 0, -1.35)
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(1.35, 0), Vector2(1.42, 0.3), Vector2(1.32, 1.5), Vector2(0.95, 2.5), Vector2(0.72, 3.4), Vector2(0.66, ROOF), Vector2(0.62, ROOF + 1.5), Vector2(0.54, ROOF + 2.6), Vector2(0.64, ROOF + 2.7), Vector2(0.64, ROOF + 2.95), Vector2(0.44, ROOF + 2.95), Vector2(0.40, ROOF + 2.5)]), at, "brick", 18)
	for y in [0.5, 1.55, 2.5, ROOF + 0.4, ROOF + 1.6]: var q: float = [1.44, 1.34, 0.98, 0.69, 0.64][[0.5, 1.55, 2.5, ROOF + 0.4, ROOF + 1.6].find(y)]; s.turned(PackedVector2Array([Vector2(q - 0.06, -0.05), Vector2(q + 0.02, -0.05), Vector2(q + 0.02, 0.05), Vector2(q - 0.06, 0.05)]), at + Vector3.UP * y, "bronze", 18)
	s.solid(Vector3(2.2, 3.0, 2.2), at + Vector3.UP * 1.5); s.solid(Vector3(1.15, ROOF + 3.0, 1.15), at + Vector3.UP * (ROOF + 3.0) * 0.5)
	var mouth := at + Vector3(0.62, 0.78, 1.15); s.box(Vector3(1.0, 0.9, 0.2), mouth + Vector3(0.0, 0, 0.0), "amber", Basis(Vector3.UP, 0.5)); s.box(Vector3(1.24, 0.2, 0.42), mouth + Vector3(0, 0.55, 0.04), "quoin", Basis(Vector3.UP, 0.5)); s.box(Vector3(1.3, 0.16, 0.6), mouth + Vector3(0.05, -0.5, 0.12), "quoin", Basis(Vector3.UP, 0.5)); s.lamp(mouth + Vector3(0.35, 0.2, 0.7)); s.socket("smoke", at + Vector3(0, ROOF + 3.0, 0))
	for k in 9: var a := r.randf() * TAU; s.egg(mouth + Vector3(cos(a) * 0.3, -0.36 + r.randf() * 0.12, 0.10 + sin(a) * 0.12), Vector3(0.12, 0.09, 0.11), "honey" if k % 3 else "dark", Basis(Vector3.UP, a), 7, 5)
	# a bell half cast, in its pit of sand; a mould waiting; the hammers
	s.turned(PackedVector2Array([Vector2(1.05, -0.02), Vector2(1.28, 0.0), Vector2(1.30, 0.30), Vector2(1.08, 0.32), Vector2(1.04, 0.10)]), Vector3(1.4, 0, -0.9), "quoin", 20); s.turned(PackedVector2Array([Vector2(0, 0.16), Vector2(1.06, 0.12)]), Vector3(1.4, 0, -0.9), "straw", 18); s.solid(Vector3(2.0, 1.6, 2.0), Vector3(1.4, 0.8, -0.9))
	s.turned(PackedVector2Array([Vector2(0.92, 0.12), Vector2(0.95, 0.24), Vector2(0.80, 0.55), Vector2(0.72, 1.05), Vector2(0.62, 1.42), Vector2(0.34, 1.62), Vector2(0, 1.66)]), Vector3(1.4, 0, -0.9), "bronze", 24); for y in [0.34, 1.02, 1.12]: var q: float = {0.34: 0.93, 1.02: 0.755, 1.12: 0.735}[y]; s.turned(PackedVector2Array([Vector2(q - 0.05, -0.02), Vector2(q + 0.02, 0.0), Vector2(q - 0.05, 0.02)]), Vector3(1.4, y, -0.9), "gold", 24)
	s.tube(PackedVector3Array([Vector3(1.4, 1.60, -0.9), Vector3(1.4, 1.86, -0.9), Vector3(1.4, ROOF - 0.4, -0.9)]), 0.035, "dark", 6)
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.62, 0), Vector2(0.60, 0.9), Vector2(0.42, 1.25), Vector2(0.16, 1.32), Vector2(0.14, 1.22), Vector2(0, 1.2)]), Vector3(3.5, 0, 0.9), "earth", 18); for y in [0.25, 0.75]: s.turned(PackedVector2Array([Vector2(0.60, -0.03), Vector2(0.65, 0), Vector2(0.60, 0.03)]), Vector3(3.5, y, 0.9), "rope", 18)
	s.solid(Vector3(1.1, 1.2, 1.1), Vector3(3.5, 0.6, 0.9)); s.box(Vector3(2.6, 0.12, 0.7), Vector3(-0.6, 0.95, -hd + 0.98), "wood"); s.solid(Vector3(2.6, 1.0, 0.7), Vector3(-0.6, 0.5, -hd + 0.98)); for x in [-1.8, 0.6]: s.box(Vector3(0.14, 0.95, 0.6), Vector3(x, 0.47, -hd + 0.98), "bark")
	for k in 6: var x := -1.6 + k * 0.42; s.tube(PackedVector3Array([Vector3(x, 1.75, -hd + T + 0.06), Vector3(x + 0.02, 2.35 + 0.12 * (k % 3), -hd + T + 0.08)]), 0.022, "wood", 6); s.box(Vector3(0.12 + 0.03 * (k % 3), 0.11, 0.09), Vector3(x, 1.72, -hd + T + 0.09), "dark")
	s.box(Vector3(2.7, 0.08, 0.12), Vector3(-0.55, 2.2, -hd + T + 0.03), "wood")
	for k in 3: s.another(); var x := -1.35 + k * 0.62; s.turned(PackedVector2Array([Vector2(0.10 + 0.03 * k, 0), Vector2(0.085 + 0.025 * k, 0.10), Vector2(0.05 + 0.015 * k, 0.19), Vector2(0, 0.20)]), Vector3(x, 1.01, -hd + 0.98), "gold" if k == 1 else "bronze", 12)
	var was: Transform3D = s.at
	for x in [-1.9, 3.4]: s.at = was * Transform3D(Basis.IDENTITY, Vector3(x, ROOF - 0.62, 1.2)); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.4, 0.6, 0.4), r, look); s.at = was; s.lamp(Vector3(x, ROOF - 1.4, 1.2))
	s.indoors(AABB(Vector3(-hw + T, 0, -hd + T), Vector3(w - 2.0 * T, ROOF - 0.4, d - 2.0 * T)))


## A jib on a post, with a bell on its hook that's been waiting for the weather since autumn.
static func _crane(s, r: RandomNumberGenerator, _look, p) -> void:
	s.box(Vector3(1.5, 0.34, 1.5), Vector3(0, 0.05, 0), "quoin"); s.solid(Vector3(1.5, 0.5, 1.5), Vector3(0, 0.0, 0)); s.beam(Vector3(0, 0, 0), Vector3(0, 6.3, 0), 0.38, 0.38, "bark"); s.solid(Vector3(0.42, 6.0, 0.42), Vector3(0, 3.0, 0))
	for e in [Vector3(0.62, 0, 0), Vector3(-0.62, 0, 0), Vector3(0, 0, -0.62)]: s.beam(e + Vector3.UP * 0.15, Vector3(0, 1.7, 0), 0.16, 0.16, "bark")
	var tip := Vector3(0.3, 7.0, 4.4); s.beam(Vector3(0, 5.4, -0.9), tip, 0.26, 0.30, "bark"); s.beam(Vector3(0, 3.5, 0.1), Vector3(0.17, 6.25, 2.3), 0.18, 0.18, "bark"); s.tube(PackedVector3Array([Vector3(0, 6.35, 0), tip + Vector3(0, 0.12, -0.2)]), 0.035, "rope", 6)
	s.turned(PackedVector2Array([Vector2(0.06, -0.10), Vector2(0.24, -0.09), Vector2(0.17, 0.0), Vector2(0.24, 0.09), Vector2(0.06, 0.10)]), tip + Vector3(0.02, -0.12, -0.1), "wood", 14)
	s.hang(tip.y, 0.02, 0.10); s.tube(PackedVector3Array([tip + Vector3(0, -0.1, 0.0), Vector3(tip.x, 3.0, tip.z)]), 0.035, "rope", 6); s.turned(PackedVector2Array([Vector2(0.62, 1.15), Vector2(0.64, 1.22), Vector2(0.52, 1.5), Vector2(0.46, 1.95), Vector2(0.36, 2.28), Vector2(0.16, 2.42), Vector2(0.05, 2.46), Vector2(0.05, 2.75)]), Vector3(tip.x, 0.35, tip.z), "bronze", 22)
	s.turned(PackedVector2Array([Vector2(0.60, 1.16), Vector2(0.44, 1.9), Vector2(0.1, 2.3)]), Vector3(tip.x, 0.35, tip.z), "dark", 18); s.egg(Vector3(tip.x, 1.45, tip.z), Vector3(0.13, 0.13, 0.13), "dark", Basis.IDENTITY, 10, 7); s.tube(PackedVector3Array([Vector3(tip.x, 2.4, tip.z), Vector3(tip.x, 1.5, tip.z)]), 0.03, "dark", 6); s.unhang()
	s.turned(PackedVector2Array([Vector2(0, -0.45), Vector2(0.26, -0.45), Vector2(0.26, -0.36), Vector2(0.15, -0.34), Vector2(0.15, 0.34), Vector2(0.26, 0.36), Vector2(0.26, 0.45), Vector2(0, 0.45)]), Vector3(0, 1.45, -0.42), "wood", 14); var coil := PackedVector3Array(); for i in 60: var a := i * 0.7; coil.append(Vector3(cos(a) * 0.19, 1.45 + lerpf(-0.30, 0.30, i / 59.0), -0.42 + sin(a) * 0.19))
	s.tube(coil, 0.030, "rope", 5)
	s.tube(PackedVector3Array([Vector3(0, 1.75, -0.6), Vector3(0, 5.6, -0.85), tip + Vector3(0, 0.05, -0.3)]), 0.028, "rope", 5); for k in 4: var a := k * PI * 0.5; s.beam(Vector3(0, 1.94, -0.42), Vector3(cos(a) * 0.5, 1.96, -0.42 + sin(a) * 0.5), 0.05, 0.05, "wood")
	if p.snow > 0.05: s.cushion(Vector2(0.3, 3.0), Vector3(0.18, 6.55, 2.4), 0.12, Basis(Vector3.RIGHT, -0.30)); s.cushion(Vector2(1.3, 0.5), Vector3(0, 0.22, 0.45), 0.16)


## The lift: a basket on four ropes, a frame over the edge, and a wheel. It goes down. Nobody's said about up.
static func _cage(s, r: RandomNumberGenerator, look: Dictionary, p) -> void:
	for x in [-1.35, 1.35]:
		s.beam(Vector3(x, -0.4, -0.7), Vector3(x, 3.9, -0.7), 0.24, 0.24, "bark"); s.solid(Vector3(0.28, 3.9, 0.28), Vector3(x, 1.9, -0.7)); s.beam(Vector3(x, 3.75, -1.7), Vector3(x, 3.75, 2.5), 0.22, 0.26, "bark"); s.beam(Vector3(x, 2.2, -0.7), Vector3(x, 3.65, 1.0), 0.16, 0.16, "bark"); s.beam(Vector3(x, 0.1, -2.0), Vector3(x, 2.4, -0.75), 0.15, 0.15, "bark")
	for z in [-1.4, 1.4, 2.3]: s.beam(Vector3(-1.6, 3.95, z), Vector3(1.6, 3.95, z), 0.18, 0.18, "wood")
	PIECES._little_roof(s, 3.8, 3.2, 4.02); if p.snow > 0.05: for e in [-1.0, 1.0]: s.cushion(Vector2(3.3, 1.25), Vector3(0, 4.33, e * 0.78), 0.20, Basis(Vector3.RIGHT, e * 0.30))
	# the basket
	s.box(Vector3(2.1, 0.12, 1.9), Vector3(0, 0.0, 1.35), "floor"); s.solid(Vector3(2.1, 0.3, 1.9), Vector3(0, -0.09, 1.35))
	for i in 9: var x := -1.05 + i * 0.2625; for z in [0.42, 2.28]: if z > 1.0 or absf(x) > 0.75: s.another(); s.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x * 1.03, 1.05, z + (0.03 if z > 1.0 else -0.03))]), 0.028, "straw", 5)
	for i in 7: var z := 0.42 + i * 0.31; for x in [-1.05, 1.05]: s.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x * 1.03, 1.05, z)]), 0.028, "straw", 5)
	for y in [0.35, 0.7, 1.05]: s.tube(PackedVector3Array([Vector3(-0.72, y, 0.40), Vector3(-1.08, y, 0.42), Vector3(-1.08, y, 2.3), Vector3(1.08, y, 2.3), Vector3(1.08, y, 0.42), Vector3(0.72, y, 0.40)]), 0.045 if y > 1.0 else 0.030, "straw", 6)
	s.solid(Vector3(0.12, 1.1, 1.9), Vector3(-1.08, 0.55, 1.35)); s.solid(Vector3(0.12, 1.1, 1.9), Vector3(1.08, 0.55, 1.35)); s.solid(Vector3(2.2, 1.1, 0.12), Vector3(0, 0.55, 2.3))
	for x in [-1.0, 1.0]: for z in [0.46, 2.24]: s.tube(PackedVector3Array([Vector3(x, 1.05, z), Vector3(x * 0.25, 3.1, 1.35 + (z - 1.35) * 0.25)]), 0.026, "rope", 5)
	s.tube(PackedVector3Array([Vector3(0, 3.05, 1.35), Vector3(0, 3.95, 1.35), Vector3(0, 4.0, -0.4), Vector3(0.0, 1.35, -1.75)]), 0.045, "rope", 7); s.turned(PackedVector2Array([Vector2(0.03, -0.05), Vector2(0.62, -0.05), Vector2(0.55, 0.0), Vector2(0.62, 0.05), Vector2(0.03, 0.05)]), Vector3(0, 1.2, -1.85), "wood", 18); s.beam(Vector3(0, 0, -1.85), Vector3(0, 1.4, -1.85), 0.16, 0.16, "bark"); s.solid(Vector3(0.6, 1.3, 0.6), Vector3(0, 0.6, -1.85))
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(1.35, 3.55, -1.35)); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.36, 0.55, 0.36), r, look); s.at = was; s.lamp(Vector3(1.35, 3.0, -1.35))


## Bells that came out wrong. He says they came out quiet.
static func _failures(s, r: RandomNumberGenerator, _look, _p) -> void:
	var lying := func(k: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.20), Vector3(0, 0.98 * k - 0.05, 0))          # on its side, lip and shoulder both on the ground
	_bell(s, Transform3D(Basis(Vector3.UP, 0.3).scaled_local(Vector3(1.12, 0.36, 1.12)), Vector3(-1.45, 0.0, 0.10)), 0.66, "bronze", 0.0, -1.0)
	_bell(s, Transform3D(Basis(Vector3.UP, 3.75), Vector3(0.05, 0.0, -0.45)) * lying.call(0.60), 0.60, "copper", 0.0, 2.7)
	_bell(s, Transform3D(Basis(Vector3.UP, 0.8).scaled_local(Vector3(0.9, 1.75, 0.9)), Vector3(1.50, 0.0, 0.05)), 0.42, "gold", 0.88, -1.0)
	_bell(s, Transform3D(Basis(Vector3.UP, 5.3), Vector3(0.80, 0.0, 0.85)) * lying.call(0.27), 0.27, "gold", 0.0, -1.0)
	_bell(s, Transform3D(Basis(Vector3.RIGHT, 0.07), Vector3(-0.55, -0.02, 0.95)), 0.30, "bronze", 0.0, 0.25)
	for x in [-1.45, 1.50]: s.box(Vector3(0.78, 0.24, 0.035), Vector3(x, 0.42, 0.98), "wood"); s.beam(Vector3(x, -0.15, 0.95), Vector3(x, 0.50, 0.95), 0.05, 0.04, "bark")
	for i in 16: var at := Vector3(r.randf_range(-1.9, 1.9), 0.02, r.randf_range(-0.9, 1.3)); s.leaf(at, at + Vector3(r.randf_range(-0.22, 0.22), 0.05, r.randf_range(-0.22, 0.22)), 0.014, "straw")


## A cast bell, its lip at [at]: rolled lip, two bands, ribs, a loop to hang it by. [sharp] draws it in to a point; [crack] is where round it it's split (below 0: it isn't).
static func _bell(s, at: Transform3D, k: float, finish: String, sharp := 0.0, crack := -1.0) -> void:
	const OUT := [[0.88, 0.02], [1.00, 0.0], [1.03, 0.07], [0.97, 0.16], [0.90, 0.22], [0.93, 0.26], [0.93, 0.31], [0.87, 0.35], [0.79, 0.75], [0.77, 0.80], [0.80, 0.84], [0.80, 0.90], [0.75, 0.94], [0.70, 1.30], [0.73, 1.34], [0.72, 1.40], [0.62, 1.52], [0.40, 1.62], [0.0, 1.66]]
	const IN := [[0.0, 1.50], [0.50, 1.40], [0.66, 1.10], [0.74, 0.50], [0.88, 0.02]]
	var was: Transform3D = s.at; s.another(); s.at = was * at
	var line := func(from: Array) -> PackedVector2Array: return PackedVector2Array(from.map(func(q): return Vector2(q[0] * (1.0 - sharp * q[1] / 1.66), q[1]) * k))
	var skin: PackedVector2Array = line.call(OUT); s.turned(skin, Vector3.ZERO, finish, 28); s.turned(line.call(IN), Vector3.ZERO, "dark", 18)
	var on_ := func(a: float, y: float, over: float) -> Vector3:                # a point on the outside of it
		var wide := skin[1].x
		for i in range(2, skin.size()):
			if skin[i].y >= y * k: wide = remap(y * k, skin[i - 1].y, skin[i].y, skin[i - 1].x, skin[i].x); break
		return Vector3(sin(a) * (wide + over), y * k, cos(a) * (wide + over))
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		for q in [[0.36, 0.76], [0.95, 1.29]]: s.tube(PackedVector3Array([on_.call(a, q[0], 0.0), on_.call(a, (q[0] + q[1]) * 0.5, 0.0), on_.call(a, q[1], 0.0)]), 0.022 * k, finish, 5)
	if sharp < 0.5: s.tube(PackedVector3Array(range(9).map(func(i): return Vector3(cos(PI * i / 8.0) * 0.24, 1.56 + sin(PI * i / 8.0) * 0.34, 0) * k)), 0.065 * k, finish, 7)
	if crack >= 0.0:
		var rows := []
		for j in 9:
			var a := crack + [0.0, 0.10, -0.03, 0.09, 0.02, 0.16, 0.08, 0.20, 0.15][j] as float; var half := 0.055 * (1.0 - j / 8.0) + 0.004; var y := 0.02 + 1.22 * j / 8.0
			rows.append(PackedVector3Array([on_.call(a - half, y, 0.012 * k), on_.call(a, y, 0.016 * k), on_.call(a + half, y, 0.012 * k)]))
		s.sheet(rows, "dark"); s.sheet(rows, "dark", true)
	var round_ := PackedVector3Array()
	for q in [Vector2(1.0, 0.0), Vector2(0.74 * (1.0 - sharp * 0.8), 1.38)]: for i in 8: round_.append(Vector3(sin(TAU * i / 8.0) * q.x, q.y, cos(TAU * i / 8.0) * q.x) * k)
	round_.append(Vector3(0, 1.66, 0) * k); s.hull(round_); s.at = was


static func _gongs(s, _r, _look, p) -> void:
	for x in [-1.6, 1.6]: s.beam(Vector3(x, 0, 0), Vector3(x, 2.4, 0), 0.17, 0.17, "post"); s.beam(Vector3(x, 0.06, -0.55), Vector3(x, 0.06, 0.55), 0.17, 0.14, "post"); s.solid(Vector3(0.2, 2.4, 0.4), Vector3(x, 1.2, 0))
	s.beam(Vector3(-1.95, 2.38, 0), Vector3(1.95, 2.38, 0), 0.18, 0.20, "post"); s.solid(Vector3(3.0, 1.5, 0.16), Vector3(0, 1.4, 0))
	for q in [[-0.95, 0.52, "bronze"], [0.12, 0.42, "gold"], [0.98, 0.32, "copper"]]:
		var rad: float = q[1]; var was: Transform3D = s.at; s.hang(2.3, 0.04, 0.25); s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(q[0], 2.15 - rad - 0.1, 0)); s.turned(PackedVector2Array([Vector2(0, -0.09), Vector2(0.22, -0.08), Vector2(0.27, -0.02), Vector2(0.86, 0.0), Vector2(0.95, 0.03), Vector2(1.0, 0.12), Vector2(0.96, 0.13), Vector2(0.88, 0.05), Vector2(0, 0.0)].map(func(v): return Vector2(v.x * rad, v.y * 0.6))), Vector3.ZERO, q[2], 26); s.at = was
		for e in [-0.5, 0.5]: s.tube(PackedVector3Array([Vector3(q[0] + e * rad, 2.32, 0), Vector3(q[0] + e * rad, 2.15 - rad * 0.22, 0)]), 0.012, "rope", 4)
		s.unhang()
	if p.snow > 0.05: s.cushion(Vector2(3.6, 0.22), Vector3(0, 2.49, 0), 0.12)


static func _says(on_: Node3D, text: String, at: Vector3, size := 0.0024) -> void: preload("res://scripts/world/canyon_needle.gd")._says(on_, text, at, size)


# ------------------------------------------------------------------------------------------- the yurts

static func _yurts(place: Node3D, live: bool) -> void:
	for q in YURTS:
		var y: Node3D = place._piece("yurt %s" % q[0], _yurt.bind(q[2], q[4]), q[1], q[3], q[0], 120.0, {"seed": q[4]})
		if live: var smoke: Node3D = load("res://scripts/props/smoke_plume.gd").new().build(y.transform * Vector3(0.35, _crown(q[2]) + 1.05, 0), "chimney"); place.add_child(smoke)
	_says(place.made["YurtA"], "SHOES OFF. HOOVES FINE.", Vector3(0, 2.54, YURTS[0][2] + 0.34), 0.0024)


static func _crown(rad: float) -> float: return 2.12 + rad * 0.50


## A round tent of felt over a lattice, patched till there's more patch than tent. You can go in: there's a stove in the middle, beds round the wall, and a rug.
static func _yurt(s, r: RandomNumberGenerator, look: Dictionary, p, rad: float, which: int) -> void:
	const WALL := 2.12; const DOOR := 0.80; var top := _crown(rad); var gap := asin(DOOR / rad); var n := 14 if s.low else 36; var cloth := ["wool", "cream", "knit_cream"][which % 3] as String
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(rad + 0.30, 0.0), Vector2(rad + 0.34, -0.30), Vector2(rad + 0.1, -0.9)]), Vector3(0, 0.05, 0), "floor", 28); s.solid(Vector3(rad * 1.5, 0.3, rad * 1.5), Vector3(0, -0.10, 0)); s.turned(PackedVector2Array([Vector2(0, 0.006), Vector2(rad - 0.16, 0.006)]), Vector3(0, 0.05, 0), "floor", 28); for k in 6: s.box(Vector3(0.02, 0.012, rad * 1.7), Vector3(-rad * 0.7 + k * rad * 0.28, 0.054, 0), "dark")
	s.hull(PackedVector3Array(range(16).map(func(k): return Vector3(sin(TAU * k / 16.0) * (rad + 0.3), 0.05, cos(TAU * k / 16.0) * (rad + 0.3))) + range(16).map(func(k): return Vector3(sin(TAU * k / 16.0) * (rad + 0.3), -0.4, cos(TAU * k / 16.0) * (rad + 0.3)))))
	var on := func(a: float, y: float, out := 0.0) -> Vector3: var bulge := 0.05 * sin(a * 9.0 + y * 2.0) * smoothstep(0.0, 0.4, y) + 0.10 * sin(PI * clampf(y / WALL, 0.0, 1.0)); return Vector3(sin(a) * (rad + bulge + out), y, cos(a) * (rad + bulge + out))
	for side in [0.0, -0.07]:                                                  # the wall, outside and in
		var rows := []
		for j in 7:
			var row := PackedVector3Array(); for i in n + 1: row.append(on.call(lerpf(gap, TAU - gap, float(i) / n), WALL * j / 6.0 + 0.03, side))
			rows.append(row)
		s.sheet(rows, cloth if side == 0.0 else "quilt", side != 0.0)
	var over := func(a: float, t: float) -> Vector3: var y := lerpf(WALL - 0.06, top, t); var q := lerpf(rad + 0.22, 0.48, t) + 0.16 * sin(PI * t); return Vector3(sin(a) * q, y + 0.30 * sin(PI * t) + 0.025 * sin(a * 13.0) * (1.0 - t), cos(a) * q)
	for side in [0.0, -0.06]:
		var rows := []
		for j in 8:
			var row := PackedVector3Array(); for i in n + 5: row.append(over.call(TAU * i / (n + 4), j / 7.0) + Vector3.UP * side)
			rows.append(row)
		s.sheet(rows, cloth if side == 0.0 else "quilt", side != 0.0)
	var hues := ["knit", "knit_blue", "knit_green", "knit_gold", "knit_brown", "cloth_blue", "quilt", "cloth_green", "pink_paint"]             # the patches
	for k in (10 if s.low else 44):
		var a := r.randf() * TAU; var hue: String = hues[r.randi() % hues.size()]; var wide := r.randf_range(0.55, 1.35) / rad; var rows := []; var roof := k % 5 < 3; var t0 := r.randf_range(0.02, 0.60); var t1 := t0 + r.randf_range(0.20, 0.38); var skew := r.randf_range(-0.05, 0.05)
		if not roof: a = lerpf(gap + 0.25, TAU - gap - 0.25 - wide, r.randf())
		for j in 4:
			var row := PackedVector3Array()
			for i in 6: var t := lerpf(t0, t1, j / 3.0); var b := a + (i / 5.0 + skew * j) * wide * (1.0 if not roof else 1.0 / lerpf(1.0, 0.55, t)); row.append(over.call(b, t) + Vector3.UP * 0.030 if roof else on.call(b, 0.06 + t * WALL * 0.95, 0.025))
			rows.append(row)
		s.another(); s.sheet(rows, hue)
	for y in [0.55, 1.30, 1.96]:                                               # ropes round it
		var line := PackedVector3Array(); for i in n + 1: line.append(on.call(lerpf(gap + 0.02, TAU - gap - 0.02, float(i) / n), y + 0.02 * sin(i * 1.7), 0.035))
		s.tube(line, 0.022, "rope", 5)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0; var line := PackedVector3Array(); for j in 7: line.append(over.call(a, 0.95 * (1.0 - j / 6.0)) + Vector3.UP * 0.045)
		if absf(wrapf(a, -PI, PI)) > gap + 0.15: line.append(on.call(a, 1.0, 0.06)); line.append(on.call(a, 0.55, 0.05)); s.tube(line, 0.020, "rope", 5)
	s.turned(PackedVector2Array([Vector2(0.50, top - 0.10), Vector2(0.56, top - 0.02), Vector2(0.50, top + 0.08), Vector2(0.40, top + 0.06), Vector2(0.40, top - 0.10)]), Vector3.ZERO, "red_paint", 20); for k in 4: var a := PI * k / 4.0; s.beam(Vector3(cos(a) * 0.46, top + 0.02, sin(a) * 0.46), Vector3(-cos(a) * 0.46, top + 0.02, -sin(a) * 0.46), 0.05, 0.05, "wood")
	s.turned(PackedVector2Array([Vector2(0.46, 0.0), Vector2(0.30, 0.16), Vector2(0, 0.20)]), Vector3(0, top + 0.04, 0), "knit_blue", 14)
	if p.snow > 0.05:                                                          # snow, slid off the front where the door gets slammed
		for k in 7:
			var a0 := 0.62 + k * 0.72 + r.randf_range(-0.05, 0.05); var a1 := a0 + r.randf_range(0.46, 0.66); var low := r.randf_range(0.04, 0.16); var high := r.randf_range(0.62, 0.86); var deep: float = 0.10 + 0.16 * p.snow; var rows := []
			for j in 6:
				var row := PackedVector3Array(); var v := j / 5.0
				for i in 8: var u := i / 7.0; var edge := clampf(minf(minf(u, 1.0 - u) * 4.5, minf(v, 1.0 - v) * 4.0), 0.0, 1.0); row.append(over.call(lerpf(a0, a1, u + 0.05 * sin(v * 9.0 + k)), lerpf(low, high, v + 0.04 * sin(u * 7.0 + k))) + Vector3.UP * (deep * sqrt(edge) - 0.02))
				rows.append(row)
			s.another(); s.sheet(rows, "snow")
	# the door: a painted frame, and a quilt for a door, hooked back
	var z := cos(gap) * rad; for e in [-1.0, 1.0]: s.box(Vector3(0.18, 2.28, 0.34), Vector3(e * (DOOR + 0.03), 1.14, z + 0.06), "red_paint"); s.solid(Vector3(0.16, 2.26, 0.34), Vector3(e * (DOOR + 0.05), 1.13, z + 0.06)); for y in [0.5, 1.1, 1.7]: s.box(Vector3(0.10, 0.22, 0.02), Vector3(e * (DOOR + 0.03), y, z + 0.24), "gold", Basis(Vector3.BACK, PI * 0.25))
	s.box(Vector3(DOOR * 2.0 + 0.5, 0.26, 0.40), Vector3(0, 2.36, z + 0.06), "red_paint"); s.box(Vector3(DOOR * 2.0 + 0.2, 0.34, 0.05), Vector3(0, 2.54, z + 0.24), "door"); s.box(Vector3(DOOR * 2.0 + 0.7, 0.10, 0.62), Vector3(0, 2.76, z + 0.14), "blue_paint"); if p.snow > 0.05: s.cushion(Vector2(DOOR * 2.0 + 0.5, 0.5), Vector3(0, 2.81, z + 0.14), 0.16)
	s.curtain(0.42, 2.16, Vector3(-DOOR + 0.12, 2.18, z - 0.10), "knit"); s.box(Vector3(1.4, 0.05, 0.7), Vector3(0, 0.06, z + 0.55), "straw"); s.ramp(Vector3(0, -0.16, z + 1.35), Vector3(0, 0.05, z + 0.30), 1.5)
	var seg := 12
	for k in seg: var a := lerpf(gap, TAU - gap, (k + 0.5) / seg); var long := (TAU - gap * 2.0) / seg * rad + 0.12; s.hull(_slab(Vector3(sin(a) * rad, 1.06, cos(a) * rad), Basis(Vector3.UP, a), Vector3(long, 2.12, 0.22)))
	for k in 12: var a := TAU * (k + 0.5) / 12.0; var lo: Vector3 = over.call(a, 0.16 if k in [0, 11] else 0.0); var mid: Vector3 = over.call(a, 0.5); var hi: Vector3 = over.call(a, 1.0); s.ramp(lo - Vector3.UP * 0.03, mid - Vector3.UP * 0.03, rad * 0.56); s.ramp(mid - Vector3.UP * 0.03, hi - Vector3.UP * 0.03, rad * 0.42)
	s.solid(Vector3(0.9, 0.2, 0.9), Vector3(0, top + 0.05, 0))
	if s.low: return
	_inside(s, r, look, rad, which)
	s.indoors_round(rad - 0.10)


static func _slab(mid: Vector3, turn: Basis, size: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array(); for x in [-0.5, 0.5]: for y in [-0.5, 0.5]: for z in [-0.5, 0.5]: out.append(mid + turn * Vector3(size.x * x, size.y * y, size.z * z))
	return out


static func _inside(s, r: RandomNumberGenerator, look: Dictionary, rad: float, which: int) -> void:
	for k in 22:                                                               # the lattice
		for e in [-1.0, 1.0]: var a := 0.40 + k * 0.255; if a < TAU - 0.55: s.tube(PackedVector3Array([Vector3(sin(a) * (rad - 0.12), 0.10, cos(a) * (rad - 0.12)), Vector3(sin(a + e * 0.17) * (rad - 0.09), 1.0, cos(a + e * 0.17) * (rad - 0.09)), Vector3(sin(a + e * 0.34) * (rad - 0.12), 2.08, cos(a + e * 0.34) * (rad - 0.12))]), 0.016, "wood", 4)
	for k in 14: var a := TAU * k / 14.0; var top := _crown(rad); s.tube(PackedVector3Array([Vector3(sin(a) * (rad - 0.06), 2.05, cos(a) * (rad - 0.06)), Vector3(sin(a) * rad * 0.62, 2.05 + (top - 2.12) * 0.62, cos(a) * rad * 0.62), Vector3(sin(a) * 0.46, top - 0.06, cos(a) * 0.46)]), 0.028, "red_paint", 5)
	s.turned(PackedVector2Array([Vector2(0, 0.012), Vector2(rad * 0.36, 0.012)]), Vector3(0, 0.055, 0.1), "knit_gold", 24); s.turned(PackedVector2Array([Vector2(rad * 0.36, 0.011), Vector2(rad * 0.52, 0.011)]), Vector3(0, 0.055, 0.1), "knit", 24); s.turned(PackedVector2Array([Vector2(rad * 0.52, 0.010), Vector2(rad * 0.64, 0.010)]), Vector3(0, 0.055, 0.1), "knit_blue", 24)
	# the stove, its pipe out through the crown, and the kettle that's never off
	var st := Vector3(0.35, 0.05, 0.0); s.turned(PackedVector2Array([Vector2(0, 0.16), Vector2(0.30, 0.16), Vector2(0.38, 0.30), Vector2(0.38, 0.62), Vector2(0.30, 0.74), Vector2(0.10, 0.78), Vector2(0, 0.78)]), st, "dark", 14); for k in 3: var a := TAU * k / 3.0; s.tube(PackedVector3Array([st + Vector3(cos(a) * 0.24, 0.22, sin(a) * 0.24), st + Vector3(cos(a) * 0.34, 0.0, sin(a) * 0.34)]), 0.03, "dark", 5)
	s.box(Vector3(0.26, 0.20, 0.04), st + Vector3(0, 0.42, 0.37), "amber"); s.tube(PackedVector3Array([st + Vector3(0, 0.75, -0.14), Vector3(st.x, _crown(rad) + 1.0, -0.14)]), 0.075, "bronze", 9); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.02, 0.13), Vector2(0, 0.13)]), Vector3(st.x, _crown(rad) + 1.05, -0.14), "bronze", 10); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.17, 0.08), Vector2(0.10, 0.17), Vector2(0.03, 0.20), Vector2(0, 0.24)]), st + Vector3(0.02, 0.79, 0.10), "copper", 12); s.solid(Vector3(0.7, 0.9, 0.7), st + Vector3.UP * 0.45); s.lamp(st + Vector3(0, 0.6, 0.9))
	for k in 2:                                                                # beds
		var a := PI + (0.72 if k == 0 else -0.72); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, a + PI * 0.5), Vector3(sin(a) * (rad - 0.78), 0.05, cos(a) * (rad - 0.78)))
		s.box(Vector3(0.95, 0.24, 1.9), Vector3(0, 0.13, 0), "wood"); s.soft(0.24, 0.50); s.cushion_of(Vector2(0.92, 1.86), Vector3(0, 0.36, 0), 0.22, "wool"); s.blanket(Vector2(0.94, 1.30), Vector3(0, 0.48, 0.28), 0.22, ["knit", "knit_green", "knit_blue"][(which + k) % 3]); s.cushion_of(Vector2(0.6, 0.36), Vector3(0, 0.54, -0.70), 0.14, "cream"); s.firm(); s.springy(Vector3(0.9, 0.4, 1.8), Vector3(0, 0.28, 0), 0.7); s.at = was
	var b := PI; var c := Vector3(sin(b) * (rad - 0.55), 0.05, cos(b) * (rad - 0.55)); s.box(Vector3(1.1, 0.55, 0.5), c + Vector3.UP * 0.28, "red_paint"); for x in [-0.3, 0.3]: s.box(Vector3(0.44, 0.36, 0.02), c + Vector3(x, 0.28, 0.26), "gold"); s.solid(Vector3(1.1, 0.6, 0.5), c + Vector3.UP * 0.3)
	for k in 4: s.another(); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.085, 0.07), Vector2(0.05, 0.16), Vector2(0.055, 0.19), Vector2(0, 0.19)]), c + Vector3(-0.38 + k * 0.25, 0.56, 0.02), ["honey", "jar", "green_glass", "honey"][k], 10)
	var was2: Transform3D = s.at; s.at = was2 * Transform3D(Basis.IDENTITY, Vector3(-0.6, _crown(rad) - 0.55, 0.3)); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.36, 0.55, 0.36), r, look); s.at = was2; s.lamp(Vector3(-0.6, 2.0, 0.3))


# ------------------------------------------------------------------------------------------- the rest of it

static func _south(place: Node3D) -> void:
	var o := {"style": "stone_hut", "shape": "plain", "seed": 9, "bays": 3, "deep": 2, "bay": 2.2, "storeys": 1, "place": PLACE, "walk_in": true, "lit": 0.95, "yard": 0.0, "garden": 0.0, "name": "LAST BEDS BEFORE THE DROP", "has": {"path": false, "bank": false, "yard": false, "street": false, "sign": true}}
	var m: Node3D = MAKER.make(o); m.name = "Lodge"; m.position = LODGE; m.rotation.y = PI * 0.5; place.add_child(m); place.made["Lodge"] = m
	place.made["Supplies"] = STALL.put(place, Transform3D(Basis(Vector3.UP, 0.0), on(Vector2(12.4, -104.4))), {"trade": "general", "seed": 7, "name": "ROPE. MORE ROPE.", "place": PLACE})
	for t in [["yard", "crates", Vector2(15.0, -106.6), 10.0], ["yard", "barrels", Vector2(9.8, -101.9), 0.0], ["yard", "firewood", Vector2(-13.2, -110.0), 60.0], ["street", "drum", Vector2(-10.6, -108.4), 120.0], ["yard", "crates", Vector2(30.6, -101.4), 80.0]]: var n: Node3D = MAKER.piece(t[0], t[1], Vector3.ONE, {"seed": int(absf(t[2].x) * 7.0) % 9, "place": PLACE}); n.position = on(t[2]); n.rotation.y = deg_to_rad(t[3]); place.add_child(n)
	for q in [Vector2(-9.6, -103.0), Vector2(-1.4, -109.8), Vector2(9.2, -108.4)]: var l: Node3D = MAKER.piece("street", "stone_lantern", Vector3.ONE, {"seed": 1, "place": PLACE}); l.position = on(q); place.add_child(l)


static func _north(place: Node3D) -> void:
	place.made["Stage"] = LEDGE.put(place, STAGE, 10.25, {"bed": func(x, z): return LAND.ground_y(x, z), "heart": Vector2(-25.0, -146.0), "place": PLACE, "open": [3], "lamps": 2, "seed": 12, "age": 0.4, "name": "Stage", "way": 0.2})
	place._piece("canopy", _canopy, CANOPY, 12.0, "Canopy", 90.0); place._piece("stage things", _band, Vector3(-25.2, 10.26, -135.6), 0.0, "Band", 60.0); place._piece("cold garden", _beds, on(Vector2(GARDEN.x, GARDEN.z), -0.04), 8.0, "Garden", 60.0)
	place.made["Snacks"] = STALL.put(place, Transform3D(Basis(Vector3.UP, -PI * 0.5), on(Vector2(10.4, -136.4))), {"trade": "tea", "seed": 5, "name": "HOT, MOSTLY", "place": PLACE})
	for q in [Vector2(-10.4, -134.8), Vector2(4.2, -147.2), Vector2(8.6, -145.6), Vector2(-15.2, -144.6)]: var l: Node3D = MAKER.piece("street", "stone_lantern", Vector3.ONE, {"seed": 2, "place": PLACE}); l.position = on(q); place.add_child(l)


## Four poles and every blanket nobody'd miss, sewn together. Two hammocks under it, one of them always taken.
static func _canopy(s, r: RandomNumberGenerator, look: Dictionary, p) -> void:
	var poles := [Vector3(-2.6, 3.3, -1.9), Vector3(2.5, 2.9, -2.0), Vector3(2.7, 3.5, 1.9), Vector3(-2.4, 2.8, 2.1)]; var hues := ["knit", "knit_blue", "knit_green", "knit_gold", "quilt", "knit_brown", "cloth_blue", "knit_cream", "cloth_green"]
	for q: Vector3 in poles: var foot := Vector3(q.x * 1.10, -0.4, q.z * 1.10); s.tube(PackedVector3Array([foot, q + Vector3.UP * 0.25]), PackedFloat32Array([0.085, 0.06]), "bark", 8); s.solid(Vector3(0.2, 3.0, 0.2), Vector3(q.x * 1.05, 1.4, q.z * 1.05)); s.tube(PackedVector3Array([q + Vector3.UP * 0.1, Vector3(q.x * 1.36, -0.05, q.z * 1.42)]), 0.018, "rope", 4); s.beam(Vector3(q.x * 1.36, -0.2, q.z * 1.42), Vector3(q.x * 1.40, 0.22, q.z * 1.48), 0.07, 0.07, "wood")
	var on_ := func(u: float, v: float) -> Vector3: var a: Vector3 = poles[0].lerp(poles[1], u); var b: Vector3 = poles[3].lerp(poles[2], u); var q := a.lerp(b, v); var edge := 4.0 * u * (1.0 - u); var edge2 := 4.0 * v * (1.0 - v); return Vector3(q.x * (1.0 - 0.10 * (edge2 if absf(u - 0.5) > 0.4 else 0.0)), q.y - 0.42 * edge * edge2 - 0.22 * edge * (1.0 - edge2) - 0.18 * edge2 * (1.0 - edge), q.z)
	s.hang(4.6, 0.015, 0.05)
	for i in 5: for j in 4:
		var rows := []
		for a in 4:
			var row := PackedVector3Array()
			for b in 4: row.append(on_.call((i + b / 3.0) / 5.0, (j + a / 3.0) / 4.0))
			rows.append(row)
		s.another(); var hue: String = hues[(i * 2 + j * 5 + r.randi() % 2) % hues.size()]; s.sheet(rows, hue, true); s.sheet(rows, hue)
	for i in 6: for v in [0.0, 1.0]: var q: Vector3 = on_.call((i + 0.5) / 6.0, v); s.another(); s.tri(q + Vector3(-0.17, 0, 0), q + Vector3(0.17, 0, 0), q - Vector3.UP * 0.32, hues[i % 9]); s.tri(q + Vector3(0.17, 0, 0), q + Vector3(-0.17, 0, 0), q - Vector3.UP * 0.32, hues[i % 9])
	s.unhang()
	if p.snow > 0.05: s.cushion(Vector2(2.4, 1.7), on_.call(0.5, 0.5) + Vector3.UP * 0.01, 0.24); s.solid(Vector3(3.6, 0.2, 2.6), on_.call(0.5, 0.5) - Vector3.UP * 0.12)
	for k in 2:                                                                # the hammocks
		var a: Vector3 = poles[0 if k == 0 else 1] * Vector3(1, 0, 1) + Vector3.UP * 1.75; var b: Vector3 = poles[3 if k == 0 else 2] * Vector3(1, 0, 1) + Vector3.UP * 1.70; var rows := []; s.hang(1.9, 0.03, 0.16)
		for j in 11:
			var v := lerpf(0.14, 0.86, j / 10.0); var mid := a.lerp(b, v) - Vector3.UP * 1.05 * 4.0 * v * (1.0 - v); var wide := 0.52 * sqrt(maxf(1.0 - pow(2.0 * v - 1.0, 4.0) * 1.7, 0.02)); var row := PackedVector3Array(); for i in 7: var u := i / 3.0 - 1.0; row.append(mid + Vector3(u * wide, 0.24 * u * u, 0))
			rows.append(row)
		s.sheet(rows, ["knit_gold", "knit_green"][k]); s.sheet(rows, ["knit_gold", "knit_green"][k], true)
		for q in [[a, rows[0]], [b, rows[-1]]]: for i in [0, 2, 4, 6]: s.tube(PackedVector3Array([q[0], q[1][i]]), 0.010, "rope", 4)
		s.unhang(); s.springy(Vector3(0.9, 0.3, 1.9), a.lerp(b, 0.5) - Vector3.UP * 0.98, 0.9)
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, on_.call(0.5, 0.06) - Vector3.UP * 0.05); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.36, 0.55, 0.36), r, look); s.at = was; s.lamp(on_.call(0.5, 0.06) - Vector3.UP * 0.7)
	for q in [[Vector3(-0.6, 0.0, 0.2), "knit"], [Vector3(0.7, 0.0, -0.4), "knit_blue"], [Vector3(0.5, 0.0, 0.8), "knit_cream"]]: s.soft(0.0, 0.3); s.cushion_of(Vector2(0.72, 0.72), q[0] + Vector3.UP * 0.12, 0.24, q[1], Basis(Vector3.UP, r.randf() * 3.0)); s.firm()


## What the band left out: a stool, a drum, a crate of empties, a hat with nothing in it.
static func _band(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.turned(PackedVector2Array([Vector2(0, 0.42), Vector2(0.24, 0.42), Vector2(0.24, 0.48), Vector2(0, 0.49)]), Vector3(0, 0, 0), "wood", 14); for k in 3: var a := TAU * k / 3.0; s.tube(PackedVector3Array([Vector3(cos(a) * 0.12, 0.43, sin(a) * 0.12), Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24)]), 0.026, "bark", 6)
	s.solid(Vector3(0.45, 0.48, 0.45), Vector3(0, 0.24, 0)); s.turned(PackedVector2Array([Vector2(0, 0.0), Vector2(0.30, 0.0), Vector2(0.36, 0.22), Vector2(0.30, 0.46)]), Vector3(1.3, 0, 0.5), "red_paint", 18); s.turned(PackedVector2Array([Vector2(0.31, 0.45), Vector2(0.31, 0.48), Vector2(0, 0.48)]), Vector3(1.3, 0, 0.5), "cream", 18); s.solid(Vector3(0.7, 0.5, 0.7), Vector3(1.3, 0.25, 0.5))
	s.box(Vector3(0.7, 0.34, 0.5), Vector3(-1.35, 0.17, 0.5), "wood"); s.solid(Vector3(0.7, 0.5, 0.5), Vector3(-1.35, 0.25, 0.5)); for i in 3: for j in 2: s.another(); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.055, 0.18), Vector2(0.022, 0.24), Vector2(0.022, 0.32), Vector2(0, 0.32)]), Vector3(-1.57 + i * 0.22, 0.20, 0.39 + j * 0.22), ["green_glass", "brown_glass"][r.randi() % 2], 9)
	s.turned(PackedVector2Array([Vector2(0.0, 0.01), Vector2(0.13, 0.02), Vector2(0.15, 0.17), Vector2(0.17, 0.18), Vector2(0.34, 0.20), Vector2(0.17, 0.16), Vector2(0.14, 0.0)]), Vector3(0.55, 0.0, -1.0), "straw", 16)


## Raised beds under old window frames: what comes up is honey weed, mostly, and one cabbage for show.
static func _beds(s, r: RandomNumberGenerator, _look, p) -> void:
	for k in 3:
		var x := (k - 1) * 1.75; s.box(Vector3(1.42, 0.40, 0.07), Vector3(x, 0.20, 1.2), "wood"); s.box(Vector3(1.42, 0.40, 0.07), Vector3(x, 0.20, -1.2), "wood"); for e in [-0.7, 0.7]: s.box(Vector3(0.07, 0.40, 2.4), Vector3(x + e, 0.20, 0), "wood"); for z in [-1.2, 1.2]: s.box(Vector3(0.10, 0.52, 0.10), Vector3(x + e, 0.22, z), "bark")
		s.box(Vector3(1.36, 0.08, 2.34), Vector3(x, 0.31, 0), "earth"); s.solid(Vector3(1.45, 0.45, 2.45), Vector3(x, 0.2, 0))
		for i in 8:
			var at := Vector3(x + (0.32 if i % 2 else -0.32) + r.randf_range(-0.06, 0.06), 0.33, -0.95 + i * 0.27); if k == 1 and i == 3: PIECES._foliage(s, at + Vector3.UP * 0.12, Vector3(0.24, 0.17, 0.24), 26, 0.22, r); continue
			s.grow(); var tall := r.randf_range(0.34, 0.62); s.tube(PackedVector3Array([at, at + Vector3(r.randf_range(-0.05, 0.05), tall, r.randf_range(-0.05, 0.05))]), 0.014, "leaf_dark", 4)
			for j in 5: for f in 5: var a := TAU * f / 5.0 + j; var c := at + Vector3.UP * tall * (0.25 + 0.17 * j); s.leaf(c, c + Vector3(cos(a), 0.25, sin(a)) * (0.21 - 0.025 * j), 0.035, "leaf")
			s.egg(at + Vector3.UP * (tall + 0.03), Vector3(0.045, 0.085, 0.045), "bud", Basis.IDENTITY, 7, 6); s.unhang()
	s.indoors(AABB(Vector3(-2.62, 0.1, -1.25), Vector3(5.24, 1.4, 2.5)))      # (warm: whatever they've got under there, no snow lies on it)
	if p.snow > 0.05: for k in 4: s.cushion(Vector2(0.24, 2.0), Vector3((k - 1.5) * 1.75, 0.0, 0), 0.20)
	for k in 3:                                                                # somebody's lent them their windows, propped open on a stick
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, -0.62 - 0.12 * k), Vector3((k - 1) * 1.75, 0.44, -1.22)); for x in [-0.68, 0.0, 0.68]: s.box(Vector3(0.07, 0.06, 1.5), Vector3(x, 0, 0.75), "blue_paint")
		for z in [0.03, 0.75, 1.47]: s.box(Vector3(1.42, 0.06, 0.07), Vector3(0, 0, z), "blue_paint")
		s.box(Vector3(1.34, 0.015, 1.42), Vector3(0, 0, 0.75), "glass"); s.at = was; s.beam(Vector3((k - 1) * 1.75 + 0.6, 0.38, -0.02), Vector3((k - 1) * 1.75 + 0.64, 1.24 + 0.12 * k, 0.0), 0.04, 0.04, "wood")
