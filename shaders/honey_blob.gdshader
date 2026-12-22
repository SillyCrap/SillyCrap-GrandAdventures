shader_type spatial;
// A lump of honey: never quite still, fatter at the bottom. (Liquid.blob)
render_mode blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/honey_light.gdshaderinc"
instance uniform float size = 0.2;
void vertex() {
	float now = mod(liquid_now, 628.318); vec3 u = VERTEX / size; vec3 id = vec3(NODE_POSITION_WORLD.x * 3.0, 0.0, NODE_POSITION_WORLD.z * 3.0); float a = dot(u, vec3(2.1, 1.3, -1.7)) + now * 2.1 + id.x, b = dot(u, vec3(-1.4, 2.6, 1.9)) - now * 1.7 + id.z; vec3 way = 0.075 * (cos(a) * vec3(2.1, 1.3, -1.7) + cos(b) * vec3(-1.4, 2.6, 1.9)); float r = 1.0 + 0.075 * (sin(a) + sin(b));
	float low = 0.5 - 0.5 * u.y; VERTEX = u * r * size * vec3(0.86 + 0.32 * low, 0.92, 0.86 + 0.32 * low); NORMAL = normalize(NORMAL - (way - u * dot(way, u)) * 0.8);
}
void fragment() { vec3 n = normalize(NORMAL), a, l; vec4 m; honey(VERTEX, n, VIEW, SCREEN_UV, 0.02 + 2.0 * size * clamp(dot(n, VIEW), 0.0, 1.0), false, 0.0, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l, m); ALBEDO = a; EMISSION = l; RADIANCE = m; NORMAL = n; ROUGHNESS = 0.06; SPECULAR = 0.5; BACKLIGHT = out_(vec3(0.30, 0.085, 0.004)); }
