extends Node3D
## Somebody's landed in the honey. A crown of it comes up, slow and fat, with lumps on its fingers; some of them fly off on a thread and plop
## back in, each with a small splash of its own. Liquid.splash(where, how hard, "honey") does this; there are never more than MOST at once.
## The shapes are the shaders' (honey_crown, honey_fling); what lands where, and the noise, is worked out here.

const LIQUID := preload("res://scripts/liquid/liquid.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const MOST := 10
const FALL := 7.5
static var _all := []
static var _crown_mesh: ArrayMesh
static var _crown_paint: ShaderMaterial
static var _fling_paint: ShaderMaterial
var crown: MeshInstance3D
var flung: MultiMeshInstance3D
var till := 0.0
var _lands := []                               # [when, where, how big]
var _hard := 0.0
var _way := Vector2.ZERO
var _long := 1.0
var _age := 0.0


## [way]: which way it's kicked, if it isn't straight up.
static func up(where: Vector3, hard: float, fling := true, way := Vector2.ZERO) -> void:
	_all = _all.filter(func(q): return is_instance_valid(q)); var it = null
	for q in _all: if q.till <= 0.0: it = q; break
	if it == null:
		if _all.size() < MOST: it = new(); _all.append(it); LIQUID.one().add_child(it)
		else: it = _all.reduce(func(a, b): return a if a.till < b.till else b)
	if it.is_inside_tree(): it._go(where, hard, fling, way)
	else: it.ready.connect(it._go.bind(where, hard, fling, way), CONNECT_ONE_SHOT)


func _init() -> void:
	name = "HoneySplash"; top_level = true
	if _crown_paint == null:
		_crown_paint = ShaderMaterial.new(); _crown_paint.shader = load("res://shaders/honey_crown.gdshader"); _fling_paint = ShaderMaterial.new(); _fling_paint.shader = load("res://shaders/honey_fling.gdshader"); _crown_mesh = _sheet(48 if FINE.lite else 96, 12 if FINE.lite else 22)
	crown = MeshInstance3D.new(); crown.mesh = _crown_mesh; crown.material_override = _crown_paint; crown.custom_aabb = AABB(Vector3(-2.2, -0.2, -2.2), Vector3(4.4, 2.4, 4.4)); add_child(crown)
	flung = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = LIQUID.tube(18, 8); m.instance_count = 9; flung.multimesh = m; flung.material_override = _fling_paint; flung.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 5, 8)); add_child(flung)
	for q in [crown, flung]: q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visibility_range_end = 70.0; q.visible = false
	set_process(false)


func _ready() -> void: set_process(till > 0.0)


## The sheet, and eight fingers standing round it.
static func _sheet(round_: int, over: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var first := 0
	for n in 9:
		var wide := round_ if n == 0 else 9; var long := over if n == 0 else over
		for j in long + 1: for i in wide + 1: st.set_uv(Vector2(float(i) / wide, float(j) / long)); st.set_uv2(Vector2(n, 0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(cos(TAU * i / wide), float(j) / long, sin(TAU * i / wide)))
		for j in long:
			for i in wide:
				var a := first + j * (wide + 1) + i; var b := a + wide + 1
				for k in ([a, a + 1, b, a + 1, b + 1, b] if n == 0 else [a, b, a + 1, a + 1, b, b + 1]): st.add_index(k)
		first += (wide + 1) * (long + 1)
	return st.commit()


func _go(where: Vector3, hard: float, fling: bool, way: Vector2) -> void:
	hard = clampf(hard, 0.05, 1.0); _hard = hard; _age = 0.0; _way = way.normalized(); _long = 0.62 + 0.68 * hard; global_transform = Transform3D(_lean(0.0), where); var now: float = LIQUID.one().now; var dice := randf(); till = 1.0 + 0.7 * hard; _lands.clear()
	crown.visible = true; crown.set_instance_shader_parameter("began", now); crown.set_instance_shader_parameter("hard", hard); crown.set_instance_shader_parameter("dice", dice)
	var n := int(3.0 + 6.0 * hard) if fling and hard > 0.14 else 0; flung.visible = n > 0; flung.multimesh.visible_instance_count = n
	if n > 0: flung.set_instance_shader_parameter("began", now); flung.set_instance_shader_parameter("hard", hard)
	var size := 0.06 + 0.72 * hard
	for i in n:
		var q := Color(fposmod((i + randf_range(-0.3, 0.3)) / n + dice, 1.0), randf_range(0.5, 1.5) * (0.5 + hard), randf_range(1.6, 3.1) * (0.55 + 0.6 * hard), randf_range(0.035, 0.085) * (0.6 + 0.6 * hard)); flung.multimesh.set_instance_transform(i, Transform3D.IDENTITY); flung.multimesh.set_instance_color(i, Color.WHITE); flung.multimesh.set_instance_custom_data(i, q)
		var t := (q.b + sqrt(q.b * q.b + 2.0 * FALL * size * 0.55)) / FALL; var a := q.r * TAU; _lands.append([t + 0.13 + 0.06 * fposmod(q.r * 7.3, 1.0), where + (Vector3(cos(a), 0, sin(a)) * (size * 0.75 + q.g * t) + Vector3(way.x, 0, way.y) * q.b * t * 0.5), q.a]); till = maxf(till, t + 0.4)
	set_process(true)


func _lean(age: float) -> Basis: return Basis.IDENTITY if _way == Vector2.ZERO else Basis(Vector3(_way.y, 0, -_way.x), 0.50 * (1.0 - smoothstep(0.25, 0.75, age / _long)))


func _process(dt: float) -> void:
	till -= dt; if till <= 0.0: crown.visible = false; flung.visible = false; set_process(false); return
	_age += dt; if _way != Vector2.ZERO: global_basis = _lean(_age)
	for q in _lands:
		q[0] -= dt
		if q[0] > 0.0: continue
		if q[2] > 0.055 and _hard > 0.4: up(q[1], q[2] * 1.35, false)
		LIQUID.ring(q[1], q[2] * 1.3); var sfx = LIQUID._sfx(); if sfx: sfx.play("plop", q[1], -21.0 + q[2] * 60.0, randf_range(0.55, 0.85))
	_lands = _lands.filter(func(q): return q[0] > 0.0)
