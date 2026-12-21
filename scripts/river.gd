extends Node3D
class_name River
## The glacier river: it comes down out of the hills beside Medusa's shrine, winds south past Alf's patch
## between the town and the eastern hills, and falls away off the lookout towards the valley. It cuts a real
## channel in the land (Terrain asks it, see carve()); icy water flows down it, with floes and foam; two
## arched stone bridges cross it, and snowy rocks crowd its banks.

const POINTS := [Vector2(45, -6), Vector2(40, 8), Vector2(35.5, 20), Vector2(34, 32), Vector2(33, 44),
	Vector2(30.5, 56), Vector2(25, 68), Vector2(16, 80), Vector2(6, 94), Vector2(-4, 108)]
const CULVERT := preload("res://scripts/stream_culvert.gd")
const MELTWATER_LENGTH := 3.3
const WIDTH := 3.2                  # half the water's width
const DEPTH := 1.3                  # the bed, below the water
const BRIDGES := [2.55, 4.45]       # where along it (point index + fraction) the bridges cross

static var _levels := PackedFloat32Array()   # the water's height at each point (running downhill)
var water: MeshInstance3D
var bridges: Array = []
var _terrain: Terrain
var _hoof_spray: Array[CPUParticles3D] = []
var _hoof_ready := PackedInt64Array()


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


# A display scale, not a claim of measured discharge in the stylized game channel.
const DISPLAY_SPEED_SCALE := 0.55
const CHANNEL_N := 0.037
const BANK_N := 0.052
var _spray_speed := PackedFloat32Array()
var rapids := 0                     # (tests) stretches of white water
var wheel: Node3D


func build(terrain: Terrain) -> River:
	name = "River"
	_terrain = terrain
	add_to_group("glacier_river")
	water = MeshInstance3D.new()
	water.mesh = _water_mesh(terrain)
	water.material_override = _water_material()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	_anchor_ends(terrain)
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
	wheel = preload("res://scripts/river_mill_wheel.gd").new().build(
		Vector3(wc.x, wy - 0.9, wc.y), wd, _spray_speed[wi])
	add_child(wheel)
	if wheel:
		(water.material_override as ShaderMaterial).set_shader_parameter("wheel_m", _course_m(wi, wt))
	# White water where it drops fast, and the river's babble along its length.
	var rapid_emitters := {}
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var drop: float = _levels[i] - _levels[i + 1]
		if drop / maxf(1.0, a.distance_to(b)) > 0.06:
			var m := a.lerp(b, 0.5); var d := (b - a).normalized()
			rapid_emitters[i] = WaterFx.current_spray(self, Vector3(m.x, lerpf(_levels[i], _levels[i + 1], 0.5) + 0.04, m.y),
				WIDTH * 1.1, Vector3(d.x, 0, d.y), _spray_speed[i])
			rapids += 1
		if i % 2 == 0:
			var spot := Node3D.new(); spot.position = Vector3(a.x, _levels[i], a.y); add_child(spot)
			var sfx = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Sfx")
			if sfx:
				sfx.loop_at("stream_loop", spot, -16.0)
	var rng := RandomNumberGenerator.new(); rng.seed = 77                   # snowy rocks along the banks
	var rocks := ["rocks_a", "rocks_b", "rocks_c", "rocks_d", "boulders"]
	var contacts: Array[Vector2] = []
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var dir := (b - a).normalized(); var across := Vector2(-dir.y, dir.x)
		for k in 2:
			var t := rng.randf_range(0.15, 0.85)
			if absf(i + t - BRIDGES[0]) < 0.4 or absf(i + t - BRIDGES[1]) < 0.4:
				continue
			var side := 1.0 if (i + k) % 2 == 0 else -1.0
			var p := a.lerp(b, t) + across * side * (WIDTH * 1.35 + rng.randf_range(0.0, 1.0))
			var rock := Kit.place(self, rocks[rng.randi() % rocks.size()], Vector3(p.x, terrain.ground_y(p.x, p.y) - 0.3, p.y),
				rng.randf() * TAU, rng.randf_range(2.2, 4.0), "box")
			if rock and contacts.size() < 2 and (_levels[i] - _levels[i + 1]) / a.distance_to(b) > 0.06:
				var center := a.lerp(b, t)
				var water_y := lerpf(_levels[i], _levels[i + 1], t)
				var width := WIDTH * 1.2
				var wet := _half_section(terrain, center, across * side, water_y, width,
					water_y - terrain.ground_y(center.x, center.y)).x * width
				var edge := center + across * side * maxf(wet - 0.18, 0.0)
				var bounds: AABB = rock.transform * Kit._bounds(rock)
				if bounds.grow(0.14).has_point(Vector3(edge.x, water_y, edge.y)):
					contacts.append(Vector2(_course_m(i, t), -side * maxf(wet - 0.18, 0.0) / width))
					# Move this existing rapid emitter to the real splash point; don't add
					# a second batch of particles or run spray along the entire bank.
					if rapid_emitters.has(i):
						var spray: CPUParticles3D = rapid_emitters[i]
						var hit := edge - across * side * 0.17 + dir * 0.16
						spray.position = Vector3(hit.x, water_y + 0.044, hit.y)
						spray.emission_box_extents = Vector3(0.28, 0.015, 0.23)
						rapid_emitters.erase(i)
	var sheltered := Vector4(-10.0, 0.0, -10.0, 0.0)
	if not contacts.is_empty():
		sheltered.x = contacts[0].x; sheltered.y = contacts[0].y
	if contacts.size() > 1:
		sheltered.z = contacts[1].x; sheltered.w = contacts[1].y
	(water.material_override as ShaderMaterial).set_shader_parameter("rock_wakes", sheltered)
	return self


## The first sheet narrows under snow-packed rock. At the lower world rim,
## stonework swallows the last visible row instead of drawing a square cutoff.
func _anchor_ends(terrain: Terrain) -> void:
	var a: Vector2 = POINTS[0]
	var upstream := (a - Vector2(POINTS[1])).normalized()
	var at := a + upstream * (MELTWATER_LENGTH - 0.4)
	var y := _levels[0] + 0.083
	var side := Vector2(-upstream.y, upstream.x)
	var source := Node3D.new()
	source.name = "GlacierMeltwaterSource"
	add_child(source)
	for entry in [[side * 1.45, 3.0], [-side * 1.65, 3.3], [upstream * 1.28, 3.6]]:
		var rock: Vector2 = at + Vector2(entry[0])
		Kit.place(source,"boulders",Vector3(rock.x,terrain.ground_y(rock.x, rock.y)-0.34,rock.y),
			0.88 + rock.x * 0.14, entry[1])
	WaterFx.current_spray(source, Vector3(at.x, y, at.y), 0.95,
		Vector3(-upstream.x,0,-upstream.y), 1.25)
	var last: Vector2 = POINTS[-1]
	var downstream := (last - Vector2(POINTS[-2])).normalized()
	var lip := last - downstream * 0.54
	CULVERT.place(self, Vector3(lip.x,_levels[-1],lip.y), Vector3(-downstream.x,0,-downstream.y),
		3.74, "LowerValleyDrain")


static func _course_m(reach: int, t: float) -> float:
	var metres := Vector2(POINTS[reach]).distance_to(POINTS[reach + 1]) * t
	for i in reach:
		metres += Vector2(POINTS[i]).distance_to(POINTS[i + 1])
	return metres


## Called at the actor's discrete step cadence. Only shallow river water on terrain,
## not a bridge deck or a dry bank. A busy pool drops extra effects rather than allocating.
func hoof_contact(at: Vector3, face: Vector3) -> bool:
	if _terrain == null or at.z < POINTS[0].y - WIDTH or at.z > POINTS[-1].y + WIDTH or at.x < -9.0 or at.x > 50.0:
		return false
	var n := nearest(at.x, at.z)
	if n[0] > WIDTH * 1.2 - 0.10:
		return false
	var bed := _terrain.ground_y(at.x, at.z)
	var surface: float = n[1]
	var depth := surface - bed
	if depth < 0.025 or depth > 0.52 or absf(at.y - bed) > 0.40:
		return false
	# The actor's broad hull can plant the visual hoof slightly above a sloping
	# shelf. Verify the landing is the terrain body, never a deck or a loose prop.
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.055, Vector3(at.x, bed - 0.45, at.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or not _terrain.is_ancestor_of(hit.collider):
		return false
	var now := Time.get_ticks_msec()
	var slot := -1
	for i in _hoof_ready.size():
		if now >= _hoof_ready[i]:
			slot = i
			break
	if slot == -1:
		if _hoof_spray.size() == 3:
			return true
		slot = _hoof_spray.size()
		var spray := WaterFx.hoof_spray()
		add_child(spray)
		_hoof_spray.append(spray)
		_hoof_ready.append(0)
	_hoof_ready[slot] = now + 450
	var jet := _hoof_spray[slot]
	jet.position = Vector3(at.x, surface + 0.028, at.z)
	jet.rotation.y = atan2(face.x, face.z)
	jet.restart()
	jet.emitting = true
	return true


# USDA NRCS NEH 654 ch. 6 (channel hydraulics), USGS WSP 2339 (natural channel roughness).
# Fit local water-surface grade as a friction-slope proxy and cross-section R = area / wetted
# perimeter. Manning is a reach-mean steady-flow approximation, not a dynamic fluid solver.
static func _manning(radius: float, grade: float, roughness: float) -> float:
	return DISPLAY_SPEED_SCALE * pow(maxf(radius, 0.0), 2.0 / 3.0) * sqrt(maxf(grade, 0.0)) / roughness


# Integrate one half-section using the same eight ground probes as the previous shore mask.
# Return wetted display width, water area, wetted bed length and the outer shelf's mean depth.
func _half_section(terrain: Terrain, at: Vector2, across: Vector2, y: float, width: float, center: float) -> Vector4:
	var previous := maxf(center, 0.0)
	var previous_d := 0.0
	var wet := width
	var area := 0.0
	var perimeter := 0.0
	var positions := PackedFloat32Array([0.0])
	var depths := PackedFloat32Array([previous])
	for j in range(1, 9):
		var d := width * float(j) / 8.0
		var q := at + across * d
		var depth := y - terrain.ground_y(q.x, q.y)
		if depth < 0.0:
			var lo := previous_d
			var hi := d
			for _k in 4:
				var mid := (lo + hi) * 0.5
				var r := at + across * mid
				if terrain.ground_y(r.x, r.y) > y:
					hi = mid
				else:
					lo = mid
			wet = (lo + hi) * 0.5
			d = wet
			depth = 0.0
		var dx := d - previous_d
		area += 0.5 * (depth + previous) * dx
		perimeter += Vector2(dx, depth - previous).length()
		positions.append(d)
		depths.append(depth)
		if depth <= 0.0:
			break
		previous = depth
		previous_d = d
	# Clipped trapezoids on the outer third: the slower shader phase hugs these shelves.
	var shelf := wet * 0.66
	var outer_area := 0.0
	for i in positions.size() - 1:
		var a := positions[i]
		var b := positions[i + 1]
		if b <= shelf:
			continue
		var low := maxf(a, shelf)
		var h := lerpf(depths[i], depths[i + 1], (low - a) / maxf(b - a, 0.0001))
		outer_area += 0.5 * (h + depths[i + 1]) * (b - low)
	return Vector4(clampf(wet / width, 0.18, 1.0), area, perimeter, outer_area / maxf(wet - shelf, 0.001))


static func _display_rates(radius: float, shelf_depth: float, grade: float) -> Vector2:
	# A soft speed shoulder keeps exaggerated terrain readable without clamping different rapids to one speed. The 0.35 floor is
	# a display guard in a river fed from uphill, not Manning's solution on a flat reach.
	var raw := _manning(radius, grade, CHANNEL_N)
	var excess := maxf(raw - 2.2, 0.0)
	var core := clampf(raw, 0.35, 2.2) + 2.4 * excess / (excess + 1.8)
	var bank_ratio := pow(maxf(shelf_depth / maxf(radius, 0.001), 0.0), 2.0 / 3.0) * CHANNEL_N / BANK_N
	var shelf := core * clampf(bank_ratio, 0.20, 0.70)
	return Vector2(core, shelf)


## The water's surface: a ribbon down the channel, a little wider than the water so its edges tuck into
## the banks. UV: x across (0..1), y along (metres), for the flow.
func _water_mesh(terrain: Terrain) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []                                                   # resampled every metre or so
	var spray_rows := PackedInt32Array()
	var head: Vector2 = POINTS[0]
	var up := (head - Vector2(POINTS[1])).normalized()
	for j in range(5, 0, -1):
		var t := float(j) / 5.0
		pts.append([head + up * (MELTWATER_LENGTH * t), _levels[0] + 0.088 * t])
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]; var b: Vector2 = POINTS[i + 1]
		var n := int(ceil(a.distance_to(b) / 1.2))
		spray_rows.append(pts.size() + n / 2)
		for k in n:
			var t := float(k) / n
			pts.append([a.lerp(b, t), lerpf(_levels[i], _levels[i + 1], t)])
	pts.append([POINTS[-1], _levels[-1]])
	var samples: Array = []
	var w := WIDTH * 1.2
	for k in pts.size():
		var c: Vector2 = pts[k][0]
		var y: float = pts[k][1]
		var nxt: Vector2 = pts[mini(k + 1, pts.size() - 1)][0]; var prv: Vector2 = pts[maxi(k - 1, 0)][0]
		var dir := (nxt - prv).normalized(); var across := Vector2(-dir.y, dir.x)
		# Measure grade over several rows to suppress sharp velocity jumps at polyline joints.
		var u: Array = pts[maxi(0, k - 3)]; var d: Array = pts[mini(pts.size() - 1, k + 3)]
		var grade := maxf((float(u[1]) - float(d[1])) / maxf(Vector2(u[0]).distance_to(d[0]), 0.1), 0.0)
		var bend := 0.0
		if k > 0 and k < pts.size() - 1:
			bend = clampf((c - Vector2(u[0])).normalized().cross((Vector2(d[0]) - c).normalized()) * 3.0, -1.0, 1.0)
		var center_depth := maxf(y - terrain.ground_y(c.x, c.y), 0.0)
		var l := _half_section(terrain, c, across, y, w, center_depth)
		var r := _half_section(terrain, c, -across, y, w, center_depth)
		var radius := (l.y + r.y) / maxf(l.z + r.z, 0.001)
		var shelf := (l.w * l.x + r.w * r.x) / maxf(l.x + r.x, 0.001)
		samples.append([_display_rates(radius, shelf, grade), across, l.x, r.x, grade, bend])
	var along := -MELTWATER_LENGTH
	var travel := Vector2.ZERO
	var before := Vector2.ZERO
	var rows: Array = []
	var rates := PackedFloat32Array()
	for k in pts.size():
		var c: Vector2 = pts[k][0]
		var sample_: Array = samples[k]
		var across: Vector2 = sample_[1]
		var rate: Vector2 = sample_[0]
		# Gentle filter suppresses one-probe notches without flattening separate reaches.
		rate = rate * 0.5 + Vector2(samples[maxi(k - 1, 0)][0]) * 0.25 + Vector2(samples[mini(k + 1, samples.size() - 1)][0]) * 0.25
		rates.append(rate.x)
		if k > 0:
			var length := c.distance_to(pts[k - 1][0])
			along += length
			travel += length * (Vector2.ONE / rate + Vector2.ONE / before) * 0.5
		before = rate
		var rapid := smoothstep(0.04, 0.23, float(sample_[4])) * smoothstep(0.9, 3.5, rate.x)
		var shore := Color(sample_[2], sample_[3], rapid, 0.5 + float(sample_[5]) * 0.5)
		var y: float = pts[k][1]
		var span := w * lerpf(0.27, 1.0, smoothstep(-MELTWATER_LENGTH, 0.0, along))
		rows.append([Vector3(c.x + across.x * span, y, c.y + across.y * span), Vector3(c.x - across.x * span, y, c.y - across.y * span),
			along, travel, shore])
	_spray_speed.resize(spray_rows.size())
	for i in spray_rows.size():
		_spray_speed[i] = rates[spray_rows[i]]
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
// OPTICS_UNIFORM
uniform float wheel_m = -10.0;
uniform vec4 rock_wakes = vec4(-10.0, 0.0, -10.0, 0.0);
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
	highp float bank_phase = UV2.y - TIME;
	float inside_bend = max(0.0, -sign(lateral) * (COLOR.a * 2.0 - 1.0));
	// A slow, localized recirculation cue on the inner shelf; the reach keeps moving downstream.
	float eddy = sin(UV.y * 0.57 + sign(lateral) * 1.8 - TIME * 0.49) * bank_mix * (0.21 + inside_bend * 0.79);
	vec3 broad = flow_field(vec2(UV.x * 4.5 + sin(UV.y * 0.19) * 0.42, phase * 0.94));
	vec3 fine = flow_field(vec2(UV.x * 16.0 + broad.x * 0.73, phase * 1.08));
	vec3 bank = flow_field(vec2(lateral * 3.8 + eddy * 0.25, bank_phase * 0.43));
	float calm = smoothstep(0.12, 0.75, bank_mix);
	// Bank proximity is already baked from the wetted cross-section. Use it as an
	// optical-depth proxy rather than copying the screen or sampling a depth texture.
	float depth = max(wet_distance, 0.0);
	float shelf = 1.0 - smoothstep(0.035, 0.26, depth);
	float lip_waver = (bank.x - 0.5) * 0.037;
	float edge = smoothstep(-0.018, 0.133 + lip_waver, wet_distance);
	float detail = 1.0 - smoothstep(0.22, 0.90, max(fwidth(UV.x * 16.0), fwidth(phase * 1.08)));
	float rapid = COLOR.b;

	// Foam breaks into short, translucent flecks. The color of the shallows should
	// still read between them, not turn into a continuous white shoreline stripe.
	float crest = smoothstep(0.67, 0.89, fine.x + (broad.x - 0.5) * 0.31);
	float seam = smoothstep(0.014, 0.060, depth) * (1.0 - smoothstep(0.087, 0.19, depth));
	float bank_foam = seam * smoothstep(0.58, 0.84, bank.x + eddy * 0.11) * 0.27;
	float foam = max(bank_foam, crest * detail * (0.10 + rapid * 0.46) * (1.0 - calm * 0.91)) * edge;

	// Keep wide albedo patches quiet and let moving roughness/normal highlights carry
	// the breakup instead. Existing broad/fine/bank samples serve both outputs.
	vec2 moving_slope = broad.yz * vec2(0.078, 0.091) + fine.yz * vec2(0.088, 0.105) * detail;
	vec2 slope = mix(moving_slope, bank.yz * vec2(0.071, 0.084), calm);
	// Low, broken arcs where the wheel paddles disturb the bank. No new mesh,
	// overlay, or emitter. Fade the upstream half instead of drawing a target ring.
	float wake = 0.0;
	vec2 contact_anchor = vec2(wheel_m, -0.69);
	if (abs(UV.y - rock_wakes.x) < abs(UV.y - contact_anchor.x)) {
		contact_anchor = rock_wakes.xy;
	}
	if (abs(UV.y - rock_wakes.z) < abs(UV.y - contact_anchor.x)) {
		contact_anchor = rock_wakes.zw;
	}
	vec2 contact = vec2((lateral - contact_anchor.y) * 3.84, (UV.y - contact_anchor.x) * 0.78);
	if (abs(contact.x) < 1.35 && abs(contact.y) < 1.8) {
		float radius = length(contact);
		float ring = sin(radius * 13.0 - TIME * 5.7 + bank.x * 0.85);
		wake = ring * smoothstep(0.11, 0.27, radius) * (1.0 - smoothstep(0.64, 1.34, radius))
			* smoothstep(-0.28, 0.40, contact.y) * edge * detail;
		slope += contact / max(radius, 0.11) * wake * 0.098;
	}
	float chop = mix(0.88 + rapid * 0.42, 0.52, calm);
	vec3 ripple_normal = normalize(vec3(-slope.x * chop, slope.y * chop, 1.0));
	NORMAL_MAP = ripple_normal * 0.5 + 0.5;
	vec3 wave_view = normalize(TANGENT * ripple_normal.x + BINORMAL * ripple_normal.y + NORMAL * ripple_normal.z);
	float grazing = 1.0 - clamp(dot(wave_view, VIEW), 0.0, 1.0);
	float grazing2 = grazing * grazing;
	float reflection = 0.020 + 0.98 * grazing2 * grazing2 * grazing;
	float sheen = smoothstep(0.53, 0.82, mix(fine.x, bank.x, calm) + (broad.x - 0.5) * 0.24);
	float glint = clamp(sheen * detail * mix(0.75, 1.0, calm) + max(wake, 0.0) * 0.22, 0.0, 1.0) * (1.0 - foam);

	vec3 core = vec3(0.025, 0.172, 0.244);
	vec3 glacier_shelf = vec3(0.115, 0.455, 0.451);
	vec3 color = mix(core, glacier_shelf, shelf * 0.81);
	color *= 0.95 + 0.10 * mix(broad.x, bank.x, calm);
	// Cool sky tint at grazing angles; the bank stays visibly green-blue.
	float surface_sheen = reflection * mix(0.37, 0.67, glint) * (1.0 - foam);
	color = mix(color, vec3(0.36, 0.59, 0.73), surface_sheen);
	float bedlight = pow(max(0.0, sin(lateral*31.0 + broad.x*5.9 + phase*.76)
		* cos(bank_phase*4.3 + bank.x*5.3)), 4.0);
	color += vec3(0.048,0.092,0.071) * bedlight * shelf * edge * detail * (1.0-foam);
	ALBEDO = mix(color, vec3(0.78, 0.92, 0.95), foam);
	EMISSION = vec3(0.53, 0.72, 0.80) * foam * 0.045;
	ROUGHNESS = mix(mix(0.167, 0.084, glint) + rapid * 0.040, 0.61, foam);
	SPECULAR = mix(0.49, 0.23, foam);
	float body_alpha = mix(0.88, 0.38, shelf) + reflection * mix(0.07, 0.28, shelf);
	ALPHA = mix(body_alpha, 0.94, foam) * edge;
	// OPTICS_LAYER
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	preload("res://scripts/surface_optics.gd").track_river(m, int(SaveGame.get_setting("fluid_refraction")) == 1)
	return m
