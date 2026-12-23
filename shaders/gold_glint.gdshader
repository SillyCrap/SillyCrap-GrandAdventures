shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Every so often something up there catches the light (scripts/world/hollow_cloud.gd).
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), MODEL_MATRIX[3]); }
void fragment() {
	float t = fract(TIME / 6.5) * 6.5; float k = smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.22, 0.95, t)); vec2 p = UV * 2.0 - 1.0; float a = t * 0.5; p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	float star = max(1.0 - abs(p.x) * 26.0 - abs(p.y) * 1.1, 0.0) + max(1.0 - abs(p.y) * 26.0 - abs(p.x) * 1.1, 0.0) + pow(max(1.0 - length(p) * 2.2, 0.0), 3.0); ALBEDO = vec3(1.0, 0.86, 0.50); ALPHA = clamp(star * k, 0.0, 1.0);
}
