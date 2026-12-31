extends "res://scripts/world/wonder_room.gd"
## Behind the lightning: a house, in pieces, in black smoke (docs/wonderland.md). It's the tiger's, who isn't in one piece either (docs/refs/wonderland-characters/tiger.jpg).
## There's nothing to stand on that anybody's not looking at. Look where you want to go, and what was there once comes back and lies down in front of you; turn round, and where you've been has gone.
## (Whoever's standing on something keeps it.) Fall, and there are two very large eyes down there, and it puts you back.
##
## The hard work: his face. It's stone, it was over the gate, it's in four bits, and each of them's on an island of its own at the end of a way that's in bits as well. They don't stay where they are when
## nobody's looking. Keep an eye on one till you've got there, or have somebody do that for you, and hit it: it flies home. When all four have, he's got a mouth again, and you can walk in.
## All the while a musical box does Two Tigers, without the lines that aren't there yet.

const MURK := preload("res://shaders/wonder_murk.gdshader")
const PUFF := preload("res://shaders/wonder_puff.gdshader")
const TIGER := preload("res://shaders/wonder_tiger.gdshader")
const MOONLIGHT := preload("res://shaders/wonder_moon.gdshader")
const PLUME := preload("res://scripts/props/smoke_plume.gd")
const HAND := {"from": 0.55, "up": 0.5, "hot": 0.25, "cool": 0.5, "grow": 0.26, "mix": 0.12, "stir": 1.1, "life": 1.9, "many": 54, "thick": 0.92, "thin": 0.55, "wisp": 1.0, "seen": 80.0, "glow": 0.0, "self": 0.05, "tint": Color("2b2340")}       # (what it picks you up with)
const HUB := Vector3(-50.0, 28.0, 57.0); const ROUND := 5.6            # the middle of it, and how far round that goes
const PORCH := Vector3(-34.2, 28.0, 43.7)                               # where the way in stops
const DOME_AT := Vector3(-52.0, 26.0, 57.0); const DOME := Vector3(21.6, 30.0, 20.6)
const SEA := 13.0                                                       # it's lying down there
const TO_FACE := Vector3(-0.767, 0.0, 0.643); const FAR := 10.6         # from the middle, which way he is; and how far
const SMALL := 0.42                                                     # (a bit of him that's lost is smaller than it was)
const MOON := HUB + TO_FACE * 15.0 + Vector3(0, 17.0, 0)
const DEN := HUB + TO_FACE * 14.7
const REACH := 8.6                                                      # this near, and looked at, and it comes
const PARTS := ["left", "right", "brow", "jaw"]
const LINES := {"left": "ONE HAS GOT\nNO EARS", "right": "ONE HAS GOT\nNO TAIL", "brow": "HOW STRANGE", "jaw": "HOW STRANGE"}
## Where each bit of him is to be found.
const ISLES := {"left": Vector3(-40.4, 33.4, 68.5), "right": Vector3(-51.9, 28.6, 72.3), "brow": Vector3(-50.7, 24.4, 42.6), "jaw": Vector3(-64.0, 32.5, 50.4)}; const WIDE := 2.9
## And how you'd get there, if it were: from, by way of, to; how many pieces it's in; what sort.
const WAYS := {"in": [Vector3(-35.8, 28.0, 45.1), Vector3(-41.6, 28.0, 47.0), Vector3(-45.7, 28.0, 53.4), 8, "boards"], "left": [Vector3(-44.4, 28.0, 56.5), Vector3(-35.6, 30.6, 58.4), Vector3(-39.2, 33.4, 65.8), 18, "stair"],
	"right": [Vector3(-50.7, 28.0, 62.6), Vector3(-47.4, 28.3, 66.0), Vector3(-51.4, 28.6, 69.6), 5, "hall"], "brow": [Vector3(-54.6, 28.0, 53.7), Vector3(-60.6, 26.0, 45.6), Vector3(-53.4, 24.4, 43.4), 9, "stones"], "jaw": [Vector3(-55.5, 28.0, 55.5), Vector3(-60.0, 30.0, 54.2), Vector3(-62.0, 32.5, 52.2), 5, "chairs"]}
const COLOURS := {"wood": Color("6d5138"), "trim": Color("4a3324"), "gold": Color("c0913a"), "cloth": Color("7c2524"), "banner": Color("8e2f28"), "quilt": Color("4a3f78"), "cloth_blue": Color("3a3c4c"), "label": Color("bfae84"), "red_paint": Color("a8341f"), "blue_paint": Color("434a5c"), "dark": Color("14101a"), "cream": Color("d9cda9"), "stone": Color("6e6d78"), "cliff": Color("77757e"), "moss": Color("4c5a44"), "glow": Color("ffb45a"), "rope": Color("8a7050"), "roof": Color("3c3d4a"), "copper": Color("8a5a38"), "paper": Color("d8c69a"), "clay": Color("8a5a40")}

var bits := []; var shards := {}; var face: Node3D; var stone: ShaderMaterial; var eyes: Eyes; var tune: Tune; var falls := 0; var carried := 0
var _murks := []; var _puffs: ShaderMaterial; var _moon: ShaderMaterial; var _signs := []; var _t := 0.0; var _turn := 0; var _after := -1.0; var _tap := 0.0; var _warm := 0.0; var _teeth := 0; var _seen_moon := false; var _lights := {}
var _stood := {}; var _held := {}; var _gold: MeshInstance3D; var _jaw_down := 0.0; var _toys: Node3D; var _mobile: Node3D; var _spares := []; var _glows := []; var _toy_bits := []


func _make() -> void:
	name = "SmokeRoom"; door = "gate"; process_physics_priority = 50; box = AABB(DOME_AT - DOME, DOME * 2.0); box = box.expand(Vector3(-15.0, 27.0, 31.6)); box.size.x = -15.0 - box.position.x; spot = DEN + TO_FACE * 0.4; _r.seed = 2
	air = {"mist": Color(0.046, 0.038, 0.070), "gloom": 0.62, "light": Color(0.60, 0.56, 0.92), "near": 12.0, "far": 74.0, "curve": 0.9}
	PLUME.KINDS["black hand"] = HAND; _smoke(); _way_in(); _middle(); for q in PARTS: _isle(q)
	for q in WAYS: _way(q)
	_house(); _his_face(); _den(); _lit()
	eyes = Eyes.new(); add_child(eyes); eyes.setup(self); tune = Tune.new(); add_child(tune); tune.setup(self)

## The way in's not a box: it goes round a corner, under the hall next door.
func inside(at: Vector3) -> bool:
	var p := at - place.global_position; if not box.has_point(p): return false
	if ((p - DOME_AT) / DOME).length() < 1.06: return true
	return p.x > -36.0 and p.z > 31.2 and p.z < 47.0 and p.y > 27.0 and p.y < 34.0


# -------------------------------------------------------------------------------------------------- smoke, and the moon

## ([sky]: it's drawn before anything else, and nothing gets cut off where it goes through it.)
static var _far_murk: Shader
func _murk(m: Mesh, called: String, heave := 0.0, sky := false) -> MeshInstance3D:
	if sky and _far_murk == null: _far_murk = Shader.new(); _far_murk.code = MURK.code.replace("render_mode unshaded,", "render_mode unshaded, depth_draw_never,")
	var p := ShaderMaterial.new(); p.shader = _far_murk if sky else MURK; p.render_priority = -100 if sky else 0; p.set_shader_parameter("dust", dust()); p.set_shader_parameter("moon", MOON); p.set_shader_parameter("heave", heave); _murks.append(p)
	var n := MeshInstance3D.new(); n.name = called; n.mesh = m; n.material_override = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n

func _smoke() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := 14; var round_ := 28
	var at := func(i: int, k: int) -> Vector3: return Vector3(cos(PI * (float(i) / rows - 0.5)) * cos(TAU * k / round_), sin(PI * (float(i) / rows - 0.5)), cos(PI * (float(i) / rows - 0.5)) * sin(TAU * k / round_))
	for i in rows:
		for k in round_:
			for q in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]: var v: Vector3 = at.call(q[0], q[1]); st.set_normal(-v); st.add_vertex(DOME_AT + v * DOME)
	_murk(st.commit(), "AllRound", 0.0, true); (_murks[0] as ShaderMaterial).set_shader_parameter("hole", Vector4(PORCH.x + 0.4, PORCH.y + 1.7, PORCH.z - 0.5, 2.9))
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var many := 14 if FINE.lite else 26
	for i in many:
		for k in many:
			for q in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]: st.set_normal(Vector3.UP); st.add_vertex(Vector3(DOME_AT.x + (q[0] / float(many) - 0.5) * 42.0, SEA, DOME_AT.z + (q[1] / float(many) - 0.5) * 40.0))
	_murk(st.commit(), "Under", 1.1, true); (_murks[1] as ShaderMaterial).render_priority = -99
	# lumps of it, between here and there
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; var quad := QuadMesh.new(); quad.size = Vector2(1, 1); mm.mesh = quad; var n := 34 if FINE.lite else 92; mm.instance_count = n; var r := RandomNumberGenerator.new(); r.seed = 12
	for i in n:
		var a := r.randf() * TAU; var far := r.randf_range(0.62, 0.95); var up := r.randf_range(-7.0, 20.0); var p := DOME_AT + Vector3(cos(a) * DOME.x * far, up, sin(a) * DOME.z * far); var big := r.randf_range(7.0, 13.0)
		if i % 4 == 0: p = HUB + Vector3(cos(a), 0, sin(a)) * r.randf_range(3.0, 15.0) + Vector3(0, r.randf_range(-9.0, -5.0), 0); big = r.randf_range(6.0, 10.0)
		if i % 9 == 0: p = PORCH.lerp(HUB, r.randf_range(0.1, 0.5)) + Vector3(r.randf_range(-7, 7), r.randf_range(3.5, 8), r.randf_range(-3, 3)); big = r.randf_range(5.0, 8.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * big), p)); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf_range(0.45, 0.92), clampf(1.25 - p.distance_to(MOON) / 34.0, 0.08, 1.0)))
	_puffs = ShaderMaterial.new(); _puffs.shader = PUFF; _puffs.set_shader_parameter("billow", load("res://assets/textures/weather/smoke_billow.png")); var m := MultiMeshInstance3D.new(); m.name = "Lumps"; m.multimesh = mm; m.material_override = _puffs; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(DOME_AT - DOME, DOME * 2.0); add_child(m)
	_moon = ShaderMaterial.new(); _moon.shader = MOONLIGHT; _moon.set_shader_parameter("dust", dust()); var q := QuadMesh.new(); q.size = Vector2(15.0, 15.0); var face_ := MeshInstance3D.new(); face_.name = "Moon"; face_.mesh = q; face_.material_override = _moon; face_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; face_.position = MOON
	face_.basis = Basis.looking_at(MOON - (HUB + Vector3(0, 2, 0)), Vector3.UP) * Basis(Vector3.BACK, 0.10); add_child(face_)


func _lit() -> void:
	var l := SpotLight3D.new(); l.name = "Moonlight"; l.look_at_from_position(MOON + Vector3(0, 1.0, 0), HUB - TO_FACE * 3.0, Vector3.UP); l.spot_range = 62.0; l.spot_angle = 52.0; l.spot_angle_attenuation = 0.5; l.spot_attenuation = 0.25; l.light_energy = 4.2; l.light_color = Color(0.72, 0.72, 1.0); l.shadow_enabled = not FINE.lite; l.shadow_blur = 1.4; l.shadow_bias = 0.22; l.shadow_normal_bias = 4.0; add_child(l)
	lamp(HUB + Vector3(3.7, 2.9, 2.2), Color(1.0, 0.62, 0.28), 1.5, 9.0); lamp(PORCH + Vector3(2.4, 3.0, -1.2), Color(0.62, 0.56, 1.0), 0.9, 9.0); lamp(Vector3(-19.5, 31.2, 36.4), Color(0.62, 0.56, 1.0), 0.8, 8.0)
	var l2 := lamp(DEN + Vector3(0, 3.6, 0), Color(1.0, 0.60, 0.24), 0.0, 9.5); _lights["den"] = [l2, 2.6]; var l3 := lamp(HUB + TO_FACE * 7.0 + Vector3(0, 4.0, 0), Color(1.0, 0.56, 0.20), 0.0, 13.0); _lights["mouth"] = [l3, 2.2]; var l4 := lamp(HUB + Vector3(0, 5.2, 0), Color(1.0, 0.66, 0.34), 0.0, 12.0); _lights["home"] = [l4, 2.4]


# ------------------------------------------------------------------------------------------------- what's always there

## Round, with ragged ends: boards over joists, [far] across from the middle.
static func _disc(s, r: RandomNumberGenerator, far: float) -> void:
	THINGS._deep(s); var w := 0.30; var n := int(far * 2.0 / w)
	for k in n:
		var x := -far + (k + 0.5) * w; var half := sqrt(maxf(far * far - x * x, 0.0)); var a := -half - r.randf_range(-0.25, 0.42); var b := half + r.randf_range(-0.25, 0.42); if b - a < 0.4: continue
		s.box(Vector3(w * 0.95, 0.09, b - a), Vector3(x, -0.045 - r.randf() * 0.012, (a + b) * 0.5), "wood")
	for z: float in [-0.72, -0.36, 0.0, 0.36, 0.72]: var half := sqrt(1.0 - z * z) * far * 0.97; s.box(Vector3(half * 2.0 + r.randf_range(-0.3, 0.5), 0.24, 0.16), Vector3(r.randf_range(-0.2, 0.2), -0.21, z * far), "trim")
	for k in 5: var a := r.randf() * TAU; var p := Vector3(cos(a), 0, sin(a)) * far * 0.6; s.beam(p + Vector3(0, -0.3, 0), p * 1.1 + Vector3(r.randf_range(-0.4, 0.4), -r.randf_range(0.9, 2.2), r.randf_range(-0.4, 0.4)), 0.17, 0.17, "trim")

func _round(at: Vector3, far: float) -> void: var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = far; c.shape.height = 0.4; c.position = at - Vector3(0, 0.2, 0); body.add_child(c, true)

static func _ring(far: float, many := 40) -> PackedVector2Array:
	var o := PackedVector2Array(); for k in many: o.append(Vector2(cos(TAU * k / many), sin(TAU * k / many)) * far)
	return o

func _way_in() -> void:
	var line := PackedVector3Array(); var way := [Vector3(-17.0, 28, 30.6), Vector3(-17.15, 28, 34.0), Vector3(-19.4, 28, 37.0), Vector3(-23.8, 28, 38.9), Vector3(-29.2, 28, 40.6), PORCH + Vector3(0.9, 0, -0.7)]
	var first: Vector3 = way[0]; line = THINGS.bent(way, 22); var rows := []; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size():
		var t := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized(); var side := t.cross(Vector3.UP).normalized(); var wide := lerpf(2.0, 2.9, i / float(line.size() - 1)); var row := []
		for k in 17: var a := TAU * k / 16.0; row.append(line[i] + Vector3(0, 1.75, 0) + side * cos(a) * wide + Vector3.UP * sin(a) * wide * 1.12)
		rows.append(row)
	for i in rows.size() - 1:
		for k in 16:
			var mid := line[i] + Vector3(0, 1.75, 0)
			for q in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]: var v: Vector3 = rows[q[0]][q[1]]; st.set_normal((mid - v).normalized()); st.add_vertex(v)
	_murk(st.commit(), "WayIn"); (_murks[_murks.size() - 1] as ShaderMaterial).set_shader_parameter("moon", PORCH + Vector3(1.5, 6.0, -1.0)); var last := line[line.size() - 1]
	THINGS.own(self, "in smoke way in", func(s, r: RandomNumberGenerator, _l, _p):
		THINGS._deep(s)
		for i in line.size() - 1:
			var a := line[i] - first; var b := line[i + 1] - first; var t := (b - a).normalized(); var turn := Basis(Vector3.UP, atan2(t.x, t.z)); var many := maxi(int(a.distance_to(b) / 0.31), 1)
			for k in many: s.box(Vector3(r.randf_range(2.9, 3.5), 0.09, a.distance_to(b) / many * 0.95), a.lerp(b, (k + 0.5) / many) + Vector3(0, -0.05, 0), "wood", turn * Basis(Vector3.UP, r.randf_range(-0.03, 0.03)))
			s.box(Vector3(1.25, 0.025, a.distance_to(b) + 0.10), (a + b) * 0.5 + Vector3(0, 0.008, 0), "cloth", turn); for e: float in [-1.0, 1.0]: s.box(Vector3(0.05, 0.03, a.distance_to(b) + 0.10), (a + b) * 0.5 + turn.x * e * 0.55 + Vector3(0, 0.010, 0), "gold", turn)
		for q in [[4, 0.06], [10, -0.10], [16, 0.13]]:                                   # doorways, without doors, and by now without walls
			var i: int = q[0]; var a := line[i] - first; var t := (line[i + 1] - line[i]).normalized(); var turn := Basis(Vector3.UP, atan2(t.x, t.z)) * Basis(Vector3.BACK, q[1])
			for e: float in [-1.0, 1.0]: s.box(Vector3(0.20, 3.1, 0.24), a + turn * Vector3(e * 1.42, 1.55, 0), "trim", turn)
			s.box(Vector3(3.3, 0.24, 0.28), a + turn * Vector3(0, 3.15, 0), "trim", turn); s.box(Vector3(2.6, 0.06, 0.30), a + turn * Vector3(0, 3.0, 0), "gold", turn)
		, first, 0.0, 90.0, COLOURS, "WayInFloor")
	for i in line.size() - 1: var a := line[i]; var b := line[i + 1]; var t := (b - a).normalized(); solid(Vector3(3.0, 0.4, a.distance_to(b) + 0.5), (a + b) * 0.5 - Vector3(0, 0.2, 0), Basis(Vector3.UP, atan2(t.x, t.z)))
	for i in range(0, line.size() - 1):                                                  # (you can lean on this smoke: there's rock behind it)
		var a := line[i]; var b := line[i + 1]; var t := (b - a).normalized(); var side := t.cross(Vector3.UP).normalized(); var w := lerpf(2.0, 2.7, i / float(line.size() - 1))
		for e: float in [-1.0, 1.0]: solid(Vector3(0.4, 4.4, a.distance_to(b) + 0.7), (a + b) * 0.5 + side * e * w + Vector3(0, 2.0, 0), Basis(Vector3.UP, atan2(t.x, t.z)))
	_round(PORCH, 2.3); THINGS.own(self, "in smoke porch", func(s, r, _l, _p): _disc(s, r, 2.3), PORCH, 0.6, 90.0, COLOURS, "Porch")
	_notice(last + Vector3(-0.2, 0, -1.9) + Vector3(-1.2, 0, 0.3), 0.55, "MIND WHAT YOU'RE\nLOOKING AT.\nIT MINDS IF\nYOU DON'T.", 0.0036)


## Round, ribbed, a cap and a tassel: its foot at [at], [far] across from the middle.
static func _paper_lantern(s, at: Vector3, far: float) -> void:
	var o := PackedVector2Array(); for k in 9: var a := PI * (0.10 + 0.80 * k / 8.0); o.append(Vector2(sin(a) * far, (0.5 - 0.5 * cos(a)) * far * 1.62))
	s.turned(o, at, "glow", 18); for k in 7: s.tube(_flat_hoop(o[k + 1].x + 0.003, at + Vector3(0, o[k + 1].y, 0)), far * 0.018, "trim", 4)
	for y: float in [0.02, 1.60]: s.turned(PackedVector2Array([Vector2(far * 0.36, -0.03), Vector2(far * 0.38, 0.0), Vector2(far * 0.34, 0.04)]), at + Vector3(0, y * far, 0), "dark", 14)
	s.tube(PackedVector3Array([at, at - Vector3(0, far * 0.5, 0)]), far * 0.03, "red_paint", 5); s.tube(PackedVector3Array([at - Vector3(0, far * 0.5, 0), at - Vector3(0, far * 1.1, 0)]), PackedFloat32Array([far * 0.05, far * 0.09]), "cloth", 7)
static func _flat_hoop(far: float, mid: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array(); for k in 19: o.append(mid + Vector3(cos(TAU * k / 18.0), 0, sin(TAU * k / 18.0)) * far)
	return o

## A board on a stick.
func _notice(at: Vector3, turn: float, text: String, size := 0.0046) -> Node3D:
	var n: Node3D = THINGS.own(self, "in smoke notice", func(s, _r1, _l, _p): THINGS._deep(s); s.box(Vector3(0.11, 2.0, 0.09), Vector3(0, 1.0, -0.07), "trim", Basis(Vector3.BACK, 0.03)); for k in 4: s.box(Vector3(1.78 - 0.06 * (k % 3), 0.29, 0.05), Vector3(0.03 * (k % 2), 1.98 - k * 0.30, 0), "wood", Basis(Vector3.BACK, 0.03 - 0.025 * k)), at, turn, 60.0, COLOURS, "Notice")
	var l := THINGS.says(n, text, Vector3(0, 1.53, 0.036), size, Color(0.86, 0.80, 0.66), 34.0); l.shaded = true; l.font = load("res://assets/ui/roster_cards/Caveat_700Bold.ttf"); l.font_size = 88; l.line_spacing = -24.0; l.rotation.z = 0.02; return n


## It was somebody's nursery.
func _middle() -> void:
	THINGS.own(self, "in smoke middle", func(s, r, _l, _p): _disc(s, r, ROUND), HUB, 0.4, 120.0, COLOURS, "Middle"); _round(HUB, ROUND)
	THINGS.own(self, "in smoke rug", func(s, r: RandomNumberGenerator, _l, _p):
		THINGS._deep(s); s.slab(_ring(3.7), 0.0, 0.030, "cloth"); s.slab(_ring(3.45), 0.0, 0.036, "gold"); s.slab(_ring(3.36), 0.0, 0.042, "cloth_blue"); s.slab(_ring(2.3), 0.0, 0.048, "gold"); s.slab(_ring(2.2), 0.0, 0.054, "cloth")
		for k in 16: var a := TAU * k / 16.0 + r.randf_range(-0.05, 0.05); var o := Vector2(cos(a), sin(a)); var n := Vector2(-o.y, o.x); s.slab(PackedVector2Array([o * 3.30 - n * 0.17, o * 2.38 + n * 0.10, o * 3.30 + n * 0.17]) if k % 2 else PackedVector2Array([o * 2.36 - n * 0.15, o * 3.2 - n * 0.06, o * 2.36 + n * 0.15]), 0.0, 0.047, "dark" if k % 2 else "banner")
		for k in 40: var a := TAU * k / 40.0; var o := Vector3(cos(a), 0, sin(a)); s.box(Vector3(0.05, 0.02, 0.26), o * 3.80 + Vector3(0, 0.010, 0), "gold", Basis(Vector3.UP, PI / 2 - a + r.randf_range(-0.3, 0.3)))
		, HUB, 0.0, 90.0, COLOURS, "Rug")
	# who's pointing at whom
	var post: Node3D = THINGS.own(self, "in smoke post", func(s, _r1, _l, _p):
		THINGS._deep(s); s.box(Vector3(0.17, 3.5, 0.17), Vector3(0, 1.75, 0), "trim", Basis(Vector3.BACK, 0.035)); s.box(Vector3(0.95, 0.09, 0.09), Vector3(0.36, 3.42, 0), "trim", Basis(Vector3.BACK, 0.10)); _paper_lantern(s, Vector3(0.75, 2.80, 0), 0.27); s.tube(PackedVector3Array([Vector3(0.75, 3.22, 0), Vector3(0.75, 3.44, 0)]), 0.012, "dark", 5)
		for k in 5: s.box(Vector3(0.35 + 0.1 * (k % 2), 0.12, 0.35), Vector3(0.0, 0.06 + 0.0 * k, 0), "stone", Basis(Vector3.UP, k * 0.6))
		, HUB + Vector3(3.3, 0, 2.5), 0.4, 90.0, COLOURS, "Signpost")
	solid(Vector3(0.4, 3.4, 0.4), HUB + Vector3(3.3, 1.7, 2.5))
	for q in [["TWO TIGERS", 2.75, 0.0], ["TWO TIGERS", 2.28, 1.4], ["RUNNING FAST", 1.80, -1.7]]:
		var arm := Node3D.new(); arm.name = "Arm"; arm.position = post.position + Vector3(0.05, q[1], 0); add_child(arm, true); arm.rotation.y = q[2]
		THINGS.own(arm, "in smoke arm", func(s, _r1, _l, _p): THINGS._deep(s); s.box(Vector3(0.05, 0.33, 1.35), Vector3(0.10, 0, 0.50), "wood"); s.box(Vector3(0.05, 0.235, 0.235), Vector3(0.10, 0, 1.17), "wood", Basis(Vector3.RIGHT, PI / 4)); s.box(Vector3(0.012, 0.22, 0.9), Vector3(0.128, 0, 0.45), "label"); s.box(Vector3(0.012, 0.22, 0.9), Vector3(0.072, 0, 0.45), "label"), Vector3.ZERO, 0.0, 60.0, COLOURS, "Board")
		for e: float in [-1.0, 1.0]: var l := THINGS.says(arm, q[0], Vector3(0.10 + e * 0.036, 0, 0.45), 0.0021 if q[0].length() < 11 else 0.0018, Color("2a1a12"), 30.0); l.rotation.y = e * PI / 2
		_signs.append(arm)
	# the box, and the two of them on it, going round and round. One of them's got no ears, and one of them's got no tail
	var at := HUB + Vector3(-1.5, 0, -3.6); THINGS.own(self, "in smoke box", func(s, _r1, _l, _p):
		THINGS._deep(s); for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: s.beam(Vector3(q[0] * 0.42, 0, q[1] * 0.42), Vector3(q[0] * 0.30, 0.62, q[1] * 0.30), 0.09, 0.09, "trim")
		s.box(Vector3(1.0, 0.08, 1.0), Vector3(0, 0.65, 0), "trim"); s.box(Vector3(0.92, 0.40, 0.92), Vector3(0, 0.89, 0), "red_paint"); s.box(Vector3(0.98, 0.05, 0.98), Vector3(0, 1.10, 0), "gold"); s.box(Vector3(0.98, 0.05, 0.98), Vector3(0, 0.71, 0), "gold"); s.slab(_ring(0.42, 28), 1.12, 1.15, "dark")
		for e: float in [-1.0, 1.0]: s.box(Vector3(0.6, 0.02, 0.012), Vector3(0, 0.90, e * 0.463), "gold"); s.box(Vector3(0.012, 0.02, 0.6), Vector3(e * 0.463, 0.90, 0), "gold")
		s.tube(PackedVector3Array([Vector3(0.46, 0.9, 0), Vector3(0.66, 0.9, 0)]), 0.022, "gold", 6)
		, at, 0.5, 70.0, COLOURS, "MusicalBox"); solid(Vector3(1.0, 1.15, 1.0), at + Vector3(0, 0.575, 0), Basis(Vector3.UP, 0.5))
	_toys = Node3D.new(); _toys.name = "TwoTigers"; _toys.position = at + Vector3(0, 1.15, 0); add_child(_toys)
	for k in 2:
		var toy := Node3D.new(); toy.name = "Toy"; toy.position = Vector3(0.27 * (1 - 2 * k), 0, 0); toy.rotation.y = PI * k; _toys.add_child(toy, true); THINGS.own(toy, "in toy tiger", _toy.bind("body"), Vector3.ZERO, 0.0, 40.0, {"clay": Color("d07a2a"), "copper": Color("d07a2a"), "red_paint": Color("d2761f"), "cream": Color("ead9b0")}, "Body")
		for q in ["ears", "tail"]: var n: Node3D = THINGS.own(toy, "in toy " + q, _toy.bind(q), Vector3.ZERO, 0.0, 40.0, {"red_paint": Color("d2761f")}, q.capitalize()); n.visible = (q == "ears") == (k == 1); if not n.visible: _toy_bits.append(n)

## A tin tiger, running (along +z).
static func _toy(s, _r1, _l, _p, what: String) -> void:
	THINGS._deep(s)
	match what:
		"body":
			s.egg(Vector3(0, 0.17, 0), Vector3(0.075, 0.075, 0.15), "red_paint", Basis.IDENTITY, 12, 8); s.egg(Vector3(0, 0.235, 0.17), Vector3(0.075, 0.07, 0.07), "red_paint", Basis.IDENTITY, 12, 8); s.egg(Vector3(0, 0.215, 0.23), Vector3(0.035, 0.026, 0.025), "cream", Basis.IDENTITY, 8, 6)
			for q in [[-0.09, 0.066], [-0.03, 0.078], [0.03, 0.078], [0.08, 0.070]]: s.tube(_hoop(q[1] + 0.002, Vector3(0, 0.17, q[0])), 0.008, "dark", 4)
			for q in [[0.045, 0.10, 0.20], [-0.045, 0.10, 0.17], [0.045, -0.10, -0.19], [-0.045, -0.10, -0.16]]: s.beam(Vector3(q[0], 0.14, q[1]), Vector3(q[0], 0.01, q[2]), 0.035, 0.035, "red_paint")
			for e: float in [-1.0, 1.0]: s.egg(Vector3(e * 0.032, 0.255, 0.228), Vector3(0.013, 0.016, 0.008), "dark", Basis.IDENTITY, 6, 5)
		"ears": for e: float in [-1.0, 1.0]: s.egg(Vector3(e * 0.05, 0.305, 0.16), Vector3(0.026, 0.028, 0.012), "red_paint", Basis.IDENTITY, 8, 6)
		"tail": s.tube(THINGS.bent([Vector3(0, 0.19, -0.14), Vector3(0, 0.24, -0.22), Vector3(0, 0.33, -0.22), Vector3(0, 0.37, -0.28)], 8), 0.013, "red_paint", 6)
static func _hoop(far: float, mid: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array(); for k in 13: o.append(mid + Vector3(cos(TAU * k / 12.0), sin(TAU * k / 12.0), 0) * far)
	return o


## An island: what's left of a room, with one thing in it.
func _isle(what: String) -> void:
	var at: Vector3 = ISLES[what]; THINGS.own(self, "in smoke isle", func(s, r, _l, _p): _disc(s, r, WIDE), at, PARTS.find(what) * 1.3, 110.0, COLOURS, "Isle_" + what); _round(at, WIDE)
	var out := ((at - HUB) * Vector3(1, 0, 1)).normalized(); var side := Vector3.UP.cross(out); var turn := atan2(-out.x, -out.z); _notice(at + side * 2.0 + out * 0.7, turn - 0.35, LINES[what], 0.0043)
	match what:
		"left":                                                         # a door. There's nothing behind it either
			THINGS.own(self, "in smoke doorway", func(s, _r1, _l, _p):
				THINGS._deep(s); for e: float in [-1.0, 1.0]: s.box(Vector3(0.18, 2.9, 0.22), Vector3(e * 0.85, 1.45, 0), "red_paint"); s.box(Vector3(0.05, 2.8, 0.26), Vector3(e * 0.72, 1.4, 0), "gold")
				s.box(Vector3(2.2, 0.26, 0.30), Vector3(0, 2.98, 0), "red_paint"); s.box(Vector3(2.5, 0.10, 0.42), Vector3(0, 3.16, 0), "roof"); s.at = Transform3D(Basis(Vector3.UP, -1.1), Vector3(-0.70, 0, 0)); s.box(Vector3(1.38, 2.74, 0.07), Vector3(0.70, 1.39, 0), "red_paint")
				for i in 3: for k in 4: s.egg(Vector3(0.30 + i * 0.40, 0.55 + k * 0.56, 0.045), Vector3(0.045, 0.045, 0.03), "gold", Basis.IDENTITY, 8, 5)
				s.at = Transform3D.IDENTITY
				, at + out * 2.0, turn, 90.0, COLOURS, "Doorway")
			solid(Vector3(0.25, 2.9, 0.3), at + out * 2.0 + side * 0.85 + Vector3.UP * 1.45, Basis(Vector3.UP, turn)); solid(Vector3(0.25, 2.9, 0.3), at + out * 2.0 - side * 0.85 + Vector3.UP * 1.45, Basis(Vector3.UP, turn))
		"right":                                                        # a clock. It's stopped at the same time as all the others
			THINGS.own(self, "in smoke clock", func(s, _r1, _l, _p):
				THINGS._deep(s); s.box(Vector3(0.95, 0.4, 0.55), Vector3(0, 0.2, 0), "trim"); s.box(Vector3(0.72, 1.7, 0.42), Vector3(0, 1.25, 0), "wood"); s.box(Vector3(0.44, 1.35, 0.03), Vector3(0, 1.25, 0.215), "dark"); s.box(Vector3(0.95, 0.95, 0.52), Vector3(0, 2.55, 0), "trim"); s.box(Vector3(1.12, 0.10, 0.62), Vector3(0, 3.06, 0), "gold")
				s.tube(PackedVector3Array([Vector3(0.05, 1.85, 0.24), Vector3(0.09, 0.95, 0.24)]), 0.012, "gold", 5); s.egg(Vector3(0.09, 0.92, 0.245), Vector3(0.11, 0.11, 0.02), "gold", Basis.IDENTITY, 14, 6)
				s.egg(Vector3(0, 2.55, 0.26), Vector3(0.38, 0.38, 0.03), "cream", Basis.IDENTITY, 24, 6); s.beam(Vector3(0, 2.55, 0.30), Vector3(0.19, 2.44, 0.30), 0.03, 0.015, "dark"); s.beam(Vector3(0, 2.55, 0.30), Vector3(0, 2.86, 0.30), 0.024, 0.015, "dark")
				, at + out * 2.05 - side * 0.5, turn + 0.15, 90.0, COLOURS, "Clock"); solid(Vector3(1.0, 3.0, 0.6), at + out * 2.05 - side * 0.5 + Vector3.UP * 1.5, Basis(Vector3.UP, turn + 0.15))
		"brow":                                                         # a bit of the garden: windmills, that go round when there's no wind
			for k in 5:
				var p := at + out * (2.2 - 0.3 * (k % 2)) + side * (k - 2.0) * 0.85; var stick: Node3D = THINGS.own(self, "in smoke stick", func(s, _r1, _l, _p): THINGS._deep(s); s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.02, 1.5, 0)]), 0.022, "trim", 5), p, turn, 60.0, COLOURS, "Stick"); stick.scale = Vector3.ONE * (0.8 + 0.12 * (k * 3 % 5))
				var mill: Node3D = THINGS.own(stick, "in smoke mill %d" % (k % 2), func(s, _r1, _l, _p):
					THINGS._deep(s); for i in 4: s.at = Transform3D(Basis(Vector3.BACK, i * PI / 2), Vector3.ZERO); s.tri(Vector3.ZERO, Vector3(0.42, 0.0, 0.0), Vector3(0.30, 0.34, 0.07), "banner" if k % 2 else "paper"); s.tri(Vector3(0.30, 0.34, 0.07), Vector3(0.42, 0.0, 0.0), Vector3.ZERO, "banner" if k % 2 else "paper")
					s.at = Transform3D.IDENTITY; s.egg(Vector3(0, 0, 0.04), Vector3(0.05, 0.05, 0.04), "gold", Basis.IDENTITY, 8, 5)
					, Vector3(0.02, 1.5, 0.05), 0.0, 60.0, COLOURS, "Windmill"); _spares.append([mill, 0.6 + 0.5 * k, k])
		"jaw":                                                          # the bed. Somebody's still in it, or that's how it looks
			THINGS.own(self, "in smoke bed", func(s, _r1, _l, _p):
				THINGS._deep(s); for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: s.box(Vector3(0.13, 2.5, 0.13), Vector3(q[0] * 1.05, 1.25, q[1] * 0.62), "trim"); s.egg(Vector3(q[0] * 1.05, 2.56, q[1] * 0.62), Vector3(0.09, 0.11, 0.09), "gold", Basis.IDENTITY, 8, 6)
				s.box(Vector3(2.15, 0.22, 1.28), Vector3(0, 0.42, 0), "wood"); s.box(Vector3(2.0, 0.20, 1.16), Vector3(0, 0.60, 0), "cream"); s.egg(Vector3(0.20, 0.72, 0.02), Vector3(0.78, 0.24, 0.46), "quilt", Basis.IDENTITY, 18, 10); s.egg(Vector3(-0.72, 0.78, 0), Vector3(0.24, 0.11, 0.40), "cream", Basis.IDENTITY, 12, 8)
				for e: float in [-1.0, 1.0]: s.box(Vector3(2.2, 0.10, 0.10), Vector3(0, 2.45, e * 0.62), "trim"); s.box(Vector3(0.10, 0.10, 1.3), Vector3(e * 1.05, 2.45, 0), "trim")
				for k in 4: s.quad(Vector3(-1.0 + k * 0.52, 2.42, -0.66), Vector3(-0.56 + k * 0.52, 2.42, -0.66), Vector3(-0.60 + k * 0.52, 1.3 + 0.35 * (k % 2), -0.70), Vector3(-0.96 + k * 0.52, 1.2 + 0.2 * (k % 3), -0.70), "cloth"); s.quad(Vector3(-0.56 + k * 0.52, 2.42, -0.66), Vector3(-1.0 + k * 0.52, 2.42, -0.66), Vector3(-0.96 + k * 0.52, 1.2 + 0.2 * (k % 3), -0.70), Vector3(-0.60 + k * 0.52, 1.3 + 0.35 * (k % 2), -0.70), "cloth")
				, at + out * 1.95 - side * 0.35, turn, 90.0, COLOURS, "Bed"); solid(Vector3(2.2, 0.75, 1.3), at + out * 1.95 - side * 0.35 + Vector3.UP * 0.37, Basis(Vector3.UP, turn))


# --------------------------------------------------------------------------------------- what's only there while it's seen

static func curve(w: Array, many := 48) -> PackedVector3Array:
	var o := PackedVector3Array(); for k in many + 1: var t := k / float(many); o.append((w[0] as Vector3) * (1 - t) * (1 - t) + (w[1] as Vector3) * 2 * t * (1 - t) + (w[2] as Vector3) * t * t)
	return o
## So far along that, in metres: [where, which way it's going].
static func along(line: PackedVector3Array, far: float) -> Array:
	for i in line.size() - 1:
		var d := line[i].distance_to(line[i + 1]); if far <= d or i == line.size() - 2: var way := (line[i + 1] - line[i]).normalized(); return [line[i] + way * far, way]
		far -= d
	return [line[0], Vector3.FORWARD]

func _way(what: String) -> void:
	var w: Array = WAYS[what]; var line := curve(w); var long := 0.0; for i in line.size() - 1: long += line[i].distance_to(line[i + 1])
	var many: int = w[3]; var each := long / many; var sort: String = w[4]
	for k in many:
		var q := along(line, (k + 0.5) * each); var at: Vector3 = q[0]; var way: Vector3 = ((q[1] as Vector3) * Vector3(1, 0, 1)).normalized(); var home := Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at); var rise: float = (w[2].y - w[0].y) / many
		match sort:
			"boards": _bit("in bit boards %d" % (k % 3), _boards.bind(k % 3), home, Vector3(2.5, 0.35, each + 0.12), 0.0); if k % 3 == 1: _bit("in bit scrap %d" % (k % 2), _scrap.bind(k % 2), home * Transform3D(Basis.IDENTITY, Vector3(1.5 if k % 2 else -1.5, 0, 0)), Vector3.ZERO)
			"stair":
				home.origin.y = w[0].y + rise * (k + 0.5); _bit("in bit step %d" % (k % 3), _step_.bind(k % 3), home, Vector3(2.2, 0.35, each / cos(atan(rise / each)) + 0.14), -atan(rise / each))
			"hall":
				_bit("in bit boards %d" % (k % 3), _boards.bind(k % 3), home, Vector3(2.5, 0.35, each + 0.14), -atan(rise / each))
				for e: float in [-1.0, 1.0]: _bit("in bit wall %d" % ((k * 2 + int(e > 0.0)) % 4), _wall.bind((k * 2 + int(e > 0.0)) % 4), home * Transform3D(Basis(Vector3.UP, -e * PI / 2), Vector3(e * 1.35, 0, 0)), Vector3.ZERO)
			"stones": home.origin.y = w[0].y + rise * (k + 0.8); home.basis = Basis(Vector3.UP, k * 1.7); _bit("in bit stone %d" % (k % 3), _stone_.bind(k % 3), home, Vector3(1.75, 0.35, 1.75), 0.0); if k % 3 == 1: _bit("in bit post", _lamp_post, home * Transform3D(Basis.IDENTITY, Vector3(1.35, -0.2, 0)), Vector3.ZERO)
			"chairs": home.origin.y = w[0].y + 0.75 * (k + 1); home.basis = Basis(Vector3.UP, home.basis.get_euler().y + [0.2, -0.3, 0.1, 0.5, -0.1][k]); _bit("in bit chair %d" % k, _chair.bind(k), home, [Vector3(1.5, 0.75, 1.1), Vector3(1.7, 0.6, 1.5), Vector3(1.6, 1.0, 1.6), Vector3(1.75, 1.1, 1.2), Vector3(1.6, 1.7, 1.2)][k], 0.0)

## One of them. How big it is to stand on (nothing: it's only to look at), and how steep.
func _bit(key: String, draw: Callable, home: Transform3D, size: Vector3, steep := 0.0, far := 0.0) -> Bit:
	var b := Bit.new(); add_child(b, true); var n := bits.size(); var out := ((home.origin - HUB) * Vector3(1, 0, 1)).normalized(); if out.length() < 0.5: out = Vector3.RIGHT
	var side := Vector3.UP.cross(out) * (1.0 if n % 2 else -1.0); var gone := home.origin + side * _r.randf_range(2.4, 5.0) + out * _r.randf_range(-0.6, 2.2) + Vector3(0, _r.randf_range(-3.4, 3.0), 0) if far == 0.0 else home.origin + out * far + side * _r.randf_range(-1.5, 1.5) + Vector3(0, _r.randf_range(-1.0, 5.0), 0)
	b.setup(self, home, Transform3D(home.basis * Basis(Vector3(_r.randf_range(-1, 1), _r.randf_range(-0.6, 0.6), _r.randf_range(-1, 1)).normalized(), _r.randf_range(0.7, 2.2)), gone), size, steep, n); THINGS.own(b, key, draw, Vector3.ZERO, 0.0, 80.0, COLOURS, "Look"); bits.append(b); return b

static func _boards(s, r: RandomNumberGenerator, _l, _p, _n: int) -> void:
	THINGS._deep(s); for k in 6: var a: float = -r.randf_range(1.05, 1.42); var b: float = r.randf_range(1.05, 1.42); s.box(Vector3(b - a, 0.09, 0.275), Vector3((a + b) * 0.5, -0.045 - 0.01 * r.randf(), -0.725 + k * 0.29), "wood", Basis(Vector3.UP, r.randf_range(-0.012, 0.012)))
	for e: float in [-0.75, 0.75]: s.box(Vector3(0.13, 0.20, 1.9 + r.randf_range(-0.2, 0.3)), Vector3(e, -0.19, 0), "trim")
	s.box(Vector3(1.25, 0.022, 1.74), Vector3(0, 0.008, 0), "cloth"); for e: float in [-1.0, 1.0]: s.box(Vector3(0.05, 0.026, 1.74), Vector3(e * 0.55, 0.010, 0), "gold")
static func _step_(s, r: RandomNumberGenerator, _l, _p, n: int) -> void:
	THINGS._deep(s); s.box(Vector3(2.25, 0.08, 0.90), Vector3(0, 0.0, 0), "wood"); s.box(Vector3(2.1, 0.24, 0.05), Vector3(0, -0.15, -0.36), "trim"); s.box(Vector3(0.95, 0.02, 0.91), Vector3(0, 0.046, 0), "cloth"); s.box(Vector3(0.95, 0.24, 0.02), Vector3(0, -0.13, -0.395), "cloth"); for e: float in [-1.0, 1.0]: s.box(Vector3(0.045, 0.024, 0.91), Vector3(e * 0.43, 0.048, 0), "gold"); s.beam(Vector3(e * 1.02, -0.42, -0.52), Vector3(e * 1.02, -0.06, 0.52), 0.09, 0.22, "trim")
	var e := 1.0; s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.05, 0.1), Vector2(0.028, 0.16), Vector2(0.055, 0.42), Vector2(0.026, 0.72), Vector2(0.045, 0.86)]), Vector3(e * 1.03, 0.04, 0), "red_paint", 7)
	if n != 1: s.beam(Vector3(e * 1.03, 0.76, -0.46), Vector3(e * 1.03, 1.08, 0.46), 0.10, 0.08, "trim")
	else: s.box(Vector3(0.03, 0.03, 0.03), Vector3(e * 1.03, 0.95, r.randf() * 0.1), "trim")
static func _wall(s, r: RandomNumberGenerator, _l, _p, n: int) -> void:
	THINGS._deep(s); var tops := []; for k in 6: tops.append(r.randf_range(2.2, 3.1) - 0.10 * absf(k - 2.5))
	for k in 5:
		for back: bool in [false, true]:
			var x := -0.85 + k * 0.34; var z := -0.02 if back else 0.02; var a := Vector3(x, 0.55, z); var b := Vector3(x + 0.34, 0.55, z); var c := Vector3(x + 0.34, tops[k + 1], z); var d := Vector3(x, tops[k], z)
			if back: s.quad(b, a, d, c, "wood")
			else: s.quad(a, b, c, d, "blue_paint")
	for k in 9: var x := -0.80 + k * 0.20; s.box(Vector3(0.018, minf(tops[mini(k * 5 / 8, 5)], tops[mini(k * 5 / 8 + 1, 5)]) - 0.62, 0.006), Vector3(x, 0.55 + (minf(tops[mini(k * 5 / 8, 5)], tops[mini(k * 5 / 8 + 1, 5)]) - 0.62) * 0.5, 0.024), "gold")
	s.box(Vector3(1.78, 0.56, 0.07), Vector3(0, 0.28, 0), "wood"); s.box(Vector3(1.82, 0.07, 0.11), Vector3(0, 0.58, 0), "trim"); s.box(Vector3(1.82, 0.09, 0.10), Vector3(0, 0.05, 0), "trim")
	if n == 3: _paper_lantern(s, Vector3(0, 1.70, 0.19), 0.15); s.beam(Vector3(0, 1.66, 0.02), Vector3(0, 1.70, 0.17), 0.03, 0.03, "gold"); return
	var tip := Basis(Vector3.BACK, [0.10, -0.16, 0.06][n]); s.at = Transform3D(tip, Vector3([0.05, -0.12, 0.10][n], 1.52, 0.05)); s.box(Vector3(0.74, 0.94, 0.05), Vector3.ZERO, "gold"); s.box(Vector3(0.60, 0.80, 0.012), Vector3(0, 0, 0.026), "dark")           # portraits. Of whom isn't in them any more
	s.egg(Vector3(0, -0.16, 0.030), Vector3(0.20, 0.17, 0.012), ["cloth_blue", "banner", "trim"][n], Basis.IDENTITY, 14, 6)
	for e: float in [-1.0, 1.0]: s.egg(Vector3(e * 0.075, 0.14, 0.034), Vector3(0.042, 0.026, 0.006), "glow", Basis(Vector3.BACK, e * 0.25), 10, 5); s.egg(Vector3(e * 0.075, 0.14, 0.040), Vector3(0.008, 0.022, 0.004), "dark", Basis.IDENTITY, 6, 5)
	s.at = Transform3D.IDENTITY
static func _scrap(s, r: RandomNumberGenerator, _l, _p, n: int) -> void:
	THINGS._deep(s); s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO); if n == 0: _wall(s, r, _l, _p, 3); s.at = Transform3D.IDENTITY; return
	for x: float in [-0.5, 0.5]: s.box(Vector3(0.09, 1.7, 0.10), Vector3(x, 1.75, 0), "trim")
	for y: float in [0.95, 1.75, 2.55]: s.box(Vector3(1.1, 0.08, 0.09), Vector3(0, y, 0), "trim")
	s.box(Vector3(0.05, 1.6, 0.05), Vector3(0, 1.75, 0), "trim"); s.box(Vector3(0.92, 0.72, 0.012), Vector3(0, 2.15, 0), "glow"); s.box(Vector3(0.45, 0.72, 0.012), Vector3(-0.24, 1.35, 0), "glow"); s.at = Transform3D.IDENTITY
static func _stone_(s, r: RandomNumberGenerator, _l, _p, _n: int) -> void:
	THINGS._deep(s); var o := PackedVector2Array(); for k in 11: o.append(Vector2(cos(TAU * k / 11.0), sin(TAU * k / 11.0)) * r.randf_range(0.92, 1.14))
	s.slab(o, -0.30, 0.0, "cliff")
	var o2 := PackedVector2Array(); for p in o: o2.append(p * r.randf_range(0.55, 0.75))
	s.slab(o2, -0.52, -0.28, "cliff")
	for k in 3:
		var a := r.randf() * TAU; var m := PackedVector2Array(); var c := Vector2(cos(a), sin(a)) * 0.72; for j in 8: m.append(c + Vector2(cos(TAU * j / 8.0), sin(TAU * j / 8.0)) * r.randf_range(0.14, 0.28))
		s.slab(m, -0.02, 0.018, "moss")
static func _lamp_post(s, _r1, _l, _p) -> void:
	THINGS._deep(s); s.box(Vector3(0.42, 0.16, 0.42), Vector3(0, 0.08, 0), "cliff"); s.box(Vector3(0.17, 0.75, 0.17), Vector3(0, 0.5, 0), "cliff"); s.box(Vector3(0.46, 0.08, 0.46), Vector3(0, 0.90, 0), "cliff"); s.box(Vector3(0.24, 0.26, 0.24), Vector3(0, 1.07, 0), "glow"); for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: s.box(Vector3(0.05, 0.28, 0.05), Vector3(q[0] * 0.14, 1.08, q[1] * 0.14), "cliff")
	s.box(Vector3(0.62, 0.09, 0.62), Vector3(0, 1.25, 0), "cliff"); s.box(Vector3(0.38, 0.10, 0.38), Vector3(0, 1.34, 0), "cliff"); s.egg(Vector3(0, 1.45, 0), Vector3(0.08, 0.10, 0.08), "cliff", Basis.IDENTITY, 8, 6)
## Things that were never meant to be stairs: the top of each is where it is.
static func _chair(s, _r1, _l, _p, n: int) -> void:
	THINGS._deep(s)
	match n:
		0:                                                              # a bench
			s.box(Vector3(1.5, 0.11, 1.1), Vector3(0, -0.055, 0), "red_paint"); for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: s.box(Vector3(0.11, 0.64, 0.11), Vector3(q[0] * 0.64, -0.42, q[1] * 0.44), "trim"); s.box(Vector3(1.3, 0.07, 0.07), Vector3(0, -0.55, q[1] * 0.44), "trim")
		1:                                                              # a drum
			s.turned(PackedVector2Array([Vector2(0.70, 0), Vector2(0.88, 0.30), Vector2(0.88, 0.50), Vector2(0.74, 0.80)]), Vector3(0, -0.80, 0), "red_paint", 22); s.slab(_ring(0.76, 24), -0.02, 0.0, "cream"); for k in 18: var a := TAU * k / 18.0; s.egg(Vector3(cos(a) * 0.785, -0.09, sin(a) * 0.785), Vector3(0.035, 0.035, 0.035), "gold", Basis.IDENTITY, 6, 4); s.egg(Vector3(cos(a) * 0.745, -0.74, sin(a) * 0.745), Vector3(0.035, 0.035, 0.035), "gold", Basis.IDENTITY, 6, 4)
		2:                                                              # a round table, with a cloth
			s.slab(_ring(0.86, 26), -0.10, 0.0, "wood"); s.slab(_ring(0.80, 26), -0.02, 0.012, "cloth_blue"); s.turned(PackedVector2Array([Vector2(0.34, 0), Vector2(0.12, 0.12), Vector2(0.10, 0.7), Vector2(0.22, 0.92)]), Vector3(0, -1.0, 0), "trim", 12)
		3:                                                              # a chest
			s.box(Vector3(1.75, 1.05, 1.2), Vector3(0, -0.56, 0), "red_paint"); s.box(Vector3(1.85, 0.08, 1.3), Vector3(0, -0.04, 0), "trim"); s.box(Vector3(1.85, 0.12, 1.3), Vector3(0, -1.10, 0), "trim"); for e: float in [-1.0, 1.0]: s.egg(Vector3(0, -0.42, e * 0.605), Vector3(0.20, 0.20, 0.03), "gold", Basis.IDENTITY, 16, 5); s.box(Vector3(0.02, 0.95, 0.03), Vector3(0, -0.56, e * 0.602), "dark")
		4:                                                              # a wardrobe, lying where it fell
			s.box(Vector3(1.6, 1.7, 1.2), Vector3(0, -0.86, 0), "wood"); s.box(Vector3(1.72, 0.12, 1.32), Vector3(0, -0.06, 0), "trim"); s.box(Vector3(0.62, 1.3, 0.04), Vector3(-0.36, -0.88, 0.60), "blue_paint"); s.box(Vector3(0.62, 1.3, 0.04), Vector3(0.36, -0.88, 0.60), "blue_paint"); for e: float in [-1.0, 1.0]: s.egg(Vector3(e * 0.10, -0.85, 0.64), Vector3(0.04, 0.09, 0.03), "gold", Basis.IDENTITY, 8, 5)


## And the walls and the roof, that only come when it's all over.
func _house() -> void:
	for a: float in [34.0, 62.0, 172.0, 262.0, 292.0]:
		var d := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))); var turn := Basis(Vector3.UP, atan2(-d.x, -d.z)); var b := _bit("in house wall", _house_wall, Transform3D(turn, HUB + d * (ROUND + 0.10)), Vector3.ZERO, 0.0, 9.0); b.reach = 0.0; b.late = 2.2 + _r.randf() * 2.0; b.slow = 2.6
		if a == 172.0: continue                                         # (that one would be right in front of his face)
		b = _bit("in house roof", _house_roof, Transform3D(turn, HUB + d * (ROUND + 0.10) + Vector3(0, 4.1, 0)), Vector3.ZERO, 0.0, 9.5); b.reach = 0.0; b.late = 4.0 + _r.randf() * 1.6; b.slow = 2.6
static func _house_wall(s, _r1, _l, _p) -> void:
	THINGS._deep(s); for e: float in [-1.0, 1.0]: s.box(Vector3(0.22, 4.2, 0.22), Vector3(e * 1.38, 2.1, 0), "red_paint")
	s.box(Vector3(2.6, 1.0, 0.14), Vector3(0, 0.5, 0), "wood"); s.box(Vector3(2.8, 0.14, 0.24), Vector3(0, 1.05, 0), "trim"); s.box(Vector3(2.8, 0.24, 0.24), Vector3(0, 3.6, 0), "red_paint"); s.box(Vector3(2.6, 0.5, 0.12), Vector3(0, 3.95, 0), "wood"); s.box(Vector3(2.4, 2.3, 0.02), Vector3(0, 2.3, -0.02), "glow")
	for k in 5: s.box(Vector3(0.06, 2.4, 0.09), Vector3(-1.0 + k * 0.5, 2.3, 0), "trim")
	for k in 4: s.box(Vector3(2.5, 0.06, 0.09), Vector3(0, 1.45 + k * 0.57, 0), "trim")
static func _house_roof(s, r: RandomNumberGenerator, _l, _p) -> void:
	THINGS._deep(s); var up := Vector3(0, 2.5, 4.6); for e: float in [-1.0, 0.0, 1.0]: s.beam(Vector3(e * 1.5, -0.1, -0.7), Vector3(e * 0.30, up.y, up.z), 0.13, 0.17, "trim")
	for k in 9:
		var t := k / 9.0; var a := Vector3(0, 0.05, -0.8).lerp(up, t); var b := Vector3(0, 0.05, -0.8).lerp(up, t + 0.125); var wa := lerpf(1.75, 0.35, t); var wb := lerpf(1.75, 0.35, t + 0.125); if k in [4, 6] and r.randf() < 0.8: wa *= 0.55; wb *= 0.5
		s.quad(Vector3(wa, a.y + 0.14, a.z), Vector3(-wa, a.y + 0.14, a.z), Vector3(-wb, b.y + 0.10, b.z), Vector3(wb, b.y + 0.10, b.z), "roof"); s.quad(Vector3(-wa, a.y + 0.08, a.z), Vector3(wa, a.y + 0.08, a.z), Vector3(wb, b.y + 0.05, b.z), Vector3(-wb, b.y + 0.05, b.z), "wood")


# ------------------------------------------------------------------------------------------------------------ himself

func _his_face() -> void:
	face = Node3D.new(); face.name = "HisFace"; face.position = HUB + TO_FACE * FAR + Vector3(0, 4.4, 0); face.rotation.y = atan2(-TO_FACE.x, -TO_FACE.z); add_child(face); stone = ShaderMaterial.new(); stone.shader = TIGER; stone.set_shader_parameter("dust", dust())
	for q in PARTS: var b := Shard.new(); add_child(b); b.setup(self, q); shards[q] = b; b.home.connect(_got)
	var gold := StandardMaterial3D.new(); gold.albedo_color = Color(1.0, 0.74, 0.30); gold.metallic = 0.6; gold.roughness = 0.34; gold.emission_enabled = true; gold.emission = Color(1.0, 0.55, 0.12); gold.emission_energy_multiplier = 0.9
	_gold = MeshInstance3D.new(); _gold.name = "Gold"; _gold.mesh = load("res://assets/models/wonderland/tiger_gold%s.res" % ("_light" if FINE.lite else "")); _gold.material_override = gold; _gold.visible = false; face.add_child(_gold)
	for e: float in [-1.0, 1.0]:                                        # (what shines through where his eyes would be, when he's lit)
		var q := QuadMesh.new(); q.size = Vector2(1.9, 1.9); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.62, 0.16); m.disable_fog = true; var n := MeshInstance3D.new(); n.name = "Shine"; n.mesh = q; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = Vector3(e * 1.88, 0.72, 0.35); n.visible = false; face.add_child(n, true); _glows.append(n)
	_stars()
	var tongue := _bit("in his tongue", _tongue, Transform3D(Basis(Vector3.UP, atan2(-TO_FACE.x, -TO_FACE.z)), HUB + TO_FACE * (ROUND + 1.7)), Vector3(2.7, 0.3, 4.4)); tongue.reach = 0.0; tongue.late = 3.0; tongue.slow = 1.6; tongue.away = Transform3D(tongue.home.basis.scaled(Vector3(0.7, 0.7, 0.05)), HUB + TO_FACE * (FAR + 0.6) + Vector3(0, 0.3, 0))

static func _tongue(s, _r1, _l, _p) -> void:
	THINGS._deep(s); var rows := []; var low := []
	for i in 13:
		var z := -2.2 + i * 4.4 / 12.0; var w := 1.32 * sqrt(clampf(1.0 - pow(maxf(z - 0.9, 0.0) / 1.42, 2.0), 0.03, 1.0)); var up := []; var dn := []
		for k in 9: var x := (k - 4) / 4.0; up.append(Vector3(x * w, 0.07 - 0.075 * exp(-x * x * 40.0) - 0.05 * x * x + 0.03, z)); dn.append(Vector3(x * w, -0.20 + 0.14 * x * x, z))
		rows.append(up); low.append(dn)
	s.sheet(rows, "banner", true); s.sheet(low, "banner", false)

## Where he'd be, in stars. They go out as he comes back.
var _dots: MultiMeshInstance3D; var _dot_of := PackedInt32Array()
func _stars() -> void:
	var o := []; for k in 26: var a := TAU * k / 26.0 + PI / 2; o.append(Vector3(cos(a) * 4.7, 0.1 + sin(a) * 4.65, 0.4))
	for e: float in [-1.0, 1.0]:
		for k in 9: var a := TAU * k / 9.0; o.append(Vector3(e * 1.88 + cos(a) * 0.92, 0.72 + sin(a) * 0.92, 1.7))
		for k in 7: var a := -0.5 + 3.6 * k / 6.0 - (0.0 if e > 0 else 0.0); o.append(Vector3(e * (3.8 + cos(a) * 1.4), 3.8 + sin(a) * 1.4, 0.2))
		o.append(Vector3(e * 1.18, -2.3, 1.9)); o.append(Vector3(e * 1.2, -2.9, 1.9)); o.append(Vector3(e * 2.05, -3.6, 1.4)); o.append(Vector3(e * 0.8, -4.6, 1.7))
	o.append_array([Vector3(0, -0.6, 2.4), Vector3(-0.5, -0.9, 2.4), Vector3(0.5, -0.9, 2.4), Vector3(0, 3.5, 1.4), Vector3(0, 2.7, 1.5), Vector3(0, 2.0, 1.6), Vector3(-0.8, 3.5, 1.3), Vector3(0.8, 3.5, 1.3), Vector3(-0.8, 2.0, 1.5), Vector3(0.8, 2.0, 1.5)])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var ball := SphereMesh.new(); ball.radius = 0.06; ball.height = 0.12; ball.radial_segments = 6; ball.rings = 4; mm.mesh = ball; mm.instance_count = o.size()
	for i in o.size(): var p: Vector3 = o[i]; mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * _r.randf_range(0.7, 1.7)), p)); mm.set_instance_color(i, Color(1.0, 0.86, 0.60) if i % 3 else Color(0.80, 0.84, 1.0)); _dot_of.append(PARTS.find("jaw" if p.y < -2.8 else "left" if p.x < -1.3 else "right" if p.x > 1.3 else "brow"))
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.disable_fog = true; _dots = MultiMeshInstance3D.new(); _dots.name = "Stars"; _dots.multimesh = mm; _dots.material_override = m; _dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; face.add_child(_dots)

## Behind his teeth: where he used to sleep. There's nobody in it yet.
func _den() -> void:
	THINGS.own(self, "in smoke den", func(s, r, _l, _p): _disc(s, r, 3.5); s.slab(_ring(2.3), 0.0, 0.03, "cloth"); s.slab(_ring(2.1), 0.0, 0.036, "gold"); s.slab(_ring(2.02), 0.0, 0.042, "cloth_blue"), DEN, 0.0, 90.0, COLOURS, "Den"); _round(DEN, 3.5)
	var turn := face.rotation.y; var back := DEN + TO_FACE * 2.1; THINGS.own(self, "in smoke cradle", func(s, _r1, _l, _p):
		THINGS._deep(s); for e: float in [-1.0, 1.0]:
			var arc := PackedVector3Array(); for k in 9: var a := (k - 4) / 4.0 * 0.75; arc.append(Vector3(e * 0.75, 0.62 - cos(a) * 0.58, sin(a) * 0.95))
			s.tube(arc, 0.05, "trim", 6); s.box(Vector3(0.09, 0.9, 0.9), Vector3(e * 0.80, 0.62, 0), "red_paint"); s.egg(Vector3(e * 0.80, 1.10, 0), Vector3(0.05, 0.16, 0.30), "gold", Basis.IDENTITY, 12, 8)
		for e: float in [-1.0, 1.0]: s.box(Vector3(1.6, 0.40, 0.06), Vector3(0, 0.50, e * 0.44), "red_paint", Basis(Vector3.RIGHT, e * 0.2)); s.box(Vector3(1.64, 0.06, 0.09), Vector3(0, 0.71, e * 0.48), "gold")
		s.box(Vector3(1.5, 0.12, 0.8), Vector3(0, 0.34, 0), "wood"); s.egg(Vector3(0.1, 0.46, 0), Vector3(0.62, 0.16, 0.36), "quilt", Basis.IDENTITY, 14, 8)
		s.egg(Vector3(-0.52, 0.60, 0), Vector3(0.22, 0.11, 0.30), "copper", Basis.IDENTITY, 14, 8); for e: float in [-1.0, 1.0]: s.egg(Vector3(-0.62, 0.66, e * 0.26), Vector3(0.08, 0.07, 0.07), "copper", Basis.IDENTITY, 8, 6)
		, back, turn, 60.0, COLOURS.merged({"copper": Color("d2761f")}, true), "Cradle"); solid(Vector3(1.8, 1.1, 1.0), back + Vector3(0, 0.55, 0), Basis(Vector3.UP, turn))
	for a: float in [-58.0, 0.0, 58.0]: var d := TO_FACE.rotated(Vector3.UP, deg_to_rad(a)); var b := _bit("in house wall", _house_wall, Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), DEN + d * 3.55), Vector3.ZERO, 0.0, 2.5); b.reach = 0.0; b.late = 3.0 + absf(a) * 0.02; b.slow = 2.2
	_mobile = THINGS.own(self, "in smoke mobile", func(s, _r1, _l, _p):                                              # (over the cradle: a moon, and what goes with it)
		THINGS._deep(s); s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 9.0, 0)]), 0.012, "rope", 4); s.tube(_flat_hoop(0.62, Vector3.ZERO), 0.028, "gold", 6); for k in 3: s.beam(Vector3(cos(k * PI / 3.0), 0, sin(k * PI / 3.0)) * -0.62, Vector3(cos(k * PI / 3.0), 0, sin(k * PI / 3.0)) * 0.62, 0.02, 0.02, "trim")
		for k in 6:
			var a := k * PI / 3.0; var long := 0.45 + 0.16 * (k % 3); var at := Vector3(cos(a) * 0.62, -long, sin(a) * 0.62); s.tube(PackedVector3Array([at, at + Vector3(0, long, 0)]), 0.006, "rope", 4); if k % 2: s.egg(at, Vector3(0.10, 0.10, 0.10), ["banner", "gold", "cloth_blue"][k / 2], Basis.IDENTITY, 12, 8); continue
			for j in 5: s.at = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, j * TAU / 5.0), at); s.tri(Vector3(-0.05, 0, 0.01), Vector3(0.05, 0, 0.01), Vector3(0, 0.17, 0.0), "gold"); s.tri(Vector3(0.05, 0, -0.01), Vector3(-0.05, 0, -0.01), Vector3(0, 0.17, 0.0), "gold")
			s.at = Transform3D.IDENTITY
		, back + Vector3(0, 2.5, 0), 0.0, 60.0, COLOURS, "Mobile")
	THINGS.own(self, "in smoke toys", func(s, _r1, _l, _p):
		THINGS._deep(s); s.egg(Vector3(1.9, 0.24, 0.5), Vector3(0.24, 0.24, 0.24), "banner", Basis.IDENTITY, 18, 12); s.tube(_hoop(0.243, Vector3(1.9, 0.24, 0.5)), 0.014, "gold", 5); s.tube(_flat_hoop(0.243, Vector3(1.9, 0.24, 0.5)), 0.014, "gold", 5)
		s.at = Transform3D(Basis(Vector3(0.2, 1, 0).normalized(), 0.8) * Basis(Vector3.BACK, PI / 2 - 0.1), Vector3(-1.7, 0.14, 0.9)); s.turned(PackedVector2Array([Vector2(0.17, -0.07), Vector2(0.19, 0.0), Vector2(0.17, 0.07)]), Vector3.ZERO, "red_paint", 16); s.slab(_ring(0.168, 16), 0.065, 0.075, "cream"); s.slab(_ring(0.168, 16), -0.075, -0.065, "cream"); s.at = Transform3D.IDENTITY; s.beam(Vector3(-1.62, 0.10, 0.98), Vector3(-1.20, 0.05, 1.42), 0.035, 0.035, "trim")
		, DEN, turn, 40.0, COLOURS, "Toys")
	for e: float in [-1.0, 1.0]: THINGS.own(self, "in smoke shoe", func(s, _r1, _l, _p):                             # (tiger shoes. They'd fit in your hand)
		THINGS._deep(s); s.egg(Vector3(0, 0.055, 0), Vector3(0.075, 0.055, 0.15), "red_paint", Basis.IDENTITY, 12, 8); s.egg(Vector3(0, 0.085, 0.10), Vector3(0.07, 0.055, 0.06), "copper", Basis.IDENTITY, 10, 7); s.egg(Vector3(0, 0.10, -0.05), Vector3(0.05, 0.03, 0.08), "dark", Basis.IDENTITY, 10, 6); for q: float in [-1.0, 1.0]: s.egg(Vector3(q * 0.045, 0.14, 0.09), Vector3(0.02, 0.026, 0.012), "copper", Basis.IDENTITY, 6, 5); s.egg(Vector3(q * 0.028, 0.10, 0.155), Vector3(0.012, 0.014, 0.008), "dark", Basis.IDENTITY, 6, 5)
		, DEN + TO_FACE * 1.0 + TO_FACE.cross(Vector3.UP) * (1.05 + 0.10 * e), turn + 0.2 * e, 30.0, COLOURS.merged({"copper": Color("d2761f")}, true), "Shoe")


## One of the four's back where it belongs.
func _got(b: Shard) -> void:
	var by := nearest(b.from, 99.0); LIFE.sfx(self, "boom", -6.0, 1.25); var mm := _dots.multimesh; for i in mm.instance_count: if _dot_of[i] == PARTS.find(b.what): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO))
	tune.has = shards.keys().filter(func(q): return shards[q].back).map(func(q): return PARTS.find(q)); if tune.has.size() == 4: solve(by); _after = 0.0; tune.whole()

func _physics_process(dt: float) -> void:
	_t += dt; _turn += 1; _tap = maxf(_tap - dt, 0.0); var from := place.global_position; var here := who(); var feet := here.map(func(p): return p.global_position - from)
	if _after >= 0.0: _after += dt
	for i in bits.size():
		var b: Bit = bits[i]
		if _after >= 0.0: b.want = _after > b.late
		elif b.reach > 0.0 and (i + _turn) % 3 == 0:
			var d := INF; for f: Vector3 in feet: d = minf(d, f.distance_to(b.home.origin))
			b.want = d < 3.4 or d < b.reach and seen(b.home.origin, 0.9)
		if b.step(dt, _t) and _tap <= 0.0 and b.body: _tap = 0.06; LIFE.sfx(b, "tap", -13.0, 0.75 + 0.05 * (i % 8))
	_catch(dt, here, from)

func _process(dt: float) -> void:
	for q in _spares: (q[0] as Node3D).rotation.z += dt * q[1] * (1.0 if done else 0.5 + 0.5 * sin(_t * 0.4 + q[2]))
	_toys.rotation.y -= dt * (2.4 if done else 0.9); _mobile.rotation.y += dt * (0.5 if done else 0.12); var p := nearest(HUB, 60.0)
	if p:
		for i in _signs.size():
			var a: Node3D = _signs[i]; var d := p.global_position - a.global_position; if Vector2(d.x, d.z).length() < 0.8: continue
			a.rotation.y = rotate_toward(a.rotation.y, atan2(d.x, d.z), dt * (0.5 + 0.35 * i if seen(a.position, 0.6) else 5.0))
	# it's got teeth. Has it always had teeth?
	var looked := seen(MOON, 3.0); if looked != _seen_moon: _seen_moon = looked; if not looked and p: _teeth += 1; _moon.set_shader_parameter("teeth", clampf(_teeth * 0.5, 0.0, 1.0))
	if _after < 0.0: return
	_warm = move_toward(_warm, 1.0, dt / 7.0); for m in _murks: m.set_shader_parameter("warm", _warm)
	_puffs.set_shader_parameter("warm", _warm); stone.set_shader_parameter("warm", smoothstep(0.0, 1.5, _after)); _moon.set_shader_parameter("teeth", 1.0); _moon.set_shader_parameter("eyes", smoothstep(3.0, 4.6, _after)); _gold.visible = _after > 0.6
	for q in _lights: (_lights[q][0] as Light3D).light_energy = _lights[q][1] * smoothstep(1.5, 5.0, _after) * (0.93 + 0.07 * sin(_t * 7.0 + _t * 2.3))
	for g in _glows: g.visible = _after > 1.6
	for n in _toy_bits: n.visible = _after > 1.0
	if _jaw_down < 1.0 and _after > 1.4: if _jaw_down == 0.0: LIFE.sfx(self, "boom", -10.0, 0.6)
	if _after > 1.4 and _jaw_down < 1.0:
		_jaw_down = minf(_jaw_down + dt / 1.3, 1.0); if _jaw_down == 1.0: _open_wide()
	(shards.jaw as Shard).shut = 1.0 - _jaw_down * _jaw_down

func _open_wide() -> void:
	LIFE.sfx(self, "boom", 0.0, 0.62)
	for q in PARTS:
		var c := CollisionShape3D.new(); c.name = "Stone_" + q; var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(load("res://assets/models/wonderland/tiger_%s.res" % q).get_meta("solid")); c.shape = f; c.transform = face.transform; body.add_child(c, true)


# ----------------------------------------------------------------------------------------------------- and if you fall

## The nearest thing to that that'll still be there.
func _stand(at: Vector3) -> Vector3:
	for q in [[HUB, ROUND], [DEN, 3.5], [PORCH, 2.3]] + ISLES.values().map(func(v): return [v, WIDE]):
		var d: Vector3 = (at - q[0]) * Vector3(1, 0, 1); if d.length() < q[1] + 0.4 and absf(at.y - q[0].y) < 1.0: return q[0] + d.limit_length(q[1] - 1.0)
	var best := Vector3.INF; var least := 1.8
	for b: Bit in bits: if b.body and b.t > 0.9: var d := at.distance_to(b.home.origin); if d < least: least = d; best = b.home.origin
	return best

func _catch(dt: float, here: Array, from: Vector3) -> void:
	for p in here:
		if p.get("puppet") == true or p.get("death_active") == true or _held.has(p): continue
		var at: Vector3 = p.global_position - from
		if p.is_on_floor():
			var s := _stand(at); if s != Vector3.INF: _stood[p] = s
		elif at.y < 60.0:
			if p.velocity.y < -11.0: p.velocity.y = -11.0
			if "_unassisted_drop_start" in p: p._unassisted_drop_start = INF; p._pit_recovery.reset()
		if at.y < SEA + 2.2: falls += 1; var to: Vector3 = _stood.get(p, HUB); var puff = PLUME.new().build(at, "black hand"); add_child(puff); lit(puff); _held[p] = {"t": 0.0, "at": at, "to": to, "secs": 1.5 + at.distance_to(to) / 22.0, "puff": puff}; LIFE.sfx(p, "whoosh", -4.0, 0.55); eyes.under(at)
	for p in _held.keys():
		if not is_instance_valid(p): _held[p].puff.running = false; _held.erase(p); continue
		var h: Dictionary = _held[p]; h.t = minf(h.t + dt / h.secs, 1.0); var u: float = h.t; u = u * u * (3.0 - 2.0 * u); var a: Vector3 = h.at; var d: Vector3 = h.to + Vector3(0, 0.35, 0); var out: Vector3 = ((a - d) * Vector3(1, 0, 1)); out = out.normalized() * 2.0 if out.length() > 0.3 else Vector3.ZERO; var b := a + Vector3(0, -3.5, 0) + out; var c := d + Vector3(0, 5.0, 0) + out * 1.5
		p.global_position = from + a * pow(1 - u, 3) + b * 3 * u * pow(1 - u, 2) + c * 3 * u * u * (1 - u) + d * u * u * u; p.velocity = Vector3.ZERO; h.puff.position = p.global_position - from + Vector3(0, 0.2, 0)
		if "_unassisted_drop_start" in p: p._unassisted_drop_start = INF; p._pit_recovery.reset()
		if h.t >= 1.0: carried += 1; h.puff.running = false; get_tree().create_timer(4.0).timeout.connect(h.puff.queue_free); _held.erase(p); LIFE.sfx(p, "pop", -8.0, 0.7)


# ------------------------------------------------------------------------------------------------------------- the bits

class Bit extends Node3D:
	var home := Transform3D.IDENTITY; var away := Transform3D.IDENTITY; var t := 0.0; var want := false; var linger := 0.0; var reach := 8.6; var late := 0.0; var slow := 0.40; var body: StaticBody3D; var _shape: CollisionShape3D; var _n := 0
	func setup(room: Node3D, h: Transform3D, a: Transform3D, size: Vector3, steep: float, n: int) -> void:
		name = "Bit"; home = h; away = a; _n = n; reach = room.REACH; late = 0.3 + 0.05 * n; transform = a; if size == Vector3.ZERO: return
		body = StaticBody3D.new(); body.name = "Floor"; body.add_to_group("land"); room.add_child(body, true); _shape = CollisionShape3D.new(); _shape.shape = BoxShape3D.new(); _shape.shape.size = size; var lean := Basis(Vector3.RIGHT, steep); _shape.transform = Transform3D(h.basis * lean, h.origin - h.basis * lean * Vector3(0, size.y * 0.5, 0)); _shape.disabled = true; body.add_child(_shape)
	## Is it lying down now, that it wasn't before?
	func step(dt: float, clock: float) -> bool:
		linger = 0.9 if want else maxf(linger - dt, 0.0); var was := t; t = move_toward(t, 1.0 if want or linger > 0.0 else 0.0, dt / (slow if want else 1.7)); if t == 1.0 and was == 1.0: return false
		if t == 0.0 and was == 0.0 and (_n + Engine.get_physics_frames()) % 4 != 0: return false
		var a := away; a.origin += Vector3(sin(clock * 0.31 + _n), sin(clock * 0.43 + _n * 2.1), cos(clock * 0.27 + _n * 1.3)) * 0.55; a.basis = Basis(Vector3(sin(_n), 1.0, cos(_n)).normalized(), sin(clock * 0.13 + _n) * 0.5) * a.basis; var u := t * t * (3.0 - 2.0 * t); transform = home if t == 1.0 else _between(a, home, u)
		if _shape and _shape.disabled != (t < 0.86): _shape.disabled = t < 0.86
		return t == 1.0 and was < 1.0
	static func _between(a: Transform3D, b: Transform3D, u: float) -> Transform3D: var s := a.basis.get_scale().lerp(b.basis.get_scale(), u); return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)).scaled_local(s), a.origin.lerp(b.origin, u))


## A bit of a stone tiger. As long as you're looking it's stone.
class Shard extends AnimatableBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	signal home(b: Shard)
	var room: Node3D; var what := ""; var perch := 0; var perches := []; var unseen := 0.0; var hops := 0; var fly := -1.0; var back := false; var from := Vector3.ZERO; var shut := 1.0; var knocks := 0; var _look: MeshInstance3D; var _mid := Vector3.ZERO; var _c: CollisionShape3D; var _t := 0.0; var _was := Transform3D.IDENTITY; var _glint: MeshInstance3D
	func setup(m: Node3D, q: String) -> void:
		room = m; what = q; name = "Shard_" + q; sync_to_physics = false; add_to_group("land"); _look = MeshInstance3D.new(); _look.name = "Look"; _look.mesh = load("res://assets/models/wonderland/tiger_%s%s.res" % [q, "_light" if m.FINE.lite else ""]); _look.material_override = m.stone; var b := _look.mesh.get_aabb(); _mid = b.get_center(); _look.position = -_mid; add_child(_look)
		_c = CollisionShape3D.new(); _c.shape = BoxShape3D.new(); _c.shape.size = b.size * m.SMALL * Vector3(0.86, 0.94, 0.9); add_child(_c); _look.scale = Vector3.ONE * m.SMALL; _look.position = -_mid * m.SMALL
		var at: Vector3 = m.ISLES[q]; var out: Vector3 = ((at - m.HUB) * Vector3(1, 0, 1)).normalized(); var side: Vector3 = Vector3.UP.cross(out); var up: float = b.size.y * m.SMALL * 0.5; perches = [at + Vector3(0, up + 0.28, 0) + out * 0.3, at + side * 5.4 - out * 1.0 + Vector3(0, up + 2.4, 0), at - side * 5.0 - out * 1.6 + Vector3(0, up + 3.6, 0)]; position = perches[0]; rotation.y = atan2(-out.x, -out.z)
	func smash_at(_charged: bool, _at: Vector3, _n: Vector3) -> bool:
		if fly >= 0.0 or back: return false
		knocks += 1; LIFE.sfx(self, "thud", 0.0, 1.3); fly = 0.0; from = position; _was = transform; _c.disabled = true; return true
	func _process(dt: float) -> void:
		_t += dt; var at_home: Transform3D = room.face.transform * Transform3D(Basis.IDENTITY, _mid + (Vector3(0, 0.95 * shut, 0) if what == "jaw" else Vector3.ZERO))
		if back: transform = at_home; return
		if fly >= 0.0:
			fly = minf(fly + dt / 2.6, 1.0); var u := fly * fly * (3.0 - 2.0 * fly); var big := lerpf(room.SMALL, 1.0, smoothstep(0.25, 0.95, fly)); _look.scale = Vector3.ONE * big; _look.position = -_mid * big; var top: Vector3 = (from + at_home.origin) * 0.5 + Vector3(0, 8.0, 0)
			position = from * (1 - u) * (1 - u) + top * 2 * u * (1 - u) + at_home.origin * u * u; basis = Basis(Vector3.UP, (1.0 - u) * TAU * 1.5) * Basis(_was.basis.get_rotation_quaternion().slerp(at_home.basis.get_rotation_quaternion(), u)); if fly >= 1.0: back = true; transform = at_home; home.emit(self)
			return
		var at: Vector3 = perches[perch] + Vector3(0, sin(_t * 0.9) * 0.10, 0); position = at
		if room.seen(perches[perch], 1.5): unseen = 0.0; return
		var p: Node3D = room.nearest(at, 60.0); if p == null: return
		unseen += dt; var d: Vector3 = p.global_position - global_position; rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(dt * 4.0, 1.0)); if unseen > 0.7: _hop()
	## It's not that it runs away. It's just that it isn't there.
	func _hop() -> void:
		for k in 2: var n: int = (perch + 1 + k) % perches.size(); if not room.seen(perches[n], 1.5): perch = n; hops += 1; unseen = 0.0; position = perches[perch]; LIFE.sfx(self, "whoosh", -14.0, 1.5); return


# --------------------------------------------------------------------------------------------- eyes, and never all of it

class Eyes extends MultiMeshInstance3D:
	const TINT := Color(1.0, 0.70, 0.16)
	var room: Node3D; var all := []; var _t := 0.0; var _r := RandomNumberGenerator.new(); var _under := 0.0; var help := 0.0
	func setup(m: Node3D) -> void:
		name = "Eyes"; room = m; _r.seed = 5; multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2.4, 2.4); multimesh.mesh = q; multimesh.instance_count = 7
		var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/watching.gdshader"); material_override = paint; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(m.DOME_AT - m.DOME, m.DOME * 2.0)
		for i in 7: all.append({"at": m.HUB, "big": 1.0, "open": 0.0, "grin": 0.0, "for": 0.0, "wait": 3.0 + i * 2.0, "seen": 0.0}); _lay(i, m.HUB + Vector3.UP)
	## Somebody's on their way down.
	func under(at: Vector3) -> void: var e: Dictionary = all[0]; e.at = Vector3(at.x, room.SEA + 1.3, at.z); e.big = 5.2; e.for = 2.6; e.open = maxf(e.open, 0.02)
	func _process(dt: float) -> void:
		_t += dt; var who: Array = room.who(); var p: Node3D = who[int(_t * 0.2) % who.size()] if who.size() else null; var at: Vector3 = p.global_position - room.place.global_position + Vector3.UP * 0.7 if p else room.HUB
		if room.done: help = 0.0
		else: help += dt
		for i in all.size():
			var e: Dictionary = all[i]; e.for = maxf(e.for - dt, 0.0)
			if i > 0 and e.for <= 0.0 and e.open <= 0.0:
				e.wait -= dt; if e.wait <= 0.0 and p: e.wait = _r.randf_range(3.0, 9.0); e.seen = 0.0; _somewhere(i, e, at)
			var looked: bool = e.open > 0.3 and i > 0 and not room.done and room.seen(e.at, 0.6); e.seen = e.seen + dt if looked else 0.0; if e.seen > 1.5 + 0.4 * i: e.for = 0.0
			var on: bool = e.for > 0.0; e.open = move_toward(e.open, 1.0 if on else 0.0, dt * (3.0 if on else 5.0)); e.grin = move_toward(e.grin, 1.0 if on and (i % 3 == 0 or room.done) and e.open > 0.9 else 0.0, dt * (0.7 if on else 4.0)); _lay(i, at)
	func _somewhere(i: int, e: Dictionary, at: Vector3) -> void:
		e.for = _r.randf_range(4.0, 9.0); e.big = _r.randf_range(0.9, 1.7)
		if i == 1 and help > 14.0:                                      # (whoever it is, they'd like it found)
			var best: Node3D = null; var least := INF; for q in room.shards.values(): if q.fly < 0.0 and not q.back and at.distance_to(q.position) < least: least = at.distance_to(q.position); best = q
			if best: e.at = best.position + Vector3(0, 2.6, 0) + (best.position - room.HUB).normalized() * 1.2; e.big = 1.3; return
		var a := _r.randf() * TAU; e.at = room.DOME_AT + Vector3(cos(a) * room.DOME.x * 0.80, _r.randf_range(-4.0, 13.0), sin(a) * room.DOME.z * 0.80)
	func _lay(i: int, at: Vector3) -> void:
		var e: Dictionary = all[i]; var way: Vector3 = at - e.at; way = way.normalized() if way.length() > 0.1 else Vector3.UP; if absf(way.y) > 0.97: way = (way + Vector3(0.3, 0, 0.1)).normalized()
		multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(-way, Vector3.UP).scaled(Vector3.ONE * float(e.big) * (1.0 if e.open > 0.0 else 0.001)), e.at)); multimesh.set_instance_color(i, Color(TINT, 0.95)); multimesh.set_instance_custom_data(i, Color(e.open, 0.0, 0.0, e.grin))


## Two tigers, two tigers. A line for every bit of him that's back.
class Tune extends Node3D:
	const SOUNDS := "res://assets/audio/wonderland/tigers_"; const LONG := 4.48
	var has := []; var line := -1; var played := []; var _next := 1.0; var _who := []; var _all := false
	func setup(m: Node3D) -> void: name = "Tune"; position = m.HUB + Vector3(-1.5, 1.2, -3.6); for k in 2: var p := AudioStreamPlayer3D.new(); p.unit_size = 9.0; p.max_distance = 70.0; p.volume_db = -5.0; p.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"; add_child(p); _who.append(p)
	func whole() -> void: _all = true; _next = 1.4
	func _process(dt: float) -> void:
		_next -= dt; if _next > 0.0: return
		line = (line + 1) % 4; var which := 5 if _all else line + 1 if line in has else 0; _next = 26.0 if _all else LONG + (1.6 if line == 3 else 0.0); played.append(which); if played.size() > 16: played.pop_front()
		var p: AudioStreamPlayer3D = _who[line % 2]; if ResourceLoader.exists(SOUNDS + "%d.ogg" % which): p.stream = load(SOUNDS + "%d.ogg" % which); p.play()
