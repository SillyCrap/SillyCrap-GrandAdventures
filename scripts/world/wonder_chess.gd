extends "res://scripts/world/wonder_room.gd"
## Behind the chessboard: the chess hall (docs/wonderland.md). It's the dragon's, and nobody'll come near him: whoever made the tapestry never got close enough to look (docs/refs/wonderland-characters/dragon.jpg).
## Board on all six sides, thirty-two metres each way, with the men standing on all of it, burnt, and pressed into the corners. Everything written in here says he's coming to eat you, and it's written backwards.
##
## The hard work: get across. The black ones move the way chessmen do, but only while nobody's looking, and if you're where one of them can go, it goes. His gold comes up in the squares round you that none of them can reach.
## (He's helping. It says on the wall not to trust it.) Stay on the gold; or keep an eye on whoever's got theirs open; or have somebody do that for you. Hit one hard and it falls over for a while.
## Get to the last row and it's over: they lie down, the tapestry falls, and behind it there's what he drew.

const BOARD := preload("res://shaders/wonder_board.gdshader")
const MAN := preload("res://shaders/wonder_man.gdshader")
const HANGING := preload("res://shaders/wonder_hanging.gdshader")
const ART := "res://assets/textures/wonderland/"
const SIZE := 4.0; const ALL := 32.0
const LOW := Vector3(1.6, 23.0, -68.0)                                  # the corner of it all; the door's in the wall at z -36, in the fourth square
const IN := 3                                                           # (which one)
const FROM := -29.0                                                     # where the rock leaves off
const DEN := Vector3(17.6, 23.0, -64.6)
const PALE := Color("cdbf9b"); const INK := Color("37313a")
const TALL := {"pawn": 3.6, "rook": 4.7, "bishop": 6.0, "knight": 5.3, "queen": 7.0, "king": 7.8}
const COLOURS := {"cream": Color("cdbf9b"), "dark": Color("171214"), "trim": Color("3b271c"), "wood": Color("52382a"), "gold": Color("a8802e"), "banner": Color("6a1f22"), "label": Color("cdbb90"), "rope": Color("7a6242"), "cloth": Color("48517c"), "red_paint": Color("a62a20"), "bronze": Color("5c4c3a"), "copper": Color("6e4630")}
## The six sides: where each starts, along its squares one way, and what's up on it.
const FACES := [[Vector3(0, 0, 0), Vector3.RIGHT, Vector3.UP], [Vector3(0, ALL, ALL), Vector3.RIGHT, Vector3.DOWN], [Vector3(0, 0, 0), Vector3.BACK, Vector3.RIGHT], [Vector3(ALL, 0, ALL), Vector3.FORWARD, Vector3.LEFT], [Vector3(0, 0, ALL), Vector3.RIGHT, Vector3.FORWARD], [Vector3(ALL, 0, 0), Vector3.LEFT, Vector3.BACK]]

var men: Men; var floor_: ShaderMaterial; var walls := []; var hanging: ShaderMaterial; var table: Table
var glow := PackedFloat32Array(); var _over := -1.0; var _by: Node3D


func _make() -> void:
	name = "ChessHall"; door = "chess"; box = AABB(Vector3(LOW.x - 1.0, LOW.y - 2.0, LOW.z - 1.0), Vector3(ALL + 2.0, ALL + 3.0, -FROM - 0.6 - LOW.z + FROM * 2.0 + 1.0)); spot = DEN; _r.seed = 64; glow.resize(64)
	air = {"mist": Color(0.040, 0.044, 0.060), "gloom": 0.55, "light": Color(0.58, 0.64, 0.86), "near": 10.0, "far": 78.0, "curve": 0.9}
	_boards(); _passage(); _broken(); _dressed(); _lit()
	men = Men.new(); add_child(men); men.setup(self); table = Table.new(); add_child(table); table.setup(self)


## The middle of a square, on whichever side; and how a man stands there.
static func stands(face: int, cell: Vector2, turn := 0.0) -> Transform3D:
	var f: Array = FACES[face]; var a: Vector3 = f[1]; var up: Vector3 = f[2]; var b := a.cross(up); return Transform3D(Basis(a, up, b) * Basis(Vector3.UP, turn), LOW + f[0] + (a * (cell.x + 0.5) + b * (cell.y + 0.5)) * SIZE)
## Which square of the floor that's in (metres from the hollow), or (-1, -1).
static func square(at: Vector3) -> Vector2i: var p := (at - LOW) / SIZE; return Vector2i(floori(p.x), floori(p.z)) if p.x >= 0.0 and p.x < 8.0 and p.z >= 0.0 and p.z < 8.0 and p.y > -0.4 and p.y < 1.6 else Vector2i(-1, -1)


func _boards() -> void:
	var cloud: Texture2D = load(ART + "cloud_scroll.png")
	for f in 6:
		var paint := ShaderMaterial.new(); paint.shader = BOARD; paint.set_shader_parameter("dust", dust()); paint.set_shader_parameter("cloud", cloud); paint.set_shader_parameter("floor_", f == 0); paint.set_shader_parameter("side", float(f)); paint.set_shader_parameter("from", DEN + Vector3.UP); walls.append(paint)
		var t := stands(f, Vector2(-0.5, -0.5)); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			for j in 8:
				if f == 4 and i == IN and j < 2 or f == 1 and i == 5 and j == 3: continue                                     # the way in; and one that's fallen out of the ceiling
				for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.set_uv(Vector2(i + q[0], j + q[1] if f < 2 else 8 - j - q[1])); st.set_normal(t.basis.y); st.add_vertex(t * Vector3((i + q[0]) * SIZE, 0, (j + q[1]) * SIZE))
		st.generate_tangents(); var m := MeshInstance3D.new(); m.name = "Board"; m.mesh = st.commit(); m.material_override = paint; add_child(m, true)
	floor_ = walls[0]; floor_.set_shader_parameter("glow", glow); var mid := LOW + Vector3.ONE * ALL * 0.5
	solid(Vector3(ALL, 1.0, ALL), Vector3(mid.x, LOW.y - 0.5, mid.z)); solid(Vector3(ALL, 1.0, ALL), Vector3(mid.x, LOW.y + ALL + 0.5, mid.z))
	for x: float in [LOW.x - 0.5, LOW.x + ALL + 0.5]: solid(Vector3(1.0, ALL, ALL), Vector3(x, mid.y, mid.z))
	solid(Vector3(ALL, ALL, 1.0), Vector3(mid.x, mid.y, LOW.z - 0.5)); var a := LOW.x + IN * SIZE; var z := LOW.z + ALL + 0.5
	solid(Vector3(IN * SIZE, ALL, 1.0), Vector3(LOW.x + IN * SIZE * 0.5, mid.y, z)); solid(Vector3((7 - IN) * SIZE, ALL, 1.0), Vector3(a + SIZE + (7 - IN) * SIZE * 0.5, mid.y, z)); solid(Vector3(SIZE, ALL - 8.0, 1.0), Vector3(a + SIZE * 0.5, LOW.y + 8.0 + (ALL - 8.0) * 0.5, z))
	THINGS.own(self, "in chess frame", func(s, _r1, _l, _p):
		THINGS._deep(s); var h := ALL * 0.5
		for i in [-1.0, 1.0]:
			for j in [-1.0, 1.0]:
				if i < 0.0 and j > 0.0:                             # (not across the way in)
					for e in [[-h - 0.25, -h + IN * SIZE], [-h + (IN + 1) * SIZE, h + 0.25]]: s.box(Vector3(e[1] - e[0], 0.7, 0.7), Vector3((e[0] + e[1]) * 0.5, -h, h), "trim"); s.box(Vector3(e[1] - e[0], 0.10, 0.10), Vector3((e[0] + e[1]) * 0.5, -h + 0.35, h - 0.35), "gold")
				else: s.box(Vector3(ALL + 0.5, 0.7, 0.7), Vector3(0, i * h, j * h), "trim"); s.box(Vector3(ALL, 0.10, 0.10), Vector3(0, i * (h - 0.35), j * (h - 0.35)), "gold")
				for q in [[Vector3(0.7, ALL + 0.5, 0.7), Vector3(i * h, 0, j * h)], [Vector3(0.7, 0.7, ALL + 0.5), Vector3(i * h, j * h, 0)]]: s.box(q[0], q[1], "trim")
				for q in [[Vector3(0.10, ALL, 0.10), Vector3(i * (h - 0.35), 0, j * (h - 0.35))], [Vector3(0.10, 0.10, ALL), Vector3(i * (h - 0.35), j * (h - 0.35), 0)]]: s.box(q[0], q[1], "gold")
		, mid, 0.0, 200.0, COLOURS, "Frame")


## What the door's come down in. It's lined with them: they've got as far as this, and they've got their faces to the wall.
func _passage() -> void:
	var x := LOW.x + (IN + 0.5) * SIZE; var y := LOW.y; var z0 := FROM; var z1 := LOW.z + ALL
	THINGS.own(self, "in chess passage", func(s, r: RandomNumberGenerator, _l, _p):
		THINGS._deep(s)
		for j in 8:
			var t := j / 7.0; var high := lerpf(5.6, 8.0, t * t); var z := lerpf(z0, z1, t)
			for e: float in [-1.0, 1.0]: s.box(Vector3(0.34, high + 0.2, 0.42), Vector3(e * 2.10, high * 0.5, z), "trim", Basis(Vector3.BACK, r.randf_range(-0.012, 0.012)))
			s.box(Vector3(4.5, 0.36, 0.42), Vector3(0, high, z), "trim")
		for e: float in [-1.0, 1.0]:
			for k in 9: var h0 := k * 0.9; s.box(Vector3(0.10, 0.86, 7.0), Vector3(e * 2.14, h0 + 0.45, (z0 + z1) * 0.5), "wood", Basis(Vector3.BACK, r.randf_range(-0.03, 0.03)) * Basis(Vector3.RIGHT, r.randf_range(-0.008, 0.008)))
		s.quad(Vector3(-2.2, 5.62, z0), Vector3(2.2, 5.62, z0), Vector3(2.2, 8.0, z1), Vector3(-2.2, 8.0, z1), "dark"); s.quad(Vector3(-2.2, 8.0, z1), Vector3(2.2, 8.0, z1), Vector3(2.2, 5.62, z0), Vector3(-2.2, 5.62, z0), "dark")
		for q in [[-1.0, -31.2, 3.2, 3.3, 5], [1.0, -32.4, 2.62, 3.4, 4], [-1.0, -34.2, 1.62, 1.9, 2]]:         # (boards, for people to write on)
			for k in int(q[4]): s.box(Vector3(0.05, 0.36, q[3] * r.randf_range(0.92, 1.08)), Vector3(q[0] * 1.905, q[2] + (k - (q[4] - 1) * 0.5) * 0.375, q[1] + r.randf_range(-0.12, 0.12)), "wood", Basis(Vector3.RIGHT, r.randf_range(-0.03, 0.03)))
		, Vector3(x, y, 0), 0.0, 120.0, COLOURS, "Passage")
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		for j in 7:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.set_uv(Vector2(i + q[0], j + q[1] + 1)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x - 2.0 + i + q[0], y, z1 + j + q[1]))
	st.generate_tangents(); var paint: ShaderMaterial = (walls[0] as ShaderMaterial).duplicate(); paint.set_shader_parameter("floor_", false); paint.set_shader_parameter("side", 6.0); walls.append(paint); var m := MeshInstance3D.new(); m.name = "PassageFloor"; m.mesh = st.commit(); m.material_override = paint; add_child(m)
	solid(Vector3(4.4, 1.0, 7.2), Vector3(x, y - 0.5, (z0 + z1) * 0.5)); solid(Vector3(4.4, 1.0, 7.4), Vector3(x, y + 8.3, (z0 + z1) * 0.5))
	for e: float in [-1.0, 1.0]: solid(Vector3(0.4, 9.0, 7.2), Vector3(x + e * 2.2, y + 4.0, (z0 + z1) * 0.5))
	# backwards, all of it
	for q in [["BEWARE THE\nJABBERWOCK", Vector3(x - 1.875, y + 3.2, -31.2), PI / 2, 0.0105], ["the jaws that bite", Vector3(x + 1.875, y + 2.9, -32.3), -PI / 2, 0.0072], ["the claws that catch", Vector3(x + 1.875, y + 2.3, -32.5), -PI / 2, 0.0072], ["it SMILED at me", Vector3(x - 1.875, y + 1.62, -34.2), PI / 2, 0.0066],
			["it lights up the floor.\ndon't trust it", Vector3(LOW.x + 5.6 * SIZE, y + 4.6, LOW.z + ALL - 0.03), PI, 0.018], ["DON'T\nLET IT\nSAY HELLO", Vector3(LOW.x + 0.03, y + 6.2, LOW.z + 5.5 * SIZE), PI / 2, 0.022], ["it only wants\nto PLAY", Vector3(LOW.x + ALL - 0.03, y + 5.0, LOW.z + 3.5 * SIZE), -PI / 2, 0.020]]: _scrawl(q[0], q[1], q[2], q[3])


## Scratched on in a hurry, so that whoever's coming after can read it. In a looking-glass.
func _scrawl(text: String, at: Vector3, turn: float, size: float) -> void:
	var l := THINGS.says(self, text, at, size, Color(0.86, 0.82, 0.72, 0.92), 60.0); l.font = load("res://assets/ui/roster_cards/Caveat_700Bold.ttf"); l.font_size = 96; l.rotation = Vector3(0, turn, _r.randf_range(-0.07, 0.07)); l.scale = Vector3(-1, 1, 1); l.double_sided = true; l.shaded = true; l.line_spacing = -26.0


## Squares that have come away; and what people brought with them, for the dragon. None of it's got any blood on it.
func _broken() -> void:
	var own := func(key: String, pale: bool, places: Array) -> void:
		var n: Node3D = THINGS.own(self, key, func(s, r: RandomNumberGenerator, _l, _p):
			THINGS._deep(s)
			for q in places:
				var t: Transform3D = q[0]; var w: float = q[1]; var rim := PackedVector2Array([Vector2(-w, -w), Vector2(w * 0.3, -w), Vector2(w * 0.55, -w * 0.7), Vector2(w, -w * 0.8), Vector2(w, w * r.randf_range(0.3, 0.9)), Vector2(w * 0.4, w), Vector2(-w * 0.2, w * 0.86), Vector2(-w, w)]); s.at = t; s.slab(rim, -0.22, 0.0, "cream"); s.at = Transform3D.IDENTITY
			, Vector3.ZERO, 0.0, 140.0, COLOURS, "Broken"); _worn(n, pale, 0.75, 3.0)
	var rows := [[], []]
	for q in [[0, 0.1, 5.3, 1.7, 0.5, 0.10], [0, 6.9, 5.7, 1.8, -0.4, 0.13], [2, 3.2, 1.1, 1.9, 0.02, 0.16], [2, 5.0, 4.0, 1.9, -0.03, 0.22], [3, 2.0, 2.0, 1.9, 0.03, 0.18], [3, 5.0, 5.0, 1.9, 0.02, 0.24], [5, 0.0, 1.0, 1.9, 0.02, 0.15], [5, 7.0, 2.0, 1.9, -0.02, 0.20], [4, 6.0, 4.0, 1.9, 0.02, 0.2], [0, 5.6, 3.6, 1.95, 1.2, 0.10], [1, 2.0, 5.0, 1.9, 0.03, 0.25], [1, 6.0, 1.0, 1.9, 0.02, 0.2]]:
		var t := stands(q[0], Vector2(q[1], q[2]), q[4]); t = t * Transform3D(Basis(Vector3(1, 0, 0.6).normalized(), q[5]), Vector3(0, 0.12 + q[5] * 1.1, 0)); rows[(int(q[1]) + int(q[2])) % 2].append([t, q[3]])
	own.call("in chess pale", true, rows[1]); own.call("in chess ink", false, rows[0])
	var stuck := [[stands(0, Vector2(0.4, 2.1), 0.7), 0.16, 4.6], [stands(0, Vector2(7.2, 3.0), 2.2), -0.24, 3.6], [stands(0, Vector2(6.7, 0.2), 1.2), 0.30, 3.0], [stands(0, Vector2(0.9, 0.4), 4.0), 0.22, 5.2], [stands(2, Vector2(2.4, 2.6), 0.5), 0.35, 5.0], [stands(3, Vector2(5.4, 1.6), 1.5), -0.30, 4.4], [stands(3, Vector2(1.4, 3.4), 0.2), 0.42, 5.6], [stands(5, Vector2(6.8, 4.0), 0.9), 0.2, 4.0], [stands(5, Vector2(5.9, 1.4), 2.4), 0.35, 3.4], [stands(0, Vector2(2.35, 4.5), 0.4), 0.10, 5.6], [stands(1, Vector2(1.6, 2.2), 0.4), 0.2, 6.0]]
	var silver := ShaderMaterial.new(); silver.shader = load("res://shaders/wonder_silver.gdshader"); silver.set_shader_parameter("dust", dust())
	for q in stuck:
		var n := Node3D.new(); n.name = "Sword"; n.transform = (q[0] as Transform3D) * Transform3D(Basis(Vector3.BACK, q[1]).scaled(Vector3.ONE * q[2]), Vector3.ZERO); add_child(n, true); var blade: Node3D = THINGS.own(n, "in sword blade", _blade, Vector3.ZERO, 0.0, 90.0, COLOURS, "Blade"); THINGS.own(n, "in sword hilt", _hilt, Vector3.ZERO, 0.0, 90.0, COLOURS, "Hilt")
		for k in ["Near", "Far"]: (blade.get_node(k) as MeshInstance3D).material_override = silver
	for q in [[Vector2(0.4, 2.1), 0.4], [Vector2(7.2, 3.0), 0.4], [Vector2(0.9, 0.4), 0.45], [Vector2(6.7, 0.2), 0.35], [Vector2(2.35, 4.5), 0.45]]: var t := stands(0, q[0]); solid(Vector3(q[1], 3.0, q[1]), t.origin + Vector3.UP * 1.5)


## One long, point down in whatever's under it.
static func _blade(s, _r1, _l, _p) -> void:
	THINGS._deep(s); var rows := []
	for q in [[-0.10, 0.030], [0.0, 0.052], [0.35, 0.058], [0.70, 0.064]]: rows.append([q[0], q[1]])
	for i in 3:
		var a: Array = rows[i]; var b: Array = rows[i + 1]
		for z: float in [-1.0, 1.0]:
			for x: float in [-1.0, 1.0]:
				var q := [Vector3(0, a[0], z * 0.011), Vector3(x * a[1], a[0], 0), Vector3(x * b[1], b[0], 0), Vector3(0, b[0], z * 0.011)]; if x * z < 0.0: q.reverse()
				s.quad(q[0], q[1], q[2], q[3], "bronze")
static func _hilt(s, _r1, _l, _p) -> void:
	THINGS._deep(s); s.tube(THINGS.bent([Vector3(-0.17, 0.745, 0), Vector3(0, 0.705, 0), Vector3(0.17, 0.745, 0)], 7), PackedFloat32Array([0.030, 0.018, 0.018, 0.020, 0.020, 0.018, 0.018, 0.030]), "gold", 8); s.tube(PackedVector3Array([Vector3(0, 0.71, 0), Vector3(0, 0.80, 0), Vector3(0, 0.93, 0)]), PackedFloat32Array([0.017, 0.021, 0.016]), "banner", 8)
	for k in 6: s.tube(PackedVector3Array([Vector3(-0.022, 0.735 + k * 0.032, 0.008), Vector3(0, 0.742 + k * 0.032, 0.024), Vector3(0.022, 0.750 + k * 0.032, 0.008)]), 0.004, "gold", 4)
	s.egg(Vector3(0, 0.955, 0), Vector3(0.032, 0.032, 0.026), "gold", Basis.IDENTITY, 10, 7)


## Whatever's made of the same stuff as the men are.
func _worn(n: Node3D, pale: bool, burnt: float, which: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = MAN; m.set_shader_parameter("dust", dust()); m.set_shader_parameter("base", Vector3(PALE.r, PALE.g, PALE.b) if pale else Vector3(INK.r, INK.g, INK.b)); m.set_shader_parameter("burnt", burnt); m.set_shader_parameter("which", which); m.set_shader_parameter("ember", 0.0 if pale else 0.35)
	for k in ["Near", "Far"]: (n.get_node(k) as MeshInstance3D).material_override = m
	return m


## The far wall; and where he sits, by himself, with the game set out.
func _dressed() -> void:
	var wide := 18.0; var high := 22.0; var rail := LOW.y + 28.5; var mid := Vector3(LOW.x + ALL * 0.5, rail, LOW.z + 0.55); hanging = ShaderMaterial.new(); hanging.shader = HANGING; hanging.set_shader_parameter("picture", load(ART + "jabberwock_tapestry.png")); hanging.set_shader_parameter("high", high); hanging.set_shader_parameter("under", rail - high - LOW.y)
	var q := PlaneMesh.new(); q.orientation = PlaneMesh.FACE_Z; q.size = Vector2(wide, high); q.subdivide_width = 47 if not FINE.lite else 23; q.subdivide_depth = 47 if not FINE.lite else 23; q.center_offset = Vector3(0, -high * 0.5, 0); var m := MeshInstance3D.new(); m.name = "Tapestry"; m.mesh = q; m.material_override = hanging; m.position = mid; m.custom_aabb = AABB(Vector3(-wide * 0.6, -high - 8.0, -0.5), Vector3(wide * 1.2, high + 9.0, 4.0)); add_child(m)
	var art := StandardMaterial3D.new(); art.albedo_texture = load(ART + "dragon_drawing.png"); art.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; art.roughness = 0.95; art.cull_mode = BaseMaterial3D.CULL_DISABLED; var p := QuadMesh.new(); p.size = Vector2(11.0, 8.25); var d := MeshInstance3D.new(); d.name = "Drawing"; d.mesh = p; d.material_override = art; d.position = Vector3(mid.x, LOW.y + 11.6, LOW.z + 0.10); d.rotation.z = -0.035; add_child(d)
	THINGS.own(self, "in chess rail", func(s, _r1, _l, _p):
		THINGS._deep(s); s.tube(PackedVector3Array([Vector3(-10.2, 0.1, 0), Vector3(10.2, 0.1, 0)]), 0.20, "trim", 10)
		for e: float in [-1.0, 1.0]: s.egg(Vector3(e * 10.4, 0.1, 0), Vector3(0.42, 0.42, 0.42), "gold", Basis.IDENTITY, 14, 9); s.box(Vector3(0.4, 0.4, 0.9), Vector3(e * 9.4, 0.1, -0.4), "trim")
		for k in 15: s.tube(THINGS.bent([Vector3(-8.75 + k * 1.25, -0.22, 0), Vector3(-8.75 + k * 1.25, 0.36, 0.26), Vector3(-8.75 + k * 1.25, 0.36, -0.26), Vector3(-8.75 + k * 1.25, -0.22, 0)], 9), 0.045, "gold", 6)
		, mid, 0.0, 160.0, COLOURS, "Rail")
	for e: float in [-1.0, 1.0]:                                          # two bowls of what's left of a fire
		var at := Vector3(mid.x + e * 11.4, LOW.y, LOW.z + 3.0); THINGS.own(self, "in brazier", _brazier, at, 0.0, 120.0, COLOURS, "Brazier"); for k in 3: flame(self, at + Vector3([-0.35, 0.3, 0.05][k], 3.0, [0.1, 0.2, -0.3][k]), [1.5, 1.2, 1.9][k]).name = "Fire"
		solid(Vector3(1.6, 3.0, 1.6), at + Vector3.UP * 1.5); var l := lamp(at + Vector3(0, 4.6, 0.6), Color(1.0, 0.46, 0.18), 5.0, 24.0); l.set_meta("fire", 5.0); fires.append(l)
	THINGS.own(self, "in den", _den, DEN, 0.0, 70.0, COLOURS, "Den"); solid(Vector3(1.9, 0.62, 1.9), DEN + Vector3.UP * 0.31); warm = lamp(DEN + Vector3(0.4, 2.3, 1.2), Color(1.0, 0.74, 0.42), 1.5, 8.0)
	var note: Label3D = THINGS.says(self, "your move", DEN + Vector3(0.0, 0.40, 0.985), 0.0021, Color("2d2b52"), 30.0); note.font = load("res://assets/ui/roster_cards/Caveat_700Bold.ttf"); note.font_size = 96


var fires := []; var warm: OmniLight3D
static func _brazier(s, r: RandomNumberGenerator, _l, _p) -> void:
	THINGS._deep(s); s.turned(PackedVector2Array([Vector2(0.0, 2.05), Vector2(0.30, 2.05), Vector2(0.72, 2.25), Vector2(1.02, 2.66), Vector2(1.12, 3.02), Vector2(1.20, 3.04), Vector2(1.18, 3.12), Vector2(1.02, 3.10), Vector2(0.88, 2.80), Vector2(0.0, 2.72)]), Vector3.ZERO, "bronze", 22)
	for k in 3: var a := TAU * k / 3.0 + 0.4; var o := Vector3(cos(a), 0, sin(a)); s.tube(THINGS.bent([o * 1.10, o * 0.62 + Vector3.UP * 0.9, o * 0.80 + Vector3.UP * 2.45], 7), PackedFloat32Array([0.13, 0.07, 0.06, 0.06, 0.06, 0.07, 0.08, 0.10]), "bronze", 8); s.egg(o * 1.12 + Vector3.UP * 0.07, Vector3(0.17, 0.09, 0.17), "bronze", Basis.IDENTITY, 9, 6)
	for k in 26: var a := r.randf() * TAU; var d := sqrt(r.randf()) * 0.86; s.egg(Vector3(cos(a) * d, 2.88 + r.randf() * 0.14, sin(a) * d), Vector3(0.14, 0.10, 0.12) * r.randf_range(0.7, 1.3), "glow2" if k % 3 == 0 else "dark", Basis(Vector3.UP, a), 6, 4)


## A low table for two. One cushion's been sat on.
static func _den(s, r: RandomNumberGenerator, _l, _p) -> void:
	THINGS._deep(s); s.box(Vector3(1.9, 0.10, 1.9), Vector3(0, 0.52, 0), "wood"); s.box(Vector3(1.5, 0.05, 1.5), Vector3(0, 0.592, 0), "trim")
	for i in 8:
		for j in 8: s.box(Vector3(0.16, 0.02, 0.16), Vector3((i - 3.5) * 0.1625, 0.622, (j - 3.5) * 0.1625), "cream" if (i + j) % 2 else "dark")
	for x: float in [-0.82, 0.82]:
		for z: float in [-0.82, 0.82]: s.tube(PackedVector3Array([Vector3(x, 0.0, z), Vector3(x * 1.04, 0.22, z * 1.04), Vector3(x, 0.48, z)]), PackedFloat32Array([0.05, 0.08, 0.10]), "trim", 8)
	s.cushion_of(Vector2(1.5, 1.5), Vector3(0.0, 0.16, 2.2), 0.30, "quilt"); s.cushion_of(Vector2(2.6, 2.4), Vector3(0.0, 0.14, -2.0), 0.26, "banner", Basis(Vector3.UP, 0.12))
	for e: float in [-1.0, 1.0]:
		for z: float in [1.55, 2.85]: s.tube(PackedVector3Array([Vector3(e * 0.75, 0.16, z), Vector3(e * 0.86, 0.05, z + (z - 2.2) * 0.16)]), PackedFloat32Array([0.05, 0.015]), "gold", 5)
	s.box(Vector3(0.62, 0.24, 0.02), Vector3(0, 0.40, 0.972), "label"); THINGS.cup(s, Vector3(1.5, 0.02, 0.4), 1.6, "cream", "dark"); s.at = Transform3D.IDENTITY; THINGS.cup(s, Vector3(-1.5, 0.02, -0.5), 1.6, "cream", "dark"); s.at = Transform3D.IDENTITY
	for k in 9: var a := r.randf_range(2.4, 7.0); var d := r.randf_range(2.4, 3.3); s.egg(Vector3(cos(a) * d, 0.07, sin(a) * d * 0.8), Vector3(0.10, 0.07, 0.10), "red_paint", Basis.IDENTITY, 8, 5)


func _lit() -> void:
	var hole := stands(1, Vector2(5, 3)).origin; var l := SpotLight3D.new(); l.name = "Moon"; l.position = hole + Vector3.UP * 3.0; l.look_at_from_position(l.position, LOW + Vector3(ALL * 0.50, 0, ALL * 0.62), Vector3.RIGHT); l.spot_range = 52.0; l.spot_angle = 27.0; l.spot_angle_attenuation = 0.8; l.spot_attenuation = 0.35; l.light_energy = 4.6; l.light_color = Color(0.74, 0.85, 1.0); l.shadow_enabled = not FINE.lite; l.shadow_blur = 1.6; add_child(l)
	var beam := CylinderMesh.new(); beam.top_radius = 1.9; beam.bottom_radius = 7.5; beam.height = 33.0; beam.cap_top = false; beam.cap_bottom = false; beam.radial_segments = 32; beam.rings = 1; var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/wonder_shaft.gdshader"); paint.set_shader_parameter("much", 0.13 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 0.055); paint.set_shader_parameter("dust", dust()); paint.set_shader_parameter("tint", Color(0.62, 0.74, 0.95))
	var m := MeshInstance3D.new(); m.name = "Beam"; m.mesh = beam; m.material_override = paint; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var to := LOW + Vector3(ALL * 0.50, 0, ALL * 0.62); var way := (hole - to).normalized(); m.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), (hole + to) * 0.5); add_child(m)
	lamp(Vector3(LOW.x + (IN + 0.5) * SIZE, LOW.y + 4.6, -32.5), Color(0.62, 0.72, 0.95), 0.9, 9.0)


# --------------------------------------------------------------------------------------------------------- what goes on

func _process(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001; for l in fires: l.light_energy = float(l.get_meta("fire")) * (0.82 + 0.14 * sin(t * 9.1 + l.position.x) + 0.08 * sin(t * 23.0))
	var here := who(); var want := PackedFloat32Array(); want.resize(64)
	if not done:
		for p in here:
			var at := square(p.global_position - place.global_position); if at.x < 0: continue
			if at.y == 0: over(p); break
			for i in 8:
				for j in 8: var d := Vector2(i - at.x, j - at.y).length(); if d < 2.3 and not men.taken(Vector2i(i, j)) and men.reached(Vector2i(i, j)).is_empty(): want[j * 8 + i] = maxf(want[j * 8 + i], 1.0 if d < 0.5 else 0.62 if d < 1.5 else 0.30)
	var moved := false
	for k in 64: var was := glow[k]; glow[k] = move_toward(was, want[k], dt * (2.4 if want[k] > was else 1.5)); moved = moved or glow[k] != was
	if moved: floor_.set_shader_parameter("glow", glow)
	if _over >= 0.0:
		_over += dt; var up := smoothstep(2.4, 6.0, _over); warm.light_energy = 1.5 + 4.5 * up; warm.omni_range = 8.0 + 22.0 * up; warm.position = DEN + Vector3(0.4, 2.3 + 6.5 * up, 1.2 + 5.0 * up); hanging.set_shader_parameter("gone", clampf((_over - 1.6) / 2.4, 0.0, 1.0)); for m in walls: m.set_shader_parameter("wave", maxf(_over - 2.2, 0.0) * 9.0 if _over > 2.2 else -1.0)


## Across. They all lie down, down it comes, and the whole place lights up.
func over(by: Node3D) -> void:
	if done: return
	_over = 0.0; solve(by); men.lie_down(); LIFE.sfx(self, "bell", 0.0, 0.5); hanging.set_shader_parameter("breath", 0.0); get_tree().create_timer(2.6).timeout.connect(func(): LIFE.sfx(self, "boom", -6.0, 0.6))


## One of them.
class Man extends AnimatableBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var hall: Node3D; var kind := "pawn"; var black := true; var face := 0; var cell := Vector2i.ZERO; var to := Vector2i.ZERO; var going := false; var takes: Node3D; var turn := 0.0
	var look: Node3D; var eyes: Node3D; var down := 0.0; var fell := 0.0; var way := Vector3.RIGHT; var hop := 0.0; var wobble := 0.0; var struck := 0; var hits := 0; var skin: ShaderMaterial; var hot := 0.35; var for_good := false
	func setup(m: Node3D, what: String, dark: bool, f: int, at: Vector2i, n: int, size := 1.0) -> void:
		sync_to_physics = false; hall = m; kind = what; black = dark; face = f; cell = at; to = at; name = what.capitalize(); add_to_group("land"); turn = [0.0, PI / 2, PI, -PI / 2][n % 4]; look = Node3D.new(); add_child(look); look.scale = Vector3.ONE * size
		var body: Node3D = m.THINGS.own(look, "in man " + what, Callable(m, "_" + what), Vector3.ZERO, 0.0, 150.0, m.COLOURS, "Body"); skin = m._worn(body, not dark, 0.35 + 0.5 * fposmod(n * 0.37, 1.0), n * 1.7)
		if f == 0:
			var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.height = m.TALL[what] * 0.9 * size; c.shape.radius = 1.12 * size; c.position.y = m.TALL[what] * 0.45 * size; add_child(c)
			if dark: eyes = m.THINGS.own(look, "in man eyes " + what, m._eyes.bind(what), Vector3.ZERO, 0.0, 90.0, {"glow2": Color("ff7a24")}, "Eyes"); eyes.visible = false
		transform = m.stands(face, Vector2(cell), turn)
	func smash_at(charged: bool, _at: Vector3, _n: Vector3) -> bool:
		struck += 1; wobble = 1.0; LIFE.sfx(self, "thud", -3.0, 0.62, 1.0); if charged or struck >= 3: topple(9.0)
		return true
	func topple(secs: float) -> void:
		if down > 0.0 or for_good: return
		down = secs; struck = 0; going = false; takes = null; if face == 0: to = cell
		var p: Node3D = hall.nearest(position, 9.0); way = (basis.inverse() * ((position - (p.global_position - hall.place.global_position)) if p else Vector3(1, 0, 0.3))).slide(Vector3.UP).normalized()
	func seen() -> bool: return hall.seen(position + basis.y * hall.TALL[kind] * 0.5, 2.2)


class Men extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	## What stands where to begin with: the black ones that play, the pale ones that would rather not, and one that has lost.
	const PLAY := [["rook", 0, 3], ["rook", 7, 4], ["bishop", 5, 2], ["knight", 1, 5], ["queen", 4, 1]]
	const HIDE := [["pawn", 0, 7], ["pawn", 1, 7], ["pawn", 0, 6], ["pawn", 7, 7], ["pawn", 6, 7], ["rook", 7, 6], ["bishop", 0, 0], ["pawn", 7, 1]]
	var hall: Node3D; var all := []; var shy := []; var players := []; var moves := 0; var taken_ := {}; var _next := 3.0; var _shift := 2.0; var _after := 0.0; var _voices := []; var _r := RandomNumberGenerator.new(); var _reach := {}
	func setup(m: Node3D) -> void:
		name = "Men"; hall = m; _r.seed = 9; var n := 0; for k in 2: var v := AudioStreamPlayer3D.new(); v.stream = load("res://assets/audio/wonderland/drag.ogg"); v.unit_size = 9.0; v.max_distance = 60.0; v.bus = "Ambience"; v.volume_db = -3.0 if k == 0 else -15.0; add_child(v); _voices.append(v)
		for q in PLAY: players.append(_one(q[0], true, 0, Vector2i(q[1], q[2]), 4)); n += 1
		for q in HIDE: _one(q[0], false, 0, Vector2i(q[1], q[2]), n); n += 1
		var king: Man = _one("king", false, 0, Vector2i(2, 4), n); king.for_good = true; king.down = 1.0; king.fell = 1.0; king.way = Vector3(1, 0, 0.35).normalized(); king.set_meta("lost", true); _put(king, 0.0)
		for f in range(1, 6):
			var many: int = [0, 6, 5, 5, 3, 3][f]; var had := {}
			for k in many:
				n += 1; var at := Vector2i(_r.randi_range(0, 7), _r.randi_range(1 if f == 1 else 2, 7)); if had.has(at) or f == 4 and absi(at.x - hall.IN) < 2 and at.y < 4 or f == 5 and at.x > 0 and at.x < 7: continue
				had[at] = true; _one(["pawn", "pawn", "rook", "knight", "bishop", "queen", "king", "pawn"][_r.randi() % 8], _r.randf() < 0.55, f, at, n)
		for k in 6:                                                     # and the ones in the passage: smaller, and they aren't looking
			var side := -1.0 if k % 2 else 1.0; var a := _one("pawn", false, 0, Vector2i(3, 7), 40 + k, 0.42); a.position = Vector3(hall.LOW.x + (hall.IN + 0.5) * hall.SIZE + side * 1.52, hall.LOW.y, -30.6 - k * 0.86); a.set_meta("away", side * PI / 2); a.rotation = Vector3(0, side * PI / 2, 0); all.erase(a); shy.append(a)
	func _one(what: String, dark: bool, face: int, at: Vector2i, n: int, size := 1.0) -> Man:
		var a := Man.new(); add_child(a, true); a.setup(hall, what, dark, face, at, n, size); all.append(a); if face == 0 and size == 1.0: taken_[at] = a
		return a

	func taken(c: Vector2i) -> bool: return taken_.has(c)
	## Everywhere that one can get to in one go.
	func goes(a: Man, from: Vector2i) -> Array:
		var out := []; var lines := []
		match a.kind:
			"rook": lines = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			"bishop": lines = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
			"queen": lines = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
			"knight":
				for q in [Vector2i(1, 2), Vector2i(2, 1), Vector2i(-1, 2), Vector2i(-2, 1), Vector2i(1, -2), Vector2i(2, -1), Vector2i(-1, -2), Vector2i(-2, -1)]: var c: Vector2i = from + q; if Rect2i(0, 0, 8, 8).has_point(c) and not taken_.has(c): out.append(c)
		for q: Vector2i in lines:
			var c := from + q
			while Rect2i(0, 0, 8, 8).has_point(c) and not taken_.has(c): out.append(c); c += q
		return out
	func _tell() -> void: _reach.clear(); for a: Man in players: if a.down <= 0.0 and not a.for_good: _reach[a] = goes(a, a.cell)
	## Who could take whatever's in that square.
	func reached(c: Vector2i) -> Array: return _reach.keys().filter(func(a): return c in _reach[a])

	func _start(a: Man, c: Vector2i, whom: Node3D) -> void: taken_.erase(a.cell); a.to = c; taken_[c] = a; a.going = true; a.takes = whom; moves += 1; _tell()
	func lie_down() -> void:
		for a: Man in all: if a.black: get_tree().create_timer(0.2 + _r.randf() * 1.6).timeout.connect(func(): a.topple(1.0); a.for_good = true)

	func _process(dt: float) -> void:
		var here: Array = hall.who(); if here.is_empty() and not hall.done: return
		if _reach.is_empty() and not hall.done: _tell()
		var from: Vector3 = hall.place.global_position; _next -= dt; _shift -= dt
		for a: Man in all:
			if a.wobble > 0.0 or a.down > 0.0 or a.going: _put(a, dt)
		if hall.done: _after += dt; for a: Man in players: a.eyes.visible = false
		if hall.done and _after > 6.0: _guard()
		if hall.done: return
		for p in here:                                                  # somebody's where they shouldn't be, and they've taken their eyes off it
			var c: Vector2i = hall.square(p.global_position - from); var hunters := reached(c) if c.x >= 0 else []
			for a: Man in hunters:
				if a.going or a.seen(): continue
				a.hop += dt; if a.hop > 0.8: a.hop = 0.0; _start(a, c, p); break
		for a: Man in players:                                           # (and it always turns out to be you they're facing)
			if a.going or a.down > 0.0 or a.seen(): continue
			var p: Node3D = hall.nearest(a.position, 60.0); if p: var d: Vector3 = p.global_position - from - a.position; a.turn = lerp_angle(a.turn, atan2(d.x, d.z), minf(dt * 3.0, 1.0)); a.basis = Basis(Vector3.UP, a.turn)
		for a: Man in players: a.eyes.visible = a.down <= 0.0 and (a.takes != null or here.any(func(p): return _reach.has(a) and hall.square(p.global_position - from) in _reach[a])); var want := 0.0 if a.down > 0.0 else 1.25 if a.eyes.visible else 0.35; if a.hot != want: a.hot = move_toward(a.hot, want, dt * 1.4); a.skin.set_shader_parameter("ember", maxf(a.hot, 0.002))
		if _next <= 0.0:                                                # and now and then one of them makes a move of its own, towards somebody
			_next = _r.randf_range(4.0, 7.0); var a: Man = players[_r.randi() % players.size()]; var p: Node3D = here[_r.randi() % here.size()]; var c: Vector2i = hall.square(p.global_position - from)
			if not a.going and a.down <= 0.0 and not a.seen() and c.x >= 0: var best := goes(a, a.cell).filter(func(q): return q.y > 0 and q.y < 7 and Vector2(q - c).length() > 1.5); if not best.is_empty(): best.sort_custom(func(x, y): return Vector2(x - c).length() < Vector2(y - c).length()); _start(a, best[_r.randi() % mini(3, best.size())], null)
		if _shift <= 0.0:                                               # the ones on the walls, and up there
			_shift = _r.randf_range(0.7, 1.8); var a: Man = all[_r.randi() % all.size()]; if a.face > 0 and not a.seen(): a.turn += PI / 2 * (1 if _r.randf() < 0.5 else -1); a.transform = hall.stands(a.face, Vector2(a.cell), a.turn); if _r.randf() < 0.25 and not _voices[1].playing: _voices[1].position = a.position; _voices[1].pitch_scale = _r.randf_range(0.7, 0.9); _voices[1].play()
		for a in shy:                                                   # you've gone past; so they turn round
			if hall.seen(a.position + Vector3.UP * 0.8, 0.8): continue
			var p: Node3D = hall.nearest(a.position, 30.0); var past: bool = p != null and p.global_position.z - from.z < a.position.z - 3.0; a.rotation.y = lerp_angle(a.rotation.y, PI if past else float(a.get_meta("away")), minf(dt * 4.0, 1.0))

	## It's over; you look round, and they've all got up and lined the way out, facing in. The king too: he'd lost, but it doesn't matter any more.
	const LINE := [Vector2(1.0, 1.0), Vector2(6.0, 1.0), Vector2(1.0, 3.0), Vector2(6.0, 3.0), Vector2(6.0, 5.0), Vector2(1.0, 5.0)]
	func _guard() -> void:
		var up := players + all.filter(func(a): return a.has_meta("lost"))
		for k in up.size():
			var a: Man = up[k]; if a.has_meta("stood") or a.seen(): continue
			var there: Transform3D = hall.stands(0, LINE[k], PI / 2 if LINE[k].x < 3.5 else -PI / 2); if hall.seen(there.origin + Vector3.UP * 3.0, 2.5) or all.any(func(b): return b != a and b.face == 0 and b.position.distance_to(there.origin) < 2.6): continue
			if hall.who().any(func(p): return p.global_position.distance_to(hall.place.global_position + there.origin) < 3.2): continue
			a.set_meta("stood", true); a.for_good = false; a.down = 0.0; a.fell = 0.0; a.transform = there; _put(a, 0.0); a.for_good = true; a.hot = 0.2; a.skin.set_shader_parameter("ember", 0.2 if a.black else 0.0); LIFE.sfx(a, "thud", -10.0, 0.7)

	## Where it is, this moment: on its way (only while nobody's looking), rocking, or lying down.
	func _put(a: Man, dt: float) -> void:
		if a.going:
			var goal: Vector3 = hall.stands(0, Vector2(a.to)).origin; var left := goal - a.position; left.y = 0.0; var close := a.takes != null and is_instance_valid(a.takes) and left.length() < 5.0
			if close or not a.seen():
				var step := dt * (19.0 if a.takes else 12.0); _voices[0].position = a.position; if not _voices[0].playing: _voices[0].pitch_scale = 1.25 if a.takes else 0.95; _voices[0].play(_r.randf() * 0.4)
				a.position += left.limit_length(step); if a.kind == "knight": a.position.y = hall.LOW.y + minf(left.length(), 4.0) * 0.55 * float(left.length() > 0.4)
				if left.length() <= step: a.position = goal; a.going = false; _voices[0].stop(); a.cell = a.to; a.wobble = 0.7; LIFE.sfx(a, "boom" if a.takes else "thud", -8.0, 0.8); a.takes = null; _tell()
				if a.takes and is_instance_valid(a.takes):
					var d: Vector3 = a.takes.global_position - a.global_position; d.y = 0.0
					if d.length() < 2.3: a.hits += 1; var push := (left.normalized() + d.normalized() * 0.6).normalized(); a.takes.set("velocity", Vector3.ZERO); if a.takes.has_method("swatted"): a.takes.swatted(Vector3(push.x, 0.30, push.z), 8.5)
					if d.length() < 2.3: LIFE.sfx(a, "punch", 0.0, 0.7); a.takes = null
		a.wobble = maxf(a.wobble - dt * 0.8, 0.0); var tip := 0.10 * a.wobble * sin(a.wobble * 26.0); if a.down > 0.0 and not a.for_good: a.down -= dt; if a.down <= 0.0: a.down = 0.05 if a.seen() else 0.0; if a.down == 0.0: _tell()
		a.fell = move_toward(a.fell, 1.0 if a.down > 0.0 else 0.0, dt * 1.5); var over := a.fell * a.fell; if a.fell == 1.0 and not a.has_meta("lies"): a.set_meta("lies", true); LIFE.sfx(a, "boom", -9.0, 0.9); _tell()
		if a.fell < 0.5: a.remove_meta("lies")
		var axis := Vector3.UP.cross(a.way).normalized(); a.look.transform = Transform3D(Basis(axis, over * 1.49 + tip).scaled(a.look.scale), a.way * over * 0.2 + Vector3.UP * over * 0.78)
		var c := a.get_child(1) as Node3D; if c is CollisionShape3D: c.transform = Transform3D(Basis(axis, over * 1.49), Basis(axis, over * 1.49) * Vector3(0, hall.TALL[a.kind] * 0.45, 0) + Vector3.UP * over * 0.78)


## The game on his table is the one you're in. The little red ones are you.
class Table extends Node3D:
	const K := 1.3 / 32.0
	var hall: Node3D; var small := []; var you := []
	func setup(m: Node3D) -> void:
		name = "Game"; hall = m; position = m.DEN + Vector3.UP * 0.634
		for a in m.men.all:
			if a.face != 0: continue
			var far: MeshInstance3D = a.look.get_node("Body/Far"); var n := MeshInstance3D.new(); n.name = "Small"; n.mesh = far.mesh; n.material_override = far.material_override; n.visibility_range_end = 26.0; n.layers = m.LAYER; add_child(n, true); small.append([n, a])
		for k in 5: var n: Node3D = m.THINGS.own(self, "in man you", func(s, _r, _l, _p): m.THINGS._deep(s); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(1.2, 0), Vector2(1.2, 0.4), Vector2(0.5, 0.9), Vector2(0.36, 2.6), Vector2(0.0, 2.7)]), Vector3.ZERO, "red_paint", 12); s.egg(Vector3(0, 3.2, 0), Vector3.ONE * 0.8, "red_paint", Basis.IDENTITY, 10, 7), Vector3.ZERO, 0.0, 26.0, m.COLOURS, "You"); n.scale = Vector3.ONE * K; n.visible = false; you.append(n)
	func _process(_dt: float) -> void:
		var mid: Vector3 = hall.LOW + Vector3(hall.ALL * 0.5, 0, hall.ALL * 0.5)
		for q in small: var a = q[1]; q[0].transform = Transform3D((a.basis * a.look.basis).scaled(Vector3.ONE * K), (a.position + a.basis * a.look.position - mid) * K)
		var here: Array = hall.who()
		for k in you.size(): var n: Node3D = you[k]; n.visible = k < here.size() and hall.square(here[k].global_position - hall.place.global_position).x >= 0; if n.visible: n.position = (here[k].global_position - hall.place.global_position - mid) * K; n.position.y = maxf(n.position.y, 0.0)


# --------------------------------------------------------------------------------------------------------- how they're turned

static func _foot(r: float) -> Array: return [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r * 1.02, 0.10), Vector2(r, 0.30), Vector2(r * 0.90, 0.38), Vector2(r * 0.93, 0.46), Vector2(r * 0.95, 0.58), Vector2(r * 0.86, 0.70), Vector2(r * 0.70, 0.80), Vector2(r * 0.66, 0.92)]
static func _up(s, rows: Array) -> void: THINGS._deep(s); s.turned(PackedVector2Array(rows), Vector3.ZERO, "cream", 32)
## Two carved eyes and whatever sort of mouth: [y] up, [out] from the middle, [size].
static func _carved(s, y: float, out: float, size: float, wide := true) -> void:
	for e: float in [-1.0, 1.0]:
		var a := e * 0.40; var at := Vector3(sin(a) * out, y, cos(a) * out); var b := Basis(Vector3.UP, a)
		if wide: s.egg(at, Vector3(0.19, 0.22, 0.07) * size, "cream", b, 12, 8); s.egg(at + b.z * 0.045 * size, Vector3(0.055, 0.07, 0.035) * size, "dark", b, 8, 6)
		else: s.tube(PackedVector3Array([at + b * Vector3(-0.20 * size, 0.05 * e * size, 0.0), at + b * Vector3(0, -0.02 * size, 0.05 * size), at + b * Vector3(0.20 * size, -0.05 * e * size, 0.0)]), 0.045 * size, "cream", 6)
static func _pawn(s, _r1, _l, _p) -> void:
	_up(s, _foot(1.12) + [Vector2(0.52, 1.25), Vector2(0.40, 1.75), Vector2(0.36, 2.15), Vector2(0.60, 2.24), Vector2(0.64, 2.32), Vector2(0.58, 2.40), Vector2(0.34, 2.46), Vector2(0.52, 2.58), Vector2(0.66, 2.80), Vector2(0.71, 3.02), Vector2(0.66, 3.25), Vector2(0.50, 3.48), Vector2(0.26, 3.60), Vector2(0.0, 3.64)]); _carved(s, 3.10, 0.66, 0.95); s.turned(PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.14, 0.03), Vector2(0.10, 0.06)]), Vector3(0, 2.72, 0.60), "cream", 10)
static func _rook(s, _r1, _l, _p) -> void:
	_up(s, _foot(1.30) + [Vector2(0.80, 1.20), Vector2(0.72, 2.2), Vector2(0.74, 3.0), Vector2(0.98, 3.35), Vector2(1.05, 3.45), Vector2(1.05, 4.05), Vector2(0.80, 4.05), Vector2(0.80, 3.80), Vector2(0.0, 3.80)]); for k in 6: var a := TAU * k / 6.0; s.box(Vector3(0.62, 0.62, 0.26), Vector3(sin(a) * 0.92, 4.32, cos(a) * 0.92), "cream", Basis(Vector3.UP, a))
	_carved(s, 2.75, 0.72, 0.9, false); for k in 5: s.box(Vector3(0.10, 0.30, 0.08), Vector3((k - 2) * 0.15, 1.95 - 0.05 * absf(k - 2.0), 0.70 - 0.05 * absf(k - 2.0)), "cream", Basis(Vector3.BACK, 0.06 * (k - 2)))
static func _bishop(s, _r1, _l, _p) -> void:
	_up(s, _foot(1.22) + [Vector2(0.56, 1.35), Vector2(0.42, 2.3), Vector2(0.38, 3.3), Vector2(0.72, 3.42), Vector2(0.76, 3.52), Vector2(0.68, 3.62), Vector2(0.40, 3.70), Vector2(0.52, 3.95), Vector2(0.72, 4.35), Vector2(0.74, 4.70), Vector2(0.60, 5.15), Vector2(0.34, 5.50), Vector2(0.14, 5.62), Vector2(0.22, 5.78), Vector2(0.18, 5.96), Vector2(0.0, 6.02)]); _carved(s, 4.72, 0.72, 0.85, false); s.box(Vector3(0.9, 0.07, 0.5), Vector3(0.10, 4.28, 0.52), "cream", Basis(Vector3.BACK, 0.35))
static func _knight(s, _r1, _l, _p) -> void:
	_up(s, _foot(1.24) + [Vector2(0.86, 1.10), Vector2(0.80, 1.30), Vector2(0.0, 1.34)]); s.tube(THINGS.bent([Vector3(0, 1.1, -0.15), Vector3(0, 2.3, -0.42), Vector3(0, 3.5, -0.28), Vector3(0, 4.35, 0.18)], 8), PackedFloat32Array([0.86, 0.80, 0.74, 0.68, 0.62, 0.57, 0.53, 0.49, 0.42]), "cream", 18)
	s.egg(Vector3(0, 4.35, 0.28), Vector3(0.42, 0.52, 0.56), "cream", Basis(Vector3.RIGHT, 0.4), 18, 12); s.tube(THINGS.bent([Vector3(0, 4.35, 0.40), Vector3(0, 3.98, 0.95), Vector3(0, 3.62, 1.36)], 6), PackedFloat32Array([0.42, 0.38, 0.33, 0.29, 0.28, 0.29, 0.22]), "cream", 16); s.tube(THINGS.bent([Vector3(0, 3.98, 0.42), Vector3(0, 3.58, 0.80), Vector3(0, 3.30, 1.16)], 5), PackedFloat32Array([0.26, 0.24, 0.21, 0.19, 0.18, 0.12]), "cream", 14)      # (its mouth's open)
	for e: float in [-1.0, 1.0]:
		s.tube(PackedVector3Array([Vector3(e * 0.22, 4.72, 0.12), Vector3(e * 0.30, 5.02, 0.10), Vector3(e * 0.27, 5.32, 0.18)]), PackedFloat32Array([0.13, 0.11, 0.01]), "cream", 8); s.egg(Vector3(e * 0.38, 4.42, 0.52), Vector3(0.08, 0.13, 0.15), "cream", Basis(Vector3.RIGHT, 0.5), 10, 7); s.egg(Vector3(e * 0.17, 3.70, 1.56), Vector3(0.06, 0.05, 0.05), "dark", Basis.IDENTITY, 7, 5)
		for k in 5: s.box(Vector3(0.05, 0.13, 0.09), Vector3(e * 0.17, 3.62 - k * 0.0 + (4 - k) * 0.055, 1.22 - (4 - k) * 0.085), "cream"); s.box(Vector3(0.05, 0.11, 0.08), Vector3(e * 0.12, 3.52 + (4 - k) * 0.055, 1.12 - (4 - k) * 0.085), "cream")
	for k in 8: var t := k / 7.0; s.box(Vector3(0.12, 0.50, 0.30), Vector3(0, lerpf(1.9, 4.75, t), lerpf(-1.10, -0.22, t * t)), "cream", Basis(Vector3.RIGHT, -0.5 + t * 0.9))
static func _queen(s, _r1, _l, _p) -> void:
	_up(s, _foot(1.34) + [Vector2(0.66, 1.4), Vector2(0.48, 2.6), Vector2(0.40, 4.0), Vector2(0.74, 4.14), Vector2(0.80, 4.26), Vector2(0.72, 4.38), Vector2(0.44, 4.46), Vector2(0.50, 4.9), Vector2(0.68, 5.6), Vector2(0.86, 6.05), Vector2(0.92, 6.15), Vector2(0.72, 6.12), Vector2(0.50, 6.30), Vector2(0.28, 6.48), Vector2(0.0, 6.52)]); s.egg(Vector3(0, 6.72, 0), Vector3.ONE * 0.26, "cream", Basis.IDENTITY, 12, 8)
	for k in 9: var a := TAU * k / 9.0; var o := Vector3(sin(a), 0, cos(a)); s.tube(PackedVector3Array([o * 0.84 + Vector3.UP * 6.02, o * 0.98 + Vector3.UP * 6.35, o * 1.06 + Vector3.UP * 6.72]), PackedFloat32Array([0.15, 0.10, 0.015]), "cream", 7)
	_carved(s, 5.45, 0.60, 0.85, false); s.tube(PackedVector3Array([Vector3(-0.22, 5.02, 0.46), Vector3(0, 4.92, 0.53), Vector3(0.22, 5.02, 0.46)]), PackedFloat32Array([0.02, 0.05, 0.02]), "cream", 6)
static func _king(s, _r1, _l, _p) -> void:
	_up(s, _foot(1.40) + [Vector2(0.72, 1.4), Vector2(0.52, 2.8), Vector2(0.46, 4.3), Vector2(0.82, 4.46), Vector2(0.88, 4.60), Vector2(0.78, 4.74), Vector2(0.50, 4.84), Vector2(0.56, 5.3), Vector2(0.78, 6.15), Vector2(0.88, 6.35), Vector2(0.78, 6.48), Vector2(0.44, 6.72), Vector2(0.0, 6.80)]); s.box(Vector3(0.22, 1.0, 0.18), Vector3(0, 7.25, 0), "cream"); s.box(Vector3(0.70, 0.22, 0.18), Vector3(0, 7.36, 0), "cream"); _carved(s, 5.80, 0.68, 0.95)
static func _eyes(s, _r1, _l, _p, what: String) -> void:
	THINGS._deep(s); var q: Array = {"rook": [2.75, 0.75], "bishop": [4.72, 0.75], "queen": [5.45, 0.63], "knight": [4.45, 0.58]}[what]
	for e: float in [-1.0, 1.0]:
		var a := e * (0.40 if what != "knight" else 0.72); var b := Basis(Vector3.UP, a) * Basis(Vector3.BACK, -e * 0.28); s.egg(Vector3(sin(a) * q[1], q[0] + 0.02, cos(a) * q[1]), Vector3(0.21, 0.085, 0.07), "glow2", b, 12, 7); s.egg(Vector3(sin(a) * (q[1] + 0.055), q[0] + 0.02, cos(a) * (q[1] + 0.055)), Vector3(0.028, 0.075, 0.03), "dark", b, 7, 5)
