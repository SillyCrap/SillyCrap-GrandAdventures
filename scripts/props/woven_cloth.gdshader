shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

void fragment() {
	vec2 u = UV;
	// The UVs follow the physical sheet, so the seam never swims.
	float selvedge = 1.0 - smoothstep(0.019, 0.032, min(u.x, 1.0 - u.x));
	float hem = smoothstep(0.92, 0.93, u.y) * (1.0 - smoothstep(0.967, 0.978, u.y));
	float stitches = 0.7 + 0.3 * step(0.37, fract(u.x * 29.0));
	float weave = sin(u.x * 214.0) * sin(u.y * 181.0);
	float visible_weave = 1.0 - smoothstep(0.3, 0.95, max(fwidth(u.x * 34.0), fwidth(u.y * 29.0)));
	vec3 cloth = COLOR.rgb * (0.94 + 0.075 * weave * visible_weave);
	vec3 thread = mix(COLOR.rgb * 0.51, vec3(0.43, 0.30, 0.13), 0.26);
	ALBEDO = mix(cloth, thread, max(selvedge * 0.40, hem * stitches * 0.68));
	ROUGHNESS = 0.91;
	SPECULAR = 0.23;
	BACKLIGHT = ALBEDO * 0.21;
}
