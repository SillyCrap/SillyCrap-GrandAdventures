extends RefCounted
## A tall waterfall: anything a river goes over that's higher than TALL gets one by itself (features/water.gd). It leaps clear of the rock, comes
## apart into clumps on the way down, and stands in its own mist. Metres. On its own, anywhere: LongFall.make(Vector3 lip, y_foot, way, wide).

const WATERFALL_AUDIO := preload("res://scripts/ambient/waterfall_soundscape.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const PARTICLE_REST := preload("res://scripts/visual/decorative_particle_rest.gd")
const TALL := 8.0
const PULL := 9.8
const FAST := 14.0                        # falling water never goes quicker than about this: the air's in its way


## How far out it's got by the time it's down, for one this high.
static func leap(high: float) -> float: return 1.6 + 0.11 * high


## Seconds to fall that far.
static func takes(far: float) -> float: var x := exp(far * PULL / (FAST * FAST)); return FAST / PULL * log(x + sqrt(maxf(x * x - 1.0, 0.0)))


static func make(lip: Vector3, foot: float, way: Vector2, wide: float, out := -1.0) -> Node3D:
	var top := Node3D.new(); top.name = "LongFall"; top.position = lip; var high := lip.y - foot; if out < 0.0: out = leap(high)
	var sheets := FINE.swap(3, 2) as int
	for k in sheets:
		var m := MeshInstance3D.new(); m.name = "Sheet%d" % k; m.mesh = _sheet(high, way, wide * (1.0 - 0.10 * k), out * (1.0 - 0.13 * k), k); m.material_override = _paint(); m.sorting_offset = -0.6 * k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 2.0; top.add_child(m)
	var at := Vector3(way.x * out, -high, way.y * out); _mist(top, at, high, wide)
	# Actual native foot of a tall water curtain, not every small rapid.
	if high>=TALL:WATERFALL_AUDIO.mark(top,at+Vector3.UP*.20,wide,high)
	return top


static var _water: ShaderMaterial
static func _paint() -> ShaderMaterial:
	if _water == null: _water = ShaderMaterial.new(); _water.shader = load("res://shaders/long_fall.gdshader"); load("res://scripts/liquid/liquid.gd").fill_in(_water)
	return _water


## One sheet: it bends over the edge, and out, and spreads.
static func _sheet(high: float, way: Vector2, wide: float, out: float, k: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var over := takes(high); var across := 10; var rows := clampi(int(high * 0.9), 14, 44); var side := way.orthogonal(); var r := RandomNumberGenerator.new(); r.seed = 7 + k; var wob := r.randf() * 9.0
	for j in rows + 1:
		var t := over * j / rows; var x := PULL * t / FAST; var fell := FAST * FAST / PULL * log((exp(x) + exp(-x)) * 0.5); var u := clampf(fell / high, 0.0, 1.0); var gone := out * (t / over); var half := wide * 0.5 * (1.0 + 0.30 * sqrt(u)) * (0.90 + 0.10 * smoothstep(0.0, 0.05, u))
		var steep := Vector2(out / over, -minf(FAST, PULL * t)).normalized()                          # (along, down)
		for i in across + 1:
			var e := 2.0 * i / across - 1.0; var bow := (1.0 - e * e) * 0.16 * wide * sqrt(u); var off := e * half + sin(e * 3.0 + u * 5.0 + wob) * 0.25 * u; var p := way * (gone + bow) + side * off
			var n := Vector3(way.x * -steep.y, steep.x, way.y * -steep.y) + Vector3(side.x, 0, side.y) * e * 0.55 * smoothstep(0.0, 0.2, u)
			st.set_color(Color(float(k), clampf((high - 16.0) / 20.0, 0.0, 1.0), 0)); st.set_uv(Vector2(e * wide * 0.5, t)); st.set_uv2(Vector2(u, e)); st.set_normal(n.normalized()); st.add_vertex(Vector3(p.x, -fell, p.y))
	for j in rows: for i in across: var a := j * (across + 1) + i; var b := a + across + 1; for q in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(q)
	return st.commit()


## What it stands in: spray bursting up off the pool, billows rolling away from it, and a veil drifting beside the lower half.
static func _mist(top: Node3D, at: Vector3, high: float, wide: float) -> void:
	for q in [["Spray", 26, 0.9, Vector3(wide * 0.55, 0.2, wide * 0.55), at, Vector2(2.2, 5.0), -6.5, Vector2(0.5, 1.6), 0.50, 80.0], ["Billows", 20, 5.0, Vector3(wide * 0.8, 0.4, wide * 0.8), at + Vector3.UP * 0.5, Vector2(0.5, 1.5), 0.06, Vector2(2.6, 5.5), 0.17, 170.0], ["Veil", 12, 4.5, Vector3(wide * 0.7, high * 0.2, wide * 0.5), at + Vector3.UP * high * 0.28 - at * Vector3(0.12, 0, 0.12), Vector2(0.2, 0.7), -0.25, Vector2(2.4, 4.6), 0.10, 170.0]]:
		var p := CPUParticles3D.new(); p.name = q[0]; p.amount = FINE.swap(q[1], q[1] / 2) as int; p.lifetime = q[2]; p.preprocess = q[2]; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = q[3]; p.position = q[4]; p.direction = Vector3.UP; p.spread = 62.0; p.initial_velocity_min = q[5].x; p.initial_velocity_max = q[5].y; p.gravity = Vector3(0, q[6], 0); p.scale_amount_min = q[7].x; p.scale_amount_max = q[7].y; p.randomness = 0.6
		var grow := Curve.new(); grow.add_point(Vector2(0, 0.45)); grow.add_point(Vector2(1, 1.0)); p.scale_amount_curve = grow
		var fade := Gradient.new(); fade.set_color(0, Color(1, 1, 1, 0)); fade.set_color(1, Color(1, 1, 1, 0)); fade.add_point(0.2, Color.WHITE); fade.add_point(0.55, Color(1, 1, 1, 0.7)); p.color_ramp = fade
		var quad := QuadMesh.new(); quad.material = _soft(q[8]); p.mesh = quad; p.visibility_range_end = q[9]; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; PARTICLE_REST.mark(p)
		if p.name in ["Billows","Veil"]:p.add_to_group(&"waterfall_wet_mist")
		top.add_child(p)


static var _puffs := {}
static func _soft(how: float) -> StandardMaterial3D:
	if _puffs.has(how): return _puffs[how]
	var m := StandardMaterial3D.new(); var soft := GradientTexture2D.new(); soft.width = 64; soft.height = 64; soft.fill = GradientTexture2D.FILL_RADIAL; soft.fill_from = Vector2(0.5, 0.5); soft.fill_to = Vector2(0.98, 0.5); soft.gradient = Gradient.new(); soft.gradient.set_color(0, Color.WHITE); soft.gradient.set_color(1, Color(1, 1, 1, 0)); soft.gradient.add_point(0.45, Color(1, 1, 1, 0.42)); m.albedo_texture = soft
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.albedo_color = Color(0.93, 0.97, 1.0, how); m.vertex_color_use_as_albedo = true; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_receive_shadows = true
	if not FINE.lite: m.proximity_fade_enabled = true; m.proximity_fade_distance = 1.4
	_puffs[how] = m; return m
