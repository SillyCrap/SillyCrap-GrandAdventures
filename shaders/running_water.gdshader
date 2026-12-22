shader_type spatial;
// Water that goes somewhere. COLOR: how fast, how white, how near the bank, how deep. UV: across and along, in metres.
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec4 deep = vec4(0.10, 0.26, 0.31, 1.0);
uniform vec4 shallow = vec4(0.36, 0.55, 0.56, 1.0);
varying highp vec3 at;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fast = COLOR.r, white = COLOR.g, bank = COLOR.b, dep = COLOR.a; float t = TIME * (0.25 + 2.4 * fast + 2.2 * white); highp vec2 u = UV;
	float pull = mix(1.0, 0.30, clamp(fast + white, 0.0, 1.0)); float a = vn(vec2(u.x * 1.5 + 0.4 * vn(u * 0.6), (u.y - t) * 1.2 * pull)), b = vn(vec2(u.x * 3.7 - 5.0, (u.y - t * 1.25) * 2.6 * pull)), c = vn(vec2(u.x * 8.5, (u.y - t * 1.1) * 4.0 * pull)); float h = a * 0.55 + b * 0.3 + c * 0.15;
	float foam = smoothstep(0.60, 0.74, h + 0.42 * bank * (0.4 + fast) + 0.55 * white - 0.12); foam = max(foam, white * smoothstep(0.30, 0.55, b * 0.6 + c * 0.4 + 0.35 * white));
	vec3 col = mix(shallow.rgb, deep.rgb, clamp(dep * 1.2 - bank * 0.4 + 0.25 * (h - 0.5), 0.0, 1.0)); col = mix(col, vec3(0.90, 0.955, 0.98) * (0.86 + 0.2 * c), foam);
	vec3 n = normalize(NORMAL); highp vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); vec3 ax = cross(py, n), ay = cross(n, px); float area = dot(px, ax); vec3 g = (ax * dFdx(h) + ay * dFdy(h)) * sign(area) / max(abs(area), 1e-6); NORMAL = normalize(n - clamp(g * 0.16, -0.7, 0.7) * (0.4 + fast));
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0); col = mix(col, vec3(0.62, 0.74, 0.84), edge * 0.55 * (1.0 - foam));
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ALPHA = clamp(0.62 + 0.28 * dep + 0.5 * foam + 0.3 * edge, 0.0, 0.98); ROUGHNESS = mix(0.10, 0.6, foam); SPECULAR = 0.55;
}
