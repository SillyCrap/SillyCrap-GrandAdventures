shader_type spatial;
// Dust turning over in the light. INSTANCE_CUSTOM: four dice.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.52);
varying float lit;
void vertex() {
	vec4 d = INSTANCE_CUSTOM; float t = TIME * (0.05 + 0.05 * d.x) + d.y * 60.0; vec3 mid = MODEL_MATRIX[3].xyz + vec3(sin(t * 1.7 + d.z * 6.0), sin(t * 1.1 + d.w * 6.0) * 1.3, cos(t * 1.3 + d.x * 6.0)) * 1.7;
	float size = 0.020 + 0.030 * d.z * d.z; vec4 v = VIEW_MATRIX * vec4(mid, 1.0); v.xy += VERTEX.xy * size * 2.0; lit = (0.35 + 0.65 * sin(TIME * (0.6 + d.w) + d.x * 40.0)) * smoothstep(1.0, 3.0, -v.z) * smoothstep(46.0, 24.0, -v.z);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() { float r = length(UV - 0.5) * 2.0; vec3 c = tint * max(lit, 0.0) * smoothstep(1.0, 0.0, r); ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(1.6)); }
