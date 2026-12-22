shader_type spatial;
// A lump of honey: never quite still, fatter at the bottom. (Liquid.blob)
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
global uniform highp float liquid_now;
instance uniform float size = 0.2;
void vertex() {
	float now = mod(liquid_now, 628.318); vec3 u = VERTEX / size; vec3 id = vec3(NODE_POSITION_WORLD.x * 3.0, 0.0, NODE_POSITION_WORLD.z * 3.0); float a = dot(u, vec3(2.1, 1.3, -1.7)) + now * 2.1 + id.x, b = dot(u, vec3(-1.4, 2.6, 1.9)) - now * 1.7 + id.z; vec3 way = 0.075 * (cos(a) * vec3(2.1, 1.3, -1.7) + cos(b) * vec3(-1.4, 2.6, 1.9)); float r = 1.0 + 0.075 * (sin(a) + sin(b));
	float low = 0.5 - 0.5 * u.y; VERTEX = u * r * size * vec3(0.86 + 0.32 * low, 0.92, 0.86 + 0.32 * low); NORMAL = normalize(NORMAL - (way - u * dot(way, u)) * 0.8);
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), rim = pow(1.0 - face, 2.2); vec3 col = mix(vec3(0.66, 0.44, 0.135), vec3(0.41, 0.19, 0.028), face * face); col = mix(col, vec3(0.93, 0.67, 0.29), rim * 0.5); ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2));
	ROUGHNESS = 0.07; SPECULAR = 0.65; vec3 warm = vec3(0.42, 0.10, 0.012) * (0.06 + 0.12 * face); EMISSION = OUTPUT_IS_SRGB ? warm : pow(warm, vec3(2.2)); BACKLIGHT = vec3(0.28, 0.12, 0.025);
}
