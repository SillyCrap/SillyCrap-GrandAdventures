shader_type spatial;
// Snow that's lying about in heaps: drifts, banks, cornices (scripts/land/rocks.gd, _snow). The same snow as on the ground (land.gdshader), so that
// one runs on into the other: towards its rim it takes on the lie of the ground, and there it's torn, not cut. COLOR.g: how high up it is; UV.y over 0.75: tear the rim.
render_mode diffuse_burley;
uniform sampler2DArray ground : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_n : filter_linear_mipmap_anisotropic, repeat_enable;
varying highp vec3 at;
varying vec3 lay;
varying vec3 stands;
varying float rise;      // how far it's above its own foot (not above the sea: that dragged the grain out into marble, the further up the mountain the worse)
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); stands = normalize(MODEL_MATRIX[1].xyz); rise = at.y - MODEL_MATRIX[3].y; }
void fragment() {
	float up = smoothstep(0.0, 0.40, COLOR.g), far = max(length(dFdx(at)), length(dFdy(at))); float some = vn(at.xz * 0.21 + 3.7), small = vn(at.xz * 1.15 - 8.1), big = vn(at.xz * 0.035 + at.y * 0.02);
	if (UV.y > 0.75) { float bit = vn(at.xz * 3.7 + 2.0) * 0.55 + vn(at.xz * 11.0 - 5.0) * 0.30 + vn(at.zx * 29.0) * 0.15; if (COLOR.g * 4.2 + bit < 0.62) discard; }
	vec3 n = normalize(mix(stands, normalize(lay), UV.y > 0.75 ? up : 1.0)); float steep = 1.0 - n.y;
	highp vec2 u = at.xz + n.xz * rise * 0.35; vec4 t = texture(ground, vec3(u * 0.1428, 6.0)), way = texture(ground_n, vec3(u * 0.1428, 6.0));
	vec3 col = t.rgb * mix(vec3(0.545, 0.605, 0.69), vec3(0.725, 0.735, 0.755), clamp(0.15 + 0.6 * some + 0.5 * big - 0.9 * steep + 0.3 * (small - 0.5), 0.0, 1.0));
	float mid = 1.0 - smoothstep(0.15, 1.1, far); vec3 lean = vec3(way.x * 2.0 - 1.0, 0.0, 1.0 - way.y * 2.0) * 1.1 + vec3(vn(at.xz * 0.55 + 3.0) - vn(at.xz * 0.55 + vec2(3.35, 3.0)), 0.0, vn(at.xz * 0.55 + 3.0) - vn(at.xz * 0.55 + vec2(3.0, 3.35))) * 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + lean * mix(0.35, 1.0, mid)), 0.0)).xyz);
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); ROUGHNESS = 0.74; SPECULAR = 0.38;
}
