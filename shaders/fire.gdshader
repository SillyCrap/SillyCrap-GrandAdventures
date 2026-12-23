shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A tongue of flame on a card that turns to face you: noise going up, pinched in at the top (scripts/props/fire.gd).
uniform sampler2D billow : filter_linear_mipmap, repeat_enable;
uniform float when = 0.0;                 // each card its own time
uniform float strength : hint_range(0.0, 1.0) = 1.0;
void vertex() {
	vec3 to = INV_VIEW_MATRIX[2].xyz; float a = atan(to.x, to.z); mat3 t = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(t[0] * size.x, 0.0), vec4(t[1] * size.y, 0.0), vec4(t[2] * size.z, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float t = TIME + when;
	float big = texture(billow, vec2(p.x * 0.22 + when * 0.37, p.y * 0.30 - t * 0.50)).r - 0.5; float small = texture(billow, vec2(p.x * 0.50 - when * 0.21, p.y * 0.55 - t * 0.95)).r - 0.5;
	float x = p.x + (big * 1.1 + small * 0.55) * p.y; float wide = 0.86 * pow(max(1.0 - p.y, 0.0), 0.62) * (0.55 + 0.45 * smoothstep(0.0, 0.16, p.y)) * (0.75 + 0.7 * (0.5 + big));
	float body = 1.0 - abs(x) / max(wide, 0.02); float hot = clamp(body * 1.25 - p.y * 0.55 + small * 0.7, 0.0, 1.0); float a = smoothstep(0.02, 0.30, body + small * 0.5) * smoothstep(0.0, 0.05, p.y) * (1.0 - smoothstep(0.72, 0.98, p.y)) * strength;
	vec3 c = mix(vec3(0.62, 0.075, 0.01), vec3(1.0, 0.30, 0.03), smoothstep(0.0, 0.30, hot)); c = mix(c, vec3(1.0, 0.68, 0.20), smoothstep(0.28, 0.62, hot)); c = mix(c, vec3(1.0, 0.92, 0.62), smoothstep(0.66, 1.0, hot)); c *= 1.35;
	if (OUTPUT_IS_SRGB) { c = pow(c, vec3(0.4545)); }
	ALBEDO = c; ALPHA = a * 0.92;
}
