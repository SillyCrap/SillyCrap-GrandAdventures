shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, shadows_disabled;
// The small stuff a hidden gate drags in: grit, splinters, crumbs of ice, dead leaves and now and then a bit of jade. It lies there trembling, skitters off, takes off and goes round
// and in, all of it on the graphics card. COLOR: what colour it is, how big (metres). Custom: where it is on its way, how fast, how far round it goes, its own number.
#include "res://shaders/dungeons/portal_pull.gdshaderinc"
varying vec3 tint;
varying float on_way;
varying float jade;

mat3 turned(vec3 k, float a) { float c = cos(a), s = sin(a), n = 1.0 - c; return mat3(vec3(c + k.x * k.x * n, k.y * k.x * n + k.z * s, k.z * k.x * n - k.y * s), vec3(k.x * k.y * n - k.z * s, c + k.y * k.y * n, k.z * k.y * n + k.x * s), vec3(k.x * k.z * n + k.y * s, k.y * k.z * n - k.x * s, c + k.z * k.z * n)); }

void vertex() {
	vec4 own = INSTANCE_CUSTOM; float one = fract(own.w * 7.31), two = fract(own.w * 23.7), three = fract(own.w * 61.9);
	mat3 gate = mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz); vec3 from = MODEL_MATRIX[3].xyz;
	float t = fract(TIME * own.y + own.x); float lies = 0.16 + 0.22 * two; float go = max(t - lies, 0.0) / (1.0 - lies);
	float s = (0.20 * go + 0.80 * pow(go, 2.6)) * (1.0 - 0.75 * surge);
	vec3 at = pulled(from, gate, s, own.z); vec3 next = pulled(from, gate, min(s + 0.02, 1.0), own.z); vec3 way = normalize(next - at + vec3(0.00001));
	float loose = smoothstep(lies * 0.35, lies, t) * (1.0 - step(0.001, go)) + flash * (1.0 - s);      // (it trembles before it goes, and all of it does when it strikes)
	at += gate[1] * (abs(sin(TIME * (23.0 + 17.0 * one) + own.w * 90.0)) * 0.035 * loose + abs(sin(go * (26.0 + 14.0 * two))) * 0.16 * (1.0 - smoothstep(0.10, 0.45, s)) * step(0.001, go));
	at += (gate[0] * sin(TIME * 2.1 + own.w * 70.0) + gate[1] * sin(TIME * 2.7 + own.w * 50.0)) * 0.10 * smoothstep(0.1, 0.5, s) * (1.0 - s);
	vec3 shape = one < 0.50 ? vec3(1.0, 0.70, 0.85) : one < 0.78 ? vec3(2.5, 0.28, 0.34) : vec3(1.25, 0.12, 0.85);      // (a crumb, a splinter, a leaf)
	float size = COLOR.a * smoothstep(0.0, 0.05, t) * (1.0 - 0.75 * smoothstep(0.86, 1.0, s)) * (1.0 - smoothstep(far_fade.x * 0.55, far_fade.y * 0.62, length((VIEW_MATRIX * vec4(at, 1.0)).xyz)));
	mat3 r = turned(normalize(vec3(one - 0.5, two - 0.4, three - 0.5) + vec3(0.001)), own.w * 40.0 + go * (9.0 + 38.0 * three) + loose * 0.3 * sin(TIME * 31.0 + own.w * 60.0));
	vec3 v = r * (VERTEX * shape * size); v += way * dot(v, way) * 1.6 * smoothstep(0.45, 0.95, s);      // (so fast in the end that it's a streak)
	VERTEX = (VIEW_MATRIX * vec4(at + v, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(r * normalize(NORMAL / shape), 0.0)).xyz);
	tint = COLOR.rgb; on_way = s; jade = step(0.93, three);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 c = mix(tint, vec3(0.16, 0.42, 0.30), jade); ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = mix(0.86, 0.25, jade); SPECULAR = 0.35;
	vec3 g = JADE * jade * (0.30 + 0.5 * flash) + mix(VIOLET, JADE, 0.5 + 0.5 * sin(tint.r * 90.0)) * (0.34 * smoothstep(0.55, 0.98, on_way)); EMISSION = OUTPUT_IS_SRGB ? g : pow(g, vec3(2.2)) * 1.8;
}
