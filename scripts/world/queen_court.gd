extends RefCounted
## The Queen's court, on the sleeping turtle's belly (queen_cave.gd): her seat with the last good comb behind it, a silk parasol, two crocks of the best, and something rolled for whoever's come to see her.
## Everything's drawn where it is, in the cave's metres, lying on the belly: belly(x, z) says how high that is.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const FROG := preload("res://scripts/buildings/frog_hut.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const SEAT := Vector2(-3.3, -7.9)                  # the middle of her throne; she hovers in front of it
const FACES := 0.62                                # and it looks at the bridge you come over
const ORDER := {"style": "temple", "seed": 4, "snow": 0.0, "age": 0.55, "place": {"wet": 0.25}, "finishes": {"jar": Color("c4852a"), "cloth": Color("a82a22"), "door": Color("7d2f1e"), "wood": Color("5b3a22"), "bark": Color("574131")}}


static func build(parent: Node3D, belly: Callable) -> void:
	var root := MAKER.own("queen court", ORDER, _draw.bind(belly), 200.0); root.name = "QueenBeeCourtDetail"; parent.add_child(root)
	var seat := Transform3D(Basis(Vector3.UP, FACES), Vector3(SEAT.x, belly.call(SEAT.x, SEAT.y), SEAT.y)); _quilt(parent); _wax(parent, seat); _silks(parent, seat, belly); _dribbles(parent, belly)
	var wax := ShaderMaterial.new(); wax.shader = load("res://shaders/honeycomb.gdshader"); wax.set_shader_parameter("glow", 1.7); wax.set_shader_parameter("across", 0.30)
	var comb := MeshInstance3D.new(); comb.name = "ThroneComb"; comb.mesh = _fan(1.62, 2.35); comb.material_override = wax; comb.transform = seat * Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.62, -0.62)); parent.add_child(comb)


const AT := "res://assets/models/hive/"
const LIVE := preload("res://scripts/props/live_cloth.gd")
const LIQUID := preload("res://scripts/liquid/liquid.gd")
static var _cloths := {}
static func _part(name: String, mesh: Mesh, material: Material, place := Transform3D.IDENTITY) -> MeshInstance3D: var m := MeshInstance3D.new(); m.name = name; m.mesh = mesh; m.material_override = material; m.transform = place; return m


## Two of the best: where, how big, how turned.
const POTS := [[Vector2(-6.95, -5.0), 0.52, 0.5], [Vector2(-2.0, -11.0), 0.46, 1.9]]


static func _dribbles(parent: Node3D, belly: Callable) -> void:
	for q in POTS: run_over(parent, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0].x, belly.call(q[0].x, q[0].y) - 0.08, q[0].y)), q[1])


## A big honey pot (frog_hut.gd _honey, [big]) that was filled in a hurry: it's come over the rim and it's still on its way down.
static func run_over(parent: Node3D, at: Transform3D, big: float) -> void:
	var side: Array = FROG.POT.slice(2, 12); side.reverse()
	for k in 6:
		var a := 0.4 + k * 1.05 + 0.3 * sin(k * 5.0); var way := Vector3(sin(a), 0, cos(a)); var end: float = [0.50, 1.02, 0.78, 0.40, 1.12, 0.66][k]; var line := PackedVector3Array(); var outs := PackedVector3Array()
		for i in side.size() * 4 - 3:
			var j := i / 4; var p: Vector2 = side[j].lerp(side[mini(j + 1, side.size() - 1)], (i % 4) / 4.0); if p.y < end and line.size() > 4: break
			var slope: Vector2 = side[mini(j + 1, side.size() - 1)] - side[maxi(j - 1, 0)]; var off := Vector2(-slope.y, slope.x).normalized(); line.append((way * p.x + Vector3.UP * p.y) * big); outs.append((way * off.x + Vector3.UP * off.y).normalized())
		var it: MeshInstance3D = LIQUID.dribble(line, outs, big * (0.17 + 0.05 * sin(k * 3.0)), k + int(big * 100.0)); it.transform = at; parent.add_child(it)


## One sort of cloth (shaders/cloth.gdshaderinc has the kinds), dyed.
static func _silk(kind: int, dye: Color, thread: Color, more := {}) -> ShaderMaterial:
	var key := var_to_str([kind, dye, thread, more])
	if not _cloths.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/silk.gdshader"); m.set_shader_parameter("sort_", kind); for q in [["dye", dye], ["thread", thread]]: var c: Color = q[1].srgb_to_linear(); m.set_shader_parameter(q[0], Vector3(c.r, c.g, c.b))
		for k in more: m.set_shader_parameter(k, more[k])
		_cloths[key] = m
	return _cloths[key]


## The old patchwork over his belly: really dropped on him, once (tools/land/cloth.py), and it's lain there since.
static func _quilt(parent: Node3D) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/quilt.gdshader"); m.set_shader_parameter("patches", load(AT + "quilt_patches.res")); var it := _part("PatchworkQuilt", load(AT + "quilt.res"), m); it.set_script(load("res://scripts/world/quilt_life.gd")); parent.add_child(it)


static func _wax(parent: Node3D, seat: Transform3D) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/old_wax.gdshader"); var it := _part("WaxThrone", load(AT + "throne.res"), m, seat); parent.add_child(it)
	var body := StaticBody3D.new(); body.name = "Body"; var cs := CollisionShape3D.new(); cs.shape = load(AT + "throne_solid.res"); body.add_child(cs); it.add_child(body)
	var red := Color("8e1d1a"); var gold := Color("c99437"); var place := Transform3D(Basis.from_scale(Vector3(0.84, 1.0, 0.84)), Vector3(0, 0.93, 0.18)); it.add_child(_part("Cushion", load(AT + "cushion.res"), _silk(9, red, gold, {"satin": 0.9, "worn": 0.35}), place))


## What moves: a silk throw that's slid off the arm of her seat, and two thin drapes on the frame that you walk through.
static func _silks(parent: Node3D, seat: Transform3D, belly: Callable) -> void:
	var hold := Node3D.new(); hold.name = "LiveSilks"; hold.transform = seat; parent.add_child(hold); var gold := Color("d0a04a")
	# what they lie on: the quilt and the throne near here, from above only
	var CAVE = load("res://scripts/world/queen_cave.gd"); var faces := PackedVector3Array(); var back := seat.affine_inverse(); var quilt: PackedVector3Array = CAVE._shell()
	for k in range(0, quilt.size(), 3):
		var t := [quilt[k], quilt[k + 1], quilt[k + 2]]; if t[0].distance_to(seat.origin) > 5.0: continue
		if (t[2] - t[0]).cross(t[1] - t[0]).y < 0.0: t.reverse()
		for q in t: faces.append(back * q)
	faces.append_array(load(AT + "throne_solid.res").get_faces()); hold.add_child(LIVE.rests(faces)); var on := [parent.find_child("TurtleStandingSurface", true, false), parent.get_node("WaxThrone/Body")]
	var down := func(u: float, v: float) -> Vector3:
		var d := v * 3.3; var x := 1.02 + minf(d, 0.30) + maxf(d - 0.30, 0.0) * 0.72; var y := maxf(1.40 - maxf(d - 0.30, 0.0) * 0.72, 0.18); var z := 0.78 - u * 1.05; var at := seat * Vector3(x, 0, z); return Vector3(x, maxf(y, belly.call(at.x, at.z) - seat.origin.y + 0.10), z)
	hold.add_child(LIVE.sheet(down, Vector2(1.05, 3.3), _silk(7, Color("23506b"), gold, {"satin": 0.8, "hem": 0.09, "worn": 0.15, "big": 1.3}), {"name": "SilkThrow", "pinned": func(_u, v): return v < 0.05, "gap": 0.12, "on": on}))
	for side in [-1.0, 1.0]:
		var hang := func(u: float, v: float) -> Vector3: return Vector3(side * (1.12 + 0.62 * u), 2.92 - 0.82 * u * u - v * 2.75, -0.72 + 0.22 * u + 0.05 * sin(u * 16.0) * (0.3 + v))
		hold.add_child(LIVE.sheet(hang, Vector2(1.25, 2.75), _silk(4, Color("7a2a1c"), Color("b98436"), {"satin": 0.55, "hem": 0.09, "through": 0.12, "worn": 0.35, "big": 1.2}), {"name": "Drape", "pinned": func(_u, v): return v < 0.01, "breeze": 0.5, "gap": 0.13, "on": on}))


## Comb, grown in a fan, bent round whoever's in front of it, ragged along its top.
static func _fan(half: float, high: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const N := 40; const M := 30; var lump := FastNoiseLite.new(); lump.seed = 4; lump.frequency = 1.1
	for j in M + 1:
		for i in N + 1:
			var x := lerpf(-half, half, float(i) / N) * 1.06; var y := high * 1.06 * j / M; var in_ := 1.0 - sqrt(pow(x / half, 2.0) + pow(maxf(y - high * 0.30, 0.0) / (high * 0.70), 2.0)) + 0.10 * lump.get_noise_2d(x, y)
			st.set_uv(Vector2(x, y)); st.set_uv2(Vector2(clampf(in_ * 3.2, 0.0, 1.0), 1.0)); st.add_vertex(Vector3(x, y, 0.34 * pow(absf(x) / half, 2.0) - 0.16 * pow(y / high, 2.0) + 0.05 * lump.get_noise_2d(x * 2.0 + 9.0, y * 2.0)))
	for j in M: for i in N: var k := j * (N + 1) + i; for q in [k, k + N + 1, k + 1, k + 1, k + N + 1, k + N + 2]: st.add_index(q)
	st.generate_normals(); return st.commit()


static func _draw(s, r: RandomNumberGenerator, look: Dictionary, _p: Dictionary, belly: Callable) -> void:
	_landing(s, r, Vector3(1.2, 7.88, -2.1), 0.0, belly); _landing(s, r, Vector3(-5.0, 8.05, -10.1), PI + 0.245, belly)
	var seat := Transform3D(Basis(Vector3.UP, FACES), Vector3(SEAT.x, belly.call(SEAT.x, SEAT.y), SEAT.y)); s.at = seat; _throne(s, r); _parasol(s, r)
	for q in POTS:                                   # two of the best, with a ribbon on
		s.at = Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0].x, belly.call(q[0].x, q[0].y) - 0.08, q[0].y)); FROG._honey(s, q[1], false)
	s.at = Transform3D(Basis(Vector3.UP, 0.25), Vector3(1.25, belly.call(1.25, -7.1) + 0.02, -7.1)); PIECES._room_low_table(s, Vector3.ONE, r, look)      # tea, for company
	if not s.low: GOODS._blunts(s, Vector3(0.34, 0.44, 0.18), r); GOODS._honey_jar(s, Vector3(-0.36, 0.44, 0.2), r); GOODS._baked(s, Vector3(0.0, 0.44, -0.2), r)
	for q in [Vector2(-3.05, -4.35), Vector2(-0.55, -8.4)]: s.at = Transform3D(Basis(Vector3.UP, r.randf() * 6.0), Vector3(q.x, belly.call(q.x, q.y) - 0.04, q.y)); _stand(s)
	s.at = Transform3D.IDENTITY


## Boards for a bridge to come down on: propped level on the shell, bridge side at the back (-z turned by [turn] is on to the belly).
static func _landing(s, r, top: Vector3, turn: float, belly: Callable) -> void:
	s.at = Transform3D(Basis(Vector3.UP, turn), top); var x := -1.25
	while x < 1.24: var wide: float = minf(r.randf_range(0.20, 0.30), 1.25 - x); s.another(); s.beam(Vector3(x + wide * 0.5, -0.035 + r.randf_range(-0.01, 0.01), 0.72 + r.randf_range(-0.07, 0.07)), Vector3(x + wide * 0.5, -0.035, -1.15 + r.randf_range(-0.16, 0.10)), wide - 0.02, 0.07, "floor"); x += wide
	for z in [0.50, -0.35]: s.beam(Vector3(-1.3, -0.16, z), Vector3(1.3, -0.16, z), 0.15, 0.18, "wood")
	for q in [Vector2(-1.1, 0.5), Vector2(1.1, 0.5), Vector2(0, 0.5), Vector2(-1.1, -0.35), Vector2(1.1, -0.35)]:
		var here: Vector3 = s.at * Vector3(q.x, 0, q.y); var gap: float = here.y - belly.call(here.x, here.z); if gap > 0.2: s.post(Vector3(q.x, -gap - 0.25, q.y), gap + 0.15, 0.085, "bark", 7)
	s.solid(Vector3(2.5, 0.20, 1.85), Vector3(0, -0.10, -0.21)); s.at = Transform3D.IDENTITY


## The driftwood frame round her seat, and what trims the cushion.
static func _throne(s, r) -> void:
	s.solid(Vector3(1.4, 0.34, 1.2), Vector3(0, 0.97, 0.15)); if s.low: return
	var cord: PackedVector3Array = load(AT + "cushion_cord.res").get_meta("cord"); for i in cord.size(): cord[i] = cord[i] * Vector3(0.845, 1, 0.845) + Vector3(0, 0.93, 0.18)
	s.tube(cord, 0.024, "rope", 7)
	for q in [Vector3(-0.66, 0.92, 0.72), Vector3(0.66, 0.92, 0.72)]: s.egg(q, Vector3(0.045, 0.045, 0.045), "gold"); s.tube(PackedVector3Array([q, q + Vector3(0, -0.06, 0.05), q + Vector3(0, -0.24, 0.07)]), PackedFloat32Array([0.026, 0.040, 0.052]), "rope", 9)
	# the frame: two old roots that meet over the top
	for side in [-1.0, 1.0]:
		var line: Array = FROG._smooth(PackedVector3Array([Vector3(side * 1.45, -0.3, -0.45), Vector3(side * 1.78, 0.9, -0.36), Vector3(side * 1.66, 2.0, -0.55), Vector3(side * 1.05, 2.86, -0.86), Vector3(side * 0.22, 3.16, -0.98), Vector3(side * -0.35, 3.42, -0.92), Vector3(side * -0.62, 3.86, -0.80)]), PackedFloat32Array([0.19, 0.15, 0.13, 0.115, 0.10, 0.07, 0.03]), 6)
		s.tube(line[0], line[1], "bark", 9)
		for q in [[8, Vector3(side * 0.5, 0.42, 0.16)], [16, Vector3(side * 0.55, 0.30, 0.10)], [22, Vector3(side * 0.30, 0.46, 0.22)]]: var from: Vector3 = line[0][q[0]]; s.tube(PackedVector3Array([from, from + q[1] * 0.5 + Vector3(0, 0.04, 0), from + q[1]]), PackedFloat32Array([0.07, 0.05, 0.02]), "bark", 7)
		for k in 3: var at: Vector3 = line[0][10 + k * 6]; s.tube(PackedVector3Array([at, at + Vector3(0, -0.30 - 0.12 * k, 0.06)]), PackedFloat32Array([0.05, 0.022]), "syrup", 7)
	s.egg(Vector3(0, 3.24, -0.90), Vector3(0.20, 0.23, 0.12), "gold"); s.egg(Vector3(0, 3.24, -0.79), Vector3(0.10, 0.12, 0.07), "syrup")


## Red silk on a crooked pole, gold round the edge, a bell on every rib.
static func _parasol(s, _r) -> void:
	var foot := Vector3(-1.30, -0.4, -1.35); var top := Vector3(0.10, 5.05, -0.35); s.tube(PackedVector3Array([foot, foot.lerp(top, 0.4) + Vector3(-0.18, 0, -0.06), foot.lerp(top, 0.75) + Vector3(-0.10, 0, 0), top]), PackedFloat32Array([0.075, 0.07, 0.06, 0.05]), "bamboo", 8); var ribs := 10; var n := ribs * (1 if s.low else 6)
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3(1, 0, 0.15).normalized(), 0.13), top); var rows := []; var under := []
	for j in 8:
		var t := j / 7.0; var line := PackedVector3Array()
		for i in n + 1: var a := TAU * i / n; var sag := pow(absf(sin(a * ribs * 0.5)), 0.8); var out := 2.15 * t * (1.0 - 0.055 * sag * t); line.append(Vector3(sin(a) * out, 0.16 - 0.92 * pow(t, 1.7) - 0.10 * sag * t * (1.0 - 0.3 * t), cos(a) * out))
		rows.append(line)
	s.sheet(rows, "cloth", true); under = rows.duplicate()
	for i in under.size():
		var l := PackedVector3Array(); for p in under[i]: l.append(p - Vector3(0, 0.012, 0))
		under[i] = l
	s.sheet(under, "cloth", false); s.egg(Vector3(0, 0.22, 0), Vector3(0.10, 0.16, 0.10), "gold")
	if not s.low:
		var hem := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for i in n + 1: var a := TAU * i / n; var p: Vector3 = rows[-1][i]; var wave := 0.03 * sin(a * ribs * 2.0); hem[0].append(p); hem[1].append(p + Vector3(sin(a) * (0.02 + wave), -0.15, cos(a) * (0.02 + wave))); hem[2].append(p + Vector3(sin(a) * (0.03 - wave), -0.27 - 0.05 * absf(sin(a * ribs)), cos(a) * (0.03 - wave)))
		s.sheet(hem, "knit_gold", true); var back := []
		for l in hem:
			var b := PackedVector3Array(); for p in l: b.append(p * Vector3(0.996, 1.0, 0.996))
			back.append(b)
		s.sheet(back, "knit_gold", false)
		for k in ribs:
			var a := TAU * k / ribs; var tip := Vector3(sin(a) * 2.13, -0.76, cos(a) * 2.13); s.tube(PackedVector3Array([Vector3(sin(a) * 0.1, 0.10, cos(a) * 0.1), Vector3(sin(a) * 1.2, -0.23, cos(a) * 1.2), tip]), 0.016, "bamboo", 5)
			s.tube(PackedVector3Array([tip, tip - Vector3(0, 0.36, 0)]), 0.007, "rope", 4); s.turned(PackedVector2Array([Vector2(0.075, 0), Vector2(0.066, 0.02), Vector2(0.050, 0.09), Vector2(0.032, 0.125), Vector2(0, 0.135)]), tip - Vector3(0, 0.48, 0), "gold", 10)
	s.at = was


## A brass bowl on three legs, for the good stuff to smoulder in.
static func _stand(s) -> void:
	for k in 3: var a := TAU * k / 3.0; s.tube(PackedVector3Array([Vector3(sin(a) * 0.30, -0.1, cos(a) * 0.30), Vector3(sin(a) * 0.13, 0.36, cos(a) * 0.13), Vector3(sin(a) * 0.24, 0.72, cos(a) * 0.24)]), PackedFloat32Array([0.026, 0.02, 0.024]), "bronze", 6)
	# beaten brass, gone brown; ash in it, embers, and what's smoking on top
	s.turned(PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.10, 0.012), Vector2(0.18, 0.045), Vector2(0.245, 0.10), Vector2(0.29, 0.17), Vector2(0.315, 0.225), Vector2(0.342, 0.236), Vector2(0.350, 0.250), Vector2(0.338, 0.262), Vector2(0.312, 0.252), Vector2(0.288, 0.215), Vector2(0.235, 0.165), Vector2(0, 0.150)]), Vector3(0, 0.62, 0), "bronze", 24); s.solid(Vector3(0.5, 0.9, 0.5), Vector3(0, 0.45, 0))
	if s.low: return
	for k in 3: var a := TAU * (k + 0.5) / 3.0; s.egg(Vector3(sin(a) * 0.300, 0.80, cos(a) * 0.300), Vector3(0.022, 0.022, 0.022), "gold", Basis.IDENTITY, 8, 6)
	s.turned(PackedVector2Array([Vector2(0.262, 0.0), Vector2(0.20, 0.030), Vector2(0.10, 0.052), Vector2(0, 0.058)]), Vector3(0, 0.80, 0), "gravel", 18)
	for k in 15: var a := k * 2.4; var far := 0.055 * sqrt(float(k)); s.another(); s.egg(Vector3(sin(a) * far, 0.862 - far * 0.17, cos(a) * far), Vector3(0.036, 0.022, 0.030) * (0.8 + 0.4 * fmod(k * 0.37, 1.0)), ["lantern", "dark", "bud", "dark", "bud"][k % 5], Basis(Vector3.UP, a), 7, 5)
	s.socket("smoke_%d" % s.sockets.size(), Vector3(0, 0.90, 0))
