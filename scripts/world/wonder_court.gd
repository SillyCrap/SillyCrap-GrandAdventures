extends "res://scripts/world/wonder_room.gd"
## Under the cage: the court (docs/wonderland.md). It's the rooster's, and he's been found guilty of waking everybody up (docs/refs/wonderland-characters/rooster.jpg). He's to lose his head at dawn; and dawn's when he crows.
## So he doesn't. Every clock in here has stood at a minute to six ever since, and somebody's kept count of the minutes on the walls. The judge is a robe and a wig, and nobody. The robe's asleep.
##
## The hard work, first half: SILENCE IN COURT. Tiptoe: past the guards, up the stairs, along the loft to the bench. Running, landing, hitting things and anything worse than that wakes him up: he wants ORDER, the stairs fold flat, and the guards show you the door.
## Second half: now you want him awake. Stand where the ruler's got a cross on it, make a noise, and what his gavel does to the other end of the ruler gets you up to the clock. Knock that on by a minute.
## Then it's six. The axe comes down (somebody'd put a pillow there), the sun comes up on its winch, and it turns out they're nothing but a pack of cards.

const TALLY := preload("res://shaders/wonder_tally.gdshader")
const ROBE := preload("res://shaders/wonder_robe.gdshader")
const SUNRISE := preload("res://shaders/wonder_sunrise.gdshader")
const PLUME := preload("res://scripts/props/smoke_plume.gd")
const SOUNDS := "res://assets/audio/wonderland/"
const HAND := "res://assets/ui/roster_cards/Caveat_700Bold.ttf"
const LOW := -12.6; const HIGH := 4.0; const BACK := -12.0; const FRONT := 24.0; const SIDE := 12.0
const WELL := Vector3(-4.5, 0, 0)                                       # the cage comes down here
const DOCK := -12.0                                                     # as far as it goes
const BLOCK := Vector3(5.0, LOW, 0)
const LOFT := -7.2                                                      # the loft, and the top of the bench
const FOOT := Vector3(-7.0, LOW, -10.5); const TOP := Vector3(6.0, LOFT, -10.5); const STEPS := 26; const BROAD := 3.0
const BENCH := Vector3(14.6, LOFT, 0)
const CROSS := Vector3(14.9, LOFT + 0.34, -3.95); const RULER := Vector3(14.9, LOFT + 0.42, -1.55)                                         # where you'd stand; what it's lying across
const HITS := Vector3(14.9, LOFT, 1.25)                                 # and where the gavel comes down
const NAPS := Vector3(14.95, LOFT, 2.77)                                # (where it lies when he does)
const LEDGE := -0.9; const CLOCK := Vector3(18.9, 1.30, 0)
const JUDGE := Vector3(18.2, LOW, 0)
const CELL := Vector3(-9.4, LOW, 9.3)
const COLOURS := {"wood": Color("5a3a28"), "trim": Color("3a241b"), "dark": Color("15100f"), "gold": Color("a07a30"), "cream": Color("d8caa4"), "red_paint": Color("8c2320"), "banner": Color("7a1f22"), "cloth": Color("4a4f66"), "bronze": Color("55483c"), "rope": Color("8a7048"), "label": Color("cbb98e"), "quilt": Color("8d8a9c"), "wool": Color("b9b19c"), "blue_paint": Color("27415a"), "stone": Color("6b6963"), "cliff": Color("6b6963"), "paper": Color("cfc09a"), "straw": Color("a88d4c"), "sign": Color("e0b42e")}
## What they've written down, so far. And afterwards.
const VERDICTS := [["GUILTY", "NOT GUILTY"], ["GUILTY", "NOT GUILTY"], ["guilty", "not\nguilty"], ["GILTY", "NOT GILTY"], ["GUILTY!!", "OH."], ["GUILTY", "NOT GUILTY"], ["what he\nsaid", "what he\nsaid"], ["GUILTY", "NOT GUILTY"], ["HUNGRY", "STILL\nHUNGRY"], ["GUILTY", "NOT GUILTY"], ["guilty?", "not\nguilty?"], ["GUILTY", "I ALWAYS\nSAID SO"]]

var judge: Judge; var clock: Clock; var guards := []; var jury := []; var stairs: Stairs; var squeakers := []; var sunrise: ShaderMaterial; var paints := []; var axe: Node3D; var bars: Node3D; var ruler: Node3D
var noise := 0.0; var by: Node3D; var woke := 0; var thrown := 0
var _was := {}; var _after := -1.0; var _who: Node3D; var _sun: Node3D; var _dawn: OmniLight3D; var _feathers: MultiMesh; var _pack: MultiMesh; var _fly := []; var _tipped := 0.0; var _lamps := []; var _bars: CollisionShape3D; var _cell: OmniLight3D


func _make() -> void:
	name = "Court"; door = "cage"; box = AABB(Vector3(BACK - 0.5, LOW - 1.5, -SIDE - 0.5), Vector3(FRONT - BACK + 1.0, HIGH + 1.0 - LOW + 1.5, SIDE * 2.0 + 1.0)); spot = CELL; _r.seed = 6
	air = {"mist": Color(0.050, 0.060, 0.060), "gloom": 0.95, "light": Color(0.50, 0.60, 0.64), "near": 10.0, "far": 80.0, "curve": 0.9}
	_walls(); _timber(); _dock(); _aisle(); _loft(); _bench(); _top(); _cellar(); _people(); _lit()


# ------------------------------------------------------------------------------------------------------------ the room

func _plaster(is_floor := false, dado := 2.4) -> ShaderMaterial:
	var p := ShaderMaterial.new(); p.shader = TALLY; p.set_shader_parameter("dust", dust()); p.set_shader_parameter("floor_", is_floor); p.set_shader_parameter("dado", dado); paints.append(p); return p

## A flat piece of it: from a corner, along [u] and up [v].
func _flat(called: String, from: Vector3, u: Vector3, v: Vector3, paint: Material, count := 0.5, hard := true, off := 0.0) -> MeshInstance3D:
	var nu := maxi(int(u.length() / 3.0), 1); var nv := maxi(int(v.length() / 3.0), 1); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := u.cross(v).normalized(); var faces := PackedVector3Array()
	for i in nu:
		for j in nv:
			for q in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var a := float(i + q[0]) / nu; var b := float(j + q[1]) / nv; var edge := maxf(maxf(1.0 - a * nu * 0.7, 1.0 - (1.0 - a) * nu * 0.7), 1.0 - (1.0 - b) * nv * 0.5); var at := from + u * a + v * b
				st.set_color(Color(clampf(count + 0.25 * sin(a * 9.0 + off), 0.0, 1.0), 0, 0, clampf(edge, 0.25, 1.0))); st.set_uv(Vector2(a * u.length() + off, b * v.length())); st.set_normal(n); st.add_vertex(at); faces.append(at)
	st.generate_tangents(); var m := MeshInstance3D.new(); m.name = called; m.mesh = st.commit(); m.material_override = paint; add_child(m, true)
	if hard: var c := CollisionShape3D.new(); var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(faces); c.shape = f; body.add_child(c, true)
	return m

func _walls() -> void:
	var wall := _plaster(); var tall := HIGH - LOW; var long := FRONT - BACK; var wide := SIDE * 2.0
	_flat("Floor", Vector3(BACK, LOW, SIDE), Vector3(long, 0, 0), Vector3(0, 0, -wide), _plaster(true), 0.0, false); solid(Vector3(long + 2.0, 1.0, wide + 2.0), Vector3((BACK + FRONT) * 0.5, LOW - 0.5, 0))
	_flat("Back", Vector3(BACK, LOW, SIDE), Vector3(0, 0, -wide), Vector3(0, tall, 0), wall, 0.75, true, 3.0); _flat("Left", Vector3(BACK, LOW, -SIDE), Vector3(long, 0, 0), Vector3(0, tall, 0), wall, 0.5, true, 40.0); _flat("Right", Vector3(FRONT, LOW, SIDE), Vector3(-long, 0, 0), Vector3(0, tall, 0), wall, 0.62, true, 90.0)
	# the sea, and the sun that's about to come up
	sunrise = ShaderMaterial.new(); sunrise.shader = SUNRISE; sunrise.set_shader_parameter("dust", dust()); sunrise.set_shader_parameter("dim", 1.0); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]: st.set_uv(Vector2((q[0] - 0.5) * wide, q[1] * tall)); st.set_normal(Vector3.LEFT); st.add_vertex(Vector3(FRONT, LOW + q[1] * tall, -SIDE + q[0] * wide))
	var m := MeshInstance3D.new(); m.name = "Sea"; m.mesh = st.commit(); m.material_override = sunrise; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); solid(Vector3(1.0, tall, wide), Vector3(FRONT + 0.5, (LOW + HIGH) * 0.5, 0))
	# overhead, with a hole in it, and the hole goes up to where the rock leaves off
	var h := 3.5; for q in [[BACK, WELL.x - h, -SIDE, SIDE], [WELL.x + h, FRONT, -SIDE, SIDE], [WELL.x - h, WELL.x + h, -SIDE, -h], [WELL.x - h, WELL.x + h, h, SIDE]]: _flat("Over", Vector3(q[0], HIGH, q[2]), Vector3(q[1] - q[0], 0, 0), Vector3(0, 0, q[3] - q[2]), _plaster(false, -9.0), 0.0, false)
	solid(Vector3(FRONT - WELL.x - h, 1.0, wide), Vector3((WELL.x + h + FRONT) * 0.5, HIGH + 0.5, 0)); solid(Vector3(WELL.x - h - BACK, 1.0, wide), Vector3((WELL.x - h + BACK) * 0.5, HIGH + 0.5, 0)); for e: float in [-1.0, 1.0]: solid(Vector3(h * 2.0, 1.0, SIDE - h), Vector3(WELL.x, HIGH + 0.5, e * (SIDE + h) * 0.5))
	THINGS.own(self, "in court well", func(s, r: RandomNumberGenerator, _l, _p):
		THINGS._deep(s)
		for i in 5:                                                     # brick, going up into the dark
			var y := i * 0.40; for k in 26: var a := TAU * (k + 0.5 * (i % 2)) / 26.0; s.box(Vector3(0.80, 0.36, 0.42), Vector3(cos(a) * 3.36, y + 0.2, sin(a) * 3.36), "cliff" if r.randf() < 0.8 else "stone", Basis(Vector3.UP, PI / 2 - a + r.randf_range(-0.04, 0.04)))
		for e: float in [-1.0, 1.0]: s.box(Vector3(7.6, 0.5, 0.42), Vector3(0, -0.12, e * 3.55), "trim"); s.box(Vector3(0.42, 0.5, 7.0), Vector3(e * 3.55, -0.12, 0), "trim")
		for k in 4: var a := PI / 4 + k * PI / 2; s.slab(PackedVector2Array([Vector2(cos(a) * 5.0, sin(a) * 5.0), Vector2(cos(a - 0.62) * 3.4, sin(a - 0.62) * 3.4), Vector2(cos(a - 0.3) * 3.18, sin(a - 0.3) * 3.18), Vector2(cos(a) * 3.18, sin(a) * 3.18), Vector2(cos(a + 0.3) * 3.18, sin(a + 0.3) * 3.18), Vector2(cos(a + 0.62) * 3.4, sin(a + 0.62) * 3.4)]), -0.02, 0.10, "wood")
		, Vector3(WELL.x, HIGH, 0), 0.0, 90.0, COLOURS, "Well")
	for k in 12: var a := TAU * k / 12.0; solid(Vector3(1.8, 2.0, 0.4), Vector3(WELL.x + cos(a) * 3.36, HIGH + 1.0, sin(a) * 3.36), Basis(Vector3.UP, PI / 2 - a))

static func _posts(s, at: Array) -> void:                               # red once, with a stone foot; and what they hold up
	var tall := HIGH - LOW
	for x: float in at:
		for z: float in [-8.7, 7.2]: s.turned(PackedVector2Array([Vector2(0.62, 0), Vector2(0.66, 0.16), Vector2(0.58, 0.36), Vector2(0.46, 0.44)]), Vector3(x, 0, z), "cliff", 18); s.turned(PackedVector2Array([Vector2(0.38, 0.42), Vector2(0.40, 2.0), Vector2(0.37, tall - 0.9)]), Vector3(x, 0, z), "red_paint", 18); s.box(Vector3(1.5, 0.34, 0.5), Vector3(x, tall - 1.05, z), "trim"); s.box(Vector3(0.5, 0.34, 1.8), Vector3(x, tall - 0.75, z), "trim")
		s.box(Vector3(0.52, 0.62, SIDE * 2.0), Vector3(x, tall - 0.30, 0), "trim")


func _timber() -> void:
	THINGS.own(self, "in court timber far", func(s, _r1, _l, _p):
		THINGS._deep(s); var tall := HIGH - LOW; _posts(s, [7.0, 13.0]); for z: float in [-8.7, 7.2]: s.box(Vector3(20.6, 0.5, 0.46), Vector3(14.0, tall - 0.40, z), "trim")
		for x: float in [3.0, 10.0, 16.5, 20.5]: s.box(Vector3(0.30, 0.36, SIDE * 2.0), Vector3(x, tall - 0.18, 0), "wood")
		s.box(Vector3(0.36, 0.44, SIDE * 2.0), Vector3(22.6, tall - 0.22, 0), "trim")
		, Vector3(0, LOW, 0), 0.0, 120.0, COLOURS, "Timber")
	THINGS.own(self, "in court timber near", func(s, r: RandomNumberGenerator, _l, _p):
		THINGS._deep(s); var tall := HIGH - LOW; _posts(s, [-1.0]); for z: float in [-8.7, 7.2]: s.box(Vector3(4.4, 0.5, 0.46), Vector3(-10.0, tall - 0.40, z), "trim")
		s.box(Vector3(0.36, 0.44, SIDE * 2.0), Vector3(-9.6, tall - 0.22, 0), "trim")
		# the way out: nailed shut, from this side, a good many times
		for e: float in [-1.0, 1.0]:
			s.box(Vector3(0.16, 5.6, 2.1), Vector3(BACK + 0.10, 2.8, e * 1.08 - 1.0), "red_paint"); for i in 5: for k in 3: s.egg(Vector3(BACK + 0.20, 0.9 + i * 1.0, e * 1.08 - 1.0 + (k - 1) * 0.62), Vector3(0.07, 0.10, 0.10), "gold", Basis.IDENTITY, 10, 6)
			s.box(Vector3(0.34, 6.0, 0.36), Vector3(BACK + 0.15, 3.0, e * 2.32 - 1.0), "trim")
		s.box(Vector3(0.42, 0.55, 5.4), Vector3(BACK + 0.18, 6.1, -1.0), "trim")
		for q in [[1.1, 0.10], [2.0, -0.16], [2.7, 0.05], [3.6, 0.22], [4.4, -0.07]]: s.box(Vector3(0.09, 0.34, 4.9), Vector3(BACK + 0.27 + r.randf() * 0.05, q[0], -1.0 + r.randf_range(-0.2, 0.2)), "wood", Basis(Vector3.RIGHT, q[1]))
		, Vector3(0, LOW, 0), 0.0, 120.0, COLOURS, "Timber")
	for x: float in [-1.0, 7.0, 13.0]: for z: float in [-8.7, 7.2]: solid(Vector3(0.85, HIGH - LOW, 0.85), Vector3(x, (LOW + HIGH) * 0.5, z))
	# a drum, for anybody who thinks they've been wronged. There's always been one, and there's always been the notice
	var drum := Drum.new(); add_child(drum); drum.setup(self, Vector3(-10.2, LOW, -5.4))
	_board("DO NOT BEAT\nTHE DRUM", Vector3(-10.9, LOW, -3.45), PI / 2 - 0.25, 0.0023); _board("SILENCE\nIN COURT", Vector3(4.3, LOW, 5.2), -PI / 2 - 0.45, 0.0027); _board("SILENCE\nON THE\nSTAIRS", Vector3(-6.2, LOW, -8.35), -0.45, 0.0036)

## A board on a stick: how they carry them in front of a judge.
func _board(text: String, at: Vector3, turn: float, size: float) -> Node3D:
	var n: Node3D = THINGS.own(self, "in court board", func(s, _r1, _l, _p): THINGS._deep(s); s.box(Vector3(0.60, 0.10, 0.44), Vector3(0, 0.05, 0), "trim"); s.box(Vector3(0.09, 2.6, 0.07), Vector3(0, 1.3, -0.05), "trim"); s.box(Vector3(1.22, 1.16, 0.06), Vector3(0, 1.72, 0), "red_paint"); s.box(Vector3(1.06, 1.00, 0.02), Vector3(0, 1.72, 0.035), "dark"); s.egg(Vector3(0, 2.66, -0.05), Vector3(0.09, 0.12, 0.09), "gold", Basis.IDENTITY, 10, 7)
		, at, turn, 50.0, COLOURS, "Board"); _hand(n, text, Vector3(0, 1.72, 0.052), size, Color(0.90, 0.80, 0.56)); return n
static func _hand(on: Node3D, text: String, at: Vector3, size: float, tint: Color, far := 40.0) -> Label3D: var l := THINGS.says(on, text, at, size, tint, far); l.font = load(HAND); var small := size < 0.0030; l.font_size = 44 if small else 96; l.pixel_size = size * 96.0 / l.font_size; l.line_spacing = -0.25 * l.font_size; l.shaded = true; return l


## Where it lets you out: the prisoner's place. They've even put a cushion.
func _dock() -> void:
	THINGS.own(self, "in court dock", func(s, _r1, _l, _p):
		THINGS._deep(s); var o := PackedVector2Array(); for k in 24: o.append(Vector2(cos(TAU * k / 24.0), sin(TAU * k / 24.0)) * 3.2)
		var hole := PackedVector2Array(); for k in 24: hole.append(Vector2(cos(TAU * k / 24.0), sin(TAU * k / 24.0)) * 1.95)
		s.ring(o, hole, 0.0, 0.48, "trim"); for k in o.size(): o[k] *= 1.03
		s.ring(o, hole, 0.48, 0.60, "wood"); for k in 9: var x := (k - 4) * 0.42; var w := sqrt(maxf(1.95 * 1.95 - x * x, 0.0)) * 2.0 + 0.1; s.box(Vector3(0.07, 0.07, w), Vector3(x, 0.56, 0), "bronze"); s.box(Vector3(w, 0.06, 0.07), Vector3(0, 0.52, x), "bronze")
		s.box(Vector3(0.62, 0.30, 2.8), Vector3(3.40, 0.15, 0), "wood")
		for k in 27:
			var a := TAU * (k + 2.5) / 31.0; var at := Vector3(cos(a) * 3.05, 0.6, sin(a) * 3.05); s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.07, 0.12), Vector2(0.04, 0.30), Vector2(0.075, 0.55), Vector2(0.04, 0.80), Vector2(0.05, 1.0)]), at, "red_paint", 8)
			var b := TAU * (k + 3.5) / 31.0; if k < 26: s.beam(at + Vector3(0, 1.04, 0), Vector3(cos(b) * 3.05, 1.64, sin(b) * 3.05), 0.17, 0.12, "trim")
		, Vector3(WELL.x, LOW, 0), 0.0, 80.0, COLOURS, "Dock")
	var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = 3.25; c.shape.height = 0.6; c.position = Vector3(WELL.x, LOW + 0.3, 0); body.add_child(c); solid(Vector3(0.66, 0.30, 2.8), Vector3(WELL.x + 3.42, LOW + 0.15, 0))
	for k in 10: var a := TAU * (k + 1.25) / 11.5; solid(Vector3(1.85, 1.2, 0.18), Vector3(WELL.x + cos(a) * 3.05, LOW + 1.2, sin(a) * 3.05), Basis(Vector3.UP, PI / 2 - a))
	var charge: Node3D = THINGS.own(self, "in court charge", func(s, _r1, _l, _p): THINGS._deep(s); s.box(Vector3(1.0, 1.42, 0.015), Vector3.ZERO, "paper"); s.box(Vector3(1.10, 0.05, 0.05), Vector3(0, 0.71, 0), "trim"); s.egg(Vector3(0.30, -0.52, 0.012), Vector3(0.10, 0.10, 0.015), "red_paint", Basis.IDENTITY, 12, 4); s.box(Vector3(0.04, 1.6, 0.04), Vector3(0, 0, -0.05), "trim")
		, Vector3(WELL.x + 3.45, LOW + 1.55, 2.35), -2.11, 40.0, COLOURS, "Charge")
	_hand(charge, "THE PRISONER\nis charged with\nWAKING\nEVERYBODY UP.\nEvery day.\nAt dawn.", Vector3(0, 0.20, 0.014), 0.00155, Color("2a1a14")); _hand(charge, "Off with his head.\nAT DAWN.", Vector3(-0.08, -0.44, 0.014), 0.0015, Color("7c1a16"))


## Down the middle, between the guards, and round what's in the way.
func _aisle() -> void:
	THINGS.own(self, "in court block", func(s, _r1, _l, _p):
		THINGS._deep(s); s.box(Vector3(3.4, 0.36, 5.2), Vector3(0, 0.18, 0), "wood"); s.box(Vector3(2.9, 0.06, 4.7), Vector3(0, 0.39, 0), "trim")
		s.turned(PackedVector2Array([Vector2(0.80, 0.36), Vector2(0.70, 0.62), Vector2(0.66, 1.05), Vector2(0.70, 1.18), Vector2(0.0, 1.20)]), Vector3.ZERO, "bark", 14)
		for e: float in [-1.0, 1.0]: s.box(Vector3(0.34, 10.4, 0.34), Vector3(0, 5.5, e * 1.75), "trim"); s.box(Vector3(0.12, 9.6, 0.08), Vector3(0, 5.4, e * 1.56), "bronze"); s.beam(Vector3(1.4, 0.4, e * 1.75), Vector3(0.1, 3.0, e * 1.75), 0.18, 0.18, "trim"); s.beam(Vector3(-1.4, 0.4, e * 1.75), Vector3(-0.1, 3.0, e * 1.75), 0.18, 0.18, "trim")
		s.box(Vector3(0.42, 0.44, 4.4), Vector3(0, 10.7, 0), "trim"); s.turned(PackedVector2Array([Vector2(0.30, -0.10), Vector2(0.24, -0.03), Vector2(0.24, 0.03), Vector2(0.30, 0.10)]), Vector3(0.36, 10.7, 0), "bronze", 16)
		s.cushion_of(Vector2(1.25, 0.95), Vector3(0, 1.21, 0), 0.34, "cream"); s.box(Vector3(0.9, 0.62, 0.7), Vector3(-0.9, 0.7, 1.05), "straw")
		, BLOCK, 0.0, 90.0, COLOURS, "Block")
	solid(Vector3(3.4, 0.38, 5.2), BLOCK + Vector3(0, 0.19, 0)); solid(Vector3(1.2, 1.2, 1.2), BLOCK + Vector3(0, 0.6, 0)); for e: float in [-1.0, 1.0]: solid(Vector3(0.5, 10.4, 0.4), BLOCK + Vector3(0, 5.4, e * 1.75))
	axe = THINGS.own(self, "in court axe", func(s, _r1, _l, _p):
		THINGS._deep(s); var o := PackedVector2Array(); for k in 15: var t := k / 14.0; o.append(Vector2(lerpf(-1.42, 1.42, t), 0.42 + 0.62 * sin(t * PI)))
		o.append_array(PackedVector2Array([Vector2(0.86, -0.10), Vector2(0.62, -0.62), Vector2(-0.62, -0.62), Vector2(-0.86, -0.10)])); s.at = Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); s.slab(o, -0.06, 0.06, "bronze"); s.at = Transform3D.IDENTITY; s.box(Vector3(0.26, 0.40, 3.0), Vector3(0, 0.74, 0), "trim"); s.tube(PackedVector3Array([Vector3(0, 0.9, 0), Vector3(0, 1.36, 0)]), 0.05, "rope", 6)
		, BLOCK + Vector3(0, 9.3, 0), 0.0, 90.0, COLOURS, "Axe")
	# feathers, for when it does
	_feathers = MultiMesh.new(); _feathers.transform_format = MultiMesh.TRANSFORM_3D; var q := QuadMesh.new(); q.size = Vector2(0.26, 0.08); _feathers.mesh = q; _feathers.instance_count = 60; _feathers.visible_instance_count = 0; var white := StandardMaterial3D.new(); white.albedo_color = Color(0.92, 0.90, 0.84); white.cull_mode = BaseMaterial3D.CULL_DISABLED; white.roughness = 1.0; _many("Feathers", _feathers, white)
	_pack = MultiMesh.new(); _pack.transform_format = MultiMesh.TRANSFORM_3D; _pack.use_colors = true; q = QuadMesh.new(); q.size = Vector2(0.62, 0.90); _pack.mesh = q; _pack.instance_count = 52; _pack.visible_instance_count = 0; var face := StandardMaterial3D.new(); face.vertex_color_use_as_albedo = true; face.cull_mode = BaseMaterial3D.CULL_DISABLED; face.roughness = 0.7; _many("Pack", _pack, face)
func _many(called: String, mm: MultiMesh, paint: Material) -> void: var m := MultiMeshInstance3D.new(); m.name = called; m.multimesh = mm; m.material_override = paint; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(BACK, LOW, -SIDE), Vector3(FRONT - BACK, HIGH - LOW, SIDE * 2.0)); add_child(m)


## Up along the wall, and across to his desk. The stairs are the Stairs'.
func _loft() -> void:
	stairs = Stairs.new(); add_child(stairs); stairs.setup(self); var y := LOFT - LOW
	THINGS.own(self, "in court loft", func(s, r: RandomNumberGenerator, _l, _p):
		THINGS._deep(s); var n := int((16.3 - TOP.x) / 0.42)
		for k in n: var x := TOP.x + (k + 0.5) * (16.3 - TOP.x) / n; s.box(Vector3(0.40, 0.10, 3.0), Vector3(x, y - 0.05 + r.randf_range(-0.008, 0.008), -10.5), "wood")
		for k in 8: s.box(Vector3(3.0, 0.10, 0.44), Vector3(14.8, y - 0.05, -8.76 + k * 0.46), "wood")
		s.box(Vector3(16.3 - TOP.x, 0.34, 0.24), Vector3((16.3 + TOP.x) * 0.5, y - 0.28, -9.12), "trim"); for e: float in [-1.0, 1.0]: s.box(Vector3(0.22, 0.34, 3.6), Vector3(14.8 + e * 1.4, y - 0.28, -7.2), "trim")
		for x: float in [TOP.x + 0.2, 9.6, 13.3, 16.2]: s.box(Vector3(0.26, y - 0.4, 0.26), Vector3(x, (y - 0.4) * 0.5, -9.12), "trim"); s.beam(Vector3(x, y - 1.5, -9.12), Vector3(x + (0.9 if x < 16.0 else -0.9), y - 0.42, -9.12), 0.16, 0.16, "trim")
		for q in [[Vector3(TOP.x + 0.1, y, -9.08), Vector3(13.2, y, -9.08)], [Vector3(13.35, y, -9.0), Vector3(13.35, y, -5.7)], [Vector3(16.25, y, -12.0), Vector3(16.25, y, -5.7)]]:
			var a: Vector3 = q[0]; var b: Vector3 = q[1]; var many := int(a.distance_to(b) / 0.36); s.beam(a + Vector3(0, 1.05, 0), b + Vector3(0, 1.05, 0), 0.15, 0.12, "trim"); s.beam(a + Vector3(0, 0.14, 0), b + Vector3(0, 0.14, 0), 0.09, 0.09, "trim")
			for k in many + 1: s.turned(PackedVector2Array([Vector2(0.035, 0.1), Vector2(0.055, 0.28), Vector2(0.03, 0.45), Vector2(0.055, 0.68), Vector2(0.035, 1.02)]), a.lerp(b, k / float(many)), "red_paint", 7)
		for k in 34:                                                    # boards, up to the stairs (what's behind them is nobody's business)
			var x := FOOT.x + (k + 0.5) * (TOP.x - FOOT.x) / 34.0; var h := (x - FOOT.x) / (TOP.x - FOOT.x) * y - 0.10; if h > 0.05: s.box(Vector3((TOP.x - FOOT.x) / 34.0 - 0.012, h, 0.07), Vector3(x, h * 0.5, -9.03 + r.randf_range(-0.012, 0.012)), "wood")
		s.beam(Vector3(FOOT.x, 0.0, -8.98), Vector3(TOP.x, y, -8.98), 0.16, 0.30, "trim"); s.beam(Vector3(FOOT.x + 0.2, 1.08, -8.98), Vector3(TOP.x, y + 1.05, -8.98), 0.13, 0.12, "trim"); s.box(Vector3(0.24, 1.35, 0.24), Vector3(FOOT.x + 0.12, 0.67, -8.98), "trim"); s.egg(Vector3(FOOT.x + 0.12, 1.45, -8.98), Vector3.ONE * 0.17, "gold", Basis.IDENTITY, 12, 8)
		for k in 34: var at := Vector3(FOOT.x + 0.5 + k * 0.365, (0.5 + k * 0.365) / (TOP.x - FOOT.x) * y, -8.98); s.turned(PackedVector2Array([Vector2(0.035, 0.1), Vector2(0.055, 0.28), Vector2(0.03, 0.45), Vector2(0.055, 0.68), Vector2(0.035, 1.02)]), at, "red_paint", 7)
		, Vector3(0, LOW, 0), 0.0, 100.0, COLOURS, "Loft")
	solid(Vector3(16.4 - TOP.x, 0.4, 3.1), Vector3((16.4 + TOP.x) * 0.5, LOFT - 0.2, -10.5)); solid(Vector3(3.1, 0.4, 3.8), Vector3(14.8, LOFT - 0.2, -7.2))
	solid(Vector3(13.2 - TOP.x, 1.2, 0.16), Vector3((13.2 + TOP.x) * 0.5, LOFT + 0.6, -9.08)); solid(Vector3(0.16, 1.2, 3.4), Vector3(13.35, LOFT + 0.6, -7.4)); solid(Vector3(0.16, 1.2, 6.3), Vector3(16.25, LOFT + 0.6, -8.85)); var up := Basis(Vector3.BACK, atan2(y, TOP.x - FOOT.x)); solid(Vector3(Vector2(TOP.x - FOOT.x, y).length(), 1.7, 0.16), (FOOT + TOP) * 0.5 * Vector3(1, 1, 0) + Vector3(0, 0.45, -9.0), up); solid(Vector3(TOP.x - FOOT.x - 3.0, 1.6, 0.16), Vector3((FOOT.x + TOP.x) * 0.5 + 1.5, LOW + 0.8, -9.03)); solid(Vector3(5.5, 2.2, 0.16), Vector3(TOP.x - 2.75, LOW + 2.3, -9.03))
	for q in [[0.22, -10.9], [0.40, -10.0], [0.55, -11.1], [0.72, -10.2], [0.88, -10.9]]: var d := Squeaker.new(); add_child(d); d.setup(self, FOOT.lerp(TOP, q[0]) * Vector3(1, 1, 0) + Vector3(0, 0, q[1])); squeakers.append(d)
	for q in [Vector3(8.2, LOFT, -10.9), Vector3(10.6, LOFT, -10.0), Vector3(12.9, LOFT, -10.8), Vector3(14.4, LOFT, -7.6)]: var d := Squeaker.new(); add_child(d); d.setup(self, q); squeakers.append(d)


## His desk, from where you'd be if you'd been bad: as high as a house. What's on it you only find out once you're up there.
func _bench() -> void:
	var y := LOFT - LOW
	THINGS.own(self, "in court bench", func(s, r: RandomNumberGenerator, _l, _p):
		THINGS._deep(s); s.box(Vector3(3.6, 0.26, 11.2), Vector3(0, y - 0.13, 0), "trim"); s.box(Vector3(3.2, y - 0.3, 10.6), Vector3(0.05, (y - 0.3) * 0.5, 0), "wood"); s.box(Vector3(3.5, 0.40, 11.0), Vector3(0, 0.2, 0), "trim")
		for k in 5: var z := (k - 2) * 2.08; s.box(Vector3(0.10, 3.5, 1.76), Vector3(-1.60, 2.5, z), "trim"); s.box(Vector3(0.08, 3.1, 1.40), Vector3(-1.65, 2.5, z), "red_paint"); s.egg(Vector3(-1.69, 2.5, z), Vector3(0.04, 0.42, 0.42), "gold", Basis.IDENTITY, 18, 10)
		s.box(Vector3(0.14, 0.30, 10.9), Vector3(-1.64, y - 0.55, 0), "gold")
		# books, nobody's ever opened one; ink, dry; sticks he used to throw at people
		for q in [[-0.6, 4.1, 0.2, 5], [0.7, 4.6, -0.3, 3]]:
			var h := y; for k in int(q[3]): var t := r.randf_range(0.20, 0.34); s.box(Vector3(1.15, t, 0.86), Vector3(q[0], h + t * 0.5, q[1]), ["banner", "blue_paint", "trim"][(k + int(q[3])) % 3], Basis(Vector3.UP, q[2] + r.randf_range(-0.2, 0.2))); h += t
		s.turned(PackedVector2Array([Vector2(0.30, 0), Vector2(0.34, 0.06), Vector2(0.28, 0.42), Vector2(0.32, 0.78), Vector2(0.27, 0.78), Vector2(0.24, 0.10)]), Vector3(-1.25, y, -2.7), "red_paint", 14); for k in 9: var a := k * 0.7; s.box(Vector3(0.07, 0.95, 0.02), Vector3(-1.25 + cos(a) * 0.15, y + 0.72, -2.7 + sin(a) * 0.15), "label", Basis(Vector3(sin(a), 0, -cos(a)).normalized(), -0.14) * Basis(Vector3.UP, a))
		s.turned(PackedVector2Array([Vector2(0.52, 0), Vector2(0.52, 0.16), Vector2(0.44, 0.16), Vector2(0.40, 0.08), Vector2(0.0, 0.07)]), Vector3(-1.25, y, 3.0), "dark", 18)
		s.turned(PackedVector2Array([Vector2(0.62, 0), Vector2(0.64, 0.10), Vector2(0.56, 0.24), Vector2(0.0, 0.25)]), Vector3(NAPS.x - BENCH.x, y, NAPS.z), "trim", 20); s.turned(PackedVector2Array([Vector2(0.575, 0.12), Vector2(0.65, 0.13), Vector2(0.65, 0.17), Vector2(0.575, 0.18)]), Vector3(NAPS.x - BENCH.x, y, NAPS.z), "gold", 20)
		s.box(Vector3(0.80, 0.40, 0.62), Vector3(RULER.x - BENCH.x, y + 0.20, RULER.z), "banner"); s.box(Vector3(0.76, 0.32, 0.66), Vector3(RULER.x - BENCH.x, y + 0.20, RULER.z), "cream")
		for k in 5: s.box(Vector3(0.62, 0.012, 0.86), Vector3(-0.9 + r.randf_range(-0.3, 0.3), y + 0.008 + k * 0.006, -4.6 + r.randf_range(-0.3, 0.3)), "paper", Basis(Vector3.UP, r.randf_range(-0.7, 0.7)))
		, Vector3(BENCH.x, LOW, 0), 0.0, 120.0, COLOURS, "Bench")
	solid(Vector3(3.6, y, 11.2), Vector3(BENCH.x, LOW + y * 0.5, 0)); for q in [[-0.6, 4.1, 1.3], [0.7, 4.6, 0.8]]: solid(Vector3(1.2, q[2], 0.95), Vector3(BENCH.x + q[0], LOFT + q[2] * 0.5, q[1]))
	ruler = Node3D.new(); ruler.name = "Ruler"; ruler.position = RULER; add_child(ruler)
	THINGS.own(ruler, "in court ruler", func(s, _r1, _l, _p):
		THINGS._deep(s); s.box(Vector3(0.96, 0.07, 5.9), Vector3(0, 0.035, 0.12), "sign"); for k in 29: s.box(Vector3(0.40 if k % 5 == 0 else 0.22, 0.006, 0.025), Vector3(-0.48 + (0.20 if k % 5 == 0 else 0.11), 0.073, -2.7 + k * 0.2), "dark")
		for e: float in [-1.0, 1.0]: s.box(Vector3(0.14, 0.008, 0.92), Vector3(0, 0.074, CROSS.z - RULER.z), "red_paint", Basis(Vector3.UP, e * PI / 4))
		, Vector3.ZERO, 0.0, 60.0, COLOURS, "Look")
	var bell := Bell.new(); add_child(bell); bell.setup(self, Vector3(15.85, LOFT, -4.75))


## Over his head: the clock, on a shelf of its own, where nobody was ever going to get at it.
func _top() -> void:
	THINGS.own(self, "in court shelf", func(s, _r1, _l, _p):
		THINGS._deep(s); var y := LEDGE - LOW
		for e: float in [-1.0, 1.0]: s.turned(PackedVector2Array([Vector2(0.66, 0), Vector2(0.70, 0.16), Vector2(0.60, 0.40), Vector2(0.46, 0.46), Vector2(0.44, y - 0.6)]), Vector3(18.4, 0, e * 6.6), "red_paint", 18); s.box(Vector3(1.6, 0.40, 1.2), Vector3(18.4, y - 0.80, e * 6.6), "trim"); s.beam(Vector3(18.4, y - 2.0, e * 6.4), Vector3(18.4, y - 0.7, e * 4.6), 0.26, 0.26, "trim")
		s.box(Vector3(3.9, 0.22, 14.8), Vector3(18.3, y - 0.11, 0), "wood"); s.box(Vector3(3.6, 0.40, 14.4), Vector3(18.35, y - 0.42, 0), "trim"); s.box(Vector3(0.10, 0.24, 14.4), Vector3(16.50, y - 0.42, 0), "gold")
		for k in 15: s.box(Vector3(0.34, 0.26, 0.34), Vector3(16.62, y - 0.72, (k - 7) * 1.0), "red_paint")
		s.box(Vector3(0.10, 1.0, 4.6), Vector3(16.40, y - 0.72, 0), "dark"); s.box(Vector3(0.06, 1.14, 4.76), Vector3(16.44, y - 0.72, 0), "gold")
		, Vector3(0, LOW, 0), 0.0, 120.0, COLOURS, "Shelf")
	solid(Vector3(3.9, 0.6, 14.8), Vector3(18.3, LEDGE - 0.3, 0)); for e: float in [-1.0, 1.0]: solid(Vector3(0.95, LEDGE - LOW, 0.95), Vector3(18.4, (LEDGE + LOW) * 0.5, e * 6.6)); solid(Vector3(3.9, 6.0, 0.4), Vector3(18.3, LEDGE + 3.0, e * 7.5))
	_hand(self, "SILENCE IN COURT", Vector3(16.34, LEDGE - 0.74, 0), 0.0057, Color(0.86, 0.68, 0.32), 60.0).rotation.y = -PI / 2
	clock = Clock.new(); add_child(clock); clock.setup(self); judge = Judge.new(); add_child(judge); judge.setup(self)
	# the sun. It's on a rope
	_sun = THINGS.own(self, "red court sun", func(s, _r1, _l, _p):
		THINGS._deep(s); s.turned(PackedVector2Array([Vector2(0.0, 0.10), Vector2(2.7, 0.10), Vector2(2.85, 0.0), Vector2(2.7, -0.10), Vector2(0.0, -0.10)]), Vector3.ZERO, "red_paint", 48)
		for k in 20: var a := TAU * k / 20.0; var o := Vector3(cos(a), 0, sin(a)); var side := Vector3(-sin(a), 0, cos(a)); s.tri(o * 2.95 + side * 0.36, o * (3.9 if k % 2 else 4.4), o * 2.95 - side * 0.36, "gold"); s.tri(o * 2.95 - side * 0.36, o * (3.9 if k % 2 else 4.4), o * 2.95 + side * 0.36, "gold")
		, Vector3(23.4, LOW + 1.2, 0), 0.0, 120.0, COLOURS, "Sun"); _sun.basis = Basis(Vector3.BACK, PI / 2)
	THINGS.own(self, "in court waves", func(s, _r1, _l, _p):
		THINGS._deep(s)
		for i in 3:
			var x := 23.05 - i * 0.38; var o := PackedVector2Array([Vector2(SIDE, 0.0)]); var top := 4.4 - i * 0.75; for k in 145: var z := SIDE - k * SIDE / 72.0; o.append(Vector2(z, top + 0.62 * absf(sin((z / 2.1 + i * 0.37) * PI)) + 0.10 * sin(z * 0.9 + i)))
			o.append(Vector2(-SIDE, 0.0)); s.at = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(x, 0, 0)); var flat := PackedVector2Array(); for v in o: flat.append(Vector2(v.x, -v.y))
			s.slab(flat, -0.04, 0.04, "blue_paint"); s.at = Transform3D.IDENTITY; var crest := PackedVector3Array(); for k in range(1, 146): crest.append(Vector3(x - 0.05, o[k].y - 0.04, o[k].x))
			s.tube(crest, 0.045, "cream", 5)
		, Vector3(0, LOW, 0), 0.0, 120.0, COLOURS, "Waves")


## Where they keep him. He's not in. He's done what he could about the light.
func _cellar() -> void:
	THINGS.own(self, "in court cell", func(s, r: RandomNumberGenerator, _l, _p):
		THINGS._deep(s); var z0 := -2.9
		for q in [[Vector3(2.4, 0, z0), Vector3(2.4, 0, 2.6), 14], [Vector3(-2.5, 0, z0), Vector3(-1.05, 0, z0), 4], [Vector3(1.05, 0, z0), Vector3(2.4, 0, z0), 4]]:
			var a: Vector3 = q[0]; var b: Vector3 = q[1]; for k in int(q[2]) + 1: var at := a.lerp(b, k / float(q[2])); s.tube(PackedVector3Array([at, at + Vector3(0, 4.3, 0)]), 0.045, "bronze", 7)
			for h: float in [0.12, 2.2, 4.2]: s.beam(a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.12, 0.12, "bronze")
		s.box(Vector3(5.0, 0.22, 5.6), Vector3(-0.05, 4.4, -0.15), "trim"); for at in [Vector3(2.4, 0, z0), Vector3(-1.05, 0, z0), Vector3(1.05, 0, z0)]: s.box(Vector3(0.24, 4.3, 0.24), at + Vector3(0, 2.15, 0), "trim")
		s.box(Vector3(2.3, 0.24, 0.24), Vector3(0, 3.2, z0), "trim")
		# a perch, worn in one place; straw; every pillow there was; and the alarm clocks, wrapped up so they can't be heard
		for e: float in [-1.0, 1.0]: s.box(Vector3(0.16, 1.05, 0.16), Vector3(e * 1.0, 0.52, 0), "trim"); s.box(Vector3(0.2, 0.10, 0.9), Vector3(e * 1.0, 0.05, 0), "trim")
		s.tube(PackedVector3Array([Vector3(-1.2, 1.05, 0), Vector3(-0.4, 1.05, 0), Vector3(0, 1.02, 0), Vector3(0.4, 1.05, 0), Vector3(1.2, 1.05, 0)]), PackedFloat32Array([0.075, 0.075, 0.058, 0.075, 0.075]), "wood", 10)
		s.egg(Vector3(0, 0.02, 0.1), Vector3(1.9, 0.10, 1.3), "straw", Basis.IDENTITY, 20, 6)
		for q in [[-0.75, 2.6, 0.2], [0.0, 2.75, -0.15], [0.70, 2.55, 0.1], [-0.35, 3.15, 0.3], [0.45, 3.2, -0.2]]: s.at = Transform3D(Basis(Vector3.BACK, q[2]) * Basis(Vector3.RIGHT, PI / 2), Vector3(q[0], q[1], 2.42)); s.cushion_of(Vector2(0.95, 0.62), Vector3.ZERO, 0.28, ["cream", "quilt", "cream", "banner", "cream"][int(q[1] * 10) % 5])
		s.at = Transform3D.IDENTITY; s.box(Vector3(2.4, 0.10, 0.16), Vector3(0, 2.18, 2.6), "trim"); s.box(Vector3(2.4, 0.10, 0.16), Vector3(0, 3.62, 2.6), "trim")
		for k in 6:
			var at := Vector3(-2.05 + 0.55 * (k % 3), 0.24 + 0.40 * (k / 3), 1.9 - 0.12 * (k % 2)); s.at = Transform3D(Basis(Vector3.UP, r.randf_range(-0.6, 0.6)), at); s.egg(Vector3.ZERO, Vector3(0.24, 0.24, 0.18), ["quilt", "banner", "cloth"][k % 3], Basis.IDENTITY, 14, 9); for e: float in [-1.0, 1.0]: s.egg(Vector3(e * 0.12, 0.24, 0), Vector3(0.08, 0.06, 0.05), "gold", Basis(Vector3.BACK, -e * 0.5), 8, 5)
			s.tube(_ring(0.245, 0.06), 0.022, "rope", 5); s.tube(_ring(0.215, -0.08), 0.022, "rope", 5)
		s.at = Transform3D.IDENTITY; s.box(Vector3(1.7, 0.03, 0.9), Vector3(1.5, 0.02, 1.6), "cloth", Basis(Vector3.UP, 0.2))
		, CELL, 0.0, 70.0, COLOURS, "Cell")
	for q in [[Vector3(0.16, 4.4, 5.6), Vector3(2.4, 2.2, -0.15)], [Vector3(1.5, 4.4, 0.16), Vector3(-1.8, 2.2, -2.9)], [Vector3(1.4, 4.4, 0.16), Vector3(1.75, 2.2, -2.9)], [Vector3(2.3, 1.2, 0.2), Vector3(0, 3.8, -2.9)], [Vector3(5.0, 0.3, 5.6), Vector3(-0.05, 4.4, -0.15)]]: solid(q[0], CELL + q[1])
	bars = Node3D.new(); bars.name = "Bars"; bars.position = CELL + Vector3(0, 0, -2.9); add_child(bars)
	THINGS.own(bars, "in court bars", func(s, _r1, _l, _p): THINGS._deep(s); for k in 6: s.tube(PackedVector3Array([Vector3(-0.83 + k * 0.332, 0.05, 0), Vector3(-0.83 + k * 0.332, 3.05, 0)]), 0.045, "bronze", 7)
		, Vector3.ZERO, 0.0, 70.0, COLOURS, "Look"); THINGS.own(bars, "in court bars across", func(s, _r1, _l, _p): THINGS._deep(s); for h: float in [0.15, 1.5, 2.95]: s.box(Vector3(1.9, 0.12, 0.10), Vector3(0, h, 0), "bronze"); s.box(Vector3(0.34, 0.42, 0.18), Vector3(0.70, 1.5, -0.10), "gold"); s.box(Vector3(0.05, 0.14, 0.02), Vector3(0.70, 1.47, -0.20), "dark")
		, Vector3.ZERO, 0.0, 70.0, COLOURS, "Across")
	_bars = CollisionShape3D.new(); _bars.shape = BoxShape3D.new(); _bars.shape.size = Vector3(1.9, 3.2, 0.2); _bars.position = CELL + Vector3(0, 1.6, -2.9); body.add_child(_bars)
	var sign_: Node3D = THINGS.own(self, "in court tag", func(s, _r1, _l, _p): THINGS._deep(s); s.box(Vector3(1.5, 0.56, 0.05), Vector3.ZERO, "wood"), CELL + Vector3(0, 3.62, -3.06), PI, 40.0, COLOURS, "CellSign"); _hand(sign_, "the condemned.\nplease don't wake him", Vector3(0, 0, 0.03), 0.0018, Color(0.90, 0.84, 0.68))
	_hand(self, "I can hold it.\nI can hold it.\nI can hold it.\nI can ho", Vector3(BACK + 0.03, LOW + 3.3, 9.0), 0.0040, Color(0.80, 0.77, 0.64), 30.0).rotation.y = PI / 2
static func _ring(far: float, z: float) -> PackedVector3Array:
	var o := PackedVector3Array(); for k in 15: o.append(Vector3(cos(TAU * k / 14.0) * far, sin(TAU * k / 14.0) * far, z))
	return o


func _people() -> void:
	for q in [[1.4, 1, 0], [1.4, -1, 1], [8.6, 1, 2], [8.6, -1, 3], [-8.9, -2.35, 1], [11.0, 1, 0]]: var g := Guard.new(); add_child(g); g.setup(self, Vector3(q[0], LOW, q[1] * 3.5), q[2], guards.size()); guards.append(g)
	# twelve good chairs and true
	THINGS.own(self, "in court jury", func(s, _r1, _l, _p):
		THINGS._deep(s); s.box(Vector3(10.4, 0.8, 2.0), Vector3(0, 0.4, 0.0), "wood"); s.box(Vector3(10.4, 1.7, 2.0), Vector3(0, 0.85, 2.0), "wood"); s.box(Vector3(10.6, 1.9, 0.14), Vector3(0, 0.95, -1.06), "wood"); s.box(Vector3(10.8, 0.14, 0.34), Vector3(0, 1.94, -1.06), "trim")
		for k in 7: s.box(Vector3(0.12, 1.8, 0.06), Vector3(-5.1 + k * 1.7, 0.95, -1.15), "trim")
		for e: float in [-1.0, 1.0]: s.box(Vector3(0.14, 2.8, 4.1), Vector3(e * 5.26, 1.4, 0.95), "wood"); s.box(Vector3(0.30, 0.14, 4.3), Vector3(e * 5.26, 2.86, 0.95), "trim")
		, Vector3(3.0, LOW, 8.85), 0.0, 90.0, COLOURS, "JuryBox")
	solid(Vector3(10.6, 2.0, 0.3), Vector3(3.0, LOW + 1.0, 7.8)); solid(Vector3(10.4, 0.8, 2.0), Vector3(3.0, LOW + 0.4, 8.85)); solid(Vector3(10.4, 1.7, 2.2), Vector3(3.0, LOW + 0.85, 10.9)); for e: float in [-1.0, 1.0]: solid(Vector3(0.2, 2.9, 4.2), Vector3(3.0 + e * 5.26, LOW + 1.45, 9.8))
	for k in 12: var j := Juror.new(); add_child(j); j.setup(self, Vector3(-1.2 + (k % 6) * 1.68, LOW + (0.8 if k < 6 else 1.7), 8.95 if k < 6 else 10.95), k); jury.append(j)


func _lit() -> void:
	# candles that have been the same length for as long as anybody can remember
	THINGS.own(self, "in court candles", func(s, _r1, _l, _p):
		THINGS._deep(s)
		for q in [Vector3(-0.4, 0, 5.2), Vector3(-0.4, 0, -5.2), Vector3(11.8, 0, 5.4), Vector3(11.8, 0, -5.4), Vector3(-6.2, 0, 6.0)]:
			s.turned(PackedVector2Array([Vector2(0.36, 0), Vector2(0.30, 0.08), Vector2(0.06, 0.20), Vector2(0.05, 1.7), Vector2(0.09, 1.76), Vector2(0.26, 1.84), Vector2(0.28, 1.90), Vector2(0.0, 1.88)]), q, "bronze", 14); s.turned(PackedVector2Array([Vector2(0.13, 1.88), Vector2(0.12, 2.40), Vector2(0.0, 2.42)]), q, "cream", 12); for k in 4: var a := k * 1.9; s.egg(q + Vector3(cos(a) * 0.12, 2.12 - 0.05 * k, sin(a) * 0.12), Vector3(0.03, 0.12 + 0.03 * k, 0.03), "cream", Basis.IDENTITY, 7, 5)
		, Vector3(0, LOW, 0), 0.0, 60.0, COLOURS, "Candles")
	for q in [Vector3(-0.4, 2.42, 5.2), Vector3(-0.4, 2.42, -5.2), Vector3(11.8, 2.42, 5.4), Vector3(11.8, 2.42, -5.4), Vector3(-6.2, 2.42, 6.0)]: flame(self, q + Vector3(0, LOW, 0), 0.34)
	for q in [[Vector3(0.2, LOW + 3.6, 4.6), 5.0, 14.0], [Vector3(0.2, LOW + 3.6, -5.0), 4.6, 14.0], [Vector3(11.0, LOW + 4.0, 5.0), 4.6, 14.0], [Vector3(11.0, LOW + 4.0, -5.0), 4.4, 14.0], [Vector3(-8.6, LOW + 4.2, -5.6), 3.4, 11.0]]: _lamps.append(lamp(q[0], Color(1.0, 0.62, 0.30), q[1], q[2], false))
	var down := SpotLight3D.new(); down.name = "DownTheWell"; down.position = Vector3(WELL.x, HIGH + 1.6, 0); down.rotation.x = -PI / 2; down.light_color = Color(0.62, 0.86, 0.72); down.light_energy = 26.0; down.spot_attenuation = 0.6; down.spot_range = 24.0; down.spot_angle = 22.0; down.shadow_enabled = not FINE.lite; down.shadow_bias = 0.15; down.shadow_normal_bias = 3.0; add_child(down)
	var on := SpotLight3D.new(); on.name = "OnTheBench"; on.position = Vector3(7.6, -3.2, 0); on.basis = Basis.looking_at(Vector3(18.0, -5.6, 0) - on.position, Vector3.UP); on.light_color = Color(0.80, 0.84, 1.0); on.light_energy = 11.0; on.spot_attenuation = 0.7; on.spot_range = 28.0; on.spot_angle = 38.0; on.shadow_enabled = not FINE.lite; on.shadow_bias = 0.22; on.shadow_normal_bias = 4.0; add_child(on)
	lamp(Vector3(15.2, 2.4, 0), Color(0.78, 0.84, 1.0), 1.7, 8.0, false); _dawn = lamp(Vector3(20.8, LOW + 6.5, 0), Color(1.0, 0.56, 0.26), 0.0, 40.0, false); _cell = lamp(CELL + Vector3(0.6, 2.4, 0.6), Color(0.66, 0.76, 1.0), 2.4, 6.5, false); _dawn.visible = false


# ------------------------------------------------------------------------------------------------------ what you can hear

## Somebody's made one. [much]: 1 is enough to wake anybody. Where, and whose.
func heard(much: float, who_: Node3D) -> void:
	if done: return
	noise = minf(noise + much, 1.6); if who_: by = who_

func _listen(dt: float) -> void:
	var here := who()
	for p in _was.keys(): if not is_instance_valid(p) or not p in here: _was.erase(p)
	for p in here:
		var at: Vector3 = p.global_position; if not _was.has(p):
			_was[p] = [at, 0.0]; if p.has_signal("event") and not p.event.is_connected(_did.bind(p)): p.event.connect(_did.bind(p))
			continue
		var v: Vector3 = (at - _was[p][0]) / maxf(dt, 0.001); if v.length() > 60.0: v = Vector3.ZERO
		if lift_ and lift_.riding(p): _was[p] = [at, 0.0]; continue
		var fast := Vector2(v.x, v.z).length(); var fell: float = _was[p][1]
		if fast > 4.6 and absf(v.y) < 4.5: heard(dt * 1.05 * minf(fast / 8.0, 1.5), p)
		if fell < -4.5 and v.y > -1.0: heard(clampf(-fell / 26.0, 0.2, 0.9), p)
		_was[p] = [at, minf(v.y, 0.0)]
	noise = maxf(noise - dt * (0.22 if judge.state == 0 else 0.0), 0.0)
var lift_: Node3D                       # (the cage's door, if it's come by that: what it does isn't your fault)
const LOUD := {"idle_fart": 1.2, "glide": 1.2, "smash": 0.7, "charge": 0.35, "bonk": 0.5, "bonked_someone": 0.6, "squished": 0.4, "knocked": 0.3, "knocked_hard": 0.4, "dived": 0.5, "splat": 0.7, "scoot": 0.2}
func _did(what: String, p: Node3D) -> void: if is_inside_tree() and is_visible_in_tree() and inside(p.global_position + Vector3.UP * 0.3): heard(LOUD.get(what, 0.0), p)


## He's had it down on the block: everybody jumps.
func bang() -> void:
	woke += 1; stairs.fold(); for g in guards: g.stamp()
	for p in who():
		var at: Vector3 = p.global_position - place.global_position; if p.get("puppet") == true or not "velocity" in p: continue
		if absf(at.x - CROSS.x) < 1.0 and absf(at.z - CROSS.z) < 1.15 and at.y > LOFT and at.y < LOFT + 1.6: p.velocity.y = 23.0; p.global_position.y += 0.15; thrown += 1; LIFE.sfx(ruler, "whoosh", 0.0, 0.8)
		elif at.x > 12.6 and at.x < 16.6 and absf(at.z) < 5.8 and at.y > LOFT - 0.3 and at.y < LOFT + 0.5: p.velocity.y = 4.5; p.global_position.y += 0.05
	_tipped = 1.0


# --------------------------------------------------------------------------------------------------------- and it's six

func struck(who_: Node3D) -> void: if _after < 0.0: _after = 0.0; _who = who_; LIFE.sfx(clock, "bell", -6.0, 0.4); var v := AudioStreamPlayer3D.new(); v.stream = load(SOUNDS + "six.ogg") if ResourceLoader.exists(SOUNDS + "six.ogg") else null; v.unit_size = 26.0; v.max_distance = 140.0; v.position = CLOCK; add_child(v); v.play()

func _process(dt: float) -> void:
	if judge == null: return
	_listen(dt); _tipped = move_toward(_tipped, 0.0, dt * 1.6); var tip := _tipped * _tipped; ruler.rotation.x = lerpf(-0.128, 0.150, minf(tip * 1.8, 1.0))
	if _after < 0.0: return
	var was := _after; _after += dt; var six := 1.1 + 0.95 * 5.0
	# the second stroke's the axe
	var fall := clampf((_after - 2.05) / 0.42, 0.0, 1.0); axe.position.y = lerpf(LOW + 9.3, LOW + 1.62, fall * fall); if was < 2.47 and _after >= 2.47: LIFE.sfx(axe, "boom", 0.0, 0.8); _burst()
	_flutter(dt)
	if was < 1.2 and _after >= 1.2: judge.leave()
	if was < six and _after >= six: solve(_who); for g in guards: g.drop(); for j in jury: j.think_again()
	var up := smoothstep(six - 0.6, six + 5.0, _after); var warm := smoothstep(six, six + 4.0, _after); _sun.position.y = lerpf(LOW + 1.2, LOW + 8.4, up); sunrise.set_shader_parameter("sun", _sun.position.y - LOW); sunrise.set_shader_parameter("dawn", warm); for p in paints: p.set_shader_parameter("dawn", warm)
	_dawn.light_energy = 7.5 * warm; _dawn.visible = warm > 0.0; bars.position.y = LOW + 2.9 * smoothstep(six + 1.0, six + 3.2, _after); _bars.disabled = _after > six + 1.6; if was < six + 1.0 and _after >= six + 1.0: LIFE.sfx(bars, "bell", -8.0, 1.6)
	if _sky: _sky.fog_light_color = air.mist.lerp(Color(0.30, 0.145, 0.075), warm); _sky.background_color = _sky.fog_light_color; _sky.ambient_light_color = air.light.lerp(Color(1.0, 0.76, 0.56), warm); _sky.ambient_light_energy = lerpf(air.gloom, 0.62, warm)
	if _after > six + 9.0 and _fly.is_empty(): _after = six + 9.0

func _burst() -> void:
	_feathers.visible_instance_count = _feathers.instance_count
	for i in _feathers.instance_count: _fly.append({"mm": _feathers, "i": i, "at": BLOCK + Vector3(_r.randf_range(-0.4, 0.4), 1.4, _r.randf_range(-0.5, 0.5)), "v": Vector3(_r.randf_range(-2.6, 2.6), _r.randf_range(1.5, 6.5), _r.randf_range(-2.6, 2.6)), "slow": 2.6, "sink": 0.7, "spin": Vector3(_r.randf(), _r.randf(), _r.randf()).normalized(), "a": _r.randf() * TAU, "t": 0.0, "big": _r.randf_range(0.7, 1.5)})
## Nothing but a pack of cards.
func pack(from: Vector3) -> void:
	var n := _pack.visible_instance_count; if n >= _pack.instance_count: return
	for k in 9:
		if n >= _pack.instance_count: break
		_pack.set_instance_color(n, Color(0.80, 0.74, 0.60) if n % 3 else Color(0.42, 0.10, 0.09)); _fly.append({"mm": _pack, "i": n, "at": from + Vector3(_r.randf_range(-0.8, 0.8), _r.randf_range(0.5, 3.0), _r.randf_range(-0.4, 0.4)), "v": Vector3(_r.randf_range(-3, 3), _r.randf_range(5, 11), _r.randf_range(-3, 3)), "slow": 0.9, "sink": 2.6, "spin": Vector3(_r.randf_range(-1, 1), 0.3, _r.randf_range(-1, 1)).normalized(), "a": _r.randf() * TAU, "t": 0.0, "big": 1.0}); n += 1
	_pack.visible_instance_count = n
func _flutter(dt: float) -> void:
	for f in _fly:
		f.t += dt; f.v = f.v.move_toward(Vector3(sin(f.t * 2.2 + f.a) * 0.8, -f.sink, cos(f.t * 1.7 + f.a) * 0.8), dt * f.slow * 6.0); f.at += f.v * dt; var low: float = LOW + 0.03 + 0.004 * (f.i % 7); var down: bool = f.at.y <= low; if down: f.at.y = low
		else: f.a += dt * 5.0
		var turn := Basis(Vector3.UP, f.a) * Basis(Vector3.RIGHT, PI / 2) if down else Basis(f.spin, f.a); (f.mm as MultiMesh).set_instance_transform(f.i, Transform3D(turn.scaled(Vector3.ONE * f.big), f.at)); if down: f["done"] = true
	_fly = _fly.filter(func(f): return not f.has("done"))


## Cloth, hung in rings: each of [rings] is [its middle, how far it goes either way (across, and front to back or up), how much it gives when it breathes, 1 on a hem].
static func _cloth(rings: Array, upright: bool, folds := 9.0) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 56; var rows := []; var long := 0.0
	for i in rings.size():
		var q: Array = rings[i]; if i > 0: long += (q[0] as Vector3).distance_to(rings[i - 1][0])
		var on: Vector3 = Vector3.UP if upright else ((rings[mini(i + 1, rings.size() - 1)][0] as Vector3) - rings[maxi(i - 1, 0)][0]).normalized(); var u := Vector3.BACK if upright else on.cross(Vector3.UP).normalized(); var v := on.cross(u).normalized(); if upright or v.y < 0.0: v = -v
		var row := []; for k in n + 1: var a := TAU * k / n; var f := 1.0 + 0.045 * sin(a * folds + 0.6 * sin(i * 0.7)) + 0.020 * sin(a * folds * 2.0 + 1.3); row.append([(q[0] as Vector3) + u * cos(a) * (q[1] as Vector2).x * f + v * sin(a) * (q[1] as Vector2).y * f, Vector2(a / TAU * TAU * (q[1] as Vector2).x, long), Color(q[2], q[3], 0, 1)])
		rows.append(row)
	for i in rows.size() - 1:
		for k in n:
			for c in [[i, k], [i, k + 1], [i + 1, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]: var p: Array = rows[c[0]][c[1]]; st.set_color(p[2]); st.set_uv(p[1]); st.add_vertex(p[0])
	st.index(); st.generate_normals(); return st.commit()


# ------------------------------------------------------------------------------------------------------------- the judge

## A robe, a wig and a hat with wings, and in the middle of it nobody. Asleep on his arm, with the gavel in his other sleeve.
class Judge extends StaticBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	const DOZE := Vector3(-1.95, 6.80, 0.05); const UP := Vector3(-0.20, 8.86, 0.0); const ELBOW := Vector3(-0.3, 6.9, 1.9)
	var room: Node3D; var state := 0; var t := 0.0; var up := 0.0; var head: Node3D; var arm: Node3D; var robe: Node3D; var paints := []; var gone := 0.0; var _breath := 0.0; var _eyes: MultiMesh; var _open := 0.0; var _snore: AudioStreamPlayer3D; var _bang: AudioStreamPlayer3D; var _order: Label3D; var _zs := []; var _lift := 0.0; var _over := 0.0; var _fell := 0.0; var _look := Vector2.ZERO
	func setup(m: Node3D) -> void:
		room = m; name = "Judge"; position = m.JUDGE; add_to_group("land"); var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(2.3, 8.0, 4.0); c.position.y = 4.0; add_child(c)
		robe = Node3D.new(); robe.name = "Robe"; add_child(robe); _wear(robe, m._cloth([[Vector3(0, 0, 0), Vector2(2.9, 1.5), 0.0, 1.0], [Vector3(0, 0.5, 0), Vector2(2.8, 1.45), 0.0, 1.0], [Vector3(0, 0.52, 0), Vector2(2.8, 1.45), 0.0, 0.0], [Vector3(0, 3.0, 0), Vector2(2.55, 1.35), 0.1, 0.0], [Vector3(0, 5.0, 0), Vector2(2.35, 1.25), 0.5, 0.0], [Vector3(0, 6.2, 0), Vector2(2.25, 1.2), 1.0, 0.0], [Vector3(0, 7.0, 0), Vector2(2.05, 1.06), 0.8, 0.0], [Vector3(0, 7.5, 0), Vector2(1.6, 0.86), 0.5, 0.0], [Vector3(0, 7.82, 0), Vector2(1.0, 0.66), 0.2, 0.0], [Vector3(0, 7.84, 0), Vector2(0.98, 0.65), 0.2, 1.0], [Vector3(-0.02, 8.12, 0), Vector2(0.62, 0.50), 0.0, 1.0]], true), 0.0)
		var left := Node3D.new(); left.name = "LeftSleeve"; left.position = Vector3(-0.3, 6.9, -1.9); add_child(left); _wear(left, m._cloth([[Vector3(0.3, -0.05, 0.3), Vector2(0.55, 0.62), 0.3, 0.0], [Vector3(-0.35, -0.30, 0.05), Vector2(0.62, 0.62), 0.1, 0.0], [Vector3(-1.05, -0.78, 0.15), Vector2(0.60, 0.52), 0.0, 0.0], [Vector3(-1.55, -1.06, 0.70), Vector2(0.62, 0.42), 0.0, 0.0], [Vector3(-1.68, -1.08, 1.50), Vector2(0.74, 0.40), 0.0, 0.0], [Vector3(-1.69, -1.08, 1.52), Vector2(0.75, 0.41), 0.0, 1.0], [Vector3(-1.70, -1.08, 2.05), Vector2(0.86, 0.42), 0.0, 1.0]], false, 6.0), -1.5)
		arm = Node3D.new(); arm.name = "Arm"; arm.position = ELBOW; add_child(arm); _wear(arm, m._cloth([[Vector3(0.3, -0.05, -0.3), Vector2(0.55, 0.62), 0.2, 0.0], [Vector3(-0.35, -0.12, -0.08), Vector2(0.60, 0.66), 0.0, 0.0], [Vector3(-1.05, -0.28, -0.24), Vector2(0.58, 0.72), 0.0, 0.0], [Vector3(-1.07, -0.285, -0.245), Vector2(0.60, 0.74), 0.0, 1.0], [Vector3(-1.60, -0.42, -0.36), Vector2(0.66, 0.92), 0.0, 1.0]], false, 6.0), -1.2)
		m.THINGS.own(arm, "in court gavel", func(s, _r1, _l, _p):
			m.THINGS._deep(s); var h := Vector3(-3.0, -0.70, -0.65); s.tube(PackedVector3Array([Vector3(-1.0, -0.20, -0.24), Vector3(-1.7, -0.38, -0.39), h]), PackedFloat32Array([0.11, 0.09, 0.10]), "trim", 10); s.turned(PackedVector2Array([Vector2(0.0, -0.55), Vector2(0.40, -0.55), Vector2(0.44, -0.50), Vector2(0.44, -0.36), Vector2(0.36, -0.30), Vector2(0.34, 0.0), Vector2(0.36, 0.30), Vector2(0.44, 0.36), Vector2(0.44, 0.50), Vector2(0.40, 0.55), Vector2(0.0, 0.55)]), h, "wood", 22)
			for e: float in [-1.0, 1.0]: s.turned(PackedVector2Array([Vector2(0.355, -0.05), Vector2(0.375, 0.0), Vector2(0.355, 0.05)]), h + Vector3(0, e * 0.24, 0), "gold", 22)
			, Vector3.ZERO, 0.0, 120.0, m.COLOURS, "Gavel")
		head = Node3D.new(); head.name = "Wig"; add_child(head); m.THINGS.own(head, "in court wig", _wig.bind(m), Vector3.ZERO, 0.0, 120.0, m.COLOURS, "Look")
		_eyes = MultiMesh.new(); _eyes.transform_format = MultiMesh.TRANSFORM_3D; _eyes.use_colors = true; _eyes.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2.4, 2.4); _eyes.mesh = q; _eyes.instance_count = 1; _eyes.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.42), Vector3(0, -0.02, 0.50))); _eyes.set_instance_color(0, Color(1.0, 0.86, 0.45)); _eyes.set_instance_custom_data(0, Color(0, 0, 0, 0))
		var e := MultiMeshInstance3D.new(); e.name = "Eyes"; e.multimesh = _eyes; var p := ShaderMaterial.new(); p.shader = load("res://shaders/watching.gdshader"); e.material_override = p; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; head.add_child(e)
		_snore = _speaker(m, "snore_loop", 14.0); _bang = _speaker(m, "gavel", 30.0); if _snore.stream is AudioStreamOggVorbis: _snore.stream.loop = true
		_order = m._hand(self, "ORDER!", Vector3(-3.4, 9.4, 0), 0.0150, Color(1.0, 0.86, 0.42), 70.0); _order.rotation.y = -PI / 2; _order.pixel_size *= _order.font_size / 260.0; _order.font_size = 260; _order.visible = false; _order.shaded = false
		for k in 3: var z: Label3D = m._hand(self, "z", Vector3.ZERO, 0.010, Color(0.80, 0.84, 1.0), 50.0); z.rotation.y = -PI / 2; z.shaded = false; _zs.append(z)
		_pose(0.0)
	func _speaker(m: Node3D, what: String, size: float) -> AudioStreamPlayer3D: var v := AudioStreamPlayer3D.new(); v.stream = load(m.SOUNDS + what + ".ogg") if ResourceLoader.exists(m.SOUNDS + what + ".ogg") else null; v.unit_size = size; v.max_distance = 90.0; v.position = DOZE; add_child(v); return v
	func _wear(on: Node3D, mesh: Mesh, foot: float) -> void:
		var p := ShaderMaterial.new(); p.shader = room.ROBE; p.set_shader_parameter("dust", room.dust()); p.set_shader_parameter("foot", foot); paints.append(p); var i := MeshInstance3D.new(); i.name = "Cloth"; i.mesh = mesh; i.material_override = p; on.add_child(i)
	static func _wig(s, _r1: RandomNumberGenerator, _look_, _p, m: Node3D) -> void:
		m.THINGS._deep(s); s.egg(Vector3(0, -0.05, 0.04), Vector3(0.52, 0.64, 0.38), "dark", Basis.IDENTITY, 18, 12); s.egg(Vector3(0, 0.54, -0.16), Vector3(0.66, 0.36, 0.56), "wool", Basis.IDENTITY, 20, 12); s.egg(Vector3(0, -0.30, -0.42), Vector3(0.62, 0.90, 0.34), "wool", Basis.IDENTITY, 18, 12)
		for x: float in [-1.0, 1.0]:                                    # rolls of it, all the way down
			for k in 7: var y := 0.36 - 0.24 * k; var out := 0.56 + 0.10 * sin(minf(k, 4.0) / 4.0 * PI * 0.8); s.egg(Vector3(x * out, y, 0.08 + 0.02 * k), Vector3(0.17, 0.125, 0.44 - 0.015 * k), "cream", Basis.IDENTITY, 12, 8); s.egg(Vector3(x * out, y, 0.47 + 0.01 * k), Vector3(0.10, 0.075, 0.07), "dark" if k % 2 == 7 else "wool", Basis.IDENTITY, 9, 6)
		for k in 5: var a := (k - 2) * 0.42; s.egg(Vector3(sin(a) * 0.52, 0.52 + 0.05 * cos(a), 0.34 * cos(a) + 0.08), Vector3(0.16, 0.12, 0.17), "cream", Basis(Vector3.UP, a), 10, 7)
		s.turned(PackedVector2Array([Vector2(0.66, 0.0), Vector2(0.70, 0.03), Vector2(0.70, 0.20), Vector2(0.64, 0.24), Vector2(0.62, 0.42), Vector2(0.40, 0.50), Vector2(0.0, 0.52)]), Vector3(0, 0.62, -0.06), "dark", 26); s.egg(Vector3(0, 1.14, -0.34), Vector3(0.52, 0.32, 0.24), "dark", Basis.IDENTITY, 18, 10)
		s.turned(PackedVector2Array([Vector2(0.705, 0.05), Vector2(0.72, 0.08), Vector2(0.705, 0.11)]), Vector3(0, 0.62, -0.06), "gold", 26); s.egg(Vector3(0, 0.80, 0.63), Vector3(0.12, 0.12, 0.05), "jade", Basis.IDENTITY, 12, 8)
		for x: float in [-1.0, 1.0]:
			var o := PackedVector2Array([Vector2(0.45, -0.07), Vector2(1.55, -0.13), Vector2(1.95, -0.14), Vector2(2.08, 0.0), Vector2(1.95, 0.14), Vector2(1.55, 0.13), Vector2(0.45, 0.07)]); if x < 0.0: for i in o.size(): o[i].x *= -1.0
			s.at = Transform3D(Basis(Vector3.BACK, -x * 0.07) * Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.92, -0.38)); s.slab(o, -0.02, 0.02, "dark"); s.at = Transform3D.IDENTITY
	func smash_at(_charged: bool, _at: Vector3, _n: Vector3) -> bool: room.heard(1.5, room.nearest(position, 9.0)); return true
	func leave() -> void: state = 9; t = 0.0; _snore.stop(); _order.visible = false
	func _process(dt: float) -> void:
		t += dt; _breath += dt * TAU / 3.2; var want := 0.0; var awake := 0.0; var raise := 0.0
		match state:
			0:
				want = 0.22 * clampf(room.noise, 0.0, 1.0); awake = 0.22 * smoothstep(0.55, 0.95, room.noise); if not _snore.playing and _snore.stream: _snore.play()
				_snore.volume_db = lerpf(-4.0, -26.0, clampf(room.noise * 1.3, 0.0, 1.0)); if room.noise >= 1.0: state = 1; t = 0.0; _snore.stop(); LIFE.sfx(head, "whoosh", -4.0, 0.5)
			1:                                                          # he's heard you. The arm goes up
				want = 1.0; awake = 1.0; raise = smoothstep(0.0, 0.70, t); if t > 1.05: state = 2; t = 0.0
			2:                                                          # and down
				want = 1.0; awake = 1.0; raise = 1.0 - clampf(t / 0.11, 0.0, 1.0); if t >= 0.11: state = 3; t = 0.0; _strike()
			3:
				want = 1.0; awake = 1.0; raise = 0.34 * absf(sin(clampf(t / 0.9, 0.0, 1.0) * TAU)) if t < 0.9 else 0.0; for at: float in [0.45, 0.90]: if t >= at and t - dt < at: _bang.pitch_scale = 1.12; _bang.volume_db = -8.0; _bang.play()
				_order.visible = t < 1.5; _order.scale = Vector3.ONE * (1.0 + 0.5 * exp(-t * 9.0)); _order.rotation.z = 0.05 * sin(t * 40.0) * exp(-t * 3.0); if t > 3.4: state = 0; t = 0.0; room.noise = 0.0
			9: want = 0.0; raise = 0.0; gone = smoothstep(0.0, 1.0, t / 1.3)
		up = move_toward(up, want, dt * (2.6 if want > up else 0.55)); _open = move_toward(_open, awake, dt * 6.0); _lift = raise if state in [1, 2, 3] else move_toward(_lift, 0.0, dt); _over = move_toward(_over, 1.0 if state in [1, 2] else 0.0, dt * (1.6 if state < 3 else 3.2)); _pose(dt)
	func _strike() -> void:
		_bang.pitch_scale = 1.0; _bang.volume_db = 2.0; _bang.play(); LIFE.sfx(arm, "boom", -8.0, 1.3); room.bang()
		for p in room.who():
			var q: Vector3 = p.global_position - room.place.global_position - room.HITS; if absf(q.x) < 0.95 and absf(q.z) < 0.95 and q.y > -0.2 and q.y < 2.4:   # (that's what it's for)
				if p.has_method("flattened"): p.flattened(1.6)
				else: p.set("squash", 0.55)
	func _pose(dt: float) -> void:
		var b := sin(_breath) * (1.0 - _open) * (1.0 - gone); var p: Node3D = room.by if is_instance_valid(room.by) else null; var way := Vector2.ZERO
		if p and p.is_inside_tree(): var v := head.to_local(p.global_position + Vector3.UP * 0.6).normalized(); way = Vector2(clampf(v.x * 1.4, -1, 1), clampf(v.y * 1.4, -1, 1))
		_look = _look.move_toward(way, dt * 5.0); _eyes.set_instance_custom_data(0, Color(_open, _look.x, _look.y, 0.0)); for q in paints: q.set_shader_parameter("breath", b); q.set_shader_parameter("gone", gone)
		if gone > 0.0: _fell += dt * 9.0; head.position.y = maxf(head.position.y - _fell * dt, 5.98); head.rotation.z = lerpf(0.0, 0.34, gone); head.position.x = lerpf(head.position.x, -2.15, dt * 2.0)
		else: head.position = DOZE.lerp(UP, up) + Vector3(0, 0.05 * b, 0); head.rotation = Vector3(lerpf(0.62, 0.10 - 0.25 * _look.y * _open, up), -PI / 2 + 0.5 * _look.x * _open, lerpf(0.14, 0.0, up) + 0.03 * b)
		robe.rotation.z = lerpf(0.13, 0.0, up) - 0.01 * b; arm.rotation = Vector3(0, 0.50 * (1.0 - smoothstep(0.0, 1.0, _over)), -1.02 * _lift + 0.05 * gone); arm.position = ELBOW + Vector3(lerpf(-0.0, 0.25, up * _lift), 0.0, 0.0)
		for k in _zs.size(): var u := fposmod(_breath / TAU + k * 0.34, 1.0); var z: Label3D = _zs[k]; z.visible = state == 0; z.position = head.position + Vector3(-0.5 - 0.7 * u, 1.3 + 1.6 * u, 0.5 * sin(u * 5.0 + k)); z.scale = Vector3.ONE * (0.4 + 0.9 * u); z.modulate.a = sin(u * PI) * (1.0 - clampf(room.noise * 1.4, 0.0, 1.0))


# --------------------------------------------------------------------------------------------------------- what time it is

## An alarm clock, and it's been a minute to for as long as there's been anybody to look. And the little ones, all over the walls: they go by this.
class Clock extends StaticBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	const LITTLE := [[Vector3(-5.6, -4.2, 11.94), PI, 0.34], [Vector3(-1.4, -3.4, 11.94), PI, 0.24], [Vector3(3.6, -4.0, 11.94), PI, 0.42], [Vector3(9.8, -5.2, 11.94), PI, 0.30], [Vector3(12.6, -3.6, 11.94), PI, 0.22], [Vector3(-11.94, -6.6, 5.6), PI / 2, 0.38], [Vector3(-11.94, -4.6, -7.4), PI / 2, 0.30], [Vector3(-3.4, -4.4, -11.94), 0.0, 0.26], [Vector3(2.0, -2.6, -11.94), 0.0, 0.40], [Vector3(9.4, -3.6, -11.94), 0.0, 0.32], [Vector3(12.0, -2.4, -11.94), 0.0, 0.22]]
	var room: Node3D; var hits := 0; var gone := false; var time := 359.0; var _hour: Node3D; var _min: Node3D; var _sec: Node3D; var _shake := 0.0; var _t := 0.0; var _all := []; var _slip := 0.0; var face: Node3D; var _says: Label3D
	func setup(m: Node3D) -> void:
		room = m; name = "Clock"; position = m.CLOCK; rotation.y = -PI / 2; add_to_group("land"); var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = 2.1; c.shape.height = 0.9; c.rotation.x = PI / 2; add_child(c); face = Node3D.new(); add_child(face)
		m.THINGS.own(face, "red court clock", _draw.bind(m), Vector3.ZERO, 0.0, 120.0, m.COLOURS, "Face")
		for k in 12: var a := TAU * (k + 1) / 12.0; m._hand(face, str(k + 1), Vector3(sin(a) * 1.38, cos(a) * 1.38, 0.355), 0.0050, Color("231712"), 90.0)
		_says = m._hand(face, "NOT YET", Vector3(0, -0.62, 0.355), 0.0030, Color("7c1a16"), 50.0)
		_hour = _one(m, face, "in court hand hour", 0.92, 0.13, 0.37, 1.0); _min = _one(m, face, "in court hand minute", 1.50, 0.085, 0.42, 1.0); _sec = _one(m, face, "in court hand second", 1.62, 0.026, 0.47, 1.0, "red_paint")
		for q in LITTLE:
			var n := Node3D.new(); n.name = "Little"; m.add_child(n, true); n.position = q[0]; n.rotation.y = q[1]; n.scale = Vector3.ONE * (q[2] as float) / 0.42; m.THINGS.own(n, "red court little clock", _small.bind(m), Vector3.ZERO, 0.0, 60.0, m.COLOURS, "Face"); _all.append([_one(m, n, "in court little hour", 0.20, 0.032, 0.085, 1.0), _one(m, n, "in court little minute", 0.31, 0.020, 0.095, 1.0)])
		_turn()
	func _one(m: Node3D, on: Node3D, key: String, long: float, wide: float, out: float, _k: float, finish := "dark") -> Node3D:
		return m.THINGS.own(on, key, func(s, _r1, _l, _p): m.THINGS._deep(s); s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); s.slab(PackedVector2Array([Vector2(-wide * 0.5, long * 0.18), Vector2(wide * 0.5, long * 0.18), Vector2(wide, -long * 0.62), Vector2(0, -long), Vector2(-wide, -long * 0.62)]), -0.015, 0.015, finish); s.at = Transform3D.IDENTITY; s.egg(Vector3.ZERO, Vector3(wide * 1.5, wide * 1.5, 0.03), finish, Basis.IDENTITY, 12, 6)
			, Vector3(0, 0, out), 0.0, 90.0, m.COLOURS, "Hand")
	static func _draw(s, r: RandomNumberGenerator, _l, _p, m: Node3D) -> void:
		m.THINGS._deep(s); s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
		s.turned(PackedVector2Array([Vector2(0.0, -0.46), Vector2(1.90, -0.44), Vector2(2.08, -0.30), Vector2(2.12, 0.0), Vector2(2.08, 0.30), Vector2(1.96, 0.40), Vector2(1.84, 0.40), Vector2(1.80, 0.31)]), Vector3.ZERO, "gold", 48); var disc := PackedVector2Array(); for k in 48: disc.append(Vector2(cos(TAU * k / 48.0), sin(TAU * k / 48.0)) * 1.82)
		s.slab(disc, 0.30, 0.33, "label"); s.at = Transform3D.IDENTITY
		for k in 60: var a := TAU * k / 60.0; var big := k % 5 == 0; s.box(Vector3(0.05 if big else 0.018, 0.17 if big else 0.08, 0.012), Vector3(sin(a), cos(a), 0) * (1.66 if big else 1.71) + Vector3(0, 0, 0.342), "dark", Basis(Vector3.BACK, -a))
		for e: float in [-1.0, 1.0]:                                    # what it'd wake you with; and somebody's put a sock on the hammer
			var up := Basis(Vector3.BACK, -e * 0.62); s.at = Transform3D(up, up * Vector3(0, 2.10, 0)); s.turned(PackedVector2Array([Vector2(0.62, 0.06), Vector2(0.60, 0.22), Vector2(0.44, 0.44), Vector2(0.18, 0.54), Vector2(0.0, 0.56)]), Vector3.ZERO, "gold", 24); s.box(Vector3(0.10, 0.26, 0.10), Vector3(0, 0.0, 0), "trim"); s.at = Transform3D.IDENTITY
			s.beam(Vector3(e * 1.05, -1.75, 0), Vector3(e * 1.36, -2.20, 0.1), 0.24, 0.24, "gold")
		s.tube(PackedVector3Array([Vector3(0, 2.02, 0), Vector3(0, 2.40, 0)]), 0.05, "trim", 7); s.egg(Vector3(0, 2.46, 0), Vector3(0.22, 0.16, 0.16), "quilt", Basis.IDENTITY, 12, 8); s.tube(PackedVector3Array([Vector3(-0.02, 2.28, 0.12), Vector3(0.10, 2.27, 0.10), Vector3(0.12, 2.29, -0.06), Vector3(-0.08, 2.28, -0.10), Vector3(-0.10, 2.27, 0.06)]), 0.03, "rope", 5)
		var at := Vector3(0.35, 1.55, 0.346); for k in 7: var to := at + Vector3(r.randf_range(-0.42, 0.05), -r.randf_range(0.18, 0.42), 0.0); s.beam(at, to, 0.016, 0.004, "dark"); at = to      # cracked
	static func _small(s, _r1: RandomNumberGenerator, _l, _p, m: Node3D) -> void:
		m.THINGS._deep(s); s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); s.turned(PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.44, -0.02), Vector2(0.46, 0.04), Vector2(0.42, 0.10), Vector2(0.37, 0.09), Vector2(0.36, 0.07)]), Vector3.ZERO, "trim", 26); var disc := PackedVector2Array(); for k in 26: disc.append(Vector2(cos(TAU * k / 26.0), sin(TAU * k / 26.0)) * 0.375)
		s.slab(disc, 0.05, 0.072, "label"); s.at = Transform3D.IDENTITY
		for k in 12: var a := TAU * k / 12.0; s.box(Vector3(0.016, 0.05, 0.006), Vector3(sin(a) * 0.32, cos(a) * 0.32, 0.075), "dark", Basis(Vector3.BACK, -a))
	func smash_at(charged: bool, _at: Vector3, _n: Vector3) -> bool:
		_shake = 1.0; LIFE.sfx(self, "thud", -2.0, 0.7); LIFE.sfx(self, "bell", -14.0, 1.9); if gone: return true
		hits += 2 if charged else 1; _slip = 0.55 if hits < 3 else 1.0; room.heard(0.12, null)
		if hits >= 3: gone = true; time = 360.0; _says.text = "OH NO"; room.struck(room.nearest(position, 9.0))
		return true
	func _process(dt: float) -> void:
		_t += dt; _shake = move_toward(_shake, 0.0, dt * 1.8); face.rotation.z = 0.05 * sin(_t * 38.0) * _shake * _shake; if gone: time += dt * 0.35 * smoothstep(0.0, 1.0, (time - 360.0) * 0.6 + 0.05) + dt * 0.02
		else: _slip = move_toward(_slip, 0.0, dt * 0.8)                   # (it nearly goes; and then it thinks better of it)
		_turn()
	func _turn() -> void:
		var now := time + (_slip if not gone else 0.0); _hour.rotation.z = -TAU * now / 720.0; _min.rotation.z = -TAU * fposmod(now, 60.0) / 60.0; var try_ := fposmod(_t, 1.0); var tick := floorf(_t) if gone else -1.0 + 0.5 * exp(-try_ * 9.0) * sin(minf(try_ * 14.0, PI)); _sec.rotation.z = -TAU * tick / 60.0
		for q in _all: q[0].rotation.z = _hour.rotation.z; q[1].rotation.z = _min.rotation.z


# ------------------------------------------------------------------------------------------------------ who else is there

## Two legs, a halberd and a card. They only move when you're not looking, and then it's to look at you.
class Guard extends StaticBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var room: Node3D; var n := 0; var look: Node3D; var _hop := 0.0; var _tilt := 0.0; var _pause := 0.0; var _aim := 0.0; var gone := false; var _drop := -1.0
	func setup(m: Node3D, at: Vector3, suit: int, k: int) -> void:
		room = m; n = k; name = "Guard"; position = at; add_to_group("land"); rotation.y = PI if at.z > 0.0 else 0.0; _aim = rotation.y; var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(1.6, 3.5, 0.5); c.position.y = 1.75; add_child(c); look = Node3D.new(); add_child(look)
		var card: Node3D = m.THINGS.own(look, "in court card %d" % suit, m.THINGS.card.bind(suit, "label"), Vector3(0, 1.98, 0), 0.0, 90.0, {"label": Color("cdbf98"), "red_paint": Color("8c2320"), "dark": Color("191413")}, "Card"); card.scale = Vector3(2.3, 2.3, 4.0)
		m.THINGS.own(look, "in court guard", func(s, _r1, _l, _p):
			m.THINGS._deep(s)
			for x: float in [-1.0, 1.0]:
				s.tube(PackedVector3Array([Vector3(x * 0.34, 0.86, 0), Vector3(x * 0.37, 0.45, 0.05), Vector3(x * 0.36, 0.10, 0)]), PackedFloat32Array([0.075, 0.065, 0.05]), "dark", 8); s.egg(Vector3(x * 0.38, 0.08, 0.13), Vector3(0.11, 0.08, 0.25), "red_paint", Basis(Vector3.UP, x * 0.25), 12, 7); s.egg(Vector3(x * 0.42, 0.17, 0.36), Vector3(0.04, 0.10, 0.04), "red_paint", Basis.IDENTITY, 7, 5)
			s.tube(PackedVector3Array([Vector3(0.80, 2.55, 0), Vector3(1.12, 2.15, 0.14), Vector3(0.98, 1.82, 0.32)]), 0.055, "dark", 8); s.tube(PackedVector3Array([Vector3(-0.80, 2.55, 0), Vector3(-1.05, 2.05, 0.05), Vector3(-0.90, 1.55, 0.12)]), 0.055, "dark", 8); for hand: Vector3 in [Vector3(0.98, 1.80, 0.33), Vector3(-0.88, 1.50, 0.13)]: s.egg(hand, Vector3(0.10, 0.11, 0.10), "cream", Basis.IDENTITY, 10, 7)
			s.tube(PackedVector3Array([Vector3(0.98, 0.03, 0.34), Vector3(0.98, 3.55, 0.34)]), 0.045, "trim", 8); s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.98, 3.95, 0.34)); s.slab(PackedVector2Array([Vector2(-0.05, 0.48), Vector2(0.05, 0.48), Vector2(0.20, 0.30), Vector2(0.30, 0.0), Vector2(0.20, -0.40), Vector2(0.02, -0.66), Vector2(0.06, -0.30), Vector2(-0.04, 0.0), Vector2(-0.16, 0.05), Vector2(-0.06, 0.20)]), -0.02, 0.02, "bronze"); s.at = Transform3D.IDENTITY; s.egg(Vector3(0.98, 3.50, 0.34), Vector3(0.09, 0.17, 0.09), "red_paint", Basis.IDENTITY, 9, 6)
			# and up there, under the hat, there's something looking
			s.egg(Vector3(0, 3.42, 0.02), Vector3(0.27, 0.31, 0.22), "dark", Basis.IDENTITY, 14, 10); for x: float in [-1.0, 1.0]: s.egg(Vector3(x * 0.095, 3.43, 0.225), Vector3(0.055, 0.022, 0.02), "glow2", Basis(Vector3.BACK, x * 0.25), 9, 5)
			s.turned(PackedVector2Array([Vector2(0.52, 0.0), Vector2(0.50, 0.03), Vector2(0.20, 0.24), Vector2(0.06, 0.40), Vector2(0.0, 0.42)]), Vector3(0, 3.56, 0), "straw", 20); s.egg(Vector3(0, 4.03, 0), Vector3(0.13, 0.12, 0.13), "red_paint", Basis.IDENTITY, 10, 7)
			, Vector3.ZERO, 0.0, 90.0, m.COLOURS.merged({"glow2": Color("ff8a3c")}), "Guard")
	func smash_at(_charged: bool, _at: Vector3, _n: Vector3) -> bool: _tilt = 1.0; LIFE.sfx(self, "tap", -4.0, 0.6); room.heard(0.35, room.nearest(position, 6.0)); return true
	## He wants order. They're it.
	func stamp() -> void:
		if gone: return
		_hop = 1.0; LIFE.sfx(self, "thud", -6.0, 0.9 + 0.05 * n)
		for p in room.who():
			var v: Vector3 = p.global_position - global_position; if v.y > 2.5 or Vector2(v.x, v.z).length() > 2.7 or not p.has_method("swatted"): continue
			var out := Vector3(v.x, 0, v.z).normalized(); p.swatted((Vector3(-1.0, 0, 0) + out * 0.8).normalized(), 5.2)
	func drop() -> void: _drop = 0.10 + 0.22 * n
	func _process(dt: float) -> void:
		if gone: return
		if _drop >= 0.0: _drop -= dt; if _drop < 0.0: gone = true; look.visible = false; collision_layer = 0; room.pack(position); LIFE.sfx(self, "pop", -2.0, 0.7); return
		_hop = move_toward(_hop, 0.0, dt * 2.6); _tilt = move_toward(_tilt, 0.0, dt * 1.4); look.position.y = 0.34 * sin(_hop * PI); look.rotation.x = 0.10 * sin(_tilt * 22.0) * _tilt; _pause -= dt
		if _pause <= 0.0:
			_pause = 0.35; if not room.seen(position + Vector3.UP * 2.0, 1.3): var p: Node3D = room.nearest(position, 15.0); if p: var v: Vector3 = p.global_position - global_position; _aim = atan2(v.x, v.z); rotation.y = _aim


## Twelve good chairs and true.
class Juror extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var room: Node3D; var n := 0; var word: Label3D; var _pause := 0.0; var _think := -1.0
	func setup(m: Node3D, at: Vector3, k: int) -> void:
		room = m; n = k; name = "Juror"; position = at; rotation.y = PI; _pause = 0.07 * k; var c: Node3D = m.THINGS.own(self, "in court chair", m.THINGS.chair, Vector3.ZERO, 0.0, 70.0, m.COLOURS, "Chair"); for b in c.find_children("*", "StaticBody3D", true, false): b.free()
		var slate := Node3D.new(); slate.name = "Slate"; add_child(slate); slate.position = Vector3(0, 1.32, -0.18); slate.rotation = Vector3(-0.20, 0, 0.09 * sin(k * 2.7)); m.THINGS.own(slate, "in court slate", func(s, _r1, _l, _p): m.THINGS._deep(s); s.box(Vector3(0.80, 0.58, 0.03), Vector3.ZERO, "dark"); for e: float in [-1.0, 1.0]: s.box(Vector3(0.90, 0.06, 0.05), Vector3(0, e * 0.31, 0), "wood"); s.box(Vector3(0.06, 0.66, 0.05), Vector3(e * 0.42, 0, 0), "wood")
			, Vector3.ZERO, 0.0, 50.0, m.COLOURS, "Look"); word = m._hand(slate, m.VERDICTS[k][0], Vector3(0, 0, 0.022), 0.0021, Color(0.88, 0.87, 0.80), 30.0)
	func think_again() -> void: _think = 0.8 + 0.31 * n
	func _process(dt: float) -> void:
		if _think >= 0.0: _think -= dt; if _think < 0.0: word.text = room.VERDICTS[n][1]; LIFE.sfx(self, "tap", -8.0, 1.0 + 0.04 * n)
		_pause -= dt; if _pause > 0.0: return
		_pause = 0.5; if room.seen(position + Vector3.UP * 1.2, 0.8): return
		var p: Node3D = room.nearest(position, 24.0); if p: var v: Vector3 = p.global_position - global_position; rotation.y = atan2(v.x, v.z) + 0.06 * sin(n * 4.0)


# ----------------------------------------------------------------------------------------------------- what makes a noise

## The stairs: there as long as it's quiet.
class Stairs extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var room: Node3D; var treads := []; var flat := 0.0; var _down := 0.0; var folds := 0; var slope := 0.0
	func setup(m: Node3D) -> void:
		room = m; name = "Stairs"; process_physics_priority = 40; var up: Vector3 = m.TOP - m.FOOT; var n: int = m.STEPS; slope = atan2(up.y, up.x); var run := up.x / n; var rise := up.y / n
		for k in n:
			var t: Node3D = m.THINGS.own(self, "in court tread", func(s, _r1, _l, _p): m.THINGS._deep(s); s.box(Vector3(run + 0.05, 0.08, m.BROAD), Vector3(0, -0.04, 0), "wood"); s.box(Vector3(0.05, rise, m.BROAD - 0.02), Vector3(-run * 0.5 + 0.03, -rise * 0.5 - 0.06, 0), "trim"); s.box(Vector3(run * 0.9, 0.012, 0.9), Vector3(0, 0.004, 0), "banner")
				, m.FOOT + Vector3((k + 0.5) * run, (k + 0.5) * rise + 0.05, 0), 0.0, 90.0, m.COLOURS, "Tread"); for b in t.find_children("*", "StaticBody3D", true, false): b.free()
			treads.append(t)
		var along := up.normalized(); var off := Vector3(-along.y, along.x, 0); m.solid(Vector3(up.length() + 0.2, 0.5, m.BROAD), (m.FOOT + m.TOP) * 0.5 - off * 0.25, Basis(Vector3.BACK, slope))
	func fold() -> void: folds += 1; _down = 3.0; LIFE.sfx(self, "whoosh", -2.0, 0.6); LIFE.sfx(treads[8], "thud", 0.0, 1.2)
	func _physics_process(dt: float) -> void:
		if _down <= 0.0 and flat == 0.0: return
		_down = maxf(_down - dt, 0.0); var was := flat; flat = move_toward(flat, 1.0 if _down > 0.0 else 0.0, dt * (7.0 if _down > 0.0 else 1.6)); if was == 1.0 and flat < 1.0: LIFE.sfx(treads[12], "thud", -6.0, 1.5)
		for t in treads: t.rotation.z = slope * flat
		if flat < 0.6: return
		for p in room.who():                                            # (down you go)
			if p.get("puppet") == true or not "velocity" in p: continue
			var at: Vector3 = p.global_position - room.place.global_position; var u: float = (at.x - room.FOOT.x) / (room.TOP.x - room.FOOT.x); if u < 0.0 or u > 1.02 or at.z > room.FOOT.z + room.BROAD * 0.5 + 0.2: continue
			var h: float = at.y - lerpf(room.FOOT.y, room.TOP.y, u); if h > 0.9 or h < -0.6: continue
			var v: float = move_toward(minf(p.velocity.x, 0.0), -11.0, dt * 34.0); p.velocity = Vector3(v, v * tan(slope) - 1.0, p.velocity.z * 0.4)


## A rubber chicken. Whoever left those there knew what they were doing.
class Squeaker extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var room: Node3D; var look: Node3D; var on := false; var _flat := 0.0; var squeaks := 0; var _woke := 0; var _home := Vector3.ZERO; var _voice: AudioStreamPlayer3D; var _t := 0.0
	func setup(m: Node3D, at: Vector3) -> void:
		room = m; name = "Chicken"; position = at + Vector3(0, 0.05, 0); _home = position; rotation.y = at.x * 7.3 + at.z * 3.1; look = Node3D.new(); add_child(look); _voice = AudioStreamPlayer3D.new(); _voice.stream = load(m.SOUNDS + "squeak.ogg") if ResourceLoader.exists(m.SOUNDS + "squeak.ogg") else null; _voice.unit_size = 14.0; _voice.max_distance = 60.0; add_child(_voice)
		m.THINGS.own(look, "in court chicken", func(s, _r1, _l, _p):
			m.THINGS._deep(s); s.egg(Vector3(0, 0.15, 0), Vector3(0.18, 0.14, 0.31), "sign", Basis.IDENTITY, 16, 10); s.tube(m.THINGS.bent([Vector3(0, 0.17, 0.24), Vector3(0.05, 0.16, 0.46), Vector3(-0.03, 0.10, 0.62)], 6), PackedFloat32Array([0.10, 0.085, 0.072, 0.066, 0.064, 0.066, 0.07]), "sign", 9); s.egg(Vector3(-0.04, 0.11, 0.69), Vector3(0.095, 0.085, 0.11), "sign", Basis.IDENTITY, 12, 8)
			s.egg(Vector3(-0.05, 0.12, 0.82), Vector3(0.045, 0.035, 0.09), "gold", Basis.IDENTITY, 9, 6); for k in 3: s.egg(Vector3(-0.04, 0.20, 0.64 + k * 0.055), Vector3(0.022, 0.05, 0.04), "red_paint", Basis.IDENTITY, 7, 5)
			for x: float in [-1.0, 1.0]: s.egg(Vector3(-0.04 + x * 0.075, 0.14, 0.73), Vector3(0.03, 0.035, 0.03), "cream", Basis.IDENTITY, 8, 6); s.egg(Vector3(-0.04 + x * 0.096, 0.145, 0.745), Vector3(0.014, 0.018, 0.014), "dark", Basis.IDENTITY, 6, 4); s.egg(Vector3(x * 0.18, 0.14, -0.02), Vector3(0.05, 0.08, 0.17), "sign", Basis(Vector3.UP, x * 0.3), 9, 6); s.tube(PackedVector3Array([Vector3(x * 0.07, 0.11, -0.26), Vector3(x * 0.12, 0.06, -0.46), Vector3(x * 0.10, 0.05, -0.60)]), 0.028, "gold", 6); for k in 3: s.beam(Vector3(x * 0.10, 0.04, -0.60), Vector3(x * 0.10 + (k - 1) * 0.06, 0.03, -0.72), 0.025, 0.02, "gold")
			, Vector3.ZERO, 0.0, 45.0, m.COLOURS, "Look")
	func _process(dt: float) -> void:
		var here := false; for p in room.who(): var v: Vector3 = p.global_position - global_position; if absf(v.y) < 0.55 and Vector2(v.x, v.z).length() < 0.68: here = true; if not on: _squeak(p)
		on = here; _flat = move_toward(_flat, 1.0 if here else 0.0, dt * (14.0 if here else 4.0)); look.scale = Vector3(1.0 + 0.25 * _flat, 1.0 - 0.72 * _flat, 1.0 + 0.12 * _flat)
		if room.woke != _woke and not on and not room.seen(position, 0.6): _woke = room.woke; position = _home + Vector3(0, 0, clampf(randf_range(-1.1, 1.1), -11.4 - _home.z, -9.5 - _home.z) if _home.z < -9.0 else randf_range(-0.6, 0.6)); rotation.y = randf() * TAU
	func _squeak(p: Node3D) -> void:
		if room.done: _voice.pitch_scale = 1.25; _voice.play(); return
		squeaks += 1; _voice.pitch_scale = randf_range(0.92, 1.1); _voice.play(); room.heard(0.62, p)


class Drum extends StaticBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var room: Node3D; var look: Node3D; var _shake := 0.0
	func setup(m: Node3D, at: Vector3) -> void:
		room = m; name = "Drum"; position = at; add_to_group("land"); var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(1.6, 3.1, 2.2); c.position.y = 1.55; add_child(c); look = Node3D.new(); look.position.y = 1.9; add_child(look)
		m.THINGS.own(look, "in court drum", func(s, _r1, _l, _p):
			m.THINGS._deep(s); s.at = Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3.ZERO); s.turned(PackedVector2Array([Vector2(1.0, -0.70), Vector2(1.12, -0.40), Vector2(1.17, 0.0), Vector2(1.12, 0.40), Vector2(1.0, 0.70)]), Vector3.ZERO, "red_paint", 30); for e: float in [-1.0, 1.0]: s.turned(PackedVector2Array([Vector2(1.03, 0.58 * e - 0.05), Vector2(1.05, 0.62 * e), Vector2(1.03, 0.70 * e + 0.02 * e), Vector2(0.0, 0.73 * e)] if e > 0.0 else [Vector2(0.0, -0.73), Vector2(1.03, -0.72), Vector2(1.05, -0.62), Vector2(1.03, -0.53)]), Vector3.ZERO, "cream", 30)
			s.at = Transform3D.IDENTITY; for e: float in [-1.0, 1.0]: for k in 22: var a := TAU * k / 22.0; s.egg(Vector3(e * 0.63, sin(a) * 1.05, cos(a) * 1.05), Vector3(0.05, 0.05, 0.05), "gold", Basis.IDENTITY, 7, 5)
			, Vector3.ZERO, 0.0, 70.0, m.COLOURS, "Look")
		m.THINGS.own(self, "in court drum stand", func(s, _r1, _l, _p): m.THINGS._deep(s); for e: float in [-1.0, 1.0]: s.box(Vector3(0.24, 2.3, 0.24), Vector3(0, 1.15, e * 1.32), "trim"); s.box(Vector3(1.7, 0.2, 0.3), Vector3(0, 0.10, e * 1.32), "trim"); s.beam(Vector3(0.7, 0.2, e * 1.32), Vector3(0, 1.1, e * 1.32), 0.13, 0.13, "trim"); s.beam(Vector3(-0.7, 0.2, e * 1.32), Vector3(0, 1.1, e * 1.32), 0.13, 0.13, "trim"); s.egg(Vector3(0, 2.40, e * 1.32), Vector3.ONE * 0.16, "gold", Basis.IDENTITY, 10, 7)
			, Vector3.ZERO, 0.0, 70.0, m.COLOURS, "Stand")
	func smash_at(_charged: bool, _at: Vector3, _n: Vector3) -> bool: _shake = 1.0; LIFE.sfx(self, "boom", 0.0, 0.7); room.heard(1.6, room.nearest(position, 6.0)); return true
	func _process(dt: float) -> void: _shake = move_toward(_shake, 0.0, dt * 1.5); look.rotation.x = 0.07 * sin(_shake * 26.0) * _shake


## PLEASE RING FOR JUSTICE.
class Bell extends StaticBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var room: Node3D; var knob: Node3D; var rung := 0; var _press := 0.0; var _on := false
	func setup(m: Node3D, at: Vector3) -> void:
		room = m; name = "Bell"; position = at; add_to_group("land"); var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = 0.46; c.shape.height = 0.62; c.position.y = 0.31; add_child(c); knob = Node3D.new(); add_child(knob)
		m.THINGS.own(self, "in court bell", func(s, _r1, _l, _p): m.THINGS._deep(s); s.turned(PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.50, 0.08), Vector2(0.44, 0.10), Vector2(0.0, 0.10)]), Vector3.ZERO, "trim", 24); s.turned(PackedVector2Array([Vector2(0.44, 0.14), Vector2(0.45, 0.17), Vector2(0.41, 0.33), Vector2(0.28, 0.48), Vector2(0.10, 0.55), Vector2(0.0, 0.56)]), Vector3.ZERO, "gold", 26)
			, Vector3.ZERO, 0.0, 50.0, m.COLOURS, "Look"); m.THINGS.own(knob, "in court bell knob", func(s, _r1, _l, _p): m.THINGS._deep(s); s.tube(PackedVector3Array([Vector3(0, 0.52, 0), Vector3(0, 0.70, 0)]), 0.03, "gold", 7); s.egg(Vector3(0, 0.71, 0), Vector3(0.09, 0.05, 0.09), "gold", Basis.IDENTITY, 12, 7)
			, Vector3.ZERO, 0.0, 50.0, m.COLOURS, "Knob")
		var card: Node3D = m.THINGS.own(self, "in court bell card", func(s, _r1, _l, _p): m.THINGS._deep(s); s.box(Vector3(1.15, 0.62, 0.02), Vector3(0, 0.31, 0), "cream"), Vector3(-0.15, 0.0, -0.66), PI, 30.0, m.COLOURS, "Card"); card.rotation = Vector3(-0.25, PI + 0.35, 0); m._hand(card, "DO NOT RING\nfor justice", Vector3(0, 0.32, 0.013), 0.0020, Color("2a1a14"), 25.0)
	func ring(p: Node3D) -> void: rung += 1; _press = 1.0; LIFE.sfx(self, "bell", 0.0, 2.2); room.heard(1.6, p)
	func smash_at(_charged: bool, _at: Vector3, _n: Vector3) -> bool: ring(room.nearest(position, 5.0)); return true
	func _process(dt: float) -> void:
		_press = move_toward(_press, 0.0, dt * 6.0); knob.position.y = -0.09 * _press; var here := false
		for p in room.who(): var v: Vector3 = p.global_position - global_position; if v.y > 0.45 and v.y < 0.95 and Vector2(v.x, v.z).length() < 0.62: here = true; if not _on: ring(p)
		_on = here
