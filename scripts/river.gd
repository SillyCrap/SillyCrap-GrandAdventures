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
	water.mesh = _water_mesh(terrain)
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
			WaterFx.current_spray(self, Vector3(m.x, lerpf(_levels[i], _levels[i + 1], 0.5) + 0.04, m.y),
				WIDTH * 1.1, Vector3(d.x, 0, d.y), _segment_speed(i))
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


# Derive display velocity from the actual slope; it changes neither water
# levels nor gameplay. The integrated travel time keeps crests continuous
# at bends and makes them speed up on the same grades as the real river.
func _segment_speed(i: int) -> float:
	var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
	var grade: float = (_levels[i] - _levels[i + 1]) / a.distance_to(b)
	return lerpf(0.95, 2.95, smoothstep(0.015, 0.34, grade))


func _course_speed(i: int, t: float) -> float:
	var speed := _segment_speed(i)
	if t < 0.25 and i > 0:
		return lerpf((_segment_speed(i - 1) + speed) * 0.5, speed, smoothstep(0.0, 0.25, t))
	if t > 0.75 and i < POINTS.size() - 2:
		return lerpf(speed, (speed + _segment_speed(i + 1)) * 0.5, smoothstep(0.75, 1.0, t))
	return speed


# Find a soft wet edge on the actual carved bank, not at a fixed ribbon UV.
# Keep the ribbon itself in place; the shoreline mask is visual-only.
func _wet_width(terrain: Terrain, at: Vector2, across: Vector2, y: float, width: float) -> float:
	var last := 0.0
	for j in range(1, 9):
		var d := width * float(j) / 8.0
		var q := at + across * d
		if terrain.ground_y(q.x, q.y) > y + 0.025:
			var lo := last
			var hi := d
			for _k in 4:
				var mid := (lo + hi) * 0.5
				var p := at + across * mid
				if terrain.ground_y(p.x, p.y) > y + 0.025:
					hi = mid
				else:
					lo = mid
			return clampf((lo + hi) / (2.0 * width), 0.18, 1.0)
		last = d
	return 1.0


## The water's surface: a ribbon down the channel, a little wider than the water so its edges tuck into
## the banks. UV: x across (0..1), y along (metres), for the flow.
func _water_mesh(terrain: Terrain) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []                                                   # resampled every metre or so
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var n := int(ceil(a.distance_to(b) / 1.2))
		for k in n:
			var t := float(k) / n
			pts.append([a.lerp(b, t), lerpf(_levels[i], _levels[i + 1], t), _course_speed(i, t)])
	pts.append([POINTS[-1], _levels[-1], _segment_speed(POINTS.size() - 2)])
	var along := 0.0
	var travel := 0.0
	var rows: Array = []
	for k in pts.size():
		var c: Vector2 = pts[k][0]
		var nxt: Vector2 = pts[mini(k + 1, pts.size() - 1)][0]; var prv: Vector2 = pts[maxi(k - 1, 0)][0]
		var dir := (nxt - prv).normalized(); var across := Vector2(-dir.y, dir.x)
		var rate: float = pts[k][2]
		if k > 0:
			var length := c.distance_to(pts[k - 1][0])
			along += length
			travel += length * (1.0 / rate + 1.0 / float(pts[k - 1][2])) * 0.5
		var w := WIDTH * 1.2
		var y: float = pts[k][1]
		var shore := Color(_wet_width(terrain, c, across, y, w), _wet_width(terrain, c, -across, y, w), 0.0, 1.0)
		rows.append([Vector3(c.x + across.x * w, y, c.y + across.y * w), Vector3(c.x - across.x * w, y, c.y - across.y * w),
			along, Vector2(travel, inverse_lerp(0.95, 2.95, rate)), shore])
	for k in rows.size() - 1:
		var r0: Array = rows[k]; var r1: Array = rows[k + 1]
		for entry in [[r0, 0], [r1, 0], [r1, 1], [r0, 0], [r1, 1], [r0, 1]]:
			var row: Array = entry[0]
			var side: int = entry[1]
			st.set_uv(Vector2(side, row[2]))
			st.set_uv2(row[3])
			st.set_color(row[4])
			st.set_normal(Vector3.UP)
			st.add_vertex(row[side])
	st.generate_tangents() # NORMAL_MAP needs a tangent basis on the procedural ribbon.
	return st.commit()


func _water_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always;
// Low-cost procedural signal: the same four samples provide the wave and
// its slopes. Use high precision for channel phase on mobile.
float h(highp vec2 p) {
	highp vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}
vec3 flow_field(highp vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = h(i), b = h(i + vec2(1.0, 0.0));
	float c = h(i + vec2(0.0, 1.0)), d = h(i + vec2(1.0, 1.0));
	float low = mix(a, b, u.x), high = mix(c, d, u.x);
	return vec3(mix(low, high, u.y), mix(b - a, d - c, u.y) * du.x, (high - low) * du.y);
}
void vertex() {
	float side = abs(UV.x * 2.0 - 1.0);
	float width = mix(COLOR.r, COLOR.g, step(0.5, UV.x));
	float wet = smoothstep(0.0, 0.25, width - side);
	float swell = flow_field(vec2(UV.x * 2.8, UV2.x * 1.18 - TIME * 1.18)).x;
	VERTEX.y += (swell - 0.5) * 0.046 * wet;
}
void fragment() {
	float lateral = UV.x * 2.0 - 1.0;
	float bank_width = mix(COLOR.r, COLOR.g, step(0.5, UV.x));
	float side = abs(lateral);
	float wet_distance = bank_width - side;
	float bank_mix = smoothstep(0.34, 0.96, side / max(bank_width, 0.20));
	// Blend separate center and bank fields instead of shearing one phase
	// across the entire ribbon. The banks stay slower however long you play.
	highp float phase = UV2.x - TIME;
	highp float bank_phase = UV2.x - TIME * 0.37;
	float eddy = sin(UV.y * 0.57 + sign(lateral) * 1.8 - TIME * 0.62) * bank_mix;
	vec3 broad = flow_field(vec2(UV.x * 4.5 + sin(UV.y * 0.19) * 0.42, phase * 0.94));
	vec3 fine = flow_field(vec2(UV.x * 16.0 + broad.x * 0.73, phase * 1.08));
	vec3 bank = flow_field(vec2(lateral * 3.8 + eddy * 0.25, bank_phase * 0.96));
	float calm = smoothstep(0.12, 0.75, bank_mix);
	float shallow = 1.0 - smoothstep(0.02, 0.46, wet_distance);
	float ragged = sin(UV.y * 0.89 + sign(lateral) * 2.6) * 0.020;
	float edge = smoothstep(-0.018, 0.161 + ragged, wet_distance); // soften contact under stone/snow
	float detail = 1.0 - smoothstep(0.22, 0.90, max(fwidth(UV.x * 16.0), fwidth(phase * 1.08)));

	// Thin separated tongues crest on steeper water. Only a few catch at
	// the contact ledge; no continuous edge outline or expanding target rings.
	float crest = smoothstep(0.59, 0.86, fine.x + (broad.x - 0.5) * 0.26);
	float rapid = smoothstep(0.34, 0.88, UV2.y);
	float seam = smoothstep(0.012, 0.073, wet_distance) * (1.0 - smoothstep(0.100, 0.24, wet_distance));
	float bank_foam = seam * smoothstep(0.54, 0.77, bank.x + eddy * 0.09) * 0.50;
	float foam = max(bank_foam, crest * detail * (0.22 + rapid * 0.49) * (1.0 - calm * 0.94)) * edge;

	vec2 moving_slope = broad.yz * vec2(0.115, 0.110) + fine.yz * vec2(0.071, 0.070) * detail;
	vec2 slope = mix(moving_slope, bank.yz * vec2(0.099, 0.087), calm);
	float chop = mix(0.83 + rapid * 0.39, 0.44, calm);
	vec3 ripple_normal = normalize(vec3(-slope.x * chop, slope.y * chop, 1.0));
	NORMAL_MAP = ripple_normal * 0.5 + 0.5;
	vec3 wave_view = normalize(TANGENT * ripple_normal.x + BINORMAL * ripple_normal.y + NORMAL * ripple_normal.z);
	float grazing = pow(1.0 - clamp(dot(wave_view, VIEW), 0.0, 1.0), 4.0);

	vec3 deep = vec3(0.030, 0.201, 0.266);
	vec3 shallow_color = vec3(0.14, 0.37, 0.38);
	vec3 color = mix(deep, shallow_color, clamp(shallow * 0.70 + mix(broad.x, bank.x, calm) * 0.19, 0.0, 1.0));
	color = mix(color, vec3(0.40, 0.61, 0.74), grazing * 0.44);
	ALBEDO = mix(color, vec3(0.77, 0.89, 0.92), foam);
	EMISSION = vec3(0.57, 0.73, 0.82) * foam * 0.065;
	ROUGHNESS = mix(0.105 + fine.x * 0.065 + shallow * 0.048, 0.58, foam);
	SPECULAR = mix(0.53, 0.30, foam);
	float body_alpha = mix(0.90, 0.53, shallow * (1.0 - grazing * 0.54));
	ALPHA = mix(body_alpha, 0.97, foam) * edge;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m
