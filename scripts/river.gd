extends Node3D
class_name River
## The glacier river: it comes down out of the hills beside Medusa's shrine, winds south past Alf's patch
## between the town and the eastern hills, and falls away off the lookout towards the valley. It cuts a real
## channel in the land (Terrain asks it, see carve()); icy water flows down it, with floes and foam; two
## arched stone bridges cross it, and snowy rocks crowd its banks.

const POINTS := [Vector2(45, -6), Vector2(40, 8), Vector2(35.5, 20), Vector2(34, 32), Vector2(33, 44),
	Vector2(30.5, 56), Vector2(25, 68), Vector2(16, 80), Vector2(6, 94), Vector2(-4, 108)]
const WIDTH := 3.2                  # half the water's width
const DEPTH := 1.3                  # the bed, below the water
const BRIDGES := [2.55, 4.45]       # where along it (point index + fraction) the bridges cross

static var _levels := PackedFloat32Array()   # the water's height at each point (running downhill)
var water: MeshInstance3D
var bridges: Array = []


## The water's height at each point, from the land before it was cut (so it always runs downhill).
static func levels(raw: Callable) -> PackedFloat32Array:
	if _levels.is_empty():
		var lv := PackedFloat32Array()
		var prev := INF
		for p in POINTS:
			var lowest := INF                                            # (the lowest ground across it)
			for k in 5:
				var a := TAU * k / 5.0
				lowest = minf(lowest, raw.call(p.x + cos(a) * WIDTH, p.y + sin(a) * WIDTH))
			var y := minf(lowest - 0.6, prev - 0.3)
			lv.append(y)
			prev = y
		_levels = lv
	return _levels


## The nearest point of the river to (x, z): [distance, water height there, how far along (index + t)].
static func nearest(x: float, z: float) -> Array:
	var best := INF; var wy := 0.0; var along := 0.0
	var p := Vector2(x, z)
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var d := p.distance_to(a.lerp(b, t))
		if d < best:
			best = d; along = i + t
			wy = lerpf(_levels[i], _levels[i + 1], t) if _levels.size() == POINTS.size() else 0.0
	return [best, wy, along]


## Terrain's height at (x, z) with the river's channel cut into it.
static func carve(x: float, z: float, h: float) -> float:
	if _levels.is_empty():
		return h
	var n := nearest(x, z)
	var d: float = n[0]
	if d > WIDTH * 2.6:
		return h
	var bed: float = n[1] - DEPTH
	var bank: float = bed + maxf(0.0, d - WIDTH * 0.55) * 1.1               # (sloping up out of the water)
	return lerpf(h, minf(h, bank), 1.0 - smoothstep(WIDTH * 1.3, WIDTH * 2.6, d))


var rapids := 0                     # (tests) stretches of white water
var wheel: Node3D


func build(terrain: Terrain) -> River:
	name = "River"
	water = MeshInstance3D.new()
	water.mesh = _water_mesh()
	water.material_override = _water_material()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	for f in BRIDGES:                                                     # arched stone bridges across it
		var i := int(f); var t: float = f - i
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var c := a.lerp(b, t)
		var dir := (b - a).normalized()
		var across := Vector2(-dir.y, dir.x)
		var l := c + across * WIDTH * 1.9; var r := c - across * WIDTH * 1.9
		var y := minf(terrain.ground_y(l.x, l.y), terrain.ground_y(r.x, r.y)) + 0.05   # (seated on the lower bank: no end left hanging)
		# an arched timber footbridge: its long side (the model's x) runs across, bank to bank
		var br := Kit.place(self, "footbridge", Vector3(c.x, y, c.y), atan2(-across.y, across.x), WIDTH * 3.6, "mesh")
		if br:
			bridges.append(br)
	# a water wheel in the river by the bank, halfway between the bridges, its paddles down in the current
	var wf: float = (BRIDGES[0] + BRIDGES[1]) * 0.5
	var wi := int(wf); var wt: float = wf - wi
	var wa: Vector2 = POINTS[wi]; var wb: Vector2 = POINTS[wi + 1]
	var wd := (wb - wa).normalized(); var wacross := Vector2(-wd.y, wd.x)
	var wc := wa.lerp(wb, wt) + wacross * WIDTH * 0.95
	var wy: float = lerpf(_levels[wi], _levels[wi + 1], wt)
	wheel = Kit.place(self, "water_wheel", Vector3(wc.x, wy - 0.9, wc.y), atan2(-wd.y, wd.x), 3.2, "box")
	# white water where it drops fast, and the river's babble along its length
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var drop: float = _levels[i] - _levels[i + 1]
		if drop / maxf(1.0, a.distance_to(b)) > 0.06:
			var m := a.lerp(b, 0.5); var d := (b - a).normalized()
			WaterFx.splash(self, Vector3(m.x, lerpf(_levels[i], _levels[i + 1], 0.5) + 0.05, m.y), WIDTH * 1.4, "water",
				Vector3(d.x, 0, d.y), false)
			rapids += 1
		if i % 2 == 0:
			var spot := Node3D.new(); spot.position = Vector3(a.x, _levels[i], a.y); add_child(spot)
			var sfx = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Sfx")
			if sfx:
				sfx.loop_at("stream_loop", spot, -16.0)
	var rng := RandomNumberGenerator.new(); rng.seed = 77                   # snowy rocks along the banks
	var rocks := ["rocks_a", "rocks_b", "rocks_c", "rocks_d", "boulders"]
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var dir := (b - a).normalized(); var across := Vector2(-dir.y, dir.x)
		for k in 2:
			var t := rng.randf_range(0.15, 0.85)
			if absf(i + t - BRIDGES[0]) < 0.4 or absf(i + t - BRIDGES[1]) < 0.4:
				continue
			var side := 1.0 if (i + k) % 2 == 0 else -1.0
			var p := a.lerp(b, t) + across * side * (WIDTH * 1.35 + rng.randf_range(0.0, 1.0))
			Kit.place(self, rocks[rng.randi() % rocks.size()], Vector3(p.x, terrain.ground_y(p.x, p.y) - 0.3, p.y),
				rng.randf() * TAU, rng.randf_range(2.2, 4.0), "box")
	return self


## The water's surface: a ribbon down the channel, a little wider than the water so its edges tuck into
## the banks. UV: x across (0..1), y along (metres), for the flow.
func _water_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []                                                   # resampled every metre or so
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var n := int(ceil(a.distance_to(b) / 1.2))
		for k in n:
			var t := float(k) / n
			pts.append([a.lerp(b, t), lerpf(_levels[i], _levels[i + 1], t)])
	pts.append([POINTS[-1], _levels[-1]])
	var along := 0.0
	var rows: Array = []
	for k in pts.size():
		var c: Vector2 = pts[k][0]
		var nxt: Vector2 = pts[mini(k + 1, pts.size() - 1)][0]; var prv: Vector2 = pts[maxi(k - 1, 0)][0]
		var dir := (nxt - prv).normalized(); var across := Vector2(-dir.y, dir.x)
		if k > 0:
			along += c.distance_to(pts[k - 1][0])
		var w := WIDTH * 1.2
		rows.append([Vector3(c.x + across.x * w, pts[k][1], c.y + across.y * w), Vector3(c.x - across.x * w, pts[k][1], c.y - across.y * w), along])
	for k in rows.size() - 1:
		var r0: Array = rows[k]; var r1: Array = rows[k + 1]
		var quad := [[r0[0], Vector2(0, r0[2])], [r1[0], Vector2(0, r1[2])], [r1[1], Vector2(1, r1[2])],
			[r0[0], Vector2(0, r0[2])], [r1[1], Vector2(1, r1[2])], [r0[1], Vector2(1, r0[2])]]
		for v in quad:
			st.set_uv(v[1]); st.set_normal(Vector3.UP); st.add_vertex(v[0])
	st.generate_tangents() # NORMAL_MAP needs a tangent basis on the procedural ribbon.
	return st.commit()


func _water_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// Return value and analytic XY slopes from the same four noise samples.
vec3 flow_field(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = h(i), b = h(i + vec2(1.0, 0.0));
	float c = h(i + vec2(0.0, 1.0)), d = h(i + vec2(1.0, 1.0));
	float low = mix(a, b, u.x), high = mix(c, d, u.x);
	return vec3(mix(low, high, u.y), mix(b - a, d - c, u.y) * du.x, (high - low) * du.y);
}
float vn(vec2 p) { return flow_field(p).x; }
void vertex() {
	// Long, irregular swells instead of synchronized ripples across the ribbon.
	vec2 drift = vec2(UV.x * 3.1, UV.y * 0.68 - TIME * 1.3);
	VERTEX.y += (vn(drift) - 0.5) * 0.045;
}
void fragment() {
	vec2 uv = UV;
	float time = TIME;
	float distance_to_bank = min(uv.x, 1.0 - uv.x);
	vec3 broad_flow = flow_field(vec2(uv.x * 5.0 + uv.y * 0.11, uv.y * 0.78 - time * 1.4));
	vec3 fine_flow = flow_field(vec2(uv.x * 12.0 - uv.y * 0.24 + broad_flow.x * 0.67, uv.y * 2.1 - time * 2.6));
	float broad = broad_flow.x;
	float fine = fine_flow.x;
	float floe = smoothstep(0.74, 0.83, vn(vec2(uv.x * 4.2 + 7.0, uv.y * 0.39 - time * 0.43)));
	float shallows = 1.0 - smoothstep(0.14, 0.40, distance_to_bank);
	float edge_fade = smoothstep(0.025, 0.12, distance_to_bank);

	// The outer ribbon tucks beneath the banks. Break the foam line with the
	// downstream flow rather than outlining every bank in white.
	float foam_phase = vn(vec2(uv.x * 19.0, uv.y * 1.45 - time * 2.05));
	float foam_line = 0.105 + (broad - 0.5) * 0.07;
	float bank_foam = (1.0 - smoothstep(0.012, 0.069, abs(distance_to_bank - foam_line)))
		* smoothstep(0.31, 0.70, foam_phase);
	float current_threads = smoothstep(0.74, 0.92, fine + (broad - 0.5) * 0.17);
	float foam = max(bank_foam * 0.76, current_threads * 0.23) * (1.0 - floe);

	// Irregular slopes carry sky highlights downstream without stripes.
	// Fade the fast detail once it becomes subpixel, without a screen copy.
	float fine_visibility = 1.0 - smoothstep(0.25, 0.92, max(fwidth(uv.x * 12.0), fwidth(uv.y * 2.1)));
	vec2 slope = broad_flow.yz * vec2(0.105, 0.137)
		+ fine_flow.yz * vec2(0.070, 0.088) * fine_visibility;
	float chop = mix(1.0, 0.47, max(floe, bank_foam * 0.65));
	vec3 ripple_normal = normalize(vec3(-slope.x * chop, slope.y * chop, 1.0));
	NORMAL_MAP = ripple_normal * 0.5 + 0.5;
	vec3 wave_view = normalize(TANGENT * ripple_normal.x + BINORMAL * ripple_normal.y + NORMAL * ripple_normal.z);
	float grazing = pow(1.0 - clamp(dot(wave_view, VIEW), 0.0, 1.0), 4.0);

	vec3 deep = vec3(0.025, 0.19, 0.26);
	vec3 shallow = vec3(0.15, 0.44, 0.47);
	vec3 col = mix(deep, shallow, clamp(shallows * 0.78 + broad * 0.17, 0.0, 1.0));
	col = mix(col, vec3(0.42, 0.61, 0.77), grazing * 0.44 * (1.0 - floe));
	col = mix(col, vec3(0.69, 0.83, 0.92), floe * 0.86);
	col = mix(col, vec3(0.83, 0.91, 0.95), foam);
	ALBEDO = col;
	EMISSION = vec3(0.63, 0.79, 0.91) * foam * 0.07;
	ROUGHNESS = mix(mix(0.115, 0.205, fine * 0.58 + shallows * 0.42), 0.56, max(floe, foam));
	SPECULAR = mix(0.54, 0.31, max(floe, foam));
	float body_alpha = mix(0.88, 0.61, shallows * (1.0 - grazing * 0.62));
	ALPHA = mix(body_alpha, 0.985, max(floe, foam)) * edge_fade;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m
