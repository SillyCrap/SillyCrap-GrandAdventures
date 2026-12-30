shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, specular_disabled, shadows_disabled;
// Smoke (and loose snow) on its way into a hidden gate, all of it on the graphics card. The mesh is a strip: x 0..1 along it, tail to head, y -1..1 across.
// (Custom w over 1: no smoke at all but a spark, a thin glowing line.)
// COLOR: how much of it is snow, how wide it is, how long (seconds of its way), how much it shows. Custom: where it is on its way, how fast, how far round it goes, its own number.
#include "res://shaders/dungeons/portal_pull.gdshaderinc"
uniform sampler2D billow : repeat_enable, filter_linear_mipmap;
uniform vec3 ink : source_color = vec3(0.078, 0.060, 0.092);
uniform vec3 dust : source_color = vec3(0.86, 0.90, 0.98);
varying vec4 own;
varying vec4 look;
varying float on_way;
varying float shows;
varying vec3 up_side;

void vertex() {
	own = INSTANCE_CUSTOM; look = COLOR;
	mat3 gate = mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz);
	float u = fract(TIME * own.y + own.x) * 1.25;                      // (runs on past the end, so its tail goes in too)
	float t = u - (1.0 - VERTEX.x) * look.z;
	float s = min(t < 0.0 ? 0.30 * t : 0.30 * t + 0.70 * pow(t, 2.3), 1.0);      // (its tail lies a bit further out than where it came loose)
	s = s > 0.0 ? s * (1.0 - 0.75 * surge) : s;
	vec3 at = pulled(MODEL_MATRIX[3].xyz, gate, s, own.z);
	vec3 next = pulled(MODEL_MATRIX[3].xyz, gate, min(s + 0.02, 1.02), own.z);
	float wob = sin(TIME * 1.7 + own.w * 40.0 + VERTEX.x * (own.w > 1.0 ? 0.6 : 5.0)) * (1.0 - s);      // (a spark's short: a bend in it would be a tick)
	at += gate[1] * wob * 0.14; next += gate[1] * wob * 0.14;
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz; vec3 w = (VIEW_MATRIX * vec4(next, 1.0)).xyz;
	vec3 way = normalize(w - v + vec3(0.0001, 0.0, 0.0));
	vec3 across = normalize(cross(way, normalize(v)));
	float ends = sin(clamp(VERTEX.x, 0.0, 1.0) * PI);
	float wide = look.y * mix(1.0, 0.30, smoothstep(0.25, 0.97, s)) * (0.35 + 0.65 * ends);
	if (own.w > 1.0) { wide = min(wide, 0.0042 * -v.z); }      // (a spark's never thicker than a few dots on the screen)
	shows = look.w * smoothstep(-0.02, 0.22, t) * (1.0 - smoothstep(0.995, 1.06, t)) * ends * smoothstep(0.7, 2.0, -v.z) * (1.0 - smoothstep(far_fade.x, far_fade.y, length(v)));
	on_way = s;
	v += across * VERTEX.y * wide * step(0.004, shows);
	VERTEX = v; up_side = across; NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = UV.x; float y = UV.y * 2.0 - 1.0;
	if (own.w > 1.0) {
		float s = (1.0 - y * y) * smoothstep(0.0, 0.8, x) * shows * (0.55 + 0.45 * sin(TIME * 31.0 + own.w * 90.0));
		vec3 k = mix(mix(VIOLET, JADE, step(0.5, fract(own.w * 7.3))), vec3(0.95, 1.0, 0.98), pow(1.0 - abs(y), 2.0) * x);
		ALBEDO = vec3(0.0); EMISSION = OUTPUT_IS_SRGB ? k : pow(k, vec3(2.2)) * 3.5; ALPHA = clamp(s * 1.6, 0.0, 1.0);
	} else {
	float flow = TIME * (0.35 + own.y * 1.2);
	vec3 big = texture(billow, vec2(x * 0.62 - flow * 0.6 + own.w * 7.0, UV.y * 0.34 + own.w * 3.1)).rgb;
	vec3 small = texture(billow, vec2(x * 1.55 - flow * 1.4 + own.w * 2.0, UV.y * 0.80 + own.w * 5.3)).rgb;
	float lumps = big.r * 0.6 + small.r * 0.4;
	float body = (1.0 - y * y) * 1.25 - (1.0 - lumps) * mix(0.95, 1.30, on_way);
	float loose = smoothstep(0.30, 0.72, small.r * 0.55 + big.b * 0.45);      // (snow: grains and gusts, not a cloud)
	float a = smoothstep(0.02, 0.62, body) * shows * mix(1.0, loose, look.x);
	if (a < 0.006) { discard; }
	vec3 base = mix(ink * mix(0.8, 1.5, lumps), dust * mix(0.86, 1.04, lumps), look.x);
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(base, vec3(2.2));
	NORMAL = normalize(up_side * (y * 0.75 + (big.g - 0.5)) + vec3(0.0, 0.0, 0.55));
	float hot = smoothstep(0.62, 0.97, on_way);
	vec3 lit = mix(VIOLET, JADE, smoothstep(0.40, 0.68, small.g + 0.25 * sin(own.w * 30.0)));
	vec3 glow = lit * (hot * hot * 0.42 * lumps + flash * 0.30 * lumps * smoothstep(0.2, 0.8, on_way));
	EMISSION = OUTPUT_IS_SRGB ? glow : pow(glow, vec3(2.2)) * 1.6;
	ALPHA = a;
	}
}

void light() {
	float k = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * mix(k * k, 0.25 + 0.65 * smoothstep(0.3, 0.8, k), 0.6) / PI;
}
