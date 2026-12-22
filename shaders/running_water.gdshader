shader_type spatial;
// Water that goes somewhere. COLOR: how fast, how white, how near the bank, how deep. UV: across and along, in metres.
render_mode blend_mix, depth_draw_opaque, cull_disabled;
#include "res://shaders/liquid_rings.gdshaderinc"
uniform vec4 deep = vec4(0.10, 0.26, 0.31, 1.0);
uniform vec4 shallow = vec4(0.36, 0.55, 0.56, 1.0);
uniform float cold = 0.0;                                   // how much of it has frozen: from the banks in, and slow water first
varying highp vec3 at;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (COLOR.g < 0.3) VERTEX.y += clamp(ripples(at.xz).x * 0.5, -0.07, 0.07) * (1.0 - COLOR.b); }
void fragment() {
	float fast = COLOR.r, white = COLOR.g, bank = COLOR.b, dep = COLOR.a; float t = TIME * (0.25 + 2.4 * fast + 2.2 * white); highp vec2 u = UV;
	float pull = mix(1.0, 0.30, clamp(fast + white, 0.0, 1.0)); float a = vn(vec2(u.x * 1.5 + 0.4 * vn(u * 0.6), (u.y - t) * 1.2 * pull)), b = vn(vec2(u.x * 3.7 - 5.0, (u.y - t * 1.25) * 2.6 * pull)), c = vn(vec2(u.x * 8.5, (u.y - t * 1.1) * 4.0 * pull)); float h = a * 0.55 + b * 0.3 + c * 0.15;
	float foam = smoothstep(0.60, 0.74, h + 0.42 * bank * (0.4 + fast) + 0.55 * white - 0.12) * smoothstep(0.02, 0.2, fast + white); foam = max(foam, white * smoothstep(0.30, 0.55, b * 0.6 + c * 0.4 + 0.35 * white));
	vec3 col = mix(shallow.rgb, deep.rgb, clamp(dep * 1.2 - bank * 0.4 + 0.25 * (h - 0.5), 0.0, 1.0)); col = mix(col, mix(vec3(0.90, 0.955, 0.98) * (0.86 + 0.2 * c), mix(vec3(0.42, 0.58, 0.66), vec3(0.86, 0.91, 0.94), smoothstep(0.25, 0.72, vn(vec2(u.x * 3.1, (u.y - t * 1.3) * 0.35)) * 0.6 + c * 0.4)), white), foam);
	vec3 n = normalize(NORMAL); highp vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); vec3 ax = cross(py, n), ay = cross(n, px); float area = dot(px, ax); vec3 g = (ax * dFdx(h) + ay * dFdy(h)) * sign(area) / max(abs(area), 1e-6); NORMAL = normalize(n - clamp(g * 0.16, -0.7, 0.7) * (0.4 + fast));
	vec3 r = length(px) < 0.12 ? ripples(at.xz) : vec3(0.0); NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(clamp(r.yz, -0.6, 0.6), 0.0, 0.0).xzyw).xyz * 1.2); foam = max(foam, smoothstep(0.035, 0.09, r.x) * 0.8); col = mix(col, vec3(0.90, 0.955, 0.98), smoothstep(0.03, 0.09, r.x) * 0.55); col *= 1.0 + clamp(r.x * 5.0, -0.25, 0.25);
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0); col = mix(col, vec3(0.62, 0.74, 0.84), edge * 0.55 * (1.0 - foam));
	float skin = 0.0, glaze = 0.10;
	if (cold > 0.05) { float big = vn(at.xz * 0.45), mid = vn(at.xz * 1.7), tiny = vn(at.xz * 7.0); float lip = cold * 1.15 - 1.12 * (1.0 - bank) - 0.9 * fast * (1.0 - bank * 0.6) - white + 0.75 * (big - 0.5) + 0.2 * (mid - 0.5) + (fast < 0.01 ? 0.75 : 0.0); skin = smoothstep(0.0, 0.05, lip); float dust = smoothstep(0.45, 0.7, mid * 0.6 + tiny * 0.25 + 0.3 * bank + 0.15 * big);
		vec3 ice = mix(mix(vec3(0.27, 0.44, 0.52), vec3(0.47, 0.64, 0.71), mid * 0.6 + tiny * 0.4), vec3(0.76, 0.81, 0.86), dust); ice = mix(ice, vec3(0.82, 0.90, 0.94), (1.0 - smoothstep(0.05, 0.16, lip)) * 0.6); ice += 0.16 * (1.0 - smoothstep(0.0, 0.035, abs(big - 0.5 + 0.12 * (mid - 0.5)))) * (1.0 - dust); col = mix(col, ice, skin); glaze = mix(0.14, 0.75, dust); NORMAL = normalize(mix(NORMAL, n, skin)); }
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ALPHA = max(clamp(0.62 + 0.28 * dep + 0.5 * foam + 0.3 * edge, 0.0, 0.98), skin * 0.97); ROUGHNESS = mix(mix(0.10, 0.6, foam), glaze, skin); SPECULAR = 0.55;
}
