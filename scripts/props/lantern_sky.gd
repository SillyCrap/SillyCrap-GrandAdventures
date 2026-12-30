extends Node3D
## A whole sky of paper lanterns: hundreds, and it's four draws. Where they hover, lean and drift to is worked out on the graphics card, so there's nothing to a lantern but its place.
##   add_child(load("res://scripts/props/lantern_sky.gd").new().build(homes, going, Vector3(6, 0, 4)))
## homes: [Vector3, ...] where one hangs about; going: [Vector3, ...] where they're let go of: up they go one after the other, 40 m or so, and out ([drift]: how far they've gone sideways by then).
## For the few you can walk under and that light the ground: sky_lanterns.gd. (pass_lights.gd)
const LANTERNS := preload("res://scripts/props/sky_lanterns.gd")
const FLIGHT := 46.0
static var _shader: Shader
static var _plain: ArrayMesh
var many := 0

const MOVES := """global uniform vec3 wind;
uniform vec3 drift = vec3(6.0, 0.0, 4.0);
uniform float flight = 46.0;
void vertex() {
	height = (VERTEX.y + 0.25) / 0.55; float dice = INSTANCE_CUSTOM.x * 6.2832; pulse = 0.94 + 0.06 * sin(TIME * 3.1 + dice * 9.0); vec3 go; float big = 1.0;
	if (INSTANCE_CUSTOM.y > 0.5) {
		float t = fract(TIME * INSTANCE_CUSTOM.z * 0.05 + INSTANCE_CUSTOM.x); big = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.86, 1.0, t));
		go = vec3(sin(TIME * 0.40 + dice) * 0.6, t * flight, cos(TIME * 0.33 + dice * 1.7) * 0.6) + drift * t * t;
	} else go = vec3(sin(TIME * 0.23 + dice) * 0.9, sin(TIME * 0.61 + dice * 3.0) * 0.32, cos(TIME * 0.19 + dice * 1.7) * 0.9) + vec3(wind.x, 0.0, wind.z) * 0.10;
	vec2 lean = wind.xz * 0.030 + vec2(cos(TIME * 1.38 + dice), sin(TIME * 1.18 + dice)) * 0.05; float turn = TIME * 0.15 + dice; mat2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX *= big; VERTEX.xz = r * VERTEX.xz; NORMAL.xz = r * NORMAL.xz; VERTEX.xz += lean * VERTEX.y; mat3 m = mat3(MODEL_MATRIX); VERTEX += inverse(m) * go;
}
"""


func build(homes: Array, going := [], drift := Vector3(6, 0, 4), big := 1.0, seed_ := 5) -> Node3D:
	name = "LanternSky"; var r := RandomNumberGenerator.new(); r.seed = seed_; var all := []; for p in homes: all.append([p, 0.0])
	for p in going: all.append([p, 1.0])
	many = all.size()
	if _shader == null:
		var code: String = LANTERNS.PAPER_SHADER; var a := code.find("void vertex() {"); var b := code.find("void fragment() {"); _shader = Shader.new(); _shader.code = code.substr(0, a) + MOVES + code.substr(b)
	var lite: bool = load("res://scripts/visual/how_fine.gd").lite; var rows := [[], [], [], []]; for i in all.size(): rows[i % 4].append(all[i])
	for k in 4:
		if rows[k].is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = plain() if lite else LANTERNS.belly(); mm.instance_count = rows[k].size(); var box := AABB(rows[k][0][0], Vector3.ZERO)
		for i in rows[k].size():
			var at: Vector3 = rows[k][i][0]; var s := r.randf_range(0.85, 1.5) * big; mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), at)); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(r.randf(), rows[k][i][1], r.randf_range(0.30, 0.55), 0.0)); box = box.expand(at)
			if rows[k][i][1] > 0.5: box = box.expand(at + drift + Vector3.UP * FLIGHT)
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.name = "Dye%d" % k; n.custom_aabb = box.grow(3.0); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var skin := ShaderMaterial.new(); skin.shader = _shader; skin.set_shader_parameter("dye", LANTERNS.TINTS[k][0]); skin.set_shader_parameter("flame", LANTERNS.TINTS[k][1]); skin.set_shader_parameter("drift", drift); skin.set_shader_parameter("flight", FLIGHT); n.material_override = skin; add_child(n)
	return self


## The same lantern with fewer corners, for a phone.
static func plain() -> ArrayMesh:
	if _plain: return _plain
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := [LANTERNS.BELLY[0], LANTERNS.BELLY[2], LANTERNS.BELLY[4], LANTERNS.BELLY[6], LANTERNS.BELLY[8]]; const N := 8
	for ring in rows: for k in N + 1: var a := TAU * k / N; st.set_uv(Vector2(float(k) / N, ring[1])); st.add_vertex(Vector3(cos(a) * ring[0], ring[1], sin(a) * ring[0]))
	for j in rows.size() - 1: for k in N: var a := j * (N + 1) + k; var up := a + N + 1; for i in [a, a + 1, up, a + 1, up + 1, up]: st.add_index(i)
	st.generate_normals(); _plain = st.commit(); return _plain
