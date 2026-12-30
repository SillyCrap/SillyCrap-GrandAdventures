extends RefCounted
## What's put up at Two Falls Camp (docs/two-falls-camp.md), on the pads in falls_land.gd (SITES): the shelter, the tents of an expedition that isn't leaving, the lookout with its
## scoreboard, two snow forts. Everything's drawn round its own foot, with its front at +Z. falls_place.gd puts it there, falls_folk.gd says who's about.

const LAND := preload("res://scripts/world/falls_land.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const STALL := preload("res://scripts/buildings/stall.gd")
const TENTS := [[Vector2(-11.4, -181.2), 78.0, 0], [Vector2(-12.6, -188.0), 100.0, 1], [Vector2(-7.0, -194.0), 146.0, 2]]
const FORTS := [[Vector3(17.6, LAND.CAMP + 0.05, -188.4), 124.0], [Vector3(25.6, LAND.CAMP + 0.35, -194.2), -56.0]]
const LOOKOUT := Vector3(37.6, 15.7, -207.0)


static func build(place: Node3D, live: bool) -> void:
	var says := func(n: Node3D, text: String, at: Vector3, size := 0.0024) -> Label3D: preload("res://scripts/world/canyon_needle.gd")._says(n, text, at, size); return n.get_child(n.get_child_count() - 1) as Label3D
	# the shelter: where the ferry used to stop
	var hut: Node3D = place._piece("shelter", _shelter, Vector3(-5.8, LAND.CAMP + 0.02, -173.4), 62.0, "Shelter", 90.0)
	says.call(hut, "THE SUMMIT!", Vector3(0, 3.42, 1.38), 0.0060); says.call(hut, "TWO FALLS CAMP", Vector3(0, 2.34, 1.76), 0.0034); says.call(hut, "LOST & FOUND\nPENGUINS CLAIMED THE REST", Vector3(-1.05, 0.92, -0.235), 0.0021)
	var post: Node3D = place._piece("falls signpost", _signpost, place.on(Vector2(-2.2, -175.6)), 36.0, "Signpost", 70.0)
	for q in [["THREE LANTERN CITY", 2.42, 1.0], ["ICE CANYON", 2.02, -1.0], ["NO FERRY AT THIS STOP", 1.60, 1.0]]: says.call(post, q[0], Vector3(0.52 * q[2], q[1], 0.11), 0.0018)
	STALL.put(place, Transform3D(Basis(Vector3.UP, deg_to_rad(-72.0)), Vector3(14.0, LAND.CAMP, -176.0)), {"trade": "tea", "seed": 4, "place": place.PLACE, "name": "HOT COCOA (WARM)", "stripes": ["cloth", "cream"]}); place.made["Cocoa"] = place.get_child(place.get_child_count() - 1)
	# the expedition
	for q in TENTS: place._piece("tent %d" % q[2], _tent.bind(q[2]), Vector3(q[0].x, LAND.CAMP, q[0].y), q[1], "Tent%d" % q[2], 80.0, {"seed": 3 + q[2]})
	place._piece("packed", _packed, Vector3(-5.4, LAND.CAMP, -188.6), 64.0, "Packed", 90.0)
	var board: Node3D = place._piece("day board", _easel, place.on(Vector2(-2.0, -192.6)), 40.0, "DayBoard", 60.0)
	place.made["Day"] = says.call(board, "GRAND EXPEDITION\nDAY 214\nSTILL PACKING", Vector3(0, 1.44, 0.10), 0.0026); says.call(board, "1. LUNCH  x x x x x x\n2. SUMMIT", Vector3(0, 0.86, 0.13), 0.0021)
	place._piece("camp flag", _flag, place.on(Vector2(-9.4, -190.6)), 90.0, "CampFlag", 120.0)
	# the forts, and what's left of the last war
	for i in 2: place._piece("snow fort %d" % i, _fort, FORTS[i][0], FORTS[i][1], "Fort%d" % i, 90.0, {"seed": 11 + i * 6}).add_child(_blocks(11 + i * 6))
	if live: for p: Vector2 in [Vector2(21.4, -186.6), Vector2(22.4, -199.4), Vector2(30.6, -196.0)]: place.add_child(load("res://scripts/props/snowman.gd").new().build(place.on(p)))
	# the lookout
	place._piece("lookout", _lookout, LOOKOUT + Vector3.UP * 0.04, 90.0, "Lookout", 110.0); var tally: Node3D = place._piece("tally", _tally, LOOKOUT + Vector3(-0.2, 0.04, -3.15), 0.0, "Tally", 120.0)
	says.call(tally, "THINGS THAT HAVE FALLEN", Vector3(0, 2.64, 0.10), 0.0030)
	for i in 3: var l: Label3D = says.call(tally, ["RUNNING FALL", "FROZEN FALL", "EVERYBODY ELSE"][i], Vector3(-0.56, 2.24 - i * 0.40, 0.10), 0.0024); var n: Label3D = says.call(tally, ["4,015,221", "0", "0"][i], Vector3(0.74, 2.24 - i * 0.40, 0.10), 0.0034); n.modulate = Color("ffe9b8"); place.made["Count%d" % i] = n; l.modulate = Color("e9d6a8")
	# on top of the pillar: somewhere to have got to
	var maker = load("res://scripts/buildings/building_maker.gd"); var n: Node3D = maker.make({"style": "pavilion", "seed": 9, "sides": 6, "bays": 1, "deep": 1, "bay": 2.6, "storeys": 2, "tiles": "grey", "place": place.PLACE, "base": 0.22, "yard": 0.0, "garden": 0.0, "lit": 0.95, "colours": load("res://scripts/world/wind_bridge.gd").RED, "has": {"path": false, "bank": false, "yard": false, "street": false, "guard": false}})
	n.name = "Belvedere"; n.position = Vector3(LAND.PILLAR.x, LAND.TOP - 0.02, LAND.PILLAR.y); n.rotation.y = deg_to_rad(18.0); place.add_child(n); place.made["Belvedere"] = n
	# and on its ledge, some music
	var chimes: Node3D = load("res://scripts/props/icicle_chimes.gd").new(); var at := func(a: float, r: float) -> Vector3: var p: Vector2 = LAND.PILLAR + Vector2(cos(a), sin(a)) * r; return Vector3(p.x, LAND.ground_y(p.x, p.y), p.y)
	var a: Vector3 = at.call(PI * 0.66, 7.8); var b: Vector3 = at.call(PI * 0.40, 7.8); place.add_child(chimes.build(a + Vector3.UP * 2.28, b + Vector3.UP * 2.28, 7)); place.made["Chimes"] = chimes
	var stop: Node3D = place._piece("small sign", _small, at.call(PI * 0.73, 7.7), 28.0, "Quiet", 40.0); says.call(stop, "PLEASE DO NOT\nPLAY THE ICICLES", Vector3(0, 0.98, 0.05), 0.0022)


# ------------------------------------------------------------------------------------------- the shelter

## A roof on four trunks, open in front: a long bench with its back to the wind, the luggage nobody came back for, and a sign that isn't true.
static func _shelter(s, r: RandomNumberGenerator, look: Dictionary, p) -> void:
	s.box(Vector3(5.0, 0.5, 3.0), Vector3(0, -0.14, 0), "rubble"); s.solid(Vector3(5.0, 0.5, 3.0), Vector3(0, -0.14, 0)); s.ramp(Vector3(0, -0.06, 2.35), Vector3(0, 0.11, 1.42), 4.6)
	for i in 9: s.another(); s.beam(Vector3(-2.38 + i * 0.595, 0.115, -1.42), Vector3(-2.38 + i * 0.595, 0.115, 1.44), 0.575 - r.randf() * 0.02, 0.05, ["floor", "wood", "floor"][i % 3])
	for x: float in [-2.2, 2.2]:
		for z: float in [-1.2, 1.2]:
			var high := 2.50; s.tube(PackedVector3Array([Vector3(x, -0.1, z), Vector3(x + r.randf_range(-0.04, 0.04), 1.3, z), Vector3(x, high + 0.2, z)]), PackedFloat32Array([0.155, 0.14, 0.125]), "bark", 11); s.solid(Vector3(0.30, 2.6, 0.30), Vector3(x, 1.3, z)); s.turned(PackedVector2Array([Vector2(0.24, 0.10), Vector2(0.27, 0.16), Vector2(0.23, 0.30), Vector2(0.16, 0.34)]), Vector3(x, 0, z), "quoin", 12)
			s.tube(PackedVector3Array([Vector3(x, 1.75, z), Vector3(x * 0.72, 2.46, z)]), 0.055, "bark", 6); s.tube(PackedVector3Array([Vector3(x, 1.75, z), Vector3(x, 2.44, z * 0.45)]), 0.055, "bark", 6)
	for z: float in [-1.2, 1.2]: s.tube(PackedVector3Array([Vector3(-2.75, 2.60, z), Vector3(2.75, 2.60, z)]), 0.13, "bark", 10)
	for x: float in [-2.2, 0.0, 2.2]: s.tube(PackedVector3Array([Vector3(x, 2.70, -1.6), Vector3(x, 2.70, 1.6)]), 0.10, "bark", 8)
	PIECES._little_roof(s, 5.9, 4.1, 2.74); for e: float in [-1.0, 1.0]: s.tri(Vector3(e * 2.62, 2.72, -1.62 * e), Vector3(e * 2.62, 2.72, 1.62 * e), Vector3(e * 2.62, 3.20, 0), "wall")
	if p.snow > 0.05: for e: float in [-1.0, 1.0]: for k in 2: s.another(); s.cushion(Vector2(2.7, 1.30), Vector3((k - 0.5) * 2.75, 3.03, e * 1.02), 0.14 + 0.18 * p.snow, Basis(Vector3.RIGHT, e * 0.265))
	# the back, and half of one side
	for i in 14: s.another(); var x := -2.06 + i * 0.317; var up := r.randf_range(2.10, 2.34); s.beam(Vector3(x, 0.10, -1.26 + r.randf_range(-0.015, 0.015)), Vector3(x + r.randf_range(-0.02, 0.02), up, -1.26), 0.045, 0.30, ["wood", "under", "wood", "floor"][r.randi() % 4])
	for y: float in [0.55, 1.75]: s.beam(Vector3(-2.2, y, -1.20), Vector3(2.2, y, -1.20), 0.07, 0.10, "wood")
	for i in 5: s.another(); s.beam(Vector3(-2.26, 0.10, -1.04 + i * 0.30), Vector3(-2.26, r.randf_range(1.35, 2.1), -1.04 + i * 0.30), 0.27, 0.045, ["wood", "under"][i % 2])
	s.solid(Vector3(4.4, 2.3, 0.14), Vector3(0, 1.15, -1.26)); s.solid(Vector3(0.14, 1.9, 1.5), Vector3(-2.26, 0.95, -0.46))
	# the bench, with a blanket somebody left
	s.box(Vector3(2.5, 0.09, 0.50), Vector3(0.86, 0.56, -0.90), "door"); for x: float in [-0.25, 0.86, 1.95]: s.box(Vector3(0.10, 0.44, 0.42), Vector3(x, 0.33, -0.92), "wood")
	s.solid(Vector3(2.5, 0.52, 0.50), Vector3(0.86, 0.34, -0.90)); s.soft(0.6, 0.75); s.blanket(Vector2(1.0, 0.62), Vector3(1.40, 0.62, -0.86), 0.30, "knit_blue"); s.firm()
	# the luggage: stacked by somebody tidy, then added to by everybody else
	var y := 0.14
	for q in [[Vector3(0.94, 0.34, 0.52), "door", 0.0], [Vector3(0.82, 0.28, 0.46), "knit_brown", 0.10], [Vector3(0.70, 0.30, 0.42), "red_paint", -0.14], [Vector3(0.52, 0.20, 0.34), "cloth_green", 0.22]]:
		s.another(); var turn := Basis(Vector3.UP, q[2]); var size: Vector3 = q[0]; var mid := Vector3(-1.44, y + size.y * 0.5, -0.86); s.box(size, mid, q[1], turn); for e: float in [-1.0, 1.0]: s.box(Vector3(0.05, size.y + 0.012, size.z + 0.012), mid + turn * Vector3(e * size.x * 0.32, 0, 0), "dark", turn); s.box(Vector3(0.06, 0.06, 0.02), mid + turn * Vector3(e * size.x * 0.32, 0.02, size.z * 0.5 + 0.012), "gold", turn)
		s.tube(PackedVector3Array([mid + turn * Vector3(-0.09, size.y * 0.12, size.z * 0.5), mid + turn * Vector3(-0.07, size.y * 0.12 - 0.03, size.z * 0.5 + 0.05), mid + turn * Vector3(0.07, size.y * 0.12 - 0.03, size.z * 0.5 + 0.05), mid + turn * Vector3(0.09, size.y * 0.12, size.z * 0.5)]), 0.012, "dark", 5); y += size.y
	s.solid(Vector3(0.9, 1.1, 0.5), Vector3(-1.44, 0.66, -0.86)); s.tube(PackedVector3Array([Vector3(-0.78, 0.16, -0.98), Vector3(-0.72, 0.98, -1.10)]), 0.018, "wood", 5); s.turned(PackedVector2Array([Vector2(0.015, 0.0), Vector2(0.06, 0.28), Vector2(0.075, 0.62), Vector2(0.02, 0.70)]), Vector3(-0.76, 0.24, -1.02), "cloth_blue", 9)      # (and an umbrella)
	s.box(Vector3(0.62, 0.30, 0.035), Vector3(-1.05, 0.92, -0.26), "sign", Basis(Vector3.RIGHT, -0.10)); s.beam(Vector3(-1.05, 0.12, -0.32), Vector3(-1.05, 0.80, -0.28), 0.05, 0.05, "wood")
	# what it says up there; and what somebody honest did to it
	s.box(Vector3(2.7, 0.56, 0.07), Vector3(0, 3.42, 1.32), "sign"); for e: float in [-1.0, 1.0]: s.box(Vector3(2.8, 0.06, 0.10), Vector3(0, 3.42 + e * 0.30, 1.32), "gold"); s.beam(Vector3(e * 1.05, 2.86, 1.30), Vector3(e * 1.05, 3.66, 1.28), 0.08, 0.06, "wood"); s.beam(Vector3(e * 1.05, 3.50, 1.27), Vector3(e * 1.05, 3.06, 0.75), 0.05, 0.05, "wood")
	if p.snow > 0.05: s.cushion(Vector2(2.6, 0.12), Vector3(0, 3.76, 1.32), 0.08)
	if not s.low: for e: float in [-1.0, 1.0]: s.beam(Vector3(-1.22, 3.42 - e * 0.19, 1.395), Vector3(1.22, 3.42 + e * 0.19, 1.395), 0.012, 0.075, "red_paint")
	s.box(Vector3(1.75, 0.29, 0.05), Vector3(0, 2.34, 1.72), "door"); for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.7, 2.62, 1.50), Vector3(e * 0.7, 2.46, 1.72)]), 0.014, "rope", 4)
	var here: Transform3D = s.at; s.at = here * Transform3D(Basis.IDENTITY, Vector3(1.6, 2.52, 0.4)); PIECES._hanging_round_lantern(s, Vector3.ONE, r, look); s.at = here; s.lamp(Vector3(1.6, 2.0, 0.4))
	s.indoors(AABB(Vector3(-2.2, 0.14, -1.2), Vector3(4.4, 2.4, 2.1)))


static func _signpost(s, r: RandomNumberGenerator, _look, p) -> void:
	s.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.03, 1.3, 0), Vector3(0, 2.86, 0.02)]), PackedFloat32Array([0.115, 0.10, 0.08]), "bark", 9); s.solid(Vector3(0.26, 2.8, 0.26), Vector3(0, 1.4, 0))
	for q in [[2.42, 1.0], [2.02, -1.0], [1.60, 1.0]]:
		var e: float = q[1]; var y: float = q[0]; s.another(); s.box(Vector3(1.46, 0.29, 0.06), Vector3(0.52 * e, y, 0.06), "door", Basis(Vector3.BACK, 0.03 * e)); var tip := Vector3(1.42 * e, y + 0.04, 0.06); for z: float in [-0.03, 0.03]: s.tri(Vector3(1.24 * e, y + 0.17, 0.06 + z), Vector3(1.24 * e, y - 0.12, 0.06 + z), Vector3(tip.x, tip.y, 0.06 + z), "door"); s.tri(Vector3(1.24 * e, y - 0.12, 0.06 + z), Vector3(1.24 * e, y + 0.17, 0.06 + z), Vector3(tip.x, tip.y, 0.06 + z), "door")
		if p.snow > 0.05: s.cushion(Vector2(1.2, 0.09), Vector3(0.50 * e, y + 0.15, 0.06), 0.05)
	for y: float in [2.22, 1.82, 1.42]: s.turned(PackedVector2Array([Vector2(0.105, -0.03), Vector2(0.13, 0), Vector2(0.105, 0.03)]), Vector3(0.01, y, 0), "rope", 10)
	if p.snow > 0.05: s.cushion(Vector2(0.24, 0.24), Vector3(0, 2.87, 0.02), 0.14)
	for k in 6: var a := r.randf() * TAU; s.egg(Vector3(cos(a) * 0.24, 0.02, sin(a) * 0.24), Vector3(0.15, 0.10, 0.13), "stone", Basis(Vector3.UP, a), 7, 5)


# ------------------------------------------------------------------------------------------- the expedition

## Canvas over a ridge pole, patched, roped down, open in front. In one of them somebody's still asleep: that's their feet.
static func _tent(s, r: RandomNumberGenerator, look: Dictionary, p, which: int) -> void:
	const LONG := 1.75; const WIDE := 1.45; const HIGH := 2.12; var hue: String = ["knit_gold", "cloth_blue", "cloth_green"][which]; var rows_ := 5 if s.low else 11
	s.slab(PackedVector2Array([Vector2(-WIDE - 0.05, -LONG), Vector2(WIDE + 0.05, -LONG), Vector2(WIDE + 0.05, LONG + 0.35), Vector2(-WIDE - 0.05, LONG + 0.35)]), -0.12, 0.05, "straw")
	var skin := func(e: float, t: float, z: float) -> Vector3: var q := z / LONG; var y := HIGH * (1.0 - t); return Vector3(e * (WIDE + 0.12) * t * (1.0 - 0.10 * sin(PI * t)), y - 0.10 * (1.0 - q * q) * (1.0 - t) + 0.02 * sin(z * 7.0 + t * 5.0), z * (1.0 + 0.05 * (1.0 - t)))
	for e: float in [-1.0, 1.0]:
		for side in 2:
			var rows := []
			for j in rows_:
				var t := float(j) / (rows_ - 1); var row := PackedVector3Array(); for i in rows_ + 2: row.append(skin.call(e, t, lerpf(-LONG, LONG, float(i) / (rows_ + 1)) * e * (1 if side == 0 else -1)) - Vector3(e * 0.03, 0.02, 0) * side)
				rows.append(row)
			s.sheet(rows, hue if side == 0 else "quilt")
		s.hull(PackedVector3Array([Vector3(0, HIGH, -LONG), Vector3(0, HIGH, LONG), Vector3(e * WIDE, 0, -LONG), Vector3(e * WIDE, 0, LONG), Vector3(e * (WIDE - 0.10), 0, -LONG), Vector3(e * (WIDE - 0.10), 0, LONG), Vector3(0, HIGH - 0.12, -LONG), Vector3(0, HIGH - 0.12, LONG)]))
		if s.low: continue
		for k in 5:                                                             # patches
			s.another(); var t0 := r.randf_range(0.1, 0.62); var z0 := r.randf_range(-LONG * 0.85, LONG * 0.5); var rows := []; var big := r.randf_range(0.18, 0.30)
			for j in 3: var row := PackedVector3Array(); for i in 4: row.append(skin.call(e, t0 + big * 0.5 * j, z0 * e + e * (i / 3.0) * big * 2.2) + Vector3(e * 0.022, 0.016, 0)); if i == 3: rows.append(row)
			s.sheet(rows, ["knit", "knit_blue", "knit_green", "quilt", "cream", "pink_paint"][r.randi() % 6])
		for z: float in [-LONG, 0.0, LONG]:                                     # ropes and pegs
			var a: Vector3 = skin.call(e, 0.62, z); var b := Vector3(e * (WIDE + 0.95), 0.02, z * 1.12); s.tube(PackedVector3Array([a, a.lerp(b, 0.5) - Vector3.UP * 0.03, b]), 0.012, "rope", 4); s.beam(b + Vector3(e * 0.05, 0.12, 0), b - Vector3(e * 0.04, 0.16, 0), 0.035, 0.035, "wood")
		if p.snow > 0.05: s.another(); s.cushion(Vector2(0.62, LONG * 2.1), Vector3(e * (WIDE + 0.12), 0.0, 0), 0.24)
	for z: float in [-LONG - 0.02, LONG + 0.02]: s.tube(PackedVector3Array([Vector3(0, -0.2, z), Vector3(0, HIGH + 0.26, z)]), 0.045, "bamboo", 7); s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.05), Vector2(0, 0.12)]), Vector3(0, HIGH + 0.24, z), "gold", 8)
	s.tube(PackedVector3Array([Vector3(0, HIGH + 0.02, -LONG - 0.1), Vector3(0, HIGH - 0.07, 0), Vector3(0, HIGH + 0.02, LONG + 0.1)]), 0.035, "bamboo", 6)
	for side in 2: var e := 1.0 if side == 0 else -1.0; s.tri(Vector3(-WIDE * e, 0, -LONG), Vector3(WIDE * e, 0, -LONG), Vector3(0, HIGH - 0.02, -LONG), hue if side == 1 else "quilt")
	s.solid(Vector3(WIDE * 1.5, 1.2, 0.1), Vector3(0, 0.6, -LONG))
	for e: float in [-1.0, 1.0]:                                                # the flaps, tied back
		var rows := []
		for j in 5: var t := j / 4.0; var row := PackedVector3Array(); for i in 4: var u := i / 3.0; row.append(Vector3(e * lerpf(WIDE * t * 0.98, maxf(WIDE * t - 0.42 * sin(PI * minf(t + 0.12, 1.0)), 0.02), u), HIGH * (1.0 - t) + 0.01, LONG + 0.03 + 0.10 * sin(u * PI * 1.5))); if i == 3: rows.append(row)
		s.sheet(rows, "cream", e > 0.0); s.sheet(rows, "cream", e < 0.0)
	if s.low: return
	s.soft(0.05, 0.4)                                                            # a bedroll, and who's in it
	s.cushion_of(Vector2(0.86, 2.0), Vector3(-0.35, 0.15, -0.35), 0.16, "wool"); s.blanket(Vector2(0.94, 1.5), Vector3(-0.35, 0.26, 0.0), 0.12, ["knit", "knit_blue", "knit_brown"][which]); s.cushion_of(Vector2(0.55, 0.34), Vector3(-0.35, 0.30, -1.18), 0.13, "cream"); s.firm()
	if which == 1:
		s.egg(Vector3(-0.35, 0.34, -0.10), Vector3(0.36, 0.22, 0.80), "knit_blue", Basis.IDENTITY, 12, 8)
		for e: float in [-1.0, 1.0]: var foot := Vector3(-0.35 + e * 0.14, 0.30, 1.06); s.egg(foot, Vector3(0.10, 0.15, 0.09), "fur", Basis(Vector3.BACK, -e * 0.22), 9, 6); s.egg(foot + Vector3(e * 0.02, -0.06, 0.05), Vector3(0.055, 0.05, 0.03), "pink_paint", Basis.IDENTITY, 7, 5); for k in 3: s.egg(foot + Vector3((k - 1) * 0.055 + e * 0.03, 0.10, 0.055), Vector3(0.026, 0.03, 0.02), "pink_paint", Basis.IDENTITY, 6, 4)
	s.box(Vector3(0.42, 0.36, 0.42), Vector3(0.82, 0.23, -1.1), "wood"); var here: Transform3D = s.at; s.at = here * Transform3D(Basis.from_scale(Vector3.ONE * 0.66), Vector3(0.0, HIGH - 0.14, 0.5)); PIECES._hanging_round_lantern(s, Vector3.ONE, r, look); s.at = here; s.lamp(Vector3(0, 1.4, 0.5))


## Everything you could need on a mountain, on one sledge. It hasn't moved since it was loaded.
static func _packed(s, r: RandomNumberGenerator, look: Dictionary, p) -> void:
	for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.62, 0.10, -1.75), Vector3(e * 0.62, 0.05, 0.0), Vector3(e * 0.62, 0.06, 1.5), Vector3(e * 0.62, 0.32, 2.05), Vector3(e * 0.62, 0.70, 2.02)]), 0.055, "wood", 7); for z: float in [-1.4, -0.4, 0.6, 1.4]: s.box(Vector3(0.07, 0.34, 0.09), Vector3(e * 0.62, 0.22, z), "wood")
	for i in 8: s.another(); s.box(Vector3(1.55, 0.05, 0.36), Vector3(0, 0.41, -1.48 + i * 0.43), ["floor", "wood"][i % 2])
	if p.snow > 0.05: s.cushion(Vector2(2.3, 0.7), Vector3(0, 0.0, -1.5), 0.26); s.cushion(Vector2(0.6, 3.0), Vector3(-0.95, 0.0, 0.0), 0.22)
	var trunk := func(size: Vector3, at: Vector3, hue: String, yaw := 0.0) -> void:
		s.another(); var t := Basis(Vector3.UP, yaw); s.box(size, at + Vector3.UP * size.y * 0.5, hue, t); for e: float in [-0.34, 0.34]: s.box(Vector3(0.07, size.y + 0.015, size.z + 0.015), at + t * Vector3(e * size.x, size.y * 0.5, 0), "dark", t)
		s.box(Vector3(size.x + 0.012, 0.025, size.z + 0.012), at + Vector3.UP * size.y * 0.72, "dark", t); s.box(Vector3(0.10, 0.10, 0.03), at + t * Vector3(0, size.y * 0.70, size.z * 0.5 + 0.015), "gold", t)
	trunk.call(Vector3(1.4, 0.62, 0.9), Vector3(0, 0.44, -0.95), "door"); trunk.call(Vector3(1.3, 0.56, 0.95), Vector3(0.04, 0.44, 0.10), "red_paint", 0.06); trunk.call(Vector3(1.0, 0.50, 0.7), Vector3(-0.12, 0.44, 1.10), "knit_brown", -0.10); trunk.call(Vector3(0.95, 0.44, 0.62), Vector3(-0.18, 1.06, -0.90), "cloth_green", 0.2)
	# the bath
	s.turned(PackedVector2Array([Vector2(0, 0.02), Vector2(0.34, 0.02), Vector2(0.50, 0.16), Vector2(0.58, 0.46), Vector2(0.63, 0.50), Vector2(0.60, 0.53), Vector2(0.54, 0.47), Vector2(0.46, 0.18), Vector2(0.30, 0.07), Vector2(0, 0.07)]), Vector3(0.08, 1.02, 0.30), "cream", 18); for k in 4: var a := TAU * (k + 0.5) / 4.0; s.egg(Vector3(0.08 + cos(a) * 0.36, 1.03, 0.30 + sin(a) * 0.36), Vector3(0.06, 0.05, 0.06), "gold", Basis.IDENTITY, 7, 5)
	s.tube(PackedVector3Array([Vector3(0.62, 1.40, 0.30), Vector3(0.66, 1.72, 0.30), Vector3(0.50, 1.80, 0.30), Vector3(0.42, 1.70, 0.30)]), 0.022, "gold", 6)
	# an armchair in it, a clock beside it, a plant that's seen better days
	s.another(); var tilt := Basis(Vector3.FORWARD, 0.10) * Basis(Vector3.UP, 0.4); var chair := Vector3(0.05, 1.44, 0.26); s.soft(1.4, 1.7); s.cushion_of(Vector2(0.66, 0.60), chair + Vector3.UP * 0.12, 0.24, "knit"); s.box(Vector3(0.74, 0.74, 0.18), chair + tilt * Vector3(0, 0.40, -0.30), "knit", tilt); for e: float in [-1.0, 1.0]: s.box(Vector3(0.16, 0.36, 0.60), chair + tilt * Vector3(e * 0.36, 0.24, 0), "knit", tilt); s.egg(chair + tilt * Vector3(e * 0.36, 0.42, 0.28), Vector3(0.09, 0.09, 0.06), "gold", tilt, 9, 6)
	s.firm(); s.another(); var c := Vector3(-0.30, 1.50, -0.92); s.box(Vector3(0.44, 1.30, 0.34), c + Vector3.UP * 0.65, "door"); s.box(Vector3(0.52, 0.12, 0.42), c + Vector3.UP * 1.34, "red_paint")
	s.egg(c + Vector3(0, 1.04, 0.17), Vector3(0.16, 0.16, 0.022), "cream", Basis.IDENTITY, 16, 5); s.beam(c + Vector3(0, 1.04, 0.20), c + Vector3(0.0, 1.15, 0.20), 0.014, 0.012, "dark"); s.beam(c + Vector3(0, 1.04, 0.20), c + Vector3(0.07, 1.00, 0.20), 0.014, 0.012, "dark"); s.box(Vector3(0.26, 0.56, 0.02), c + Vector3(0, 0.44, 0.17), "amber"); s.tube(PackedVector3Array([c + Vector3(0, 0.72, 0.19), c + Vector3(0.03, 0.38, 0.19)]), 0.008, "gold", 4); s.egg(c + Vector3(0.03, 0.34, 0.19), Vector3(0.05, 0.05, 0.012), "gold", Basis.IDENTITY, 9, 5)
	s.another(); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.21, 0.28), Vector2(0.17, 0.28), Vector2(0, 0.24)]), Vector3(0.28, 1.06, -0.72), "jar", 12); for k in 7: var a := TAU * k / 7.0; var tip := Vector3(0.28 + cos(a) * 0.34, 1.70 - 0.1 * (k % 3), -0.72 + sin(a) * 0.30); s.tube(PackedVector3Array([Vector3(0.28, 1.30, -0.72), Vector3(0.28 + cos(a) * 0.14, 1.72, -0.72 + sin(a) * 0.12), tip]), 0.010, "leaf_dark", 4); s.egg(tip, Vector3(0.09, 0.02, 0.05), "leaf", Basis(Vector3.UP, -a), 6, 4)
	# ladders (one for every day but Sunday), snowshoes, a barrel, a pan
	for k in 3:
		var x := 0.76 + k * 0.10; for e: float in [-1.0, 1.0]: s.beam(Vector3(x, 0.55 + e * 0.17, -1.9 + k * 0.2), Vector3(x, 0.78 + e * 0.17, 1.7 + k * 0.2), 0.045, 0.055, "wood")
		for j in 9: var t := (j + 0.5) / 9.0; s.beam(Vector3(x, lerpf(0.55, 0.78, t) - 0.17, lerpf(-1.9, 1.7, t) + k * 0.2), Vector3(x, lerpf(0.55, 0.78, t) + 0.17, lerpf(-1.9, 1.7, t) + k * 0.2), 0.03, 0.03, "wood")
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.20, 0), Vector2(0.26, 0.26), Vector2(0.20, 0.54), Vector2(0, 0.54)]), Vector3(-0.28, 0.95, 1.12), "wood", 14); for y: float in [1.06, 1.38]: s.turned(PackedVector2Array([Vector2(0.235, -0.02), Vector2(0.256, 0.0), Vector2(0.235, 0.02)]), Vector3(-0.28, y, 1.12), "bronze", 14)
	for q in [[Vector3(-0.72, 0.95, 0.60), 0.0], [Vector3(-0.72, 0.82, 1.3), 0.4]]: s.turned(PackedVector2Array([Vector2(0.15, -0.02), Vector2(0.18, 0.0), Vector2(0.15, 0.02)]), q[0], "bronze", 12)
	for k in 3:                                                                 # tied down three times over, which is why
		var z := -1.0 + k * 0.92; var top: float = [2.98, 2.34, 1.58][k]; var x: float = [-0.1, 0.0, -0.15][k]; s.tube(PackedVector3Array([Vector3(-0.78, 0.40, z), Vector3(-0.74, 0.98, z), Vector3(x - 0.30, top, z + 0.05), Vector3(x + 0.24, top, z + 0.05), Vector3(0.76, 1.02, z), Vector3(0.80, 0.40, z)]), 0.018, "rope", 5)
	s.tube(PackedVector3Array([Vector3(-0.60, 0.60, 2.0), Vector3(-0.3, 0.12, 2.9), Vector3(0.1, 0.03, 3.5)]), 0.022, "rope", 5); s.tube(PackedVector3Array([Vector3(0.60, 0.60, 2.0), Vector3(0.5, 0.14, 2.8), Vector3(0.1, 0.03, 3.5)]), 0.022, "rope", 5)
	s.solid(Vector3(1.6, 1.0, 3.6), Vector3(0, 0.55, 0)); s.solid(Vector3(1.2, 1.4, 2.0), Vector3(0, 1.6, -0.35)); s.solid(Vector3(0.5, 0.9, 0.5), Vector3(-0.3, 2.5, -0.92))
	if p.snow > 0.05: s.cushion(Vector2(0.5, 0.42), Vector3(-0.30, 2.90, -0.92), 0.16); s.cushion(Vector2(0.7, 0.5), Vector3(-0.1, 0.94, 1.12), 0.08); s.cushion(Vector2(0.60, 0.16), Vector3(0.0, 2.20, 0.0), 0.06)


static func _easel(s, _r, _look, p) -> void:
	for e: float in [-1.0, 1.0]: s.beam(Vector3(e * 0.50, -0.2, 0.10), Vector3(e * 0.40, 1.95, -0.02), 0.06, 0.07, "wood")
	s.beam(Vector3(0, -0.2, -0.62), Vector3(0, 1.80, -0.05), 0.06, 0.06, "wood"); s.box(Vector3(1.24, 1.16, 0.05), Vector3(0, 1.22, 0.045), "sign", Basis(Vector3.RIGHT, -0.05)); for e: float in [-1.0, 1.0]: s.box(Vector3(1.32, 0.06, 0.09), Vector3(0, 1.22 + e * 0.60, 0.045 - e * 0.03), "door"); s.box(Vector3(0.06, 1.24, 0.09), Vector3(e * 0.64, 1.22, 0.045), "door")
	s.solid(Vector3(1.3, 1.9, 0.3), Vector3(0, 0.95, 0)); if p.snow > 0.05: s.cushion(Vector2(1.2, 0.12), Vector3(0, 1.85, 0.02), 0.07)


static func _small(s, _r, _look, p) -> void:
	s.beam(Vector3(0, -0.3, 0), Vector3(0, 1.0, 0), 0.07, 0.06, "wood"); s.box(Vector3(0.86, 0.42, 0.045), Vector3(0, 0.98, 0.02), "sign", Basis(Vector3.BACK, 0.05)); s.solid(Vector3(0.3, 1.2, 0.2), Vector3(0, 0.6, 0)); if p.snow > 0.05: s.cushion(Vector2(0.7, 0.09), Vector3(0, 1.19, 0.02), 0.06)


static func _flag(s, _r, _look, _p) -> void:
	s.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.05, 2.6, 0), Vector3(0, 5.4, 0)]), PackedFloat32Array([0.07, 0.06, 0.035]), "bamboo", 8); s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.09, 0.07), Vector2(0, 0.18)]), Vector3(0, 5.38, 0), "gold", 9); s.solid(Vector3(0.2, 3.0, 0.2), Vector3(0, 1.5, 0))
	var mast: Transform3D = s.at; s.at = mast * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.02, 4.72, 0)); s.curtain(1.10, 1.9, Vector3(0, 0, 0), "cloth"); s.at = mast
	for a in 3: var w := TAU * a / 3.0; s.tube(PackedVector3Array([Vector3(0, 3.6, 0), Vector3(cos(w) * 1.7, 0.0, sin(w) * 1.7)]), 0.012, "rope", 4); s.beam(Vector3(cos(w) * 1.7, 0.10, sin(w) * 1.7), Vector3(cos(w) * 1.6, -0.2, sin(w) * 1.6), 0.04, 0.04, "wood")


# ------------------------------------------------------------------------------------------- the forts

## What a fort's walls are made of: snow, pressed in a box, a bit rounder for having been out in the weather, laid like bricks with more on top of it; and what's to be thrown.
static func _blocks(seed_: int) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var top := Node3D.new(); top.name = "Snow"; var walls: Array[Transform3D] = []; var balls: Array[Transform3D] = []
	for y in 4:
		for i in 11:
			var a := lerpf(-1.62, 1.62, (i + (0.5 if y % 2 else 0.0)) / 10.0); if absf(a) > 1.66 or (y == 3 and i % 2 == 1) or (y == 2 and i in [2, 8]): continue
			var far := 1.75 - 0.03 * y + r.randf_range(-0.03, 0.03); var turn := Basis(Vector3.UP, a + r.randf_range(-0.06, 0.06) + (PI if r.randf() < 0.5 else 0.0)) * Basis(Vector3.BACK, r.randf_range(-0.035, 0.035))
			walls.append(Transform3D(turn.scaled_local(Vector3(0.285, 0.160, 0.215) * r.randf_range(0.96, 1.05)), Vector3(sin(a) * far, 0.12 + y * 0.285, cos(a) * far)))
			if y == 0 or r.randf() < 0.3: balls.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled_local(Vector3(0.26, 0.10, 0.17) * r.randf_range(0.8, 1.3)), Vector3(sin(a) * (far + 0.18), 0.02 + y * 0.285, cos(a) * (far + 0.18))))      # (drifted up against it)
	for k in 14: var ring := 0 if k < 8 else 1 if k < 12 else 2; var a: float = TAU * k / [8.0, 4.0, 2.0][ring]; var far: float = [0.34, 0.18, 0.08][ring]; balls.append(Transform3D(Basis(Vector3(r.randf(), 1, r.randf()).normalized(), r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.115, 0.135)), Vector3(-0.62 + cos(a) * far, 0.10 + ring * 0.19, -0.35 + sin(a) * far)))
	for what in [[_block(), walls], [Snow.lump(1), balls]]:
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = what[0]; m.instance_count = what[1].size(); for i in m.instance_count: m.set_instance_transform(i, what[1][i])
		var it := MultiMeshInstance3D.new(); it.multimesh = m; it.material_override = Snow.paint(); it.visibility_range_end = 95.0; top.add_child(it)
	return top


## (Where the cuts go: close together at the corners.)
static func _edge(t: float) -> float: return lerpf(sin((t - 0.5) * PI), (t - 0.5) * 2.0, 0.35)


## One block, a metre each way from its middle: a box with the corners gone and its sides not quite flat.
static func _block() -> ArrayMesh:
	var n := FastNoiseLite.new(); n.seed = 4; n.frequency = 0.8; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var cuts: int = FINE.swap(5, 3)
	var at := func(face: Basis, u: float, v: float) -> Vector3: var p := face * Vector3(u, v, 1.0); var inner := p.clamp(Vector3.ONE * -0.80, Vector3.ONE * 0.80); return (inner + (p - inner).normalized() * 0.20) * (1.0 + 0.07 * n.get_noise_3dv(p * 1.7))
	for face: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI * 0.5), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.RIGHT, -PI * 0.5)]:
		for j in cuts:
			for i in cuts:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]: st.add_vertex(at.call(face, _edge((i + q.x) / float(cuts)), _edge((j + q.y) / float(cuts))))
	st.index(); st.generate_normals(); return st.commit()


## Blocks of snow, cut with a bucket, round half a circle with a gap to shoot through and a store of what to shoot.
static func _fort(s, r: RandomNumberGenerator, _look, _p) -> void:
	for k in 7: var a := lerpf(-1.5, 1.5, k / 6.0); s.solid(Vector3(0.5, 1.0, 0.5), Vector3(sin(a) * 1.72, 0.5, cos(a) * 1.72))
	s.tube(PackedVector3Array([Vector3(1.32, 0.6, 0.98), Vector3(1.34, 2.5, 1.0)]), 0.025, "bamboo", 6); s.tri(Vector3(1.34, 2.46, 1.0), Vector3(1.34, 2.06, 1.0), Vector3(0.70, 2.24, 1.06), ["knit", "knit_blue"][r.randi() % 2]); s.tri(Vector3(1.34, 2.06, 1.0), Vector3(1.34, 2.46, 1.0), Vector3(0.70, 2.24, 1.06), ["knit", "knit_blue"][0])
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.19, 0.30), Vector2(0.20, 0.31), Vector2(0.17, 0.30), Vector2(0.12, 0.03), Vector2(0, 0.03)]), Vector3(0.62, 0.0, -0.30), "bronze", 12)


# ------------------------------------------------------------------------------------------- the lookout

## A deck at the edge of the gorge, with a rail to lean on (it looks out at +Z), and the bench that two people have worn a shape into.
static func _lookout(s, r: RandomNumberGenerator, look: Dictionary, p) -> void:
	s.floor_y = -30.0; s.storey = 60.0
	for i in 20: s.another(); s.beam(Vector3(-3.0, -0.045, -2.7 + i * 0.29), Vector3(3.0, -0.045, -2.7 + i * 0.29), 0.27 - r.randf() * 0.02, 0.08, ["floor", "floor", "wood", "under"][r.randi() % 4])
	for x: float in [-2.7, -0.9, 0.9, 2.7]: s.beam(Vector3(x, -0.20, -2.8), Vector3(x, -0.20, 3.05), 0.18, 0.24, "bark"); s.beam(Vector3(x, -0.35, 2.75), Vector3(x, -2.9, 1.1), 0.17, 0.17, "bark")
	s.solid(Vector3(6.0, 0.3, 5.8), Vector3(0, -0.15, 0.1))
	var line := [Vector3(-2.95, 0, -0.6), Vector3(-2.95, 0, 1.1), Vector3(-2.95, 0, 2.85), Vector3(-1.0, 0, 2.95), Vector3(1.0, 0, 2.95), Vector3(2.95, 0, 2.85), Vector3(2.95, 0, 1.1), Vector3(2.95, 0, -0.6)]
	for i in line.size():
		var a: Vector3 = line[i]; s.beam(a - Vector3.UP * 0.4, a + Vector3.UP * 1.08, 0.14, 0.14, "wood"); s.solid(Vector3(0.18, 1.1, 0.18), a + Vector3.UP * 0.5); if p.snow > 0.05: s.cushion(Vector2(0.18, 0.18), a + Vector3.UP * 1.08, 0.09)
		if i == 0: continue
		var b: Vector3 = line[i - 1]; for y: float in [0.98, 0.52]: s.beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.065, 0.12, "wood")
		s.solid(Vector3(0.12, 1.05, a.distance_to(b)) if absf(a.x - b.x) < 0.3 else Vector3(a.distance_to(b), 1.05, 0.12), (a + b) * 0.5 + Vector3.UP * 0.52); if p.snow > 0.05: s.cushion(Vector2(0.10, a.distance_to(b) * 0.7) if absf(a.x - b.x) < 0.3 else Vector2(a.distance_to(b) * 0.7, 0.10), (a + b) * 0.5 + Vector3.UP * 1.04, 0.05)
	# the bench: high-backed, patched, with a dent at either end
	s.another(); s.box(Vector3(2.7, 0.10, 0.62), Vector3(0, 0.46, 0.22), "door"); for x: float in [-1.2, 0.0, 1.2]: s.box(Vector3(0.12, 0.44, 0.52), Vector3(x, 0.20, 0.20), "wood")
	for i in 9: s.another(); s.beam(Vector3(-1.2 + i * 0.30, 0.42, -0.08), Vector3(-1.2 + i * 0.30, 1.16 + 0.06 * sin(i * 1.9), -0.26), 0.05, 0.25, ["wood", "floor", "knit_brown"][i % 3 if i != 4 else 0]); s.solid(Vector3(2.7, 1.1, 0.14), Vector3(0, 0.6, -0.17)); s.solid(Vector3(2.7, 0.5, 0.60), Vector3(0, 0.25, 0.22))
	s.soft(0.5, 0.65); s.cushion_of(Vector2(0.72, 0.54), Vector3(-0.72, 0.56, 0.24), 0.12, "knit"); s.cushion_of(Vector2(0.72, 0.54), Vector3(0.72, 0.56, 0.24), 0.12, "knit_green"); s.blanket(Vector2(0.9, 0.5), Vector3(0.02, 0.54, 0.24), 0.26, "quilt"); s.firm()
	# a flask, two mugs, a brass eye pointed at the frozen one
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, 0.24), Vector2(0.05, 0.27), Vector2(0.05, 0.32), Vector2(0, 0.32)]), Vector3(1.60, 0.0, 0.4), "red_paint", 12); for k in 2: s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.11), Vector2(0.045, 0.11), Vector2(0, 0.09)]), Vector3(1.62 + 0.16 * k, 0.0, 0.62 - 0.1 * k), "cream", 10)
	var eye := Vector3(1.75, 1.22, 2.1); for k in 3: var a := TAU * k / 3.0 + 0.5; s.tube(PackedVector3Array([eye - Vector3.UP * 0.12, Vector3(eye.x + cos(a) * 0.42, 0.0, eye.z + sin(a) * 0.42)]), 0.025, "wood", 5)
	var aim := Vector3(0.24, 0.10, 1.0).normalized(); s.tube(PackedVector3Array([eye - aim * 0.42, eye - aim * 0.05]), 0.045, "dark", 10); s.tube(PackedVector3Array([eye - aim * 0.05, eye + aim * 0.42]), 0.060, "gold", 12); s.tube(PackedVector3Array([eye + aim * 0.40, eye + aim * 0.52]), 0.074, "bronze", 12); s.solid(Vector3(0.5, 1.2, 0.5), Vector3(eye.x, 0.6, eye.z))
	if p.snow > 0.05: s.drift = true; for q in [[Vector3(-2.4, 0, -1.9), Vector2(1.3, 1.5)], [Vector3(2.5, 0, -2.1), Vector2(1.0, 1.3)], [Vector3(-2.6, 0, 2.4), Vector2(0.7, 0.9)], [Vector3(0, 0, 2.66), Vector2(3.0, 0.5)]]: s.another(); s.cushion(q[1], q[0], 0.14)
	if p.snow > 0.05: s.drift = false
	for e: float in [-1.0, 1.0]:                                                # a lantern either side of the way in
		var at := Vector3(e * 2.95, 0, -2.6); s.beam(at - Vector3.UP * 0.4, at + Vector3.UP * 2.4, 0.14, 0.14, "wood"); s.beam(at + Vector3.UP * 2.30, at + Vector3(-e * 0.6, 2.30, 0), 0.07, 0.08, "wood"); s.solid(Vector3(0.18, 2.4, 0.18), at + Vector3.UP * 1.2); var here: Transform3D = s.at; s.at = here * Transform3D(Basis.IDENTITY, at + Vector3(-e * 0.52, 2.26, 0)); PIECES._hanging_round_lantern(s, Vector3.ONE * 0.9, r, look); s.at = here; s.lamp(at + Vector3(-e * 0.5, 1.8, 0))


## The scoreboard: what's come down, and how often.
static func _tally(s, r: RandomNumberGenerator, _look, _p) -> void:
	for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 1.42, -0.5, 0), Vector3(e * 1.42, 1.4, 0), Vector3(e * 1.40, 3.0, 0)]), PackedFloat32Array([0.10, 0.09, 0.08]), "bark", 9); s.solid(Vector3(0.22, 3.0, 0.22), Vector3(e * 1.42, 1.5, 0))
	s.box(Vector3(2.74, 1.66, 0.07), Vector3(0, 2.02, 0), "sign"); for e: float in [-1.0, 1.0]: s.box(Vector3(2.84, 0.08, 0.13), Vector3(0, 2.02 + e * 0.85, 0), "door"); s.box(Vector3(0.08, 1.70, 0.13), Vector3(e * 1.38, 2.02, 0), "door")
	for i in 3: s.box(Vector3(1.08, 0.31, 0.03), Vector3(0.74, 2.24 - i * 0.40, 0.045), "dark"); if i: s.box(Vector3(2.6, 0.02, 0.03), Vector3(0, 2.44 - i * 0.40, 0.04), "gold")
	PIECES._little_roof(s, 3.3, 1.0, 2.92); s.solid(Vector3(2.8, 1.7, 0.14), Vector3(0, 2.02, 0)); s.cushion(Vector2(2.9, 0.36), Vector3(0, 3.24, 0.24), 0.16, Basis(Vector3.RIGHT, 0.45)); s.cushion(Vector2(2.9, 0.36), Vector3(0, 3.24, -0.24), 0.16, Basis(Vector3.RIGHT, -0.45))
	for k in 5: s.tube(PackedVector3Array([Vector3(-1.2 + k * 0.10, 1.26, 0.05), Vector3(-1.17 + k * 0.10, 1.40, 0.05)]), 0.008, "cream", 4) if k < 4 else s.tube(PackedVector3Array([Vector3(-1.25, 1.28, 0.055), Vector3(-0.82, 1.39, 0.055)]), 0.008, "cream", 4)
