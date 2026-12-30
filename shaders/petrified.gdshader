shader_type spatial;
// Somebody who looked (scripts/medusa_hollow.gd): their own shape in pale stone, with whatever's grown on them since. daylight: how much sky there is over them.
render_mode diffuse_burley;
uniform sampler2DArray close : filter_linear_mipmap_anisotropic, repeat_enable;      // broken stone, river stone, moss, lichen
uniform sampler2DArray close_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float daylight = 1.0;
uniform float moss = 0.5;
uniform float dice = 0.0;
uniform sampler2D own : source_color, hint_default_white, filter_linear_mipmap_anisotropic;      // their own skin, and how much of what's drawn on it shows as carving
uniform float drawn = 0.0;
uniform float inked = 0.0;      // (the same, for a light copy that has it in its corners: tools/land/cut_stone_figures.gd)
uniform float darker = 1.0;      // what it's made of: 1 as pale as Medusa's, 0.5 a plain grey
uniform float soft = 0.0;      // moss that has grown in rather than been put on: no hard edge, and the carving shows through
uniform float snowed = 0.0;      // how much snow lies on them
varying highp vec3 at;
varying vec3 lay;
varying float ink_;
vec4 wrapped(highp vec3 q, vec3 w, float layer, out vec3 lean) {
	vec4 c = texture(close, vec3(q.z, -q.y, layer)) * w.x + texture(close, vec3(q.xz, layer)) * w.y + texture(close, vec3(q.x, -q.y, layer)) * w.z;
	vec4 a = texture(close_n, vec3(q.z, -q.y, layer)), b = texture(close_n, vec3(q.xz, layer)), d = texture(close_n, vec3(q.x, -q.y, layer));
	lean = vec3(0.0, a.y * 2.0 - 1.0, a.x * 2.0 - 1.0) * w.x + vec3(b.x * 2.0 - 1.0, 0.0, 1.0 - b.y * 2.0) * w.y + vec3(d.x * 2.0 - 1.0, d.y * 2.0 - 1.0, 0.0) * w.z; return c;
}
void vertex() { ink_ = COLOR.r; lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize(lay), w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z; highp vec3 q = at + dice * 7.0; vec3 lean, lean2; vec4 big = wrapped(q * 0.55, w, 0.0, lean), fine = wrapped(q * 1.7 + 0.37, w, 1.0, lean2);
	vec3 col = vec3(0.60, 0.615, 0.60) * mix(1.0, dot(big.rgb, vec3(0.67)), 0.75) * mix(1.0, dot(fine.rgb, vec3(0.67)), 0.55); lean = lean * 0.75 + lean2 * 0.35;
	float streak = smoothstep(0.50, 0.75, texture(close, vec3(at.x * 0.9 + at.z * 0.8, at.y * 0.10 + dice, 0.0)).a) * (1.0 - abs(n.y)); col *= 1.0 - (0.38 - 0.24 * soft) * streak;      // (what's run down them)
	if (drawn > 0.0) { float ink = dot(texture(own, UV).rgb, vec3(0.30, 0.59, 0.11)); col *= mix(1.0, 0.42 + 0.95 * smoothstep(0.01, 0.42, ink), drawn); }
	if (inked > 0.0) col *= mix(1.0, mix(0.42 + 0.95 * smoothstep(0.01, 0.42, ink_), 0.26 + 1.02 * smoothstep(0.10, 0.74, ink_), soft), inked);
	col *= mix(vec3(0.42, 0.46, 0.50), vec3(1.0), darker);
	vec3 l3; vec4 green = wrapped(q * 1.1 + 0.17, w, 2.0, l3); float k = smoothstep(0.66 - 0.12 * soft, 0.74 + 0.10 * soft, moss * 0.55 + 0.45 * n.y - 0.12 * smoothstep(0.0, 0.5, -n.y) + 0.55 * (green.a - 0.5) + 0.5 * (big.a - 0.5)); vec3 mossy = pow(green.rgb, vec3(0.62)) * mix(vec3(0.52, 0.66, 0.34), vec3(0.62, 0.76, 0.40) * (0.45 + 0.75 * dot(col, vec3(0.5))), soft); col = mix(col, mossy, k * (1.0 - 0.25 * soft)); lean = mix(lean, l3, k);
	if (snowed > 0.0) { float s = smoothstep(0.60, 0.70, n.y + 0.45 * (green.a - 0.5) + 0.35 * (big.a - 0.5) + 0.5 * (snowed - 0.7)); col = mix(col, vec3(0.84, 0.885, 0.95), s); lean *= 1.0 - 0.8 * s; }
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + lean * 0.8), 0.0)).xyz); ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); ROUGHNESS = 0.92; SPECULAR = 0.3; AO = daylight * mix(0.7, 1.0, big.a); AO_LIGHT_AFFECT = 0.0;
}
