shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// The dark under a bed and along the foot of a wall: laid just over the floor. UV: 0 the middle (or the wall), 1 or -1 where it's gone.
void fragment() {
	vec2 q = max(abs(UV) - 0.30, 0.0) / 0.70; float k = 1.0 - smoothstep(0.0, 1.0, length(q)); vec3 c = mix(vec3(1.0), vec3(0.17, 0.13, 0.12), k * 0.86);
	if (OUTPUT_IS_SRGB) { c = pow(c, vec3(0.4545)); }
	ALBEDO = c;
}
