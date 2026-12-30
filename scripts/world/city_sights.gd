extends RefCounted
## What people come to Three Lantern City to see (docs/three-lantern-city.md): the spring, where the river comes out of the rock again, and the three lanterns over it that were there before there
## was a city; the high bridge, right in front of the fall; and the smoke over the roofs.

const LAND := preload("res://scripts/world/city_land.gd")
const TOWN := preload("res://scripts/world/city_town.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const PLACE := TOWN.PLACE
const SPRING := Vector3(62.0, 61.25, -412.6)       # the middle of the arch, at the water; it looks south
const HIGH := [Vector3(67.7, 61.92, -393.3), Vector3(48.55, 61.99, -378.54)]      # the high bridge, from the park to the houses on the cliff
const TO_HIGH := [[Vector3(69.6, 61.86, -399.0), Vector3(68.9, 61.88, -396.2), Vector3(67.9, 61.9, -393.5)], [Vector3(38.8, 61.92, -378.8), Vector3(34.4, 61.98, -377.8), Vector3(29.4, 62.0, -374.6)]]      # and the ways to it: from there on it's between two houses and over their balconies
const STAGE := [Vector2(45.3, -378.6), Vector2(47.75, -379.45), Vector2(49.2, -377.5), Vector2(48.0, -375.8), Vector2(45.6, -375.6)]      # where it lands (61.96)
const WASH := [Vector3(57.2, 50.3, -360.0), -1.768]      # the laundry steps: the top of them, on the quay, and the way they go down
const LIFT := Vector3(77.2, 53.90, -390.0)         # the water lift, from behind Paper Street up to the spring street: the middle of its floor when it's down, and how far up it goes
const LIFT_UP := 7.9
const TO_LIFT := [[Vector3(75.5, 53.6, -374.5), Vector3(74.5, 53.6, -377.4), Vector3(73.7, 53.6, -380.4), Vector3(73.8, 53.64, -383.2), Vector3(75.2, 53.66, -385.6), Vector3(77.2, 53.68, -386.6)], [Vector3(77.2, 61.78, -393.6), Vector3(77.2, 61.85, -397.0), Vector3(77.7, 61.9, -400.4)]]
const LIFT_WALL := [Vector3(72.6, 61.78, -392.25), Vector3(83.0, 61.78, -392.25)]
const SMOKE := ["HoneyBuns", "WarmWool", "BellShop", "Pottery", "Brewhouse", "Cocoa", "Ginger", "SpringHouse3"]


static func steps(parent: Node3D, ground: Callable, made: Dictionary) -> Array:
	return [
		["HighBridge", func():
			for i in 2: PAVING.street(parent, LAND._flat(TO_HIGH[i]), 1.9, ground, {"name": "ToHighBridge%d" % i, "seed": 60 + i, "size": 0.7, "place": TOWN.SWEPT, "missing": 0.12, "kerb": false})
			var b = load("res://scripts/props/rope_bridge.gd").new().build(HIGH[0], HIGH[1], 1.5, true); b.name = "HighBridge"; parent.add_child(b); made["HighBridge"] = b; load("res://scripts/world/city_over.gd").one(b)
			made["HighStage"] = _own(parent, "high bridge stage", _stage, Vector3(STAGE[0].x, 61.96, STAGE[0].y), 0.0, "HighStage")
			var mat := _own(parent, "high bridge doormat", func(s, _r, _look, _p): s.floor_y = -60.0; s.storey = 100.0; s.box(Vector3(1.25, 0.03, 1.7), Vector3(0, 0.015, 0), "straw"); for e: float in [-1.0, 1.0]: s.box(Vector3(1.29, 0.034, 0.10), Vector3(0, 0.016, e * 0.78), "red_paint"), Vector3(39.25, 61.925, -378.68), PI * 1.5 - 0.245, "Doormat", 40.0, PLACE.merged({"snow": 0.0}, true))
			var words := Node3D.new(); mat.add_child(words); words.rotation.x = -PI * 0.5; words.position.y = 0.036; _says(words, "WIPE\nALL FOUR", Vector3.ZERO, 0.0036, Color("4a2f1e"))
			var post := _own(parent, "high bridge notice", _notice, Vector3(70.7, ground.call(70.7, -396.0), -396.0), PI + 0.32, "BridgeNotice", 40.0); _says(post, "THE HIGH BRIDGE\nholds two goats, or one yak.\nif you are not sure which you are,\nuse the stairs", Vector3(0, 1.46, 0.055), 0.00102)],
		["WaterLift", func():
			for i in 2: PAVING.street(parent, LAND._flat(TO_LIFT[i]), 1.8, ground, {"name": "ToWaterLift%d" % i, "seed": 70 + i, "size": 0.7, "place": TOWN.SWEPT, "missing": 0.12, "kerb": false})
			made["LiftWall"] = load("res://scripts/buildings/terrace_wall.gd").put(parent, LIFT_WALL, ground, {"name": "LiftWall", "seed": 8, "rail": "stone", "butts": 0.0, "drains": 0.0, "place": PLACE, "gaps": [[LIFT.x - 1.75 - LIFT_WALL[0].x, LIFT.x + 1.75 - LIFT_WALL[0].x]]})
			var lift: Node3D = load("res://scripts/props/water_lift.gd").new(); parent.add_child(lift); lift.build(LIFT, LIFT_UP, 0.0, {"name": "WaterLift", "place": PLACE}); made["WaterLift"] = lift
			_own(parent, "water lift landing", func(s, r, _look, _p): s.floor_y = -60.0; s.storey = 100.0; for i in 9: s.another(); s.box(Vector3(0.385, 0.08, 1.75), Vector3((i - 4) * 0.39, -0.03 + r.randf_range(-0.006, 0.006), 0), "floor"), Vector3(LIFT.x, LIFT.y + LIFT_UP, LIFT.z - 2.62), 0.0, "LiftLanding", 60.0)
			var floor_ := StaticBody3D.new(); floor_.name = "LiftLandingBody"; floor_.position = Vector3(LIFT.x, LIFT.y + LIFT_UP - 0.10, LIFT.z - 2.62); var box := CollisionShape3D.new(); box.shape = BoxShape3D.new(); box.shape.size = Vector3(3.5, 0.2, 1.78); floor_.add_child(box); parent.add_child(floor_)],
		["SpringHead", func(): made["SpringHead"] = _spring(parent)],
		["WashSteps", func(): made["WashSteps"] = _own(parent, "wash steps", _wash, WASH[0], WASH[1], "WashSteps", 90.0)],
		["Chimneys", func():
			for who in SMOKE:
				if not made.has(who): continue
				var s: Dictionary = made[who].get_meta("sockets", {}); if not s.has("chimney"): continue
				var plume: Node3D = load("res://scripts/props/smoke_plume.gd").new().build(made[who].transform * (s.chimney as Vector3) + Vector3.UP * 0.15, "chimney"); plume.name = "Smoke" + who; parent.add_child(plume)],
		["PackDolphin", func():
			var high = parent.get("terrain"); var under := func(x: float, z: float) -> float: return maxf(ground.call(x, z) if LAND.BOX.has_point(Vector2(x, z)) else 0.0, high.ground_y(x, z) if is_instance_valid(high) else 0.0)
			var d: Node3D = load("res://scripts/world/pack_dolphin.gd").new(); parent.add_child(d); d.build(Vector3(52.0, 0.0, -362.0), Vector2(78.0, 44.0), 104.0, under, {"place": PLACE, "drips": _drips}); made["PackDolphin"] = d],
	]


## Where the pack dolphin may lose a dollop of honey: over the town, not over the river.
static func _drips(p: Vector3) -> bool:
	if not Rect2(4, -412, 122, 90).has_point(Vector2(p.x, p.z)): return false
	for i in LAND.RIVER.size() - 1:
		var a: Vector3 = LAND.RIVER[i]; var b: Vector3 = LAND.RIVER[i + 1]; var q := Vector2(p.x, p.z)
		if Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(q) < 8.0: return false
	return true


static func _own(parent: Node3D, key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 120.0, place: Dictionary = PLACE) -> Node3D:
	var n := MAKER.own(key, {"style": "gatehouse", "place": place, "seed": 9, "colours": {"hewn": Color("8f938f"), "quoin": Color("a3a59c"), "dark": Color("08090b")}}, draw, far); n.name = called; n.position = at; n.rotation.y = turn; parent.add_child(n); return n


static func _says(on: Node3D, text: String, at: Vector3, size: float, tint := Color("f0dfb8")) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = size; l.outline_size = 0; l.modulate = tint; l.position = at; l.visibility_range_end = 30.0; l.double_sided = false; on.add_child(l)


static func _notice(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; for x: float in [-0.52, 0.52]: s.post(Vector3(x, -0.4, 0.0), 2.35, 0.05, "bark", 8)
	s.box(Vector3(1.24, 0.74, 0.05), Vector3(0, 1.46, 0.02), "wood", Basis(Vector3.BACK, 0.025)); s.box(Vector3(1.40, 0.07, 0.16), Vector3(0, 1.90, 0.02), "wood"); s.solid(Vector3(1.2, 1.9, 0.16), Vector3(0, 0.95, 0)); s.egg(Vector3(0.1, 1.95, 0.02), Vector3(0.55, 0.05, 0.09), "snow", Basis(), 12, 6)


## The end of the bridge: planks from the balconies of the first and the second house, on struts, with a rail.
static func _stage(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var o := PackedVector2Array(); for q: Vector2 in STAGE: o.append(q - STAGE[0])
	s.slab(o, -0.12, 0.0, "floor", PackedVector2Array(), true); var mid := (o[1] + o[2]) * 0.5
	for i in o.size() - 1: var a := o[i]; var b := o[i + 1]; s.beam(Vector3(a.x, -0.20, a.y), Vector3(b.x, -0.20, b.y), 0.16, 0.20, "bark")
	for q in [[o[1], o[0].lerp(o[1], 0.52)], [o[2], o[3]], [o[3], o[3].lerp(o[4], 0.72)]]:
		var a := Vector3(q[0].x, 0, q[0].y); var b := Vector3(q[1].x, 0, q[1].y); s.another()
		for w: Vector3 in [a, b]: s.beam(w - Vector3.UP * 0.25, w + Vector3.UP * 1.0, 0.13, 0.13, "red_paint"); s.box(Vector3(0.19, 0.05, 0.19), w + Vector3.UP * 1.02, "snow" if s.snow > 0.05 else "red_paint")
		for y: float in [0.42, 0.86]: s.beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.07, 0.09, "red_paint")
		var way := b - a; s.at = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), (a + b) * 0.5); s.solid(Vector3(0.12, 1.0, way.length()), Vector3(0, 0.5, 0)); s.at = Transform3D.IDENTITY
	for q: Vector2 in [mid, o[2], o[1], o[3]]: var foot := q.lerp(Vector2(-0.6, 0.6), 0.86); s.beam(Vector3(q.x, -0.24, q.y), Vector3(foot.x, -3.3, foot.y), 0.18, 0.18, "bark")


## Down from the quay to the water: nine steps, a floor to kneel on, tubs, and what's been washed already. The river's as warm as it is up at the spring; it's the honey that's the trouble.
static func _wash(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0
	for i in 9:
		var y := -0.295 * (i + 1); s.another(); s.box(Vector3(2.5 + r.randf_range(-0.05, 0.05), 0.34, 0.52), Vector3(0, y - 0.17, 0.22 + 0.455 * i), "quoin", Basis(Vector3.UP, r.randf_range(-0.012, 0.012))); s.box(Vector3(2.4, 0.9, 0.46), Vector3(0, y - 0.74, 0.18 + 0.455 * i), "hewn")
	s.ramp(Vector3(0, 0.0, -0.10), Vector3(0, -2.655, 4.05), 2.5)
	for e: float in [-1.0, 1.0]:                                                       # (a low wall either side, going down with them)
		for i in 5: var z := 0.35 + 0.91 * i; var y := -0.59 * i - 0.14; s.another(); s.box(Vector3(0.34, 1.6, 0.89), Vector3(e * 1.42, y - 0.62, z), "hewn"); s.another(); s.box(Vector3(0.42, 0.12, 0.93), Vector3(e * 1.42, y + 0.24, z), "quoin"); s.solid(Vector3(0.34, 1.7, 0.91), Vector3(e * 1.42, y - 0.55, z)); if s.snow > 0.05: s.egg(Vector3(e * 1.42, y + 0.30, z), Vector3(0.18, 0.05, 0.42), "snow", Basis(), 10, 5)
	# the floor at the bottom
	for i in 13: s.another(); s.box(Vector3(0.37, 0.07, 2.1), Vector3(-2.34 + i * 0.39, -2.68, 5.02), "floor", Basis(Vector3.UP, r.randf_range(-0.01, 0.01)))
	s.solid(Vector3(5.1, 0.16, 2.1), Vector3(0, -2.73, 5.02)); for z: float in [4.2, 5.85]: s.beam(Vector3(-2.6, -2.79, z), Vector3(2.6, -2.79, z), 0.16, 0.16, "bark")
	for x: float in [-2.45, 0.0, 2.45]: for z: float in [4.2, 5.95]: s.post(Vector3(x, -5.2, z), 2.5 if absf(x) < 1.0 else 3.05, 0.10, "bark", 8)
	# a sloping stone at the edge, worn hollow, and a tub, and a heap of what isn't done
	for x: float in [-1.35, 1.25]: s.another(); s.box(Vector3(0.95, 0.16, 0.72), Vector3(x, -2.55, 5.78), "stone", Basis(Vector3.RIGHT, 0.32)); s.solid(Vector3(0.95, 0.2, 0.6), Vector3(x, -2.55, 5.78))
	s.turned(PackedVector2Array([Vector2(0, 0.0), Vector2(0.34, 0.0), Vector2(0.42, 0.40), Vector2(0.38, 0.40), Vector2(0.32, 0.10), Vector2(0, 0.10)]), Vector3(-2.05, -2.645, 4.62), "wood", 16); s.turned(PackedVector2Array([Vector2(0.372, 0.30), Vector2(0, 0.32)]), Vector3(-2.05, -2.645, 4.62), "water", 16)
	for y: float in [0.10, 0.30]: s.turned(PackedVector2Array([Vector2(0.345 + y * 0.2, -0.015), Vector2(0.362 + y * 0.2, 0.0), Vector2(0.345 + y * 0.2, 0.025)]), Vector3(-2.05, -2.645 + y, 4.62), "bronze", 16)
	s.turned(PackedVector2Array([Vector2(0, 0.0), Vector2(0.24, 0.0), Vector2(0.36, 0.34), Vector2(0.33, 0.34), Vector2(0, 0.12)]), Vector3(2.0, -2.645, 4.55), "straw", 14)
	for q in [[Vector3(2.0, -2.26, 4.55), Vector3(0.27, 0.13, 0.22), "cloth"], [Vector3(2.14, -2.18, 4.48), Vector3(0.16, 0.10, 0.18), "cloth_blue"], [Vector3(1.86, -2.16, 4.62), Vector3(0.15, 0.09, 0.13), "cream"], [Vector3(-1.35, -2.42, 5.70), Vector3(0.30, 0.05, 0.20), "cloth_green"]]: s.another(); s.egg(q[0], q[1], q[2], Basis(Vector3.UP, r.randf() * 3.0), 12, 6)
	# and a line of it, from post to post over the lot
	var a := Vector3(-2.45, -2.75, 4.2); var b := Vector3(2.45, -2.75, 4.2)
	for q: Vector3 in [a, b]: s.post(q, 2.35, 0.055, "bamboo", 8)
	var up := PackedVector3Array(); for i in 11: var u := i / 10.0; up.append(a.lerp(b, u) + Vector3.UP * (2.25 - 0.55 * u * (1.0 - u)))
	s.tube(up, 0.012, "rope", 5)
	var x := 0.4
	for q in [[0.62, 0.95, "cream"], [0.30, 0.42, "cloth"], [0.30, 0.42, "cloth"], [0.74, 0.86, "cloth_blue"], [0.26, 0.55, "honey"], [0.60, 0.70, "cloth_green"]]:
		var u: float = (x + q[0] * 0.5) / 4.9; var top := a.lerp(b, u) + Vector3.UP * (2.25 - 0.55 * u * (1.0 - u)); s.hang(top.y, 0.5, 0.4); s.another()
		var one := PackedVector3Array(); var two := PackedVector3Array(); var three := PackedVector3Array()
		for i in 5: var w: float = (i / 4.0 - 0.5) * q[0]; one.append(top + Vector3(w, 0.01, 0.0)); two.append(top + Vector3(w, -q[1] * 0.5, 0.03 * sin(i * 2.4))); three.append(top + Vector3(w * 0.97, -q[1], 0.05 * sin(i * 2.4 + 0.6)))
		s.sheet([one, two, three], q[2], false); s.sheet([one, two, three], q[2], true); s.unhang(); x += q[0] + 0.24


## Where the river comes out: an arch as old as the city, with bars in it. Two of them have been bent, from the inside. Over it hang the three lanterns. One's out. Everybody knows.
static func _spring(parent: Node3D) -> Node3D:
	var n := _own(parent, "spring head", _arch, SPRING, 0.0, "SpringHead")
	var night := MeshInstance3D.new(); var quad := QuadMesh.new(); quad.size = Vector2(3.5, 3.2); night.mesh = quad; night.position = Vector3(0, 0.9, -1.02); var black := StandardMaterial3D.new(); black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; black.albedo_color = Color(0.012, 0.017, 0.022); night.material_override = black; night.name = "Dark"; night.visibility_range_end = 120.0; n.add_child(night)      # (how far back it goes nobody's said)
	_says(n, "THREE  LANTERNS", Vector3(0, 3.93, 1.585), 0.0040, Color("f2d58a")); _says(n, "THE THIRD ONE'S OUT.\nWE KNOW.", Vector3(2.32, 1.62, 0.232), 0.00150, Color("3f3a30")); return n


## One stone of an arch, from the angle [a] to [b], [from] to [to] metres from the middle of it.
static func _wedge(s, a: float, b: float, from: float, to: float, front: float, back: float, finish: String) -> void:
	var u := Vector3(cos(a), sin(a), 0); var v := Vector3(cos(b), sin(b), 0); var f := Vector3(0, 0, front); var k := Vector3(0, 0, back); s.another()
	s.quad(u * from + f, u * to + f, v * to + f, v * from + f, finish); s.quad(v * from + k, v * to + k, u * to + k, u * from + k, finish)
	s.quad(u * to + f, u * to + k, v * to + k, v * to + f, finish); s.quad(v * from + f, v * from + k, u * from + k, u * from + f, finish)
	s.quad(u * from + f, u * from + k, u * to + k, u * to + f, finish); s.quad(v * to + f, v * to + k, v * from + k, v * from + f, finish)


static func _arch(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -2.0; s.storey = 8.0; var spring := 0.75; var inner := 1.62
	# two piers, stone on stone, and the wings that go back into the hill
	for e: float in [-1.0, 1.0]:
		var y := -2.6; var k := 0
		while y < 3.30:
			var h := minf(r.randf_range(0.44, 0.66), 3.32 - y); if 3.32 - y - h < 0.25: h = 3.32 - y
			var w := 1.30 + (0.10 if k % 2 else 0.0) + (0.22 if y < -0.2 else 0.0); s.another(); s.box(Vector3(w, h - 0.03, 1.34 + r.randf_range(-0.05, 0.05)), Vector3(e * (inner + 0.68 + (w - 1.3) * 0.5), y + h * 0.5, -0.52), "hewn", Basis(Vector3.UP, r.randf_range(-0.015, 0.015))); y += h; k += 1
		s.solid(Vector3(1.45, 6.4, 1.4), Vector3(e * (inner + 0.72), 0.4, -0.5))
		for j in 2: s.another(); s.box(Vector3(0.9, 6.0, 1.02), Vector3(e * 2.62, 0.30 - j * 0.12, -1.75 - j * 1.05), "hewn", Basis(Vector3.UP, r.randf_range(-0.02, 0.02)))
		s.solid(Vector3(1.0, 6.4, 2.4), Vector3(e * 2.62, 0.1, -2.2))
	# the arch, thirteen stones and the one in the middle; and what's over it, course on course
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, spring, 0))
	for k in 13:
		var key := k == 6; _wedge(s, PI * k / 13.0 + 0.006, PI * (k + 1) / 13.0 - 0.006, inner, inner + (0.86 if key else 0.55 + r.randf_range(-0.03, 0.04)), 0.30 if key else 0.21 + r.randf_range(-0.012, 0.012), -1.2, "quoin")
	s.at = was
	for k in 3:
		var y := 1.98 + k * 0.447; var edge := sqrt(maxf(4.0 - pow(y + 0.447 - spring, 2.0), 0.0))
		if edge < 0.3: for i in 3: s.another(); s.box(Vector3(1.13, 0.43, 1.24), Vector3((i - 1) * 1.15, y + 0.22, -0.54), "hewn")
		else: for e: float in [-1.0, 1.0]: s.another(); s.box(Vector3(1.75 - edge, 0.43, 1.24), Vector3(e * (1.75 + edge) * 0.5, y + 0.22, -0.54), "hewn")
	s.box(Vector3(3.5, 6.0, 0.2), Vector3(0, 0.3, -1.45), "dark"); s.box(Vector3(3.6, 0.3, 1.0), Vector3(0, 2.75, -1.1), "dark"); s.solid(Vector3(3.6, 6.0, 0.3), Vector3(0, 0.3, -0.9))
	# the course on top, and a roof to keep the weather off the lanterns
	for k in 6: s.another(); s.box(Vector3(1.09, 0.80, 1.62), Vector3(-2.76 + k * 1.104, 3.72, -0.52), "quoin")
	s.solid(Vector3(6.7, 0.8, 1.7), Vector3(0, 3.72, -0.52)); s.another(); s.box(Vector3(1.12, 0.46, 0.04), Vector3(2.32, 1.62, 0.20), "wood", Basis(Vector3.BACK, -0.05))
	for x: float in [-2.75, -0.95, 0.95, 2.75]: s.beam(Vector3(x, 3.98, -2.2), Vector3(x, 4.30, 0.4), 0.2, 0.26, "bark"); s.beam(Vector3(x, 4.28, 0.2), Vector3(x, 4.16, 2.0), 0.17, 0.22, "bark")
	s.box(Vector3(6.5, 0.42, 0.22), Vector3(0, 3.93, 1.46), "red_paint"); for e: float in [-1.0, 1.0]: s.box(Vector3(6.6, 0.05, 0.26), Vector3(0, 3.93 + e * 0.20, 1.46), "gold")
	_roof(s, r)
	# the bars
	for k in 7:
		var x := -1.35 + k * 0.45; var top := spring + sqrt(maxf(inner * inner - x * x, 0.0)); var bent := (0.30 if k == 4 else -0.22) if k in [3, 4] else 0.0
		s.tube(PackedVector3Array([Vector3(x, -1.6, -0.62), Vector3(x + bent * 0.4, 0.15, -0.55), Vector3(x + bent, 0.85, -0.42 if bent != 0.0 else -0.62), Vector3(x + bent * 0.35, 1.5, -0.58), Vector3(x, top, -0.62)]), 0.045, "bronze", 8)
	for y: float in [0.28, 1.72]: s.beam(Vector3(-1.60, y, -0.66), Vector3(-0.30 if y < 1.0 else 1.42, y, -0.66), 0.05, 0.08, "bronze"); if y < 1.0: s.beam(Vector3(0.62, y, -0.66), Vector3(1.60, y, -0.66), 0.05, 0.08, "bronze")
	# and the three of them
	for q in [[-1.85, 0.40, 0.42, true, 0.0], [0.0, 0.52, 0.48, true, 0.0], [1.85, 0.36, 0.36, false, 0.10]]: _old_lantern(s, Vector3(q[0], 3.74, 1.46), q[1], q[2], q[3], q[4])


## Over all of it: two slopes that turn up at the corners, tile by tile, and what has snowed on them.
static func _roof(s, r: RandomNumberGenerator) -> void:
	var at := func(e: float, u: float, t: float) -> Vector3: return Vector3(3.75 * u, 5.62 - 1.42 * (1.35 * t - 0.35 * t * t) + 0.42 * pow(absf(u), 4.0) * (0.25 + 0.75 * t), e * 2.5 * t - 0.1)
	var ragged := []; for i in 17: ragged.append(r.randf_range(0.70, 0.93))
	for e: float in [-1.0, 1.0]:
		var rows := []; var below := []; var snow := []
		for j in 7:
			var line := PackedVector3Array(); var low := PackedVector3Array(); var on := PackedVector3Array()
			for i in 17:
				var u := i / 8.0 - 1.0; var q: Vector3 = at.call(e, u, j / 6.0); line.append(q); low.append(q - Vector3.UP * 0.11); var t: float = j / 6.0 * ragged[i if e > 0.0 else 16 - i]; on.append(at.call(e, u * 0.985, t) + Vector3.UP * (0.02 + 0.17 * sqrt(maxf(1.0 - pow(j / 6.0, 3.0), 0.0)) * (1.0 - 0.6 * pow(absf(u), 6.0))))
			rows.append(line); below.append(low); snow.append(on)
		s.sheet(rows, "roof", e > 0.0); s.sheet(below, "under", e < 0.0); if s.snow > 0.05: s.sheet(snow, "snow", e > 0.0)
		for i in 25: var u := (i - 12) / 12.4; s.tube(PackedVector3Array([at.call(e, u, 0.02), at.call(e, u, 0.35), at.call(e, u, 0.70), at.call(e, u, 1.01)]), 0.052, "roof", 6); s.egg(at.call(e, u, 1.015), Vector3(0.065, 0.065, 0.03), "cap", Basis(), 8, 4)
		for i in 16:
			s.beam(rows[6][i] - Vector3.UP * 0.07, rows[6][i + 1] - Vector3.UP * 0.07, 0.06, 0.12, "red_paint")
		for x: int in [0, 16]: for j in 6: s.beam(rows[j][x] - Vector3.UP * 0.04, rows[j + 1][x] - Vector3.UP * 0.04, 0.09, 0.16, "red_paint")
		s.hull(PackedVector3Array([rows[0][0], rows[0][16], rows[6][0], rows[6][16], rows[0][0] - Vector3.UP * 0.4, rows[0][16] - Vector3.UP * 0.4, rows[6][0] - Vector3.UP * 0.15, rows[6][16] - Vector3.UP * 0.15]))
	for x: float in [-1.0, 1.0]: s.tri(Vector3(x * 3.55, 5.55, -0.1), Vector3(x * 3.55, 4.40, x * 1.9 - 0.1), Vector3(x * 3.55, 4.40, -x * 1.9 - 0.1), "wood")
	s.beam(Vector3(-3.8, 5.78, -0.1), Vector3(3.8, 5.78, -0.1), 0.18, 0.22, "ridge"); for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 3.7, 5.80, -0.1), Vector3(e * 4.0, 5.92, -0.1), Vector3(e * 4.16, 6.16, -0.1)]), PackedFloat32Array([0.10, 0.08, 0.03]), "ridge", 8)
	if s.snow > 0.05: s.egg(Vector3(0, 5.88, -0.1), Vector3(3.6, 0.07, 0.12), "snow", Basis(), 14, 6)


## Six panes of oiled paper in a bronze frame gone green, with a hat on. [drop]: how much chain.
static func _old_lantern(s, from: Vector3, size: float, drop: float, lit: bool, askew: float) -> void:
	s.another(); s.hang(from.y, 0.10, 0.4); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, askew), from)
	s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -drop, 0)]), 0.016, "bronze", 6); var top := -drop; var tall := size * 2.05; var foot := top - size * 0.55 - tall
	s.prism(6, size * 0.10, top - size * 0.08, top + size * 0.10, "bronze"); s.prism(6, size * 1.20, top - size * 0.55, top - size * 0.08, "bronze", size * 0.16); s.prism(6, size * 1.24, top - size * 0.62, top - size * 0.55, "bronze")
	s.prism(6, size * 0.80, foot, top - size * 0.60, "lantern" if lit else "paper_dark", size * 0.88)
	for k in 6: var a := TAU * k / 6.0; var u := Vector3(cos(a), 0, sin(a)); s.beam(u * size * 0.82 + Vector3.UP * foot, u * size * 0.90 + Vector3.UP * (top - size * 0.60), size * 0.10, size * 0.10, "bronze"); s.egg(u * size * 1.22 + Vector3.UP * (top - size * 0.54), Vector3.ONE * size * 0.09, "bronze", Basis(), 8, 6)
	for y: float in [0.30, 0.68]: s.prism(6, size * 0.90, foot + tall * y - size * 0.03, foot + tall * y + size * 0.03, "bronze")
	s.prism(6, size * 0.94, foot - size * 0.12, foot, "bronze", size * 0.90); s.prism(6, size * 0.50, foot - size * 0.24, foot - size * 0.12, "bronze", size * 0.84); s.tube(PackedVector3Array([Vector3(0, foot - size * 0.24, 0), Vector3(0, foot - size * 0.95, 0)]), PackedFloat32Array([0.03, 0.05]), "red_paint" if lit else "straw", 7)
	if lit: s.lamp(Vector3(0, foot + tall * 0.5, 0))
	s.at = was; s.unhang()
