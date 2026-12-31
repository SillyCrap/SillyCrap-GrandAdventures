extends "res://scripts/world/wonder_room.gd"
## Behind the red door: the dining hall (docs/wonderland.md). It's the rabbit's: whoever it was that walked on their hands and never got here in time (docs/refs/wonderland-characters/rabbit.jpg).
## The passage gets bigger all the way along it, or you get smaller. You come out on the table. It's laid for giants, everything about it is hands, and the two big ones at the far end aren't there to help you to cake.
##
## The hard work: keep an eye on them. They only come when nobody's looking, and they'll flick you off the table. Over the gap, past the bowl, up to the silver lid.

const WALL := preload("res://shaders/wonder_wall.gdshader")
const SILVER := preload("res://shaders/wonder_silver.gdshader")
const JELLY := preload("res://shaders/wonder_jelly.gdshader")
const X := -9.0                                                        # (the door's, and the middle of the table)
const TOP := 39.0; const FLOOR := 29.8; const CEILING := 62.0
const FROM := 28.2; const TO := 45.0                                   # the passage
const NEAR := 44.6; const END := 80.0; const LEFT := -28.0; const RIGHT := 10.0
const HALF := 8.0                                                      # half the table's width
const GAP := Vector2(58.6, 62.6)                                       # where it's broken through
const PLATE := Vector3(X, TOP + 0.45, 73.4)                            # the one with the lid on it
const REDS := {"banner": Color("5a1822"), "cream": Color("bfb49a"), "gold": Color("a07a30"), "dark": Color("120c0b"), "wood": Color("7c5334"), "trim": Color("533226"), "sign": Color("cbbfa6"), "label": Color("dccda6"), "cloth": Color("a3977c"), "floor": Color("6b4830"), "wall": Color("5a4234"), "rope": Color("8a6d42"), "earth": Color("4a3a28")}

var paint: ShaderMaterial; var silver: ShaderMaterial
var arms: Arms; var hands: Hands; var punch: Punch; var clock: Clock; var lid: Lid; var host: Host


func _make() -> void:
	name = "RedHall"; door = "red"; box = AABB(Vector3(LEFT - 1.0, FLOOR - 2.0, FROM + 0.6), Vector3(RIGHT - LEFT + 2.0, CEILING - FLOOR + 3.0, END - FROM)); spot = PLATE; _r.seed = 31
	air = {"mist": Color(0.072, 0.048, 0.062), "gloom": 0.62, "light": Color(0.62, 0.62, 0.80), "near": 9.0, "far": 74.0, "curve": 0.85}
	paint = ShaderMaterial.new(); paint.shader = WALL; paint.set_shader_parameter("dust", dust()); silver = ShaderMaterial.new(); silver.shader = SILVER; silver.set_shader_parameter("dust", dust())
	_passage(); _hall(); _table(); _laid()
	_portraits(); arms = Arms.new(); add_child(arms); arms.setup(self); clock = Clock.new(); add_child(clock); clock.setup(self); punch = Punch.new(); add_child(punch); punch.setup(self); lid = Lid.new(); add_child(lid); lid.setup(self); hands = Hands.new(); add_child(hands); hands.setup(self); host = Host.new(); add_child(host); host.setup(self); _candles()


## How wide it is to either side, and how high, that far along the passage (0..1): it grows by the same share with every step, which is what tells your eye that it doesn't.
static func grows(t: float) -> Vector2: return Vector2(1.55 * pow(7.6 / 1.55, t), 4.6 * pow(17.0 / 4.6, t))
static func along(t: float) -> float: return lerpf(FROM, TO, (pow(3.4, t) - 1.0) / 2.4)
## It isn't quite straight either. Further up it leans.
static func leans(t: float, up: float) -> float: return 0.11 * sin(t * 4.2 + 0.4) * up

func _passage() -> void:
	var n := 24
	for side: float in [-1.0, 1.0]:                                    # the walls, papered
		var rows := []; var uvs := []; var dirt := []
		for k in 9:
			var up := k / 8.0; var row := PackedVector3Array(); var uv := PackedVector2Array(); var d := []
			for i in n + 1: var t := float(i if side < 0.0 else n - i) / n; var g := grows(t); row.append(Vector3(X + side * g.x + leans(t, g.y * up), TOP + g.y * up, along(t))); uv.append(Vector2(t * 9.0 * -side, up * 2.55)); d.append(clampf(0.55 - 0.3 * up + 0.35 * absf(up - 0.5) + 0.2 * sin(t * 9.0 + side), 0.0, 1.0))
			rows.append(row); uvs.append(uv); dirt.append(d)
		skin("Paper", rows, uvs, paint, dirt)
	var body_ := body
	for part in ["floor", "roof"]:
		var f := PackedVector3Array()
		for i in 12:
			var a := i / 12.0; var b := (i + 1) / 12.0; var up := 0.0 if part == "floor" else 1.0; var ga := grows(a); var gb := grows(b); var q := [Vector3(X - ga.x + leans(a, ga.y * up), TOP + ga.y * up, along(a)), Vector3(X + ga.x + leans(a, ga.y * up), TOP + ga.y * up, along(a)), Vector3(X + gb.x + leans(b, gb.y * up), TOP + gb.y * up, along(b)), Vector3(X - gb.x + leans(b, gb.y * up), TOP + gb.y * up, along(b))]
			for k in [0, 1, 2, 0, 2, 3]: f.append(q[k])
		var c := CollisionShape3D.new(); var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(f); c.shape = s; body_.add_child(c, true)
	THINGS.own(self, "red passage", _panelling, Vector3.ZERO, 0.0, 120.0, REDS, "Panelling")


## Skirting, panels, rails, boards, beams and a carpet, each bigger than the last.
static func _panelling(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var many := 11
	for j in many:
		var a := float(j) / many; var b := float(j + 1) / many; var ga := grows(a); var gb := grows(b); var g := (ga + gb) * 0.5; var z0 := along(a); var z1 := along(b); var m := (a + b) * 0.5; var size := g.x / 1.55
		for side: float in [-1.0, 1.0]:
			var w := func(t: float, gg: Vector2, up: float, out: float) -> Vector3: return Vector3(X + side * (gg.x - out * size) + leans(t, gg.y * up), TOP + gg.y * up, along(t))
			for q in [[0.030, 0.10, 0.075, "trim"], [0.262, 0.045, 0.10, "trim"], [0.285, 0.030, 0.06, "gold"], [0.965, 0.06, 0.12, "trim"], [0.925, 0.025, 0.06, "gold"]]: s.beam(w.call(a, ga, q[0], q[2] * 0.4), w.call(b, gb, q[0], q[2] * 0.4), q[1] * g.y * 0.55, q[2] * size, q[3])
			s.beam(w.call(a, ga, 0.0, 0.04), w.call(a, ga, 0.95, 0.04), 0.16 * ga.x / 1.55, 0.11 * ga.x / 1.55, "trim")
			var c: Vector3 = (w.call(a, ga, 0.145, 0.02) + w.call(b, gb, 0.145, 0.02)) * 0.5; var way := Vector3(side * (gb.x - ga.x), 0, z1 - z0); var turn := Basis(way.normalized(), Vector3.UP, way.normalized().cross(Vector3.UP)); var long := way.length()
			s.box(Vector3(long, g.y * 0.235, 0.05 * size), c, "wood", turn); s.box(Vector3(long * 0.66, g.y * 0.155, 0.10 * size), c, "wood", turn); s.box(Vector3(long * 0.54, g.y * 0.120, 0.13 * size), c, "trim", turn)
		for k in 5:                                                    # boards
			var u0 := k / 5.0 * 2.0 - 1.0; var u1 := (k + 1) / 5.0 * 2.0 - 1.0; var y := TOP + r.randf_range(-0.006, 0.010) * size; var e := 0.012 * size; s.quad(Vector3(X + u0 * ga.x + e, y, z0), Vector3(X + u0 * gb.x + e, y, z1 - e), Vector3(X + u1 * gb.x - e, y, z1 - e), Vector3(X + u1 * ga.x - e, y, z0), "floor")
		s.quad(Vector3(X - ga.x, TOP - 0.03, z0), Vector3(X - gb.x, TOP - 0.03, z1), Vector3(X + gb.x, TOP - 0.03, z1), Vector3(X + ga.x, TOP - 0.03, z0), "dark")
		var la := leans(a, ga.y); var lb := leans(b, gb.y); s.quad(Vector3(X + ga.x + la, TOP + ga.y, z0), Vector3(X + gb.x + lb, TOP + gb.y, z1), Vector3(X - gb.x + lb, TOP + gb.y, z1), Vector3(X - ga.x + la, TOP + ga.y, z0), "wall"); s.beam(Vector3(X - ga.x + la, TOP + ga.y - 0.10 * size, z0), Vector3(X + ga.x + la, TOP + ga.y - 0.10 * size, z0), 0.20 * size, 0.20 * size, "trim")
	var rows := []; var edge := [[], []]                               # the carpet: it's got ruckles in it
	for i in 41:
		var t := i / 40.0; var g := grows(t); var row := PackedVector3Array(); var y := TOP + 0.014 * g.x + 0.020 * g.x * maxf(sin(t * 60.0) * sin(t * 11.0 + 1.0), 0.0); for k in 7: var u := k / 6.0 * 2.0 - 1.0; row.append(Vector3(X + u * g.x * 0.56 + 0.03 * g.x * sin(t * 23.0), y - 0.012 * g.x * pow(absf(u), 6.0), along(t)))
		rows.append(row); for e in 2: edge[e].append([row[e * 6] * 0.90 + row[3] * 0.10 + Vector3(0, 0.006 * g.x, 0), row[e * 6] * 0.80 + row[3] * 0.20 + Vector3(0, 0.006 * g.x, 0)])
	s.sheet(rows, "banner", true)
	for e in 2: var band := []; for q in edge[e]: band.append(PackedVector3Array(q if e == 1 else q))
	for e in 2: s.sheet(edge[e].map(func(q): return PackedVector3Array([q[1], q[0]] if e == 1 else [q[0], q[1]])), "gold", true)


func _hall() -> void:
	var u := 3.3; var v := 4.3                                          # (how big the pattern is in here)
	var w := func(a: Vector3, b: Vector3, foot: float, top: float, off: float) -> void:
		var nx := maxi(int(a.distance_to(b) / 2.6), 2); var rows := []; var uvs := []; var dirt := []
		for k in 9:
			var up := lerpf(foot, top, k / 8.0); var row := PackedVector3Array(); var uv := PackedVector2Array(); var d := []; var out := (b - a).normalized().cross(Vector3.UP)
			for i in nx + 1: var at := a.lerp(b, float(i) / nx); row.append(at + Vector3.UP * up + out * (0.22 * sin(at.x * 0.31 + up * 0.17) + 0.16 * sin(at.z * 0.43 - up * 0.21)) * (0.0 if i == 0 or i == nx else 1.0)); uv.append(Vector2((off + a.distance_to(at)) / u, up / v)); d.append(clampf(0.35 + 0.45 * smoothstep(46.0, 32.0, up) + 0.45 * smoothstep(54.0, 62.0, up) + 0.18 * sin(at.x * 0.5 + at.z * 0.7), 0.0, 1.0))
			rows.append(row); uvs.append(uv); dirt.append(d)
		skin("Wall", rows, uvs, paint, dirt)
	var g := grows(1.0); var low := FLOOR + 6.2
	w.call(Vector3(LEFT, 0, NEAR), Vector3(LEFT, 0, END), low, CEILING, 0.0); w.call(Vector3(LEFT, 0, END), Vector3(RIGHT, 0, END), low, CEILING, 40.0); w.call(Vector3(RIGHT, 0, END), Vector3(RIGHT, 0, NEAR), low, CEILING, 80.0)
	w.call(Vector3(X - g.x, 0, NEAR), Vector3(LEFT, 0, NEAR), low, CEILING, 5.0); w.call(Vector3(RIGHT, 0, NEAR), Vector3(X + g.x, 0, NEAR), low, CEILING, 25.0); w.call(Vector3(X + g.x, 0, NEAR), Vector3(X - g.x, 0, NEAR), TOP + g.y, CEILING, 60.0)
	THINGS.own(self, "red hall", _wood, Vector3.ZERO, 0.0, 160.0, REDS, "Woodwork"); solid(Vector3(RIGHT - LEFT, 1.0, END - NEAR), Vector3((LEFT + RIGHT) * 0.5, FLOOR - 0.5, (NEAR + END) * 0.5)); solid(Vector3(RIGHT - LEFT, 1.0, END - NEAR), Vector3((LEFT + RIGHT) * 0.5, CEILING + 0.5, (NEAR + END) * 0.5))
	for q in [[LEFT - 0.4, 0.0], [RIGHT + 0.4, 0.0]]: solid(Vector3(1.0, 8.0, END - NEAR), Vector3(q[0], FLOOR + 3.5, (NEAR + END) * 0.5))
	for q in [NEAR - 0.4, END + 0.4]: solid(Vector3(RIGHT - LEFT, 8.0, 1.0), Vector3((LEFT + RIGHT) * 0.5, FLOOR + 3.5, q))
	# paper that's had enough of the wall
	for q in [[Vector3(LEFT + 0.35, 58.5, 53.0), 0.0, 2.4, 6.5], [Vector3(LEFT + 0.35, 55.0, 70.5), 0.0, 1.8, 4.6], [Vector3(RIGHT - 0.35, 57.0, 63.0), PI, 2.6, 7.4], [Vector3(RIGHT - 0.35, 52.0, 50.5), PI, 1.5, 3.4], [Vector3(-20.0, 59.0, END - 0.35), PI / 2, 2.2, 6.0]]: _peeling(q[0], q[1], q[2], q[3])
	# something to fall on: it's been under there since last time
	var j := LIFE.Bouncy.new(); j.name = "Jelly"; add_child(j); j.position = Vector3(X, FLOOR, (GAP.x + GAP.y) * 0.5); _wobbly(j, Vector4(0.24, 0.012, 0.030, 1), Vector4(0.86, 0.10, 0.12, 1)); j.wide = 2.0; j.high = 2.6; var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = 3.1; c.shape.height = 2.7; c.position.y = 1.35; j.add_child(c); j.sends = 19.5
	for q in [Vector3(-22.0, FLOOR, 57.4), Vector3(4.5, FLOOR, 63.4)]: var k := LIFE.Bouncy.new(); k.name = "Jelly"; add_child(k); k.position = q; _wobbly(k, Vector4(0.05, 0.14, 0.03, 1), Vector4(0.42, 0.72, 0.12, 1)); k.wide = 2.0; k.high = 2.6; var c2 := CollisionShape3D.new(); c2.shape = c.shape; c2.position.y = 1.35; k.add_child(c2); k.sends = 19.5


## A jelly on its plate; what it's made of's a shader.
func _wobbly(on: Node3D, deep: Vector4, thin: Vector4) -> void:
	var look := Node3D.new(); look.name = "Look"; on.add_child(look); THINGS.own(look, "red jelly plate", func(s, _r, _l, _p): THINGS._deep(s); _plate(s, Vector3(0, 0.02, 0), 4.0), Vector3.ZERO, 0.0, 90.0, REDS.merged({"blue_paint": Color("34486a")}), "Plate")
	var m := THINGS.own(look, "red jelly", _jelly, Vector3.ZERO, 0.0, 90.0, {}, "Jelly"); var skin_ := ShaderMaterial.new(); skin_.shader = JELLY; skin_.set_shader_parameter("dust", dust()); skin_.set_shader_parameter("deep", deep); skin_.set_shader_parameter("thin", thin); m.get_node("Near").material_override = skin_; m.get_node("Far").material_override = skin_
static func _jelly(s, _r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var rows := []; var n := 60
	for q in [[2.95, 0.10], [3.08, 0.30], [3.05, 0.75], [2.80, 1.25], [2.45, 1.32], [2.35, 1.85], [2.05, 2.25], [1.60, 2.32], [1.40, 2.62], [0.95, 2.78], [0.50, 2.66], [0.02, 2.60]]:
		var row := PackedVector3Array(); for k in n + 1: var a := TAU * k / n; var f: float = q[0] * (1.0 + 0.075 * absf(cos(a * 5.0)) * smoothstep(0.0, 1.0, q[0])); row.append(Vector3(sin(a) * f, q[1], cos(a) * f))
		rows.append(row)
	s.sheet(rows, "syrup", false)


## A strip of it that's come away at the top and hangs over: the front, and the plain back.
func _peeling(at: Vector3, turn: float, wide: float, long: float) -> void:
	var front := []; var back := []; var uvs := []; var dirt := []; var b := Basis(Vector3.UP, turn)
	for k in 13:
		var t := k / 12.0; var row := PackedVector3Array(); var uv := PackedVector2Array(); var d := []; var curl := maxf(t - 0.35, 0.0) / 0.65; var a := curl * curl * 3.6; var y := -long * (1.0 - t) if t < 0.35 else -long * 0.65 + long * 0.32 * sin(minf(a, 2.6)) * 0.62; var out := 0.0 if t < 0.35 else long * 0.24 * (1.0 - cos(a)) * 0.8
		for i in 5: var x := (i / 4.0 - 0.5) * wide * (1.0 - 0.10 * curl) + 0.10 * sin(t * 7.0 + i); row.append(at + b * Vector3(out + 0.02 + 0.05 * sin(i * 1.7 + t * 3.0) * curl, y, -x)); uv.append(Vector2(x / 3.3, (at.y - long * (1.0 - t)) / 4.3)); d.append(0.7)
		front.append(row); uvs.append(uv); dirt.append(d)
	skin("Peeling", front, uvs, paint, dirt, false); var m := StandardMaterial3D.new(); m.albedo_color = Color("6b5b45"); m.roughness = 0.95; m.cull_mode = BaseMaterial3D.CULL_FRONT; skin("PeelingBack", front, uvs, m, dirt, false)


## Panels as high as a house, skirting you could sit on, boards like streets, and beams you can hardly see.
static func _wood(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var low := 6.4
	for q in [[Vector3(LEFT, 0, NEAR), Vector3(LEFT, 0, END)], [Vector3(LEFT, 0, END), Vector3(RIGHT, 0, END)], [Vector3(RIGHT, 0, END), Vector3(RIGHT, 0, NEAR)], [Vector3(RIGHT, 0, NEAR), Vector3(LEFT, 0, NEAR)]]:
		var a: Vector3 = q[0]; var b: Vector3 = q[1]; var way := (b - a).normalized(); var out := way.cross(Vector3.UP) * -1.0; out = way.cross(Vector3.UP); var turn := Basis(way, Vector3.UP, out); var long := a.distance_to(b); var n := int(long / 4.4)
		for k in n:
			var m := a + way * long * (k + 0.5) / n + Vector3.UP * (FLOOR + low * 0.5); var w := long / n; s.box(Vector3(w, low, 0.30), m, "wood", turn); s.box(Vector3(w * 0.74, low * 0.62, 0.46), m, "wood", turn); s.box(Vector3(w * 0.62, low * 0.52, 0.56), m, "trim", turn)
		for e in [[0.5, 1.0, 0.75], [low + 0.05, 0.40, 0.95], [low + 0.42, 0.20, 0.60]]: s.box(Vector3(long, e[1], e[2]), a + way * long * 0.5 + Vector3.UP * (FLOOR + e[0]), "trim", turn)
		s.box(Vector3(long, 1.3, 1.3), a + way * long * 0.5 + Vector3.UP * (CEILING - 0.6), "trim", turn); s.box(Vector3(long, 0.4, 1.8), a + way * long * 0.5 + Vector3.UP * (CEILING - 1.5), "gold", turn)
	for k in 13: var x := LEFT + (RIGHT - LEFT) * (k + 0.5) / 13.0; s.box(Vector3((RIGHT - LEFT) / 13.0 - 0.06, 0.4, END - NEAR), Vector3(x, FLOOR - 0.2 + r.randf_range(-0.03, 0.03), (NEAR + END) * 0.5), "floor")
	for k in 6: s.box(Vector3(RIGHT - LEFT, 1.7, 1.2), Vector3((LEFT + RIGHT) * 0.5, CEILING - 0.9, lerpf(NEAR + 3.0, END - 3.0, k / 5.0)), "trim")
	s.box(Vector3(RIGHT - LEFT, 0.3, END - NEAR), Vector3((LEFT + RIGHT) * 0.5, CEILING + 0.1, (NEAR + END) * 0.5), "wall")
	# the frame round where you came in
	var g := grows(1.0); for side: float in [-1.0, 1.0]: s.box(Vector3(1.0, g.y + 0.6, 1.1), Vector3(X + side * (g.x + 0.45) + leans(1.0, g.y) * 0.5, TOP + g.y * 0.5, NEAR + 0.1), "trim", Basis(Vector3.BACK, -leans(1.0, g.y) / g.y))
	s.box(Vector3(g.x * 2.0 + 3.0, 1.2, 1.4), Vector3(X + leans(1.0, g.y), TOP + g.y + 0.4, NEAR + 0.1), "trim"); s.box(Vector3(g.x * 2.0 + 3.8, 0.4, 1.8), Vector3(X + leans(1.0, g.y), TOP + g.y + 1.15, NEAR + 0.1), "gold")


func _table() -> void:
	THINGS.own(self, "red table", _boards, Vector3.ZERO, 0.0, 140.0, REDS, "Table")
	for q in [[TO - 0.6, GAP.x], [GAP.y, 76.0]]: solid(Vector3(HALF * 2.0, 0.9, q[1] - q[0]), Vector3(X, TOP - 0.45, (q[0] + q[1]) * 0.5))
	for q in [[47.8, 0.0], [53.4, 0.06], [67.2, -0.05], [73.0, 0.0]]:
		for side: float in [-1.0, 1.0]: var c := THINGS.own(self, "red chair", THINGS.chair, Vector3(X + side * (HALF + 1.9 + 9.0 * absf(q[1]) * float(side > 0)), FLOOR, q[0]), -side * PI / 2 + q[1] * 3.0, 150.0, REDS.merged({"banner": Color("4a1420")}, true), "Chair"); c.scale = Vector3.ONE * 6.0
	# a knife across the gap, for whoever's got the nerve
	var k := THINGS.own(self, "red knife", _knife, Vector3(X - 4.6, TOP + 0.02, GAP.x + 3.7), 0.10, 90.0, REDS, "Bridge"); k.get_node("Near").material_override = silver; k.get_node("Far").material_override = silver
	var lies := Transform3D(Basis(Vector3.UP, 0.10), Vector3(X - 4.6, TOP, GAP.x + 3.7))
	solid(Vector3(1.25, 0.12, 6.0), lies * Vector3(0, 0.06, -1.6), lies.basis); solid(Vector3(0.62, 0.42, 3.0), lies * Vector3(0, 0.22, 3.2), lies.basis); solid(Vector3(1.25, 0.10, 0.6), lies * Vector3(0, 0.015, -4.75), lies.basis * Basis(Vector3.RIGHT, -0.2))


static func _boards(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var n := 7
	for k in n:
		var x := X - HALF + HALF * 2.0 * (k + 0.5) / n; var w := HALF * 2.0 / n - 0.05
		for q in [[TO - 0.7, GAP.x, 1.0], [76.0, GAP.y, -1.0]]:
			var out: float = q[2] * r.randf_range(-0.15, 1.05); var z0: float = minf(q[0], q[1] + out); var z1: float = maxf(q[0], q[1] + out); s.box(Vector3(w, 0.70, z1 - z0), Vector3(x, TOP - 0.36 + r.randf_range(-0.012, 0.0), (z0 + z1) * 0.5), "wood")
			for j in 5: var e := x + w * (j / 4.0 - 0.5) * 0.86; var l := r.randf_range(0.35, 1.5); s.tri(Vector3(e - 0.20, TOP - 0.03, q[1] + out), Vector3(e + 0.20, TOP - 0.03, q[1] + out), Vector3(e + r.randf_range(-0.1, 0.1), TOP - 0.25, q[1] + out + q[2] * l), "straw"); s.tri(Vector3(e + 0.20, TOP - 0.03, q[1] + out), Vector3(e - 0.20, TOP - 0.03, q[1] + out), Vector3(e, TOP - 0.55, q[1] + out + q[2] * l), "wood")      # (splinters)
	for side: float in [-1.0, 1.0]:
		for q in [[TO - 0.7, GAP.x - 0.4], [GAP.y + 0.4, 76.0]]: s.box(Vector3(0.55, 1.5, q[1] - q[0]), Vector3(X + side * (HALF - 0.6), TOP - 1.4, (q[0] + q[1]) * 0.5), "trim")
		for z in [47.0, 57.0, 64.2, 74.6]:                             # legs, and they've got hands for feet
			s.turned(PackedVector2Array([Vector2(0.42, 0.9), Vector2(0.52, 1.3), Vector2(0.36, 1.8), Vector2(0.44, 3.0), Vector2(0.78, 4.4), Vector2(0.62, 5.6), Vector2(0.40, 6.0), Vector2(0.72, 6.4), Vector2(0.72, 8.3)]), Vector3(X + side * (HALF - 1.0), FLOOR, z), "trim", 14)
			THINGS.hand(s, Transform3D(Basis(Vector3.UP, side * PI / 2) * Basis(Vector3.RIGHT, 1.45).scaled(Vector3.ONE * 2.0), Vector3(X + side * (HALF - 1.5), FLOOR + 0.55, z)), "claw", side, false, "trim")
	# what's left of the cloth, hanging off the sides
	for q in [[TO - 0.4, GAP.x - 0.9, 0.0], [GAP.y + 0.8, 75.6, 3.0]]:
		for side: float in [-1.0, 1.0]:
			var rows := []; var cols := 30
			for j in 7:
				var row := PackedVector3Array(); var t := j / 6.0
				for i in cols + 1: var z: float = lerpf(q[0], q[1], float(i) / cols); var rip := 1.0 - 0.45 * maxf(sin(z * 1.9 + q[2]) * sin(z * 0.7 + side), 0.0) - (0.35 if i % 7 == 3 else 0.0); var down := t * 3.6 * rip; row.append(Vector3(X + side * (HALF + 0.05 + (0.16 + 0.22 * sin(z * 2.6 + q[2] + side)) * smoothstep(0.0, 0.35, t)), TOP + 0.06 - down, z) if j > 0 else Vector3(X + side * (HALF - 3.4), TOP + 0.045, z))
				rows.append(row)
			rows.insert(1, PackedVector3Array(Array(rows[0]).map(func(v): return Vector3(X + side * (HALF - 0.02), TOP + 0.055, v.z)))); s.sheet(rows, "cloth", side < 0.0); s.sheet(rows, "cloth", side > 0.0)


static func _knife(s, _r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var rows := []
	for i in 21: var t := i / 20.0; var z := lerpf(-4.7, 1.6, t); var w := 0.66 * minf(1.0, 0.12 + 1.6 * sqrt(t)); rows.append(PackedVector3Array([Vector3(-0.62, 0.03, z), Vector3(-0.58, 0.10, z), Vector3(-0.30, 0.13, z), Vector3(-0.58 + w * 1.6, 0.09, z), Vector3(-0.62 + w * 1.92, 0.035, z)]))
	s.sheet(rows, "gold", true); s.sheet(rows, "gold", false)
	s.egg(Vector3(0, 0.10, 1.66), Vector3(0.52, 0.13, 0.20), "gold", Basis.IDENTITY, 16, 8); s.tube(THINGS.bent([Vector3(0, 0.10, 1.66), Vector3(0, 0.13, 2.1), Vector3(0, 0.16, 2.9), Vector3(0, 0.16, 3.9), Vector3(0, 0.13, 4.6), Vector3(0, 0.12, 4.75)], 14), PackedFloat32Array([0.16, 0.17, 0.18, 0.20, 0.23, 0.26, 0.28, 0.30, 0.31, 0.32, 0.32, 0.31, 0.28, 0.20, 0.03]), "gold", 14); for z: float in [1.98, 4.25]: s.egg(Vector3(0, 0.13, z), Vector3(0.25, 0.22, 0.06) if z < 3.0 else Vector3(0.37, 0.35, 0.07), "gold", Basis.IDENTITY, 16, 6)


# ------------------------------------------------------------------------------------------------------------- what it's laid with

func _laid() -> void:
	THINGS.own(self, "red china", _china, Vector3(X, TOP, 0), 0.0, 120.0, REDS.merged({"cream": Color("c9bfa6"), "blue_paint": Color("34486a"), "wine": Color("4a0f18"), "syrup": Color("6a1420")}, true), "China")
	var f := THINGS.own(self, "red forks", _forks, Vector3(X, TOP, 0), 0.0, 120.0, REDS, "Silver"); f.get_node("Near").material_override = silver; f.get_node("Far").material_override = silver
	THINGS.own(self, "red cake", _cake, Vector3(X + 4.4, TOP, 55.0), 0.0, 120.0, REDS.merged({"cream": Color("d2c6b4"), "honey": Color("7a1a20"), "bread": Color("6a4526"), "petal": Color("b58a78"), "sign": Color("e2d6c2"), "label": Color("b08468")}, true), "Cake")
	var t := THINGS.own(self, "tag", THINGS.tag, Vector3(X + 1.9, TOP + 1.05, 52.6), 0.35, 80.0, {"label": Color("b59668")}, "LadyFingers"); t.scale = Vector3.ONE * 2.1; t.rotation = Vector3(-0.35, PI + 0.3, 0.1); THINGS.says(t, "LADY FINGERS", Vector3(0.02, 0, 0.035), 0.0032)


static func _plate(s, at: Vector3, big: float, finish := "sign") -> void:
	s.at = Transform3D(Basis.IDENTITY.scaled(Vector3(big, big * 0.8, big)), at); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.55, 0.0), Vector2(0.62, 0.03), Vector2(0.98, 0.13), Vector2(1.0, 0.155), Vector2(0.97, 0.160), Vector2(0.64, 0.075), Vector2(0.58, 0.050), Vector2(0.0, 0.045)]), Vector3.ZERO, finish, 34)
	for q in [[0.90, 0.0], [0.70, 0.0]]: s.turned(PackedVector2Array([Vector2(q[0] - 0.012, lerpf(0.090, 0.160, (q[0] - 0.64) / 0.33) - 0.010), Vector2(q[0], lerpf(0.090, 0.160, (q[0] - 0.64) / 0.33) + 0.006), Vector2(q[0] + 0.012, lerpf(0.090, 0.160, (q[0] - 0.64) / 0.33) - 0.004)]), Vector3.ZERO, "blue_paint", 34)
	s.at = Transform3D.IDENTITY


static func _china(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s)
	for q in [[-5.4, 48.8, 1.75], [5.5, 48.4, 1.7], [-5.6, 54.6, 1.75], [-5.5, 66.8, 1.7], [5.6, 66.4, 1.75], [5.2, 72.6, 1.6]]: _plate(s, Vector3(q[0], 0.03, q[1]), q[2]); s.solid(Vector3(q[2] * 1.7, 0.10, q[2] * 1.7), Vector3(q[0], 0.06, q[1]))
	_plate(s, Vector3(0, 0.03, 73.4), 3.7); s.solid(Vector3(6.4, 0.30, 6.4), Vector3(0, 0.18, 73.4))
	THINGS.cup(s, Vector3(-1.9, 0.03, 47.2), 8.5, "sign", "wine"); s.solid(Vector3(2.2, 0.30, 2.2), Vector3(-1.9, 0.18, 47.2)); s.solid(Vector3(1.4, 1.35, 1.4), Vector3(-1.9, 0.70, 47.2));
	s.at = Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 1.35), Vector3(-2.6, 0.95, 57.0)); s.at.basis = s.at.basis.scaled(Vector3.ONE * 0.62); THINGS.cup(s, Vector3.ZERO, 1.0, "sign", "wine"); s.at = Transform3D.IDENTITY
	# a glass over on its side, and what was in it
	var over := Transform3D((Basis(Vector3.UP, -0.22) * Basis(Vector3.BACK, -PI / 2 - 0.02)).scaled(Vector3.ONE * 0.8), Vector3(3.1, 0.95, 64.3)); s.at = over; s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.15, 0.0), Vector2(1.15, 0.05), Vector2(0.14, 0.16), Vector2(0.11, 1.7), Vector2(0.45, 2.1), Vector2(1.02, 2.8), Vector2(1.10, 3.6), Vector2(0.96, 4.5), Vector2(0.93, 4.5), Vector2(1.05, 3.6), Vector2(0.96, 2.85), Vector2(0.0, 2.2)]), Vector3.ZERO, "glassware", 26); s.at = Transform3D.IDENTITY
	var pool := PackedVector2Array(); for k in 28: var a := TAU * k / 28.0; var d := 1.35 + 0.35 * sin(a * 3.0 + 0.6) + 0.18 * sin(a * 7.0); pool.append(Vector2(cos(a) * d * 0.95, sin(a) * d * 0.8))
	s.at = Transform3D(Basis.IDENTITY, Vector3(6.4, 0.06, 65.2)); s.slab(pool, 0.0, 0.028, "syrup"); s.at = Transform3D.IDENTITY
	# bread, with a bite out of it as wide as a door; crumbs you could trip on
	for q in [[6.0, 51.8, 0.5], [-6.3, 70.2, 2.4]]:
		s.at = Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0.0, q[1])); var rows := []
		for i in 9:
			var x := (i / 8.0 - 0.5) * 3.0; var row := PackedVector3Array(); var big := sqrt(maxf(1.0 - pow(absf(x) / 1.62, 3.0), 0.02)); for k in 13: var a := PI * k / 12.0; row.append(Vector3(x, sin(a) * 1.02 * big + 0.02, cos(a) * 0.95 * big))
			rows.append(row)
		s.sheet(rows, "wood", false); for k in 3: s.box(Vector3(0.10, 0.06, 1.2), Vector3(-0.8 + 0.8 * k, 1.0, 0.0), "straw", Basis(Vector3.UP, 0.5)); s.solid(Vector3(2.9, 0.9, 1.7), Vector3(0, 0.45, 0)); s.at = Transform3D.IDENTITY
	for k in 40: var a := r.randf_range(46.5, 57.4) if k % 2 else r.randf_range(63.6, 71.0); var e := r.randf_range(0.03, 0.11); s.egg(Vector3(r.randf_range(-7.4, 7.4), e * 0.6, a), Vector3(e, e * 0.75, e * 0.9), "straw", Basis(Vector3.UP, r.randf() * 3.0), 6, 4)
	# napkins, folded into hands; name cards, for people with no names
	for q in [[-7.0, 51.4, 0.4], [7.1, 69.4, -0.7]]: THINGS.hand(s, Transform3D(Basis(Vector3.UP, q[2] + PI).scaled(Vector3.ONE * 1.9), Vector3(q[0], 0.14, q[1])), "flat", 1.0, false, "cloth")
	for q in [[-3.1, 49.9, 0.2], [3.2, 49.6, -0.2], [-3.2, 67.8, 0.1], [3.4, 71.0, -0.4]]: s.at = Transform3D(Basis(Vector3.UP, q[2] + PI), Vector3(q[0], 0, q[1])); for e: float in [-1.0, 1.0]: s.box(Vector3(0.95, 0.62, 0.02), Vector3(0, 0.29, e * 0.13), "label", Basis(Vector3.RIGHT, e * -0.42))
	s.at = Transform3D.IDENTITY


static func _forks(s, _r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s)
	var fork := func(at: Transform3D, big: float) -> void:             # (the handle's end at 0, up +y)
		s.at = Transform3D(at.basis.scaled(Vector3.ONE * big), at.origin); s.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.35, 0.01), Vector3(0, 1.0, 0), Vector3(0, 1.75, 0.02), Vector3(0, 2.15, 0.06)]), PackedFloat32Array([0.13, 0.12, 0.060, 0.050, 0.075]), "gold", 10)
		var rows := []; for q in [[0.05, 2.12, 0.06], [0.20, 2.30, 0.10], [0.25, 2.48, 0.11], [0.25, 2.60, 0.09]]: rows.append(PackedVector3Array([Vector3(-q[0], q[1], q[2]), Vector3(0, q[1], q[2] + 0.03), Vector3(q[0], q[1], q[2])]))
		s.sheet(rows, "gold", false); s.sheet(rows, "gold", true); for k in 4: var x := -0.215 + 0.143 * k; s.tube(PackedVector3Array([Vector3(x, 2.52, 0.10), Vector3(x, 2.80, 0.055), Vector3(x, 3.05, 0.06), Vector3(x, 3.28, 0.10)]), PackedFloat32Array([0.036, 0.034, 0.028, 0.008]), "gold", 7)
		s.at = Transform3D.IDENTITY
	fork.call(Transform3D(Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, PI - 0.16), Vector3(2.2, 4.75, 49.2)), 1.55)        # one that's been stuck into the table
	for q in [[-7.4, 50.4, 0.05], [-7.2, 68.6, -0.1], [7.4, 46.5, PI + 0.1]]: fork.call(Transform3D(Basis(Vector3.UP, q[2]) * Basis(Vector3.RIGHT, -PI / 2), Vector3(q[0], 0.12, q[1])), 1.0)
	for q in [[-3.4, 49.4, 0.1], [3.5, 47.6, -0.15], [-3.6, 65.6, 0.0]]: s.at = Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0.10, q[1])); s.tube(PackedVector3Array([Vector3(0, 0, 2.0), Vector3(0, 0, 1.2), Vector3(0, 0.02, 0), Vector3(0, 0.03, -0.9)]), PackedFloat32Array([0.13, 0.10, 0.05, 0.07]), "gold", 9); s.egg(Vector3(0, 0.02, -1.35), Vector3(0.34, 0.11, 0.52), "gold", Basis.IDENTITY, 14, 7)
	s.at = Transform3D.IDENTITY


## Three layers, a slice gone, tooth marks; and it's got its candles on. They're not candles.
static func _cake(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.1, 0.0), Vector2(0.5, 0.25), Vector2(0.45, 0.55), Vector2(2.75, 0.72), Vector2(2.80, 0.82), Vector2(0.0, 0.80)]), Vector3.ZERO, "blue_paint", 30)
	var n := 48; var y := 0.82
	for q in [[2.35, 1.35], [1.72, 1.15], [1.05, 0.95]]:
		var R: float = q[0]; var h: float = q[1]; var from := 0.55; var to := TAU - 0.35; var rows := []
		for e in [[0.0, 0.0], [0.02, 0.10], [0.0, h * 0.5], [0.0, h - 0.12], [-0.10, h]]:
			var row := PackedVector3Array(); for k in n + 1: var a := lerpf(from, to, float(k) / n); var w: float = R + e[0] + 0.02 * sin(a * 13.0); row.append(Vector3(sin(a) * w, y + e[1], cos(a) * w))
			rows.append(row)
		s.sheet(rows, "sign", false); var lid_ := []
		for t: float in [1.0, 0.5, 0.0]:
			var row := PackedVector3Array(); for k in n + 1: var a := lerpf(from, to, float(k) / n); row.append(Vector3(sin(a) * (R - 0.10) * t, y + h + 0.05 * (1.0 - t), cos(a) * (R - 0.10) * t))
			lid_.append(row)
		s.sheet(lid_, "sign", false)
		for a: float in [from, to]:                                    # the cut: sponge and jam
			for l in 5: var y0 := y + h * l / 5.0; var y1 := y + h * (l + 1) / 5.0; var out := Vector3(sin(a), 0, cos(a)) * (R - 0.03); var f := "straw" if l % 2 == 0 else "honey"; if a == from: s.quad(Vector3(0, y0, 0), Vector3(0, y1, 0), out + Vector3.UP * y1, out + Vector3.UP * y0, f)
			for l in 5: var y0 := y + h * l / 5.0; var y1 := y + h * (l + 1) / 5.0; var out := Vector3(sin(a), 0, cos(a)) * (R - 0.03); var f := "straw" if l % 2 == 0 else "honey"; if a == to: s.quad(Vector3(0, y0, 0), out + Vector3.UP * y0, out + Vector3.UP * y1, Vector3(0, y1, 0), f)
		for k in int(R * 12.0): var a := lerpf(from + 0.05, to - 0.05, (k + 0.5) / int(R * 12.0)); var o := Vector3(sin(a), 0, cos(a)); var l := r.randf_range(0.15, h * 0.72); s.tube(PackedVector3Array([o * (R - 0.16) + Vector3.UP * (y + h + 0.02), o * (R + 0.01) + Vector3.UP * (y + h - 0.05), o * (R + 0.045) + Vector3.UP * (y + h - l * 0.6), o * (R + 0.04) + Vector3.UP * (y + h - l)]), PackedFloat32Array([0.05, 0.085, 0.070, 0.090]), "honey", 7); s.egg(o * (R + 0.04) + Vector3.UP * (y + h - l), Vector3.ONE * 0.093, "honey", Basis.IDENTITY, 8, 6)
		for k in int(R * 9.0): var a := lerpf(from + 0.05, to - 0.05, (k + 0.5) / int(R * 9.0)); s.egg(Vector3(sin(a) * (R + 0.02), y + 0.07, cos(a) * (R + 0.02)), Vector3(0.14, 0.12, 0.14), "sign", Basis.IDENTITY, 8, 5)
		s.solid(Vector3(R * 1.5, h, R * 1.5), Vector3(0, y + h * 0.5, 0)); y += h
	s.solid(Vector3(3.6, 0.8, 3.6), Vector3(0, 0.42, 0))
	for q in FINGERS: _finger(s, q, r)


## Where the fingers stand on it: which way round, how far out, how high.
const FINGERS := [[0.9, 0.62, 4.27], [2.1, 0.70, 4.27], [3.3, 0.66, 4.27], [4.5, 0.60, 4.27], [5.6, 0.70, 4.27], [1.3, 1.38, 3.32], [2.7, 1.40, 3.32], [4.0, 1.38, 3.32], [5.3, 1.40, 3.32], [1.8, 2.03, 2.17], [3.5, 2.05, 2.17], [4.8, 2.02, 2.17]]
static func finger_tip(q: Array) -> Vector3: return Vector3(sin(q[0]) * q[1], q[2] + 0.78, cos(q[0]) * q[1])
static func _finger(s, q: Array, r: RandomNumberGenerator) -> void:
	var o := Vector3(sin(q[0]) * q[1], q[2] - 0.08, cos(q[0]) * q[1]); var b := 0.05 * sin(q[0] * 7.0); var w := r.randf_range(0.9, 1.1); s.tube(PackedVector3Array([o, o + Vector3(0, 0.20, 0), o + Vector3(b * 0.5, 0.36, 0), o + Vector3(b, 0.55, 0), o + Vector3(b * 0.8, 0.74, 0), o + Vector3(0, 0.83, 0)]), PackedFloat32Array([0.10, 0.092, 0.104, 0.086, 0.080, 0.045]), "label", 10)
	var out := Vector3(sin(q[0]), 0, cos(q[0])); s.egg(o + Vector3(b * 0.8, 0.72, 0) + out * 0.066, Vector3(0.050, 0.075, 0.022), "petal", Basis(Vector3.UP, q[0]), 9, 6); s.tube(PackedVector3Array([o + Vector3(0, 0.82, 0), o + Vector3(0.01, 0.93, 0)]), 0.010, "dark", 4)


# ------------------------------------------------------------------------------------------------------------- candles, and who holds them

const CANDLE := preload("res://shaders/wonder_candle.gdshader")
static var _wax: QuadMesh; static var _fire: ShaderMaterial
## A flame [big] metres high, at the top of whatever it's on.
static func flame(on: Node3D, at: Vector3, big: float) -> MeshInstance3D:
	if _wax == null: _wax = QuadMesh.new(); _wax.size = Vector2(2, 2); _fire = ShaderMaterial.new(); _fire.shader = CANDLE
	var m := MeshInstance3D.new(); m.name = "Flame"; m.mesh = _wax; m.material_override = _fire; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.position = at + Vector3(0, big * 0.36, 0); m.scale = Vector3.ONE * big; m.visibility_range_end = 90.0; on.add_child(m, true); return m


## A fat one, burned down crooked, its foot at [at]: how thick, how long.
static func _tallow(s, at: Vector3, thick: float, long: float, r: RandomNumberGenerator) -> void:
	var line := PackedVector2Array([Vector2(0.0, 0.0), Vector2(thick * 1.05, 0.0)]); for k in 6: line.append(Vector2(thick * r.randf_range(0.94, 1.06), long * (k + 1) / 7.0))
	for q in [[1.10, 0.96], [1.06, 1.0], [0.80, 0.985], [0.0, 0.95]]: line.append(Vector2(thick * q[0], long * q[1]))
	s.turned(line, at, "label", 14); s.tube(PackedVector3Array([at + Vector3(0, long * 0.95, 0), at + Vector3(thick * 0.10, long + thick * 0.55, 0)]), thick * 0.09, "dark", 4)
	for k in 7: var a := r.randf() * TAU; var o := Vector3(sin(a), 0, cos(a)) * thick * 1.03; var l := r.randf_range(0.2, 0.75) * long; s.tube(PackedVector3Array([at + o * 0.85 + Vector3.UP * long, at + o + Vector3.UP * (long - 0.04 * long), at + o * 1.04 + Vector3.UP * (long - l * 0.6), at + o * 1.03 + Vector3.UP * (long - l)]), PackedFloat32Array([thick * 0.10, thick * 0.16, thick * 0.12, thick * 0.20]), "label", 6)


## An arm out of the wall, along +z. It comes through a brass collar as if that were quite usual.
static func _arm(s, r: RandomNumberGenerator, _look, _p, pose: String, side: float, candle: bool) -> void:
	THINGS._deep(s); s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); s.turned(PackedVector2Array([Vector2(0.0, 0.06), Vector2(0.50, 0.0), Vector2(0.52, 0.05), Vector2(0.44, 0.10), Vector2(0.40, 0.09), Vector2(0.34, 0.16), Vector2(0.27, 0.17), Vector2(0.24, 0.12), Vector2(0.0, 0.11)]), Vector3.ZERO, "gold", 22); s.at = Transform3D.IDENTITY
	var line := THINGS.bent([Vector3(0, 0.0, 0.05), Vector3(0, -0.12, 0.42), Vector3(0, -0.10, 0.80), Vector3(0, 0.0, 1.16)], 16); var wide := PackedFloat32Array(); for k in 17: var t := k / 16.0; wide.append(lerpf(0.235, 0.150, t) * (1.0 + 0.07 * sin(t * 40.0) * (1.0 - t * 0.6)))
	s.tube(line, wide, "banner", 14); var to := Transform3D(Basis(Vector3(0, side, 0), Vector3(0, 0, 1), Vector3(side, 0, 0)), Vector3(0, 0.0, 1.20)) if candle else Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.15) * Basis(Vector3.UP, side * 0.7), Vector3(0, 0.0, 1.20))
	s.at = to; s.turned(PackedVector2Array([Vector2(0.140, -0.110), Vector2(0.196, -0.115), Vector2(0.204, -0.050), Vector2(0.190, -0.010), Vector2(0.146, -0.010)]), Vector3.ZERO, "gold", 16); s.at = Transform3D.IDENTITY
	THINGS.hand(s, to, pose, side, true, "sign"); if candle: _tallow(s, Vector3(side * 0.165, -0.34, 1.72), 0.105, 0.98, r)
const WICK := Vector3(0.165, 0.68, 1.72)


## They keep still while you look at them. Otherwise the ones with candles light your way, so to speak, and the others are saying something about you.
class Arms extends Node3D:
	const POSES := ["point", "flat", "claw", "fist"]
	var room: Node3D; var all := []; var _r := RandomNumberGenerator.new()
	func setup(m: Node3D) -> void:
		name = "Arms"; room = m; _r.seed = 77; var n := 0
		for q in [[0.16, -1.0, 0.57], [0.30, 1.0, 0.56], [0.45, -1.0, 0.58], [0.60, 1.0, 0.55], [0.74, -1.0, 0.57], [0.88, 1.0, 0.56]]:
			var g: Vector2 = m.grows(q[0]); var side: float = q[1]; _one(Vector3(m.X + side * g.x + m.leans(q[0], g.y * q[2]), m.TOP + g.y * q[2], m.along(q[0])), -side * PI / 2, 0.78 * g.x / 1.55 * 0.9, n % 3 != 2, n); n += 1
		for z: float in [50.0, 57.6, 65.2, 72.8]:
			for side: float in [-1.0, 1.0]: _one(Vector3(m.LEFT + 0.35 if side < 0.0 else m.RIGHT - 0.35, m.TOP + 5.2 + 0.8 * sin(z), z + side), -side * PI / 2, 3.5, (n % 3) != 1, n); n += 1
		for x: float in [m.X - 13.5, m.X + 13.5]: _one(Vector3(x, m.TOP + 7.0, m.END - 0.4), PI, 3.8, true, n); n += 1
	func _one(at: Vector3, turn: float, big: float, candle: bool, n: int) -> void:
		var a := Node3D.new(); a.name = "Arm"; add_child(a, true); a.position = at; a.rotation.y = turn; a.scale = Vector3.ONE * big; var side := 1.0 if n % 2 else -1.0; var T = room.THINGS; var looks := []
		for pose: String in (["hold"] if candle else POSES): var h: Node3D = T.own(a, "red arm %s %d %s" % [pose, side, candle], room._arm.bind(pose, side, candle), Vector3.ZERO, 0.0, 120.0, room.REDS, pose.capitalize()); h.visible = looks.is_empty(); looks.append(h)
		if candle: var w: Vector3 = room.WICK; room.flame(a, Vector3(w.x * side, w.y, w.z), 0.42)
		all.append({"node": a, "rest": turn, "turn": 0.0, "nod": 0.0, "candle": candle, "looks": looks, "next": _r.randf_range(1.0, 4.0), "tip": at + Basis(Vector3.UP, turn) * Vector3(0, 0, 1.6 * big), "big": big})
	func _process(dt: float) -> void:
		if room.who().is_empty(): return
		for a in all:
			if room.seen(a.tip, a.big * 0.9): continue
			var p: Node3D = room.nearest(a.tip, 40.0); if p == null: continue
			var d: Vector3 = a.node.to_local(p.global_position + Vector3.UP * 0.8) * a.big; d = Basis(Vector3.UP, a.node.rotation.y - a.rest) * d
			a.turn = lerpf(a.turn, clampf(atan2(d.x, d.z), -0.95, 0.95), minf(dt * 5.0, 1.0)); a.nod = lerpf(a.nod, clampf(atan2(-d.y, Vector2(d.x, d.z).length()), -0.5, 0.75) * (0.0 if a.candle else 1.0), minf(dt * 5.0, 1.0)); a.node.basis = (Basis(Vector3.UP, a.rest + a.turn) * Basis(Vector3.RIGHT, a.nod)).scaled(Vector3.ONE * a.big)
			a.next -= dt
			if a.next < 0.0 and a.looks.size() > 1: a.next = _r.randf_range(1.5, 5.0); var k: int = 0 if _r.randf() < 0.5 else _r.randi() % int(a.looks.size()); for i in a.looks.size(): a.looks[i].visible = i == k


## The light they give: a few lamps where most of them are.
func _candles() -> void:
	for q in [[0.05, 1.6, 6.0], [0.38, 2.4, 9.0], [0.76, 3.6, 13.0]]: var g := grows(q[0]); lamp(Vector3(X, TOP + g.y * 0.60, along(q[0])), Color(1.0, 0.70, 0.42), q[1], q[2])
	for q in [Vector3(X - 5.4, TOP + 5.6, 51.6), Vector3(X + 5.6, TOP + 5.6, 70.6)]: lamp(q + Vector3(0, 0.8, 0), Color(1.0, 0.70, 0.42), 5.2, 26.0, true)
	for q in [Vector3(LEFT + 6.0, TOP + 7.0, 62.0), Vector3(RIGHT - 6.0, TOP + 7.0, 56.0)]: lamp(q, Color(1.0, 0.62, 0.34), 4.6, 24.0)
	lamp(Vector3(X, TOP + 9.0, 75.0), Color(1.0, 0.74, 0.46), 4.0, 18.0); lamp(Vector3(X, FLOOR + 3.0, 60.6), Color(0.80, 0.22, 0.20), 4.0, 18.0)
	for q in [[Vector3(X - 5.4, TOP, 51.6), 1.0], [Vector3(X + 5.6, TOP, 70.6), -1.0]]:      # two that have come up through the table
		var c := THINGS.own(self, "red candlestick %d" % q[1], _candlestick.bind(q[1]), q[0], q[1] * 0.8, 140.0, REDS, "Candlestick"); c.scale = Vector3.ONE * 2.4; flame(c, Vector3(0.0, 2.16, 0.20), 0.62); solid(Vector3(1.1, 4.6, 1.1), q[0] + Vector3(0, 2.3, 0))


static func _candlestick(s, r: RandomNumberGenerator, _look, _p, side: float) -> void:
	THINGS._deep(s); var to := Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0)); THINGS.sleeve(s, to, 0.66, 0.27, "banner"); THINGS.hand(s, to, "claw", side, true, "sign"); _tallow(s, Vector3(0, 1.10, 0.20), 0.20, 1.0, r)
	for k in 9: var a := TAU * k / 9.0 + r.randf_range(-0.2, 0.2); var o := Vector3(sin(a), 0, cos(a)); var u := Vector3(o.z, 0, -o.x) * 0.10; var up := r.randf_range(0.16, 0.42); s.tri(o * 0.30 + u, o * 0.30 - u, o * (0.44 + up * 0.3) + Vector3.UP * up, "wood"); s.tri(o * 0.30 - u, o * 0.30 + u, o * (0.44 + up * 0.3) + Vector3.UP * up, "wood")      # (it wasn't let in politely)


# ------------------------------------------------------------------------------------------------------------- the clock

## It's always six o'clock. The hands say otherwise, and they've got it in for somebody.
class Clock extends Node3D:
	const BIG := 5.2
	var room: Node3D; var hour: Node3D; var minute: Node3D; var _t := 0.0; var _beat := 0; var _aim := 0.4; var _at := 0.4
	func setup(m: Node3D) -> void:
		name = "Clock"; room = m; position = Vector3(m.X, m.TOP + 14.6, m.END - 0.5); rotation.y = PI; var T = m.THINGS; T.own(self, "red clock", m._dial, Vector3.ZERO, 0.0, 140.0, m.REDS.merged({"cream": Color("a89a78")}, true), "Dial").scale = Vector3.ONE * BIG
		for k in 12: var a := TAU * k / 12.0; T.says(self, "VI", Vector3(sin(a) * 0.77, cos(a) * 0.77, 0.125) * BIG, 0.0165, Color("241510"), 140.0).rotation.z = -a
		T.says(self, "LATE", Vector3(0, -0.36, 0.125) * BIG, 0.0075, Color("5a1a14"), 90.0)
		hour = Node3D.new(); minute = Node3D.new(); add_child(hour); add_child(minute); hour.position.z = 0.17 * BIG; minute.position.z = 0.25 * BIG
		T.own(hour, "red clock hour", m._clock_arm.bind(0.62, "fist", 1.0), Vector3.ZERO, 0.0, 140.0, m.REDS, "Arm").scale = Vector3.ONE * BIG * 0.52; T.own(minute, "red clock minute", m._clock_arm.bind(1.02, "point", -1.0), Vector3.ZERO, 0.0, 140.0, m.REDS, "Arm").scale = Vector3.ONE * BIG * 0.46; hour.rotation.z = 1.05; minute.rotation.z = -0.4
	func _process(dt: float) -> void:
		if room.who().is_empty(): return
		_t += dt; var beat := int(_t); var looked: bool = room.seen(position, BIG)
		if beat != _beat:
			_beat = beat; if looked: _aim += TAU / 60.0
			else: var p: Node3D = room.nearest(position, 60.0); if p: var d: Vector3 = to_local(p.global_position); _aim = atan2(d.x, d.y)      # (it points at you, that's all it does)
			room.LIFE.sfx(self, "tap", -15.0, 0.62 if beat % 2 else 0.55); hour.rotation.z = 1.05 + (0.035 if beat % 2 else -0.035)
		_at = lerp_angle(_at, _aim, minf(dt * 11.0, 1.0)); minute.rotation.z = -_at


static func _dial(s, _r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.04, 0.0), Vector2(1.10, 0.06), Vector2(1.08, 0.15), Vector2(1.00, 0.20), Vector2(0.97, 0.14), Vector2(0.95, 0.115)]), Vector3.ZERO, "trim", 44); s.turned(PackedVector2Array([Vector2(0.96, 0.112), Vector2(0.0, 0.112)]), Vector3.ZERO, "cream", 44)
	for q in [0.93, 0.60]: s.turned(PackedVector2Array([Vector2(q, 0.110), Vector2(q - 0.004, 0.122), Vector2(q - 0.018, 0.122), Vector2(q - 0.022, 0.110)]), Vector3.ZERO, "gold", 44)
	s.turned(PackedVector2Array([Vector2(0.085, 0.10), Vector2(0.080, 0.31), Vector2(0.05, 0.34), Vector2(0.0, 0.345)]), Vector3.ZERO, "gold", 16); s.at = Transform3D.IDENTITY
	for k in 60: var a := TAU * k / 60.0; s.box(Vector3(0.006 if k % 5 else 0.014, 0.030, 0.004), Vector3(sin(a) * 0.885, cos(a) * 0.885, 0.114), "dark", Basis(Vector3.BACK, -a))
	for q in [[-0.30, 0.42, 0.35], [0.12, 0.10, -0.5]]: s.tube(THINGS.bent([Vector3(q[0], q[1], 0.115), Vector3(q[0] + 0.16, q[1] - 0.13, 0.115), Vector3(q[0] + 0.20, q[1] - 0.34, 0.115), Vector3(q[0] + 0.42, q[1] - 0.52, 0.115)], 9), 0.0035, "dark", 4)      # (cracked, across the middle)


static func _clock_arm(s, _r: RandomNumberGenerator, _look, _p, long: float, pose: String, side: float) -> void:
	THINGS._deep(s); var to := Transform3D(Basis.IDENTITY, Vector3(0, long, 0)); THINGS.sleeve(s, to, long + 0.16, 0.21, "banner"); THINGS.hand(s, to, pose, side, true, "sign")


# ------------------------------------------------------------------------------------------------------------- the punch

## A bowl of it. It bubbles, and you've got about a second to wonder why.
class Punch extends Node3D:
	const WIDE := 2.1; const REACH := 5.2; const OUT := 3.1
	var room: Node3D; var arm: Node3D; var way := Vector3.BACK; var state := "still"; var _t := 0.0; var hits := 0; var _hit := []
	func setup(m: Node3D) -> void:
		name = "PunchBowl"; room = m; position = Vector3(m.X + 0.4, m.TOP, 68.2); var T = m.THINGS; T.own(self, "red punch bowl", m._bowl, Vector3.ZERO, 0.4, 120.0, m.REDS.merged({"cream": Color("bfb59c"), "wine": Color("5a0c18"), "blue_paint": Color("34486a")}, true), "Bowl")
		arm = Node3D.new(); add_child(arm); arm.position = Vector3(0, 0.9, 0); T.own(arm, "red punch arm", m._clock_arm.bind(1.0, "fist", 1.0), Vector3(0, -1.7, 0), 0.0, 120.0, m.REDS.merged({"sign": Color("8e2430"), "banner": Color("6a1420"), "gold": Color("7a1826")}, true), "Fist").scale = Vector3.ONE * 1.75; arm.visible = false; T.says(self, "PUNCH", Vector3(0, 1.14, -1.945), 0.0082, Color("34486a"), 60.0).rotation = Vector3(0.43, PI, 0)
		for q in [Vector3(3.3, 1.5, 3.3)]: m.solid(q, position + Vector3(0, 0.85, 0))
	func _process(dt: float) -> void:
		_t += dt
		match state:
			"still":
				if _t < 1.4: return
				var p: Node3D = room.nearest(position, REACH); if p == null: return
				var d := to_local(p.global_position); if d.y < -0.8: return
				way = (d * Vector3(1, 0, 1)).normalized(); state = "bubbling"; _t = 0.0; room.LIFE.sfx(self, "squish", -6.0, 0.6, 1.0); _bubble(6)
			"bubbling":
				if fmod(_t, 0.18) < dt: _bubble(3); room.LIFE.sfx(self, "plop", -12.0, 0.7 + _t * 0.5, 1.0)
				if _t > 0.95:
					var p: Node3D = room.nearest(position, REACH + 1.5); if p: way = way.slerp((to_local(p.global_position) * Vector3(1, 0, 1)).normalized(), 0.5).normalized()
					state = "out"; _t = 0.0; _hit = []; arm.visible = true; arm.basis = Basis(way.cross(Vector3.UP).normalized() * -1.0, 1.12); _bubble(16); room.LIFE.sfx(self, "whoosh", -4.0, 0.8, 1.0); room.LIFE.sfx(self, "boom", -14.0, 1.5, 1.0)
			"out":
				var k: float = clampf(_t / 0.11, 0.0, 1.0); arm.scale = Vector3(1, 1, 1); (arm.get_child(0) as Node3D).position.y = lerpf(-1.7, OUT - 1.75, 1.0 - pow(1.0 - k, 3.0))
				for p in room.who():
					if p in _hit: continue
					var d := to_local(p.global_position) ; var along := d.dot(way); if along > 0.6 and along < OUT + 2.0 and absf(d.cross(way).y) < 1.15 and d.y < 3.2 and k > 0.4: _hit.append(p); hits += 1; room.LIFE.sfx(self, "punch", 0.0, 0.8, 1.0); if p.has_method("swatted") and not p.puppet: p.swatted((way + Vector3(0, 0.15, 0)).normalized() * 1.25, 7.5)
				if _t > 0.55: state = "in"; _t = 0.0
			"in":
				var k: float = clampf(_t / 0.7, 0.0, 1.0); (arm.get_child(0) as Node3D).position.y = lerpf(OUT - 1.75, -1.7, k * k * (3.0 - 2.0 * k)); if k >= 1.0: arm.visible = false; _bubble(4); state = "still"; _t = 0.0
	func _bubble(many: int) -> void: var b = load("res://scripts/buildings/bits.gd"); if is_inside_tree() and ResourceLoader.exists("res://scripts/buildings/bits.gd"): b.of(self).burst(global_position + Vector3(0, 1.3, 0), "drops", Color("7a1222"), many, Vector3.UP, 1.1, 3.4, 0.9)


static func _bowl(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.92, 0.0), Vector2(0.98, 0.10), Vector2(0.70, 0.22), Vector2(0.66, 0.34), Vector2(1.25, 0.52), Vector2(1.78, 0.90), Vector2(2.02, 1.42), Vector2(2.10, 1.62), Vector2(2.04, 1.68), Vector2(1.92, 1.60), Vector2(1.68, 1.05), Vector2(1.45, 0.86)]), Vector3.ZERO, "sign", 40)
	for q in [[1.93, 1.20, 0.05], [2.055, 1.50, 0.035], [0.965, 0.05, 0.04]]: s.turned(PackedVector2Array([Vector2(q[0] - 0.01, q[1] - q[2]), Vector2(q[0] + 0.02, q[1]), Vector2(q[0] + 0.012, q[1] + q[2])]), Vector3.ZERO, "blue_paint", 40)
	s.turned(PackedVector2Array([Vector2(1.80, 1.30), Vector2(0.9, 1.31), Vector2(0.0, 1.31)]), Vector3.ZERO, "wine", 30); for k in 14: var a := r.randf() * TAU; var d := r.randf_range(0.3, 1.6); var e := r.randf_range(0.05, 0.13); s.egg(Vector3(sin(a) * d, 1.30, cos(a) * d), Vector3(e, e * 0.7, e), "wine", Basis.IDENTITY, 9, 5)
	for q in [[0.7, 1.1, 0.30], [3.6, 0.9, 0.26], [5.1, 1.3, 0.28]]: s.egg(Vector3(sin(q[0]) * q[1], 1.29, cos(q[0]) * q[1]), Vector3(q[2], 0.06, q[2]), "straw", Basis(Vector3.RIGHT, 0.12), 16, 6)      # (slices of something)
	for side: float in [-1.0, 1.0]: THINGS.hand(s, Transform3D(Basis(Vector3.UP, side * PI / 2) * Basis(Vector3.RIGHT, -0.30).scaled(Vector3.ONE * 1.25), Vector3(side * 1.45, 0.42, 0)), "claw", side, false)      # (its handles)


# ------------------------------------------------------------------------------------------------------------- the ones at the end

class Palm extends AnimatableBody3D:
	var of: Node3D
	func smash_at(_charged: bool, _at: Vector3, _n: Vector3) -> bool: of.struck(self); return true

## Two gloves, a rabbit's, big enough to sit in, and nobody in the sleeves. They lie by the lid and drum their fingers. When nobody at all is looking they get up and come and find you.
class Hands extends Node3D:
	const BIG := 4.1; const FAST := 3.4; const POSES := ["rest", "drum", "walk", "walk2", "fist", "flat"]
	var room: Node3D; var all := []; var flicks := 0; var _r := RandomNumberGenerator.new()
	func setup(m: Node3D) -> void:
		name = "Gloves"; room = m; _r.seed = 5
		for side: float in [-1.0, 1.0]:
			var h := Palm.new(); h.of = self; h.name = "Glove"; h.sync_to_physics = false; add_child(h, true); h.position = Vector3(m.X + side * 5.6, m.TOP, 74.0); h.rotation.y = PI + side * 0.35; var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(1.7, 1.0, 2.9); c.position = Vector3(0, 0.6, 1.6); h.add_child(c); h.add_to_group("land"); var looks := {}
			for pose: String in POSES: var n: Node3D = m.THINGS.own(h, "red glove %s %d" % [pose, side], m._glove.bind(pose, side), Vector3.ZERO, 0.0, 140.0, m.REDS.merged({"sign": Color("d6ccb6"), "banner": Color("33272f"), "gold": Color("a89a80")}, true), pose.capitalize()); n.scale = Vector3.ONE * BIG; n.visible = pose == "rest"; looks[pose] = n
			all.append({"node": h, "home": h.position, "yaw": h.rotation.y, "side": side, "looks": looks, "pose": "rest", "t": 0.0, "state": "wait", "hurt": 0.0, "step": 0, "prey": null})
	func _show(h: Dictionary, pose: String) -> void:
		if h.pose == pose: return
		h.looks[h.pose].visible = false; h.looks[pose].visible = true; h.pose = pose
	## Somebody's hit one: it makes a fist of it, and goes home to sulk.
	func struck(which: Node3D) -> void:
		for h in all: if h.node == which and h.state != "sulk": h.state = "sulk"; h.t = 0.0; _show(h, "fist"); room.LIFE.sfx(h.node, "thud", -2.0, 0.8, 1.0)
	func _process(dt: float) -> void:
		var now: Array = room.who().filter(func(p): return p.global_position.y - room.global_position.y > room.TOP - 0.6 and p.global_position.z - room.global_position.z > room.TO - 0.5)
		for h in all: _live(h, now, dt)
	func _live(h: Dictionary, now: Array, dt: float) -> void:
		h.t += dt; var n: Node3D = h.node; var eye: Vector3 = n.position + n.basis.z * 1.8 + Vector3.UP; var watched: bool = room.seen(eye, 2.0); var prey: Node3D = null; var near := 40.0
		for p in now: var d: float = p.global_position.distance_to(room.to_global(n.position)); if d < near and _r.randf() < 1.0: near = d; prey = p
		match h.state:
			"sulk":
				if h.t < 0.5: n.position.y = room.TOP + 0.5 * sin(h.t * TAU); return
				if _go(h, h.home, dt * 1.3, 0.2): n.rotation.y = lerp_angle(n.rotation.y, h.yaw, minf(dt * 4.0, 1.0)); _show(h, "fist")
				if h.t > 11.0: h.state = "wait"; h.t = 0.0
			"wait":
				var tick := int(h.t * 5.0); if tick != h.step and prey != null: h.step = tick; var beat := tick % 9; _show(h, "drum" if beat in [0, 2, 3, 4] else "rest"); if beat in [0, 2, 3, 4]: room.LIFE.sfx(n, "tap", -12.0, 0.5 + 0.04 * beat, 0.5)      # (drumming: they've been waiting)
				if prey != null and not watched and h.t > 2.5: h.state = "come"; h.t = 0.0; _show(h, "walk")
			"come":
				if prey == null: h.state = "home"; return
				if watched: return                                         # (what? it hasn't moved)
				var to: Vector3 = room.to_local(prey.global_position); if near < 3.6: h.state = "flick"; h.t = 0.0; h.prey = prey; _show(h, "fist"); return
				_go(h, _round(n.position, Vector3(to.x, room.TOP, to.z)), dt, 3.0)
			"flick":
				if h.t < 0.45: n.position.y = room.TOP + 0.35 * sin(h.t / 0.45 * PI); return
				if h.pose == "fist":
					_show(h, "flat"); room.LIFE.sfx(n, "whoosh", -3.0, 0.7, 0.5); var p: Node3D = h.prey
					if p and is_instance_valid(p) and p.global_position.distance_to(room.to_global(n.position)) < 5.0: flicks += 1; room.LIFE.sfx(n, "punch", 0.0, 0.7, 0.5); var d: Vector3 = p.global_position - room.to_global(n.position); d.y = 0.0; if p.has_method("swatted") and not p.puppet: p.swatted((d.normalized() + Vector3(0, 0.2, 0)) * 1.4, 7.5)
				if h.t > 1.3: h.state = "home"; h.t = 0.0
			"home":
				if _go(h, h.home, dt, 0.2): n.rotation.y = lerp_angle(n.rotation.y, h.yaw, minf(dt * 4.0, 1.0)); _show(h, "rest"); if h.t > 6.0: h.state = "wait"; h.t = 0.0
	## Across the gap by the knife, like anybody.
	func _round(from: Vector3, to: Vector3) -> Vector3:
		var g: Vector2 = room.GAP; var knife: float = room.X - 4.6
		if from.z > g.y - 0.5 and to.z < g.x: return Vector3(knife, to.y, g.y + 1.0) if absf(from.x - knife) > 0.6 and from.z > g.y + 1.2 else Vector3(knife, to.y, g.x - 1.2)
		if from.z < g.x + 0.5 and to.z > g.y: return Vector3(knife, to.y, g.x - 1.0) if absf(from.x - knife) > 0.6 and from.z < g.x - 1.2 else Vector3(knife, to.y, g.y + 1.2)
		return to
	func _go(h: Dictionary, to: Vector3, dt: float, close: float) -> bool:
		var n: Node3D = h.node; var d := (to - n.position) * Vector3(1, 0, 1); n.position.y = room.TOP; if d.length() <= maxf(close, 0.12): return true
		n.position += d.normalized() * minf(FAST * dt, d.length()); n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), minf(dt * 6.0, 1.0)); var step := int(h.t * 6.5)
		if step != h.step: h.step = step; _show(h, "walk" if step % 2 else "walk2"); room.LIFE.sfx(n, "tap", -9.0, 0.45 + 0.05 * (step % 3), 0.4)
		n.position.y = room.TOP + 0.10 * absf(sin(h.t * 6.5 * PI)); return false


static func _glove(s, r: RandomNumberGenerator, _look, _p, pose: String, side: float) -> void:
	THINGS._deep(s); var up: float = {"rest": 0.135, "drum": 0.150, "walk": 0.42, "walk2": 0.42, "fist": 0.20, "flat": 0.30}[pose]; var tip: float = {"rest": 0.04, "drum": 0.0, "walk": 0.10, "walk2": 0.10, "fist": 0.0, "flat": -0.10}[pose]
	var to := Transform3D(Basis(Vector3.RIGHT, PI / 2 + tip), Vector3(0, up, 0)); THINGS.hand(s, to, "rest" if pose == "drum" else pose, side, true, "sign", "dark", 18); s.at = to; var rows := []; var n := 26                       # what there is of a sleeve: a cuff, and rags
	for j in 7:
		var t := j / 6.0; var row := PackedVector3Array(); for k in n + 1: var a := TAU * k / n; var w := lerpf(0.150, 0.250, t) * (1.0 + 0.10 * sin(a * 4.0 + t * 5.0) * t) * (1.0 - 0.25 * t * maxf(cos(a), 0.0)); var rag: float = 0.0 if j < 5 else [0.0, 0.10, -0.06, 0.14, 0.02][k % 5] * (j - 4) * 0.5; row.append(Vector3(sin(a) * w, -0.05 - 0.50 * t - rag, -cos(a) * w * 0.86 + 0.05 * t))
		rows.append(row)
	s.sheet(rows, "banner", false); s.sheet(rows, "dark", true); s.turned(PackedVector2Array([Vector2(0.150, -0.075), Vector2(0.188, -0.080), Vector2(0.194, -0.030), Vector2(0.186, 0.010), Vector2(0.146, 0.014)]), Vector3.ZERO, "gold", 34); s.at = Transform3D.IDENTITY


## The silver lid. Whatever's under it has been trying to get out: there are two dents in it, from the inside. Knock three times and it comes up. Till there's somebody to be in there, there's a card.
class Lid extends Node3D:
	const WIDE := 2.75
	var room: Node3D; var cover: Node3D; var knocks := 0; var open := 0.0; var up := false; var _t := 0.0; var _kick := 0.0; var _next := 4.0; var _r := RandomNumberGenerator.new(); signal lifted
	func setup(m: Node3D) -> void:
		name = "Lid"; room = m; position = m.PLATE; var T = m.THINGS; cover = Node3D.new(); add_child(cover); cover.position = Vector3(0, 0, WIDE); var c: Node3D = T.own(cover, "red lid", m._cover, Vector3(0, 0, -WIDE), 0.0, 140.0, m.REDS, "Cover"); c.get_node("Near").material_override = m.silver; c.get_node("Far").material_override = m.silver
		var b := Knock.new(); b.lid = self; add_child(b); var o := CollisionShape3D.new(); o.shape = SphereShape3D.new(); o.shape.radius = WIDE * 0.92; b.add_child(o); T.own(self, "red card", m._card, Vector3(0, 0.02, -0.3), PI + 0.2, 60.0, m.REDS.merged({"label": Color("b8a880")}, true), "Card"); T.says(get_node("Card"), "BACK\nLATER", Vector3(0, 0.46, 0.145), 0.0052, Color("4a1410"), 30.0).rotation.x = -0.42; get_node("Card").visible = false
	func knock() -> void:
		if up: return
		knocks += 1; _kick = 1.0; room.LIFE.sfx(self, "bell", -4.0, 0.42, 1.5); _next = 0.9; _t = 0.0; if knocks >= 3: up = true; get_node("Card").visible = true; lifted.emit(); room.LIFE.sfx(self, "bell", -2.0, 0.3, 1.5)
	func _process(dt: float) -> void:
		_t += dt; _kick = maxf(_kick - dt * 2.6, 0.0); if room.who().is_empty(): return
		if up:
			open = minf(open + dt * 0.6, 1.0); if open >= 1.0 and _t > 9.0 and not room.seen(position + Vector3.UP * 2.0, 3.0): up = false; open = 0.0; knocks = 0; _t = 0.0; get_node("Card").visible = false; room.LIFE.sfx(self, "bell", -6.0, 0.36, 1.0)      # (nobody shut it)
		elif _t > _next and (knocks > 0 or not room.seen(position + Vector3.UP * 2.0, 3.0)): _t = 0.0; _next = _r.randf_range(2.5, 7.0); _kick = 0.8; room.LIFE.sfx(self, "thud", -1.0, 0.55, 1.0); room.LIFE.sfx(self, "bell", -14.0, 0.5, 1.0)      # from inside
		var k := open * open * (3.0 - 2.0 * open); cover.rotation.x = 1.25 * k + 0.05 * _kick * absf(sin(_t * 26.0)); cover.position.y = 0.10 * _kick * absf(sin(_t * 19.0))
class Knock extends StaticBody3D:
	var lid: Node3D
	func smash_at(_charged: bool, _at: Vector3, _n: Vector3) -> bool: lid.knock(); return true


static func _cover(s, _r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var n := 72; var m := 26; var wide := 2.75; var rows := []; var fists := [Vector3(-0.42, 0.74, -0.78).normalized(), Vector3(0.44, 0.66, -0.82).normalized()]
	for j in m + 1:
		var e := PI * 0.5 * j / m; var row := PackedVector3Array()
		for k in n + 1:
			var a := TAU * k / n; var d := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)); var out := wide * (1.0 + (0.045 if j == 0 else 0.0) + 0.012 * sin(a * 5.0) * cos(e))
			for f: Vector3 in fists:                                   # four knuckles and a thumb, each time
				var q := d - f; var side := f.cross(Vector3.UP).normalized(); var over := side.cross(f).normalized(); var x := q.dot(side); var y := q.dot(over); out += 0.36 * exp(-(x * x / 0.040 + y * y / 0.030)) if d.dot(f) > 0.0 else 0.0
				if d.dot(f) > 0.0: for i in 4: var u := x - (-0.135 + 0.090 * i); out += 0.115 * exp(-(u * u / 0.0011 + (y - 0.03) * (y - 0.03) / 0.0060))
			row.append(d * out * Vector3(1, 0.86, 1))
		rows.append(row)
	s.sheet(rows, "gold", false); s.sheet(rows, "gold", true); s.turned(PackedVector2Array([Vector2(2.70, 0.0), Vector2(2.95, 0.0), Vector2(3.00, 0.07), Vector2(2.93, 0.15), Vector2(2.74, 0.14)]), Vector3.ZERO, "gold", 48)
	s.turned(PackedVector2Array([Vector2(0.55, 2.30), Vector2(0.42, 2.42), Vector2(0.14, 2.48), Vector2(0.12, 2.62)]), Vector3.ZERO, "gold", 18); THINGS.hand(s, Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 0.95), Vector3(0, 2.58, 0)), "fist", 1.0, false, "gold")


static func _card(s, _r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); for e: float in [-1.0, 1.0]: s.box(Vector3(1.5, 0.98, 0.025), Vector3(0, 0.45, e * 0.20), "label", Basis(Vector3.RIGHT, e * -0.42))


# ------------------------------------------------------------------------------------------------------------- the family, and the head of it

## Portraits: great-aunts and colonels, in ruffs and medals. They've no heads, they've hands.
func _portraits() -> void:
	var n := 0
	for q in [[0.23, -1.0, 0.60], [0.38, 1.0, 0.60], [0.66, -1.0, 0.58], [0.81, 1.0, 0.60]]: var g := grows(q[0]); _hung(Vector3(X + q[1] * (g.x - 0.05 * g.x) + leans(q[0], g.y * q[2]), TOP + g.y * q[2], along(q[0])), -q[1] * PI / 2, 0.95 * g.x / 1.55 * 0.72, n); n += 1
	for q in [[LEFT + 0.55, 53.6, -1.0, 13.4], [LEFT + 0.55, 69.2, -1.0, 12.6], [RIGHT - 0.55, 61.2, 1.0, 13.0], [RIGHT - 0.55, 75.4, 1.0, 13.6]]: _hung(Vector3(q[0], TOP + q[3], q[1]), -q[2] * PI / 2, 3.6, n); n += 1
	for x: float in [X - 9.4, X + 9.4]: _hung(Vector3(x, TOP + 13.8, END - 0.55), PI, 3.9, n); n += 1
func _hung(at: Vector3, turn: float, big: float, n: int) -> void:
	var pose: String = ["flat", "fist", "point", "claw", "rest"][n % 5]; var p := THINGS.own(self, "red portrait %s" % pose, _portrait.bind(pose), at, turn, 120.0, REDS.merged({"paper_dark": Color("4a4030"), "cloth_green": Color("34402c"), "label": Color("9a7a5a"), "gold": Color("94702e")}, true), "Portrait"); p.scale = Vector3.ONE * big; p.rotation.z = [0.03, -0.05, 0.09, -0.02, -0.07][n % 5]

static func _portrait(s, _r: RandomNumberGenerator, _look, _p, pose: String) -> void:
	THINGS._deep(s); var ring := func(a: float, b: float, z0: float, z1: float, finish: String) -> void:
		var rows := []
		for q in [[a, z0], [b, z1]]:
			var row := PackedVector3Array(); for k in 37: var t := TAU * k / 36.0; row.append(Vector3(sin(t) * q[0], cos(t) * q[0] * 1.28, q[1]))
			rows.append(row)
		s.sheet(rows, finish, true)
	ring.call(0.52, 0.0001, 0.015, 0.015, "paper_dark")
	for q in [[0.70, 0.68, 0.0, 0.07], [0.68, 0.62, 0.07, 0.10], [0.62, 0.58, 0.10, 0.07], [0.58, 0.535, 0.07, 0.085], [0.535, 0.515, 0.085, 0.015]]: ring.call(q[0], q[1], q[2], q[3], "gold")
	for k in 4: var a := PI * k / 2.0; s.egg(Vector3(sin(a) * 0.64, cos(a) * 0.82, 0.09), Vector3(0.10, 0.075, 0.045), "gold", Basis(Vector3.BACK, -a), 10, 6)
	s.egg(Vector3(0, -0.47, 0.03), Vector3(0.40, 0.24, 0.075), "cloth_green", Basis.IDENTITY, 18, 9)      # shoulders, and a ruff, and then
	for k in 15: var a := lerpf(-1.9, 1.9, k / 14.0); s.egg(Vector3(sin(a) * 0.165, -0.235 - 0.045 * cos(a), 0.085), Vector3(0.034, 0.050, 0.030), "cream", Basis(Vector3.BACK, -a), 8, 5)
	for k in 3: s.egg(Vector3(-0.17 + 0.065 * k, -0.42, 0.105), Vector3(0.022, 0.022, 0.010), "gold", Basis.IDENTITY, 8, 5)
	THINGS.hand(s, Transform3D(Basis.IDENTITY.scaled(Vector3(0.74, 0.74, 0.42)), Vector3(0, -0.20, 0.07)), pose, 1.0, false, "label")


## Behind the lid, where the gloves' owner would be sitting, there's somebody. You can have the eyes or the grin, but you've got to not look first.
class Host extends Node3D:
	var room: Node3D; var many: MultiMesh; var open := 0.0; var grin := 0.0; var look := Vector2.ZERO; var _held := 0.0; var _wait := 6.0; var _t := 0.0
	func setup(m: Node3D) -> void:
		name = "Host"; room = m; position = Vector3(m.X, m.TOP + 7.4, m.END - 2.4); many = MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.use_colors = true; many.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2.4, 2.4); many.mesh = q; many.instance_count = 1
		var v := MultiMeshInstance3D.new(); v.name = "Eyes"; v.multimesh = many; var paint_ := ShaderMaterial.new(); paint_.shader = load("res://shaders/watching.gdshader"); v.material_override = paint_; v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.custom_aabb = AABB(Vector3(-7, -7, -7), Vector3(14, 14, 14)); add_child(v); _draw_it(Vector3.BACK * -1.0)
	func _draw_it(way: Vector3) -> void: many.set_instance_transform(0, Transform3D(Basis.looking_at(-way, Vector3.UP).scaled(Vector3.ONE * 2.9), Vector3.ZERO)); many.set_instance_color(0, Color(0.95, 0.82, 0.60, 0.95 if open + grin > 0.01 else 0.0)); many.set_instance_custom_data(0, Color(open, look.x, look.y, grin))
	func _process(dt: float) -> void:
		var p: Node3D = room.nearest(position, 70.0); if p == null: return
		_t += dt; var d := to_local(p.global_position + Vector3.UP); var watched: bool = room.seen(position, 3.0)
		if not watched:
			_held = 0.0; _wait -= dt; if _wait < 0.0: open = 1.0; grin = minf(grin + dt * 0.4, 1.0)      # (it only opens them behind your back, and it's had time to smile)
		elif open + grin > 0.0: _held += dt; if _held > 2.6: open = maxf(open - dt * 1.4, 0.0); if open <= 0.0: grin = maxf(grin - dt * 0.55, 0.0); if grin <= 0.0: _wait = 5.0 + 4.0 * absf(sin(_t))
		var way := d.normalized(); _draw_it(way)
