extends Node3D
class_name SkyClouds
## Clouds, anime style:
##  - puffy cartoon clouds: clusters of balls with flat-ish bottoms, two-tone shaded (bright white where
##    the sun hits, a soft lavender underneath), drifting between the peaks at different heights;
##  - wispy streaks: long thin cirrus way up high, moving faster.
## Both drift with the wind and wrap round the valley, and the weather changes them: clear skies are
## few and white, snow brings more and greyer, a blizzard drags them low and dark.

const PUFFY := 14
const WISPS := 18
const RING := 520.0                  # they wrap round within this far of the town

var puffs: MultiMeshInstance3D       # every ball of every cartoon cloud
var wisps: MultiMeshInstance3D
var clouds: Array = []               # {pos, balls: [[offset, scale]], h}
var streaks: Array = []              # {pos, size, turn}
var cover := 1.0                     # how much of the sky's clouded (weather)
var gloom := 0.0                     # 0 white .. 1 storm grey
var low := 0.0                       # how far the cloud's come down (blizzard)
var t := 0.0
var drift := Vector3.ZERO            # how far they've drifted all told (tests)
var rng := RandomNumberGenerator.new()


func build() -> SkyClouds:
	name = "SkyClouds"
	rng.seed = 5
	var count := 0
	for i in PUFFY:
		var a := TAU * i / PUFFY + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(200.0, 460.0)
		var c := {"pos": Vector3(cos(a) * r, rng.randf_range(80.0, 175.0), sin(a) * r + 40.0), "balls": [], "h": 0.0}
		var w := rng.randf_range(55.0, 110.0)                                   # how wide this one is
		var n := rng.randi_range(9, 15)
		for k in n:
			var x := rng.randf_range(-0.5, 0.5) * w
			var hump := 1.0 - absf(x) / (w * 0.5)                              # tallest in the middle
			var s := rng.randf_range(0.24, 0.38) * w * (0.55 + 0.45 * hump)          # (overlapping, so they melt together)
			var off := Vector3(x, s * 0.35 + rng.randf_range(0.0, 0.25) * w * hump, rng.randf_range(-0.18, 0.18) * w)
			c.balls.append([off, s])
		count += n
		clouds.append(c)
	puffs = _multi(_ball_mesh(), count, _puff_material())
	add_child(puffs)
	for i in WISPS:
		var a := rng.randf() * TAU
		var r := rng.randf_range(80.0, 480.0)
		streaks.append({"pos": Vector3(cos(a) * r, rng.randf_range(170.0, 240.0), sin(a) * r),
			"size": Vector2(rng.randf_range(90.0, 220.0), rng.randf_range(10.0, 26.0)), "turn": rng.randf_range(-0.3, 0.3)})
	wisps = _multi(_wisp_mesh(), WISPS, _wisp_material())
	add_child(wisps)
	_place()
	return self


func _multi(mesh: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-700, -50, -700), Vector3(1400, 400, 1400))
	return mi


func _process(dt: float) -> void:
	t += dt
	var w = get_node_or_null("/root/Wind")
	var flow := Vector3(1.5, 0, 0.6)
	if w != null:
		var v: Vector3 = w.current
		flow = Vector3(v.x, 0, v.z) * 0.6 + Vector3(0.6, 0, 0.2)
	drift += flow * dt
	for c in clouds:
		c.pos += flow * dt
		c.pos = _wrap(c.pos)
	for s in streaks:
		s.pos += flow * dt * 2.2                                               # (the wind's stronger up there)
		s.pos = _wrap(s.pos)
	_weather(dt)
	_place()


func _wrap(p: Vector3) -> Vector3:
	var flat := Vector2(p.x, p.z - 40.0)
	if flat.length() > RING:
		flat = -flat.normalized() * (RING - 5.0)                              # off one side, back in the other
		return Vector3(flat.x, p.y, flat.y + 40.0)
	return p


## The weather sets how much cloud there is and how stormy it looks (eased in, never snapped).
func _weather(dt: float) -> void:
	var target := [1.0, 0.2, 0.0]                                              # cover, gloom, low
	var wx = null
	var n := get_parent()
	while n != null and wx == null:
		if "weather" in n and n.weather != null:
			wx = n.weather
		n = n.get_parent()
	if wx:
		match wx.kind:
			"clear": target = [0.45, 0.0, 0.0]
			"snow": target = [1.0, 0.25 + (0.15 if wx.flurry > 0.0 else 0.0), 0.0]
			"blizzard": target = [1.0, 0.75, 1.0]
			"diamond": target = [0.6, 0.05, 0.0]
	var k := minf(1.0, dt * 0.25)
	cover = lerpf(cover, target[0], k)
	gloom = lerpf(gloom, target[1], k)
	low = lerpf(low, target[2], k)
	(puffs.material_override as ShaderMaterial).set_shader_parameter("gloom", gloom)
	(wisps.material_override as ShaderMaterial).set_shader_parameter("gloom", gloom)


func _place() -> void:
	var i := 0
	for ci in clouds.size():
		var c: Dictionary = clouds[ci]
		var shown := float(ci) / clouds.size() < cover                     # fewer clouds in fine weather
		var base: Vector3 = c.pos - Vector3(0, low * (c.pos.y - 35.0) * 0.6, 0)
		for b in c.balls:
			var off: Vector3 = b[0]
			var s: float = b[1] if shown else 0.0
			var bob := sin(t * 0.3 + ci + off.x) * 0.4
			# squashed: flat underneath, round on top
			var xf := Transform3D(Basis().scaled(Vector3(s, s * 0.78, s)), base + off + Vector3(0, bob, 0))
			puffs.multimesh.set_instance_transform(i, xf)
			i += 1
	for si in streaks.size():
		var st: Dictionary = streaks[si]
		var sz: Vector2 = st.size
		var on := float(si) / streaks.size() < 0.4 + cover * 0.6
		var b := Basis(Vector3.UP, st.turn).scaled(Vector3(sz.x, 1.0, sz.y) * (1.0 if on else 0.0))
		wisps.multimesh.set_instance_transform(si, Transform3D(b, st.pos))


# ------------------------------------------------------------------ meshes and shading

static func _ball_mesh() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.5; s.height = 1.0
	s.radial_segments = 14; s.rings = 7
	return s


## A long horizontal strip (1 x 1 m, scaled out), seen from below.
static func _wisp_mesh() -> Mesh:
	var q := PlaneMesh.new()
	q.size = Vector2(1, 1)
	q.flip_faces = true                                                         # (it faces down, at us)
	return q


static func _puff_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back, depth_draw_never, blend_mix;
uniform vec3 lit : source_color = vec3(1.0, 0.94, 0.84);
uniform vec3 shade : source_color = vec3(0.64, 0.66, 0.88);
uniform vec3 storm : source_color = vec3(0.45, 0.47, 0.56);
uniform float gloom = 0.32;
uniform float opacity = 0.72;
varying vec3 wn;
varying vec3 wp;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// two tones: up-facing sides catch the sun; the undersides are a soft lavender (greyer when it's stormy)
	float up = smoothstep(-0.15, 0.25, wn.y);
	vec3 top = mix(lit, storm * 1.35, gloom * 0.8);
	vec3 bottom = mix(shade, storm, gloom);
	ALBEDO = mix(bottom, top, up);
	EMISSION = ALBEDO * 0.25;
	ROUGHNESS = 1.0;
	// feathered: each puff fades out toward its rim (where it's edge-on to us), the rim frayed by noise,
	// so the balls melt into one soft cloud and the sky shows through
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fray = vnoise(wp * 0.12 + vec3(TIME * 0.05, 0.0, 0.0)) * 0.5 + vnoise(wp * 0.35) * 0.25;
	ALPHA = smoothstep(0.2, 0.95, facing - fray * 0.6 + 0.15) * opacity;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _wisp_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float gloom = 0.2;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	// streaky: noise stretched along the strip, fading to nothing at the ends and edges
	vec2 uv = UV;
	float across = 1.0 - abs(uv.y - 0.5) * 2.0;
	float along = smoothstep(0.0, 0.25, uv.x) * smoothstep(1.0, 0.7, uv.x);
	float n = vnoise(vec2(uv.x * 6.0, uv.y * 40.0)) * 0.6 + vnoise(vec2(uv.x * 14.0, uv.y * 90.0)) * 0.4;
	float a = smoothstep(0.35, 0.9, n) * across * across * along;
	ALBEDO = mix(vec3(1.0), vec3(0.6, 0.62, 0.7), gloom);
	ALPHA = a * 0.55;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m
