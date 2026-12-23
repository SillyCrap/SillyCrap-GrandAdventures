shader_type spatial;
// A bee, from a way off. UV.x: 0 the body, -1 and 1 a wing. UV.y: how far along the body (0 the head), or out along the wing.
render_mode cull_disabled, diffuse_burley;
varying float wing;
void vertex() { wing = abs(UV.x); if (wing > 0.5) VERTEX.y += sin(TIME * 150.0 + INSTANCE_CUSTOM.x * 40.0) * 0.09 * UV.y; }
void fragment() {
	vec3 c = mix(vec3(0.95, 0.62, 0.08), vec3(0.09, 0.05, 0.03), smoothstep(0.42, 0.52, fract(UV.y * 3.2 + 0.25)) * step(0.22, UV.y)); c = mix(c, vec3(0.16, 0.09, 0.04), step(UV.y, 0.2)); c = mix(c, vec3(0.86, 0.90, 0.95), step(0.5, wing));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = 0.6; if (wing > 0.5) EMISSION = ALBEDO * 0.25;
}
