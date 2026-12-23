shader_type spatial;
// The lumps a splash of honey throws: each one flies off its finger on a thread, the thread runs out, and it goes on as a drop with a tail.
// (scripts/liquid/honey_splash.gd)   INSTANCE_CUSTOM: which way (0..1 round), how fast out, how fast up, how big. UV.y: the end of the tail .. the front of the lump.
render_mode blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/honey_light.gdshaderinc"
instance uniform float began = 0.0;
instance uniform float hard = 0.6;
varying float fat;
const float FALL = 7.5;                                      // (honey_splash.gd has the same)
vec3 path(float t, vec4 q) { float size = 0.06 + 0.72 * hard; return vec3(cos(q.x * 6.28318) * (size * 0.75 + q.y * t), size * 0.55 + q.z * t - 0.5 * FALL * t * t, sin(q.x * 6.28318) * (size * 0.75 + q.y * t)); }
void vertex() {
	vec4 q = INSTANCE_CUSTOM; float t = mod(liquid_now - began + 3600.0, 3600.0) - 0.13 - 0.06 * fract(q.x * 7.3), a = UV.x * 6.28318, j = UV.y; float tail = max(t - 0.17 - 0.10 * hard, 0.0); vec3 at = path(max(t, 0.0), q); float r = q.w * smoothstep(-0.04, 0.10, t) * (1.0 - smoothstep(0.0, 0.10, -at.y));
	vec3 mid = path(max(t, 0.0) + 0.01, q) - path(max(t, 0.0) - 0.01, q); vec3 way = normalize(mid + vec3(0.0, 1e-5, 0.0)); float thick;
	if (j > 0.55) { float turn = mix(0.36, 3.14159, (j - 0.55) / 0.45); mid = at - way * cos(turn) * r * 1.12; thick = sin(turn) * r; }
	else { float back = j / 0.55; mid = mix(path(tail, q), at - way * r * 1.05, back); mid = mix(mid, path(mix(tail, max(t, 0.0), back), q), 1.0 - back); thick = r * (0.10 + 0.25 * back * back * back) * smoothstep(0.0, 0.08, back + 0.02); }
	vec3 side = normalize(cross(way, vec3(0.31, 0.2, 0.93))), other = cross(side, way), out_dir = side * cos(a) + other * sin(a); VERTEX = mid + out_dir * thick; NORMAL = j > 0.55 ? normalize(out_dir * thick + (mid - at)) : out_dir; if (t < -0.03 || r < 0.001) VERTEX = vec3(0.0, -50.0, 0.0); fat = thick;
}
void fragment() { vec3 n = normalize(NORMAL), a, l; vec4 m; honey(VERTEX, n, VIEW, SCREEN_UV, 0.16 + 3.6 * fat * clamp(dot(n, VIEW), 0.0, 1.0), false, 0.0, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l, m); ALBEDO = a; EMISSION = l; RADIANCE = m; NORMAL = n; ROUGHNESS = 0.06; SPECULAR = 0.5; BACKLIGHT = out_(vec3(0.30, 0.085, 0.004)); }
