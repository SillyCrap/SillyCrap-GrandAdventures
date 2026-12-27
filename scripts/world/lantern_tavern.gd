extends RefCounted
## Casey's Tumbledown Tavern (assets/concept_atlas/casey_tavern.jpg, docs/caseys-tumbledown-tavern.md): under a great shelf of rock in the corner where the river
## comes over the cliff. Nothing about it is straight, Casey included. A deck out over the pool, a wheel in the river that turns the mash tub, a small
## house up on the shoulder of the crag with a rope bridge over the water to where the still is. The rock is sculpted: tools/land/sculpt_overhang.py.

const LAND := preload("res://scripts/world/lantern_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const PLACE := {"snow": 0.30, "cold": 0.6, "green": 0.35, "wet": 0.45, "mud": 0.25}
const AT := Vector2(25.6, -10.6)
const TURN := -15.0                                # degrees; 0 looks south
const UP_AT := Vector2(33.6, -13.4)
const WOOD := {"wall": Color("7a5a3c"), "post": Color("5a3e28"), "trim": Color("6d4a2e"), "trim2": Color("8a5a34"), "door": Color("6e3f22")}
const STILL := Vector3(39.6, 7.3, 6.8)             # the ledge on the other side of the river


static func build(parent: Node3D, ground: Callable, made: Dictionary) -> void:
	var all := Node3D.new(); all.name = "TumbledownTavern"; parent.add_child(all); made.Tavern = all
	var y: float = ground.call(AT.x, AT.y); var turn := deg_to_rad(TURN)
	var inn: Node3D = MAKER.make({"style": "teahouse", "shape": "plain", "seed": 44, "trade": "booze", "bays": 3, "deep": 2, "bay": 2.55, "high": 2.8, "storeys": 1, "roof": "gable", "pitch": 1.25, "tiles": "slate", "porch": 1.5, "base": 0.42, "walk_in": true,
		"lit": 1.0, "age": 0.9, "rich": 0.0, "garden": 0.0, "tipsy": 1.0, "leans": -1.0, "colours": WOOD, "place": PLACE, "name": "", "pieces": {"roof_weight": "patches", "path": "none"}, "has": {"chimney": true, "bank": false, "guard": false, "plant": false, "yard": false}})
	inn.name = "Tavern"; inn.position = Vector3(AT.x, y, AT.y); inn.rotation.y = turn; all.add_child(inn); made.TavernHouse = inn
	var y2: float = ground.call(UP_AT.x, UP_AT.y)
	var up: Node3D = MAKER.make({"style": "house", "shape": "plain", "seed": 45, "bays": 2, "deep": 2, "bay": 2.3, "high": 2.7, "storeys": 1, "roof": "gable", "pitch": 1.2, "tiles": "slate", "porch": 0.0, "base": 0.35, "walk_in": true, "lit": 1.0, "age": 0.9, "rich": 0.0, "garden": 0.0, "tipsy": 1.0, "leans": 1.0,
		"colours": WOOD, "place": PLACE, "pieces": {"roof_weight": "patches", "path": "none"}, "has": {"bank": false, "guard": false, "yard": false}})
	up.name = "UpperHouse"; up.position = Vector3(UP_AT.x, y2, UP_AT.y); up.rotation.y = deg_to_rad(-14.0); all.add_child(up); made.TavernUpper = up
	_rock(all)
	_yard(all, y, y2, turn)


## The shelf of rock over it.
static func _rock(all: Node3D) -> void:
	if not ResourceLoader.exists("res://assets/models/lantern/overhang.res"): return
	var skin: Material = load("res://scripts/land/skin.gd").material({"green": 0.35, "snow": 0.72, "wet": 0.35, "cold": 0.6}, "", false, {"stone": Color(0.90, 0.97, 1.06)}); var room: float = FINE.swap(75.0, 28.0)
	for far in [false, true]:
		var m := MeshInstance3D.new(); m.name = "OverhangFar" if far else "Overhang"; m.mesh = load("res://assets/models/lantern/overhang%s.res" % ("_far" if far else "")); m.material_override = skin; all.add_child(m)
		if far: m.visibility_range_begin = room
		else: m.visibility_range_end = room
	FINE.align_lod_bounds([all.get_node("Overhang"), all.get_node("OverhangFar")])
	var body := StaticBody3D.new(); body.name = "OverhangRock"; body.add_to_group("land"); var shape := CollisionShape3D.new(); shape.shape = load("res://assets/models/lantern/overhang_solid.res"); body.add_child(shape); all.add_child(body)


## Everything round it. Measured from the middle of the tavern's floor plan, along its own walls (+z out of the front).
static func _yard(all: Node3D, y: float, y2: float, turn: float) -> void:
	var key := {"style": "stilt", "seed": 5, "place": PLACE, "age": 0.8}; var there := Transform3D(Basis(Vector3.UP, turn), Vector3(AT.x, y, AT.y)); var back := there.affine_inverse()
	var porch := back * Vector3(UP_AT.x - 0.9, y2 + 0.35, UP_AT.y + 4.0); var ledge := back * STILL
	var deck := MAKER.own("tavern deck", key, _deck.bind(porch), 110.0); deck.name = "Deck"; deck.transform = there; all.add_child(deck)
	var sign_ := MAKER.own("tavern sign", key, _sign, 90.0); sign_.name = "Sign"; sign_.transform = there; all.add_child(sign_)
	for q in [["CASEY'S", 0.235, 92], ["TUMBLEDOWN TAVERN", -0.03, 78], ["HONEY HOOCH & HAY", -0.275, 50]]: _word(sign_, q[0], Vector3(-0.25, 4.02 + q[1], 3.70), q[2], Color("2a170c"), Vector3(-0.16, 0, 0.045))
	var mill := MAKER.own("tavern flume", key, _flume, 90.0); mill.name = "Flume"; mill.position = Vector3(27.9, 0.0, 0.5); all.add_child(mill)
	var wheel := MAKER.own("tavern wheel", key, _wheel, 90.0); wheel.name = "Wheel"; wheel.set_script(load("res://scripts/world/lantern_wheel.gd")); wheel.position = Vector3(27.3, 0.92, 0.55); wheel.rotation.y = -0.18; all.add_child(wheel)
	all.add_child(load("res://scripts/land/long_fall.gd").make(Vector3(27.75, 2.34, 0.42), 1.1, Vector2(-1, 0.18), 0.62, 0.55))
	var line := PackedVector2Array([Vector2(-0.3, -0.32), Vector2(2.6, -0.9), Vector2(2.6, -0.3), Vector2(-0.1, 0.30)]); all.add_child(Liquid.pool({"kind": "water", "outline": line, "at": Vector3(27.9, 2.33, 0.4)}))
	var still := MAKER.own("tavern still", {"style": "stilt", "seed": 6, "place": PLACE}, _still, 90.0); still.name = "Still"; still.position = STILL + Vector3(0.6, 0, 0.6); still.rotation.y = -2.0; all.add_child(still)
	var rope := RopeBridge.new().build(there * (porch + Vector3(1.3, -0.02, 0.9)), STILL + Vector3(-1.9, 0.02, -1.6), 0.8, true); rope.name = "StillBridge"; all.add_child(rope)


static func _word(on: Node3D, text: String, at: Vector3, size: int, ink: Color, turn := Vector3.ZERO) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = size; l.outline_size = 0; l.modulate = ink; l.pixel_size = 0.0034; l.position = at; l.rotation = turn; l.shaded = true; l.double_sided = false; l.visibility_range_end = 60.0; on.add_child(l)


## The deck, out over the pool: wide boards nobody's nailed down since, on posts that go down into the water, a rope along the edge, and stairs up to the other house.
static func _deck(s, r: RandomNumberGenerator, _look, _p, porch: Vector3) -> void:
	var back := 3.05; var front := 7.6; var left := -1.7; var right := 7.4; var top := 0.30; var x := left
	while x < right - 0.05:
		var wide := minf(r.randf_range(0.20, 0.31), right - x); var out := front + r.randf_range(-0.12, 0.16); s.another()
		s.beam(Vector3(x + wide * 0.5, top - 0.03 + r.randf_range(-0.008, 0.008), back if x < 4.4 else 0.6), Vector3(x + wide * 0.5, top - 0.03 + r.randf_range(-0.008, 0.008), out), wide - 0.018, 0.06, "floor"); x += wide
	for z in [back + 0.4, (back + front) * 0.5, front - 0.5]: s.beam(Vector3(left, top - 0.15, z), Vector3(right, top - 0.15, z), 0.16, 0.18, "wood")
	s.solid(Vector3(right - left, 0.34, front - back), Vector3((left + right) * 0.5, top - 0.17, (back + front) * 0.5)); s.solid(Vector3(right - 4.4, 0.34, back - 0.6), Vector3((4.4 + right) * 0.5, top - 0.17, (back + 0.6) * 0.5))
	# posts, and the rope between them; the last one on the left has the bell on it
	var tops: Array[Vector3] = []
	for i in 6:
		var px := lerpf(left + 0.12, right - 0.12, i / 5.0); var lean := r.randf_range(-0.05, 0.05); var high := 1.05 + r.randf_range(-0.05, 0.10)
		s.post(Vector3(px + lean, -4.4, front - 0.12), 4.4 + top + high, 0.10, "bark"); s.post(Vector3(px, -4.0, (back + front) * 0.5), 4.0 + top - 0.05, 0.12, "bark"); s.solid(Vector3(0.2, high, 0.2), Vector3(px, top + high * 0.5, front - 0.12)); tops.append(Vector3(px + lean, top + high - 0.14, front - 0.12))
	for i in 3: var z := lerpf(front - 0.12, 2.2, (i + 1) / 3.0); s.post(Vector3(right - 0.12, -4.4, z), 4.4 + top + 1.05, 0.10, "bark"); tops.append(Vector3(right - 0.12, top + 0.92, z))
	for i in tops.size() - 1:
		for h in [0.0, -0.42]: s.tube(_slack(tops[i] + Vector3.UP * h, tops[i + 1] + Vector3.UP * h, 0.13), 0.028, "rope", 6)
		var mid := (tops[i] + tops[i + 1]) * 0.5; var far := tops[i + 1] - tops[i]; s.solid(Vector3(maxf(absf(far.x), 0.12), 0.95, maxf(absf(far.z), 0.12)), Vector3(mid.x, top + 0.48, mid.z))
	var pole := Vector3(left + 0.12, top, front - 0.12); s.beam(pole + Vector3.UP * 0.9, pole + Vector3(0.05, 2.5, 0), 0.13, 0.13, "bark"); s.beam(pole + Vector3(-0.05, 2.36, 0), pole + Vector3(0.75, 2.46, 0), 0.09, 0.09, "wood"); s.hang(2.7, 0.05, 0.3); _bell(s, pole + Vector3(0.62, 2.36, 0)); s.unhang()
	# a step up at the left, off the yard
	s.beam(Vector3(left - 0.30, 0.10, back + 0.6), Vector3(left - 0.30, 0.10, front - 1.0), 0.56, 0.14, "floor"); s.solid(Vector3(0.6, 0.16, front - back - 1.6), Vector3(left - 0.30, 0.09, (front + back) * 0.5 - 0.2))
	# the stairs: along the side wall, up to a landing in front of the upper house
	var foot := Vector3(5.7, top, 3.1); var head := Vector3(porch.x, porch.y, porch.z + 0.2); var way := head - foot; var n := maxi(2, ceili(way.y / 0.24)); var flat := Vector3(way.x, 0, way.z).normalized(); var side := flat.cross(Vector3.UP)
	for i in n: var q := foot + way * ((i + 0.5) / n); q.y = foot.y + way.y * (i + 1.0) / n - 0.03; s.another(); s.beam(q - side * 0.86, q + side * 0.86, Vector2(way.x, way.z).length() / n + 0.04, 0.06, "floor")
	for e in [-0.80, 0.80]:
		s.beam(foot + side * e - Vector3.UP * 0.10, head + side * e - Vector3.UP * 0.16, 0.10, 0.26, "wood"); var rail := []
		for t in [0.02, 0.5, 0.98]: var q: Vector3 = foot.lerp(head, t) + side * e; s.stand(Vector3(0.11, 1.05, 0.11), q - Vector3.UP * 0.05, "bark"); rail.append(q + Vector3.UP * 0.94)
		for i in 2: s.beam(rail[i], rail[i + 1], 0.09, 0.07, "wood")
	s.ramp(foot, head, 1.7)
	x = porch.x - 1.4
	while x < porch.x + 2.7: var wide := r.randf_range(0.2, 0.3); s.another(); s.beam(Vector3(x, porch.y - 0.03, porch.z - 1.5), Vector3(x, porch.y - 0.03, porch.z + 1.5), wide - 0.018, 0.06, "floor"); x += wide
	s.solid(Vector3(4.2, 0.24, 3.0), Vector3(porch.x + 0.65, porch.y - 0.12, porch.z)); for px in [-1.2, 0.8, 2.5]: s.post(Vector3(porch.x + px, -4.0, porch.z + 1.3), 4.0 + porch.y - 0.05, 0.11, "bark")
	for pair in [[Vector3(-1.35, 0, -0.9), Vector3(-1.35, 0, -0.1)]]: for q in pair: s.stand(Vector3(0.1, 1.0, 0.1), porch + q, "bark")


static func _slack(a: Vector3, b: Vector3, sag: float) -> PackedVector3Array:
	var out := PackedVector3Array(); for i in 7: var t := i / 6.0; out.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	return out


static func _bell(s, top: Vector3) -> void:
	s.tube(PackedVector3Array([top + Vector3.UP * 0.12, top - Vector3.UP * 0.06]), 0.014, "rope", 5)
	s.turned(PackedVector2Array([Vector2(0.0, 0.30), Vector2(0.06, 0.29), Vector2(0.09, 0.20), Vector2(0.11, 0.10), Vector2(0.16, 0.02), Vector2(0.15, 0.0), Vector2(0.0, 0.02)]), top - Vector3.UP * 0.36, "bronze", 14); s.egg(top - Vector3.UP * 0.38, Vector3(0.035, 0.05, 0.035), "iron")


## The board on the roof. It was straight when they put it up.
static func _sign(s, r: RandomNumberGenerator, _look, _p) -> void:
	var tilt := Basis.from_euler(Vector3(-0.16, 0, 0.045)); s.at = Transform3D(tilt, Vector3(-0.25, 4.0, 3.62)); var y := -0.46
	for h in [0.24, 0.27, 0.22, 0.20]: s.another(); var off := r.randf_range(-0.07, 0.07); s.box(Vector3(3.5 + r.randf_range(-0.16, 0.16), h - 0.012, 0.07), Vector3(off, y + h * 0.5, 0), "trim2"); y += h
	for x in [-1.35, 1.35]: s.beam(Vector3(x, -0.62, -0.07), Vector3(x, 0.62, -0.07), 0.12, 0.08, "wood"); s.beam(Vector3(x, 0.2, -0.1), Vector3(x, -0.35, -0.75), 0.08, 0.08, "wood")
	for x in [-1.35, 1.35]: for q in [-0.34, 0.36]: s.egg(Vector3(x, q, 0.045), Vector3(0.026, 0.026, 0.014), "iron")
	s.at = Transform3D.IDENTITY


## The trough that brings the water from the pool to the top of the wheel. (It's what the mill stream is: what's been over the wheel.)
static func _flume(s, _r, _look, _p) -> void:
	var a := Vector3(-0.35, 2.12, -0.02); var b := Vector3(2.7, 2.16, -0.62); var way := (b - a).normalized(); var side := way.cross(Vector3.UP)
	s.beam(a, b, 0.72, 0.07, "wood")
	for e in [-1.0, 1.0]: s.beam(a + side * e * 0.38 + Vector3.UP * 0.12, b + side * e * 0.38 + Vector3.UP * 0.12, 0.07, 0.36, "wood")
	for t in [0.25, 0.85]:
		var q := a.lerp(b, t)
		for e in [-1.0, 1.0]: s.beam(q + side * e * 0.75 - Vector3.UP * 3.0, q + side * e * 0.36 + Vector3.UP * 0.22, 0.12, 0.12, "bark")
		s.beam(q - side * 0.55 - Vector3.UP * 0.12, q + side * 0.55 - Vector3.UP * 0.12, 0.13, 0.13, "wood")
	# what the wheel's axle lies on
	for e in [-0.72, 0.72]:
		for x in [-0.75, 0.75]: s.beam(Vector3(-0.6 + x, -1.2, 0.05 + e), Vector3(-0.6, 0.98, 0.05 + e), 0.16, 0.14, "bark")
		s.box(Vector3(0.34, 0.24, 0.16), Vector3(-0.6, 0.92, 0.05 + e), "wood")
	s.solid(Vector3(2.6, 2.4, 1.5), Vector3(-0.6, 0.9, 0.05)); s.solid(Vector3(3.0, 0.4, 0.8), Vector3(1.2, 2.2, -0.3))


## The wheel: it goes round in the plane of its own x and y.
static func _wheel(s, _r, _look, _p) -> void:
	var rad := 1.36; var n := 16
	for e in [-0.46, 0.46]:
		for i in n: var a := TAU * i / n; var b := TAU * (i + 1) / n; s.beam(Vector3(cos(a) * rad, sin(a) * rad, e), Vector3(cos(b) * rad, sin(b) * rad, e), 0.09, 0.20, "wood"); s.beam(Vector3(cos(a) * 1.06, sin(a) * 1.06, e), Vector3(cos(b) * 1.06, sin(b) * 1.06, e), 0.07, 0.10, "wood")
		for i in 6: var a := TAU * (i + 0.5) / 6; s.beam(Vector3.ZERO + Vector3(0, 0, e), Vector3(cos(a) * rad, sin(a) * rad, e), 0.09, 0.09, "wood")
	for i in n: var a := TAU * i / n; s.beam(Vector3(cos(a) * 1.02, sin(a) * 1.02, 0), Vector3(cos(a + 0.24) * 1.42, sin(a + 0.24) * 1.42, 0), 0.94, 0.04, "moss" if i % 5 == 2 else "wood")
	s.beam(Vector3(0, 0, -0.95), Vector3(0, 0, 0.95), 0.17, 0.17, "bark"); for e in [-0.9, 0.9]: s.box(Vector3(0.22, 0.22, 0.05), Vector3(0, 0, e), "iron")


## The still: a copper pot on a stone hearth, its swan neck, the worm in a tub of cold water, and what comes out at the end.
static func _still(s, r: RandomNumberGenerator, _look, _p) -> void:
	for i in 9: var a := TAU * i / 9.0; if i != 2: s.another(); s.box(Vector3(0.42, 0.44, 0.30), Vector3(cos(a) * 0.62, 0.20, sin(a) * 0.62), "stone", Basis(Vector3.UP, PI * 0.5 - a))
	s.egg(Vector3(0, 0.12, 0.1), Vector3(0.34, 0.10, 0.34), "glow")
	s.turned(PackedVector2Array([Vector2(0.30, 0.0), Vector2(0.62, 0.10), Vector2(0.74, 0.36), Vector2(0.70, 0.66), Vector2(0.44, 0.92), Vector2(0.26, 1.02), Vector2(0.24, 1.16), Vector2(0.36, 1.30), Vector2(0.38, 1.46), Vector2(0.24, 1.64), Vector2(0.09, 1.74), Vector2(0.0, 1.75)]), Vector3(0, 0.42, 0), "copper", 22)
	for y in [0.98, 1.44]: s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.735 if y < 1.0 else 0.29, 0.0), Vector2(0.735 if y < 1.0 else 0.29, 0.05), Vector2(0.0, 0.05)]), Vector3(0, y, 0), "bronze", 22)
	var neck := PackedVector3Array(); for i in 11: var t := i / 10.0; neck.append(Vector3(1.55 * t, 2.10 + 0.42 * sin(t * PI * 0.82) - 0.55 * t * t, 0))
	neck.append(Vector3(1.62, 1.45, 0)); neck.append(Vector3(1.62, 1.10, 0)); s.tube(neck, 0.075, "copper", 10)
	s.turned(PackedVector2Array([Vector2(0.0, 0.05), Vector2(0.48, 0.0), Vector2(0.56, 0.5), Vector2(0.54, 1.18), Vector2(0.48, 1.18), Vector2(0.48, 1.06), Vector2(0.0, 1.06)]), Vector3(1.62, 0, 0), "wood", 16)
	for y in [0.18, 0.62, 1.02]: s.turned(PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.578, 0.0), Vector2(0.578, 0.06), Vector2(0.50, 0.06)]), Vector3(1.62, y, 0), "iron", 16)
	s.tube(PackedVector3Array([Vector3(2.12, 0.42, 0), Vector3(2.34, 0.40, 0), Vector3(2.40, 0.30, 0)]), 0.04, "copper", 8); s.turned(PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.17, 0.0), Vector2(0.21, 0.24), Vector2(0.18, 0.24), Vector2(0.16, 0.16), Vector2(0.0, 0.16)]), Vector3(2.42, 0, 0), "wood", 12); s.egg(Vector3(2.42, 0.165, 0), Vector3(0.16, 0.012, 0.16), "honey")
	for q in [Vector3(-1.2, 0, 0.5), Vector3(-1.25, 0, -0.35), Vector3(1.4, 0, 1.15)]: s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.21, 0.14), Vector2(0.20, 0.30), Vector2(0.09, 0.42), Vector2(0.08, 0.50), Vector2(0.10, 0.53), Vector2(0.0, 0.53)]), q, "jar", 14)
	for i in 5: s.another(); s.beam(Vector3(-0.2 + i * 0.11, 0.07 + 0.09 * (i % 2), 0.85), Vector3(-0.1 + i * 0.10 + r.randf_range(-0.05, 0.05), 0.07 + 0.09 * (i % 2), 1.55), 0.10, 0.10, "bark")
	s.solid(Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0)); s.solid(Vector3(1.1, 1.2, 1.1), Vector3(1.62, 0.6, 0)); s.lamp(Vector3(0, 0.5, 0.75)); s.socket("smoke", Vector3(0, 0.6, -0.7))
