shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A candle's flame and the glow round it, on one card that turns to face you (scripts/world/wonder_red.gd). It burns quite still. It leans when something goes by.
uniform vec4 heart = vec4(1.0, 0.86, 0.50, 1.0);
uniform vec4 skirt = vec4(0.95, 0.36, 0.08, 1.0);
uniform float lit : hint_range(0.0, 1.0) = 1.0;
varying float own;

void vertex() {
	own = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.731, 0.377, 0.913))) * 20.0; vec3 to = INV_VIEW_MATRIX[2].xyz; float a = atan(to.x, to.z); float size = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(cos(a) * size, 0.0, -sin(a) * size, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(sin(a) * size, 0.0, cos(a) * size, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float t = TIME + own; p.y += 0.22; float sway = (0.10 * sin(t * 1.7) + 0.05 * sin(t * 4.9 + own)) * max(p.y, 0.0); vec2 q = vec2(p.x + sway, p.y);
	float tall = 0.56 * (1.0 + 0.06 * sin(t * 7.3) + 0.04 * sin(t * 12.1)); float h = clamp(q.y / tall, 0.0, 1.0); float wide = 0.125 * sqrt(h + 0.02) * (1.0 - h * h) * 2.1 * step(0.0, q.y);
	float body = smoothstep(0.0, 0.05, wide - abs(q.x)) * step(q.y, tall); float core = smoothstep(0.0, 0.09, wide * 0.72 - abs(q.x)) * smoothstep(1.0, 0.45, h);
	float glow = exp(-length(vec2(q.x, q.y - 0.24)) * 5.4) * (0.9 + 0.1 * sin(t * 5.0)); glow *= smoothstep(1.0, 0.55, length((UV - 0.5) * 2.0));
	vec3 c = mix(skirt.rgb, heart.rgb, core); c = mix(c, vec3(0.20, 0.28, 0.75), smoothstep(0.16, 0.0, h) * 0.55 * body); c = mix(skirt.rgb * 1.05, c, body);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(1.75)) * 1.9; ALPHA = clamp(body * 0.96 + glow * 0.42 * (1.0 - body), 0.0, 1.0) * lit;
}
