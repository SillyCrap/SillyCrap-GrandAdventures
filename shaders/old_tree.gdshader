shader_type spatial;
render_mode diffuse_burley;
// An old tree's wood (scripts/land/old_trees.gd): bark laid round every limb, moss on what's turned up and out of the sun, snow on that where it's cold, dark in the clefts.
// COLOR: moss, how much sky it sees, inside a hollow, how high up. UV: round the limb and along it.
#include "res://shaders/climate.gdshaderinc"
uniform sampler2D bark : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_lie : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground : filter_linear_mipmap_anisotropic, repeat_enable;     // 6 snow
uniform sampler2DArray close : filter_linear_mipmap_anisotropic, repeat_enable;      // 2 moss, 3 lichen
uniform float lite = 0.0;
uniform vec3 tint = vec3(1.0);
uniform float mossy = 1.0;
uniform vec4 honey = vec4(0.0);       // what glows in the hollow: where, how much
varying highp vec3 at;
varying vec3 lay;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
vec4 wrapped(highp vec3 q, vec3 w, float layer) { return texture(close, vec3(q.zy, layer)) * w.x + texture(close, vec3(q.xz, layer)) * w.y + texture(close, vec3(q.xy, layer)) * w.z; }
void vertex() { lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize(lay); highp vec3 px = dFdx(at), py = dFdy(at); float far = max(length(px), length(py)); float near = 1.0 - smoothstep(0.010, 0.045, far); float some = vn(at.xz * 0.7 + at.y * 0.9), small = vn(at.xz * 3.3 - at.y * 2.9);
	vec3 raw = texture(bark, UV).rgb; float light = dot(raw, vec3(0.33)); vec3 col = raw * tint * mix(vec3(0.88, 0.90, 0.96), vec3(1.14, 1.05, 0.92), some) * 1.18;
	// how it's grown: ridges worn pale, clefts dark (from how the surface turns under the picture's own dots)
	float bend = (dot(dFdx(n), px) + dot(dFdy(n), py)) / max(dot(px, px) + dot(py, py), 0.0000001); bend = clamp(bend * 0.055, -1.0, 1.0) * (1.0 - smoothstep(0.015, 0.060, far)); col *= bend > 0.0 ? 1.0 + 0.42 * bend : 1.0 + 0.50 * bend;
	vec3 b = texture(bark_lie, UV).xyz * 2.0 - 1.0; vec2 ux = dFdx(UV), uy = dFdy(UV); float hand = ux.x * uy.y - ux.y * uy.x < 0.0 ? -1.0 : 1.0; vec3 round_ = (px * uy.y - py * ux.y) * hand, along = (py * ux.x - px * uy.x) * hand; round_ /= max(length(round_), 0.0000001); along /= max(length(along), 0.0000001);
	vec3 lie = normalize(n * b.z + (round_ * b.x - along * b.y) * 1.25 * mix(0.35, 1.0, near));
	float cold = chill(at + vec3(0.0, (some - 0.5) * 5.0, 0.0)); float rough = 0.90;
	// lichen in patches, moss in cushions: thick at the foot, thin threads of it up in the furrows
	float grey = smoothstep(0.58, 0.72, vn(at.xz * 1.4 + at.y * 1.9 + 7.0) * 0.65 + small * 0.35) * (1.0 - COLOR.b) * 0.55; col = mix(col, vec3(0.40, 0.43, 0.38) * (0.55 + 1.3 * light), grey);
	float pad = smoothstep(0.40, 0.56, COLOR.r * mossy * mix(1.12, 0.72, cold) + 0.55 * (small - 0.5) + 0.30 * (some - 0.5) - 0.9 * (light - 0.22)) * (1.0 - COLOR.b);
	if (pad > 0.01) { vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z; vec4 m = lite > 0.5 ? texture(close, vec3(w.y > 0.5 ? at.xz : w.x > w.z ? at.zy : at.xy, 2.0)) : wrapped(at * 0.95, w, 2.0); vec3 green = mix(vec3(0.115, 0.165, 0.060), vec3(0.285, 0.365, 0.115), clamp(0.5 + 0.5 * n.y + 0.7 * (small - 0.5), 0.0, 1.0)) * mix(vec3(1.0), m.rgb * 2.2, 0.75); green = mix(green, green.ggg * vec3(0.86, 0.98, 0.80), 0.35 * cold); col = mix(col, green, pad); lie = normalize(mix(lie, n, 0.65 * pad)); }
	// snow, where there is any
	float grip = (n.y - 0.55) * 1.2 + 0.30 * (small - 0.5) + 0.24 * (some - 0.5); float white = smoothstep(0.02, 0.12 + far * 0.4, grip) * smoothstep(0.35, 0.8, cold) * (1.0 - COLOR.b) * smoothstep(0.15, 0.45, COLOR.g);
	if (white > 0.01) { vec3 c = texture(ground, vec3(at.xz * 0.16, 6.0)).rgb * mix(vec3(0.60, 0.655, 0.74), vec3(0.755, 0.765, 0.785), clamp(n.y * 1.3 - 0.35 + 0.3 * (some - 0.5), 0.0, 1.0)); col = mix(col, c, white); lie = normalize(mix(lie, n, 0.8 * white)); rough = mix(rough, 0.72, white); }
	col *= mix(0.30, 1.0, smoothstep(0.05, 0.85, COLOR.g)); col = mix(col, col * vec3(0.44, 0.36, 0.30), COLOR.b);
	float d = length(at - honey.xyz); vec3 glow = vec3(1.0, 0.56, 0.14) * honey.w * COLOR.b * exp(-d * 1.5) * (0.35 + 1.5 * light);
	NORMAL = normalize((VIEW_MATRIX * vec4(lie, 0.0)).xyz); ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); EMISSION = OUTPUT_IS_SRGB ? glow : pow(max(glow, vec3(0.0)), vec3(2.2)); ROUGHNESS = rough; SPECULAR = 0.22;
}
