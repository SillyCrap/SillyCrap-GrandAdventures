shader_type spatial;
// Cloud lying in the low ground (scripts/land/mist.gd). COLOR.a: how much of it there is here. INSTANCE_CUSTOM: dice, 1 for a billow (0: a flat sheet).
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D billow : filter_linear_mipmap, repeat_enable;
varying float dice;
varying float stands;
void vertex() {
	dice = INSTANCE_CUSTOM.x; stands = INSTANCE_CUSTOM.y;
	if (stands > 0.5) {                                     // turns to face whoever's looking, but stays upright
		highp vec3 mid = MODEL_MATRIX[3].xyz + vec3(sin(TIME * 0.02 + dice * 40.0) * 7.0, sin(TIME * 0.05 + dice * 17.0) * 0.8, cos(TIME * 0.017 + dice * 23.0) * 7.0); vec3 to = INV_VIEW_MATRIX[3].xyz - mid; vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to));
		highp vec3 at = mid + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, 1.0, 0.0) * VERTEX.y * length(MODEL_MATRIX[1].xyz); VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz; NORMAL = vec3(0.0, 1.0, 0.0);
	}
}
void fragment() {
	float away = length(VERTEX); float a;
	if (stands > 0.5) { vec2 u = UV - 0.5; float n = texture(billow, UV * 0.7 + vec2(dice * 5.0 + TIME * 0.004, dice * 3.0)).a; float r = length(u * vec2(1.0, 1.15)) * 2.0; a = smoothstep(1.0, 0.15, r + 0.45 * (0.6 - n)) * 0.42; }
	else { float n = texture(billow, UV + vec2(TIME * 0.0012, TIME * 0.0007)).a * 0.6 + texture(billow, UV * 2.3 - vec2(TIME * 0.0021, 0.0)).a * 0.4; vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; a = smoothstep(0.15, 0.7, n + 0.25) * 0.62 * smoothstep(0.02, 0.30, abs(dot(up, VIEW))); }
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); vec3 col = vec3(0.80, 0.84, 0.89); ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ROUGHNESS = 1.0; ALPHA = a * COLOR.a * smoothstep(9.0, 42.0, away);
}
