extends Node3D
class_name Mountains
## The mountains all round: one landscape of ranges worn down by water and frost (SKYLINE), shaded by height and
## steepness: snow where it can lie, dark rock on the steep faces, a band of dark pines lower down, and everything
## fading into the sky's haze with distance. mountain_mesh() makes a single peak or ridge, for a gap somewhere.

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 rock : source_color = vec3(0.24, 0.25, 0.3);
uniform vec3 rock2 : source_color = vec3(0.45, 0.43, 0.44);
uniform vec3 snow : source_color = vec3(0.93, 0.95, 1.0);
uniform vec3 pine : source_color = vec3(0.10, 0.17, 0.15);
uniform vec3 haze : source_color = vec3(0.70, 0.74, 0.86);
uniform float snowline = 85.0;
uniform float base_y = -22.0;
uniform float haze_far = 900.0;
uniform sampler2D rock_scan : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_relief : filter_linear_mipmap, repeat_enable;
uniform float mountain_detail : hint_range(0.0, 1.0) = 1.0;
uniform float mountain_normal_gain : hint_range(0.0, 1.0) = 1.0;
varying highp vec3 wpos;
varying vec3 wnorm;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 nrm = normalize(wnorm);
	float up = nrm.y;
	float h = wpos.y - base_y;
	float n = vn(wpos.xz * 0.05) * 0.6 + vn(wpos.xz * 0.21) * 0.4;
	vec3 c = mix(rock, rock2, vn(wpos.xz * 0.02 + vec2(wpos.y * 0.03)) );        // strata in the rock
	float forest = smoothstep(0.55, 0.72, up) * (1.0 - smoothstep(snowline * 0.5, snowline * 0.8, h + n * 14.0));
	c = mix(c, pine * (0.85 + n * 0.3), forest);                                 // pines on the gentler lower slopes
	// Wind keeps the spines exposed. A cooler, broken lee side takes the snow.
	float strata = vn(vec2(wpos.x - wpos.z, wpos.y * 2.7 + wpos.x * .33) * .105);
	float lee = dot(nrm.xz, vec2(.74,.67));
	c *= .77 + .27 * strata + .17 * n;
	float lie = smoothstep(0.51, 0.79, up + (n-.5)*.44 + lee*.15);                            // snow lies where it's not too steep...
	float high = smoothstep(snowline - 35.0, snowline + 4.0, h + n * 24.0);       // ...and above a ragged snowline
	float cap = smoothstep(snowline + 12.0, snowline + 52.0, h) * smoothstep(0.33, 0.57, up + .22*(strata-.5));   // the very tops: mostly snow
	float snow_cover = clamp(lie * high + cap, 0.0, 1.0);
	float d = length(wpos - CAMERA_POSITION_WORLD);
	float footprint = max(length(dFdx(wpos)), length(dFdy(wpos)));
	float rock_weight = mountain_detail * (1.0-snow_cover) * (1.0-forest)
		* smoothstep(.12,.63,1.0-up) * (1.0-smoothstep(300.0,500.0,d));
	// The procedural skyline meshes use the same basic scan as the
	// playable mountain, at a broader scale. Parallax is separate.
	highp vec2 ux = vec2(wpos.z,-wpos.y+.22*wpos.z)*.042 + vec2(n,strata)*.12;
	highp vec2 uz = vec2(wpos.x,-wpos.y-.22*wpos.x)*.042 + vec2(strata,n)*.12;
	vec2 xdx = dFdx(ux), xdy = dFdy(ux), zdx = dFdx(uz), zdy = dFdy(uz);
	float rock_rough = .95;
	if (rock_weight>.008) {
		float facing = smoothstep(.24,.76,abs(nrm.x)/(abs(nrm.x)+abs(nrm.z)+.001));
		vec3 scan = mix(textureGrad(rock_scan,uz,zdx,zdy).rgb,textureGrad(rock_scan,ux,xdx,xdy).rgb,facing);
		c = mix(c,scan*vec3(.88,.94,1.05)*(.78+n*.34),rock_weight*.84);
		float shape_detail = rock_weight * (1.0-smoothstep(.65,1.75,footprint))
			* (1.0-smoothstep(190.0,350.0,d)) * mountain_normal_gain;
		if (shape_detail>.012) {
			vec3 rx = textureGrad(rock_relief,ux,xdx,xdy).rgb;
			vec3 rz = textureGrad(rock_relief,uz,zdx,zdy).rgb;
			vec2 a = rx.rg*2.0-1.0;
			vec2 b = rz.rg*2.0-1.0;
			vec3 relief = mix(vec3(b.x+.22*b.y,b.y,0.),vec3(0.,a.y,a.x-.22*a.y),facing);
			relief -= nrm * dot(nrm,relief);
			NORMAL = normalize((VIEW_MATRIX * vec4(normalize(nrm + relief * shape_detail * .90),0.0)).xyz);
			rock_rough = mix(.95,clamp(mix(rz.b,rx.b,facing),.7,.97),shape_detail*.45);
		}
	}
	c = mix(c, snow, snow_cover);
	float a = smoothstep(150.0, haze_far, d);
	ALBEDO = mix(c, haze, a * 0.6);                                               // aerial perspective
	ROUGHNESS = rock_rough;
	SPECULAR = 0.2;
}
"""

const SKYLINE := "res://assets/land/far_ranges.res"

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new(); sh.code = SHADER
		_mat = ShaderMaterial.new(); _mat.shader = sh
		_mat.set_shader_parameter("rock_scan", preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
		_mat.set_shader_parameter("rock_relief", preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
	return _mat


static var _far: ShaderMaterial


## The skyline's own: with all its gullies and ledges on a map (tools/land/sculpt_far.py).
static func far_material() -> ShaderMaterial:
	if _far == null:
		_far = ShaderMaterial.new(); _far.shader = load("res://shaders/far_range.gdshader")
		_far.set_shader_parameter("carved", load("res://assets/textures/land/far_ranges.webp")); _far.set_shader_parameter("rock_scan", preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")); _far.set_shader_parameter("rock_relief", preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
	return _far


static var _cache := {}

## One mountain (or ridge): a [size] x [size] grid, [height] tall at the top. [ridge] 0 = a single peak,
## 1 = a long ridge running along x. Built once (an indexed grid, normals from the heights) and cached.
static func mountain_mesh(rng_seed: int, size: float, height: float, ridge := 0.0, res := 56) -> ArrayMesh:
	var key := "%d_%d_%d_%d_%d" % [rng_seed, int(size), int(height), int(ridge * 100), res]
	if _cache.has(key):
		return _cache[key]
	var noise := FastNoiseLite.new()
	noise.seed = rng_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 5
	noise.frequency = 1.6 / size
	var warp := FastNoiseLite.new(); warp.seed = rng_seed + 7; warp.frequency = 0.8 / size
	# Two satellite crags share the same footprint and indexed grid. Their
	# offsets vary by peak, breaking the regular line of conical summits.
	var strike := Vector2.from_angle(rng_seed * 2.39996)
	var spur := strike.rotated(2.49)
	var n := res + 1
	var verts := PackedVector3Array(); verts.resize(n * n)
	var step := size / res
	for j in n:
		for i in n:
			var x := (float(i) / res - 0.5) * size
			var z := (float(j) / res - 0.5) * size
			var wx := x + warp.get_noise_2d(x, z) * size * 0.12
			var wz := z + warp.get_noise_2d(z + 91.0, x) * size * 0.12
			var q := Vector2(wx * (1.0 - ridge * .75),wz) / (size * .5)
			var mask := maxf(0.,1.-q.length())
			mask = maxf(mask,.77-1.22*q.distance_to(strike*.35))
			mask = maxf(mask,.60-1.18*q.distance_to(spur*.43))
			# Pin the boundaries under the valley floor even on a long ridge.
			mask *= 1.-smoothstep(.39,.50,maxf(absf(x),absf(z))/size)
			var crag := noise.get_noise_2d(wx,wz)*.5+.5
			var ribs := absf(sin(atan2(q.y,q.x)*4.+rng_seed*.8+crag*2.2))
			mask *= 1.-.19*ribs*(1.-mask)
			verts[j*n+i] = Vector3(x,height * mask * (.49+.65*crag) - (1.-mask)*4.,z)
	var norms := PackedVector3Array(); norms.resize(n * n)
	for j in n:
		for i in n:
			var hl := verts[j * n + maxi(i - 1, 0)].y; var hr := verts[j * n + mini(i + 1, res)].y
			var hd := verts[maxi(j - 1, 0) * n + i].y; var hu := verts[mini(j + 1, res) * n + i].y
			norms[j * n + i] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
	var idx := PackedInt32Array(); idx.resize(res * res * 6)
	var k := 0
	for j in res:
		for i in res:
			var a := j * n + i
			# Clockwise when viewed from above, matching the upward gradient normals.
			idx[k] = a; idx[k + 1] = a + 1; idx[k + 2] = a + n + 1
			idx[k + 3] = a; idx[k + 4] = a + n + 1; idx[k + 5] = a + n
			k += 6
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_NORMAL] = norms; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache[key] = m
	return m


## Would a range [size] across at [at] stand in Jade Valley (or the honey bog)?
static func _over_valley(at: Vector3, size: float) -> bool:
	var f: Array = Valley.FLOOR; var wood: Rect2 = preload("res://scripts/world/stump_wood.gd").BOX
	if Rect2(wood.position - Vector2.ONE * size * 0.5, wood.size + Vector2.ONE * size).has_point(Vector2(at.x, at.z)): return true
	var dx := maxf(maxf(f[0] - at.x, at.x - f[2]), 0.0); var dz := maxf(maxf(f[1] - at.z, at.z - f[3]), 0.0)
	return Vector2(dx, dz).length() < size * 0.5 + Valley.BANK


## Rings of ranges round the level at [center], leaving the south (the valley city) open nearby.
func build(center: Vector3, base_y: float) -> Mountains:
	name = "Mountains"
	var mat := material()
	mat.set_shader_parameter("base_y", base_y)
	if ResourceLoader.exists(SKYLINE):                            # (worked out beforehand: tools/land/sculpt_far.py, run by tools/land/lower.sh)
		mat = far_material(); mat.set_shader_parameter("base_y", base_y)
		for block in load(SKYLINE).cells:
			var far := MeshInstance3D.new(); far.mesh = block[0]; far.material_override = mat; far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(far)
		return self
	var rng := RandomNumberGenerator.new(); rng.seed = 33
	var rings := [[230.0, 14, 70.0, 110.0, 160.0], [360.0, 18, 100.0, 170.0, 230.0], [520.0, 22, 140.0, 240.0, 320.0]]
	var k := 0
	for ring in rings:
		var dist: float = ring[0]; var count: int = ring[1]
		for i in count:
			var a := TAU * i / count + rng.randf_range(-0.12, 0.12)
			var r := dist + rng.randf_range(-30.0, 30.0)
			if cos(a) > 0.35 and dist < 400.0:
				continue                                          # (the valley city lies this way: keep it open)
			var h := rng.randf_range(ring[2], ring[3])
			var size: float = ring[4] * rng.randf_range(0.8, 1.2)
			var at := center + Vector3(sin(a) * r, 0, cos(a) * r)
			if absf(at.x) < 300.0 + size * 0.5 and at.z < -150.0 and at.z > -1150.0:
				continue                                          # (the high mountain stands there now)
			while _over_valley(at, size):                         # (Jade Valley and the bog: keep clear, push it back)
				r += 20.0
				at = center + Vector3(sin(a) * r, 0, cos(a) * r)
			var m := MeshInstance3D.new()
			m.mesh = mountain_mesh(1000 + k, size, h, rng.randf_range(0.0, 0.9), 40 if dist > 400.0 else 56)
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = Vector3(at.x, base_y, at.z)
			m.rotation.y = a + PI * 0.5 + rng.randf_range(-0.4, 0.4)       # ridges run roughly round the ring
			add_child(m)
			k += 1
	return self
