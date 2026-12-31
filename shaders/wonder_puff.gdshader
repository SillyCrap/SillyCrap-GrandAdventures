shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// A lump of the same smoke, hanging about between you and whatever it is you're trying to see. One square each, always turned towards you.
// INSTANCE_CUSTOM: which bit of the picture it is, how fast it turns over, how thick; how much of the moon it gets.
uniform sampler2D billow : repeat_enable, filter_linear_mipmap;
uniform float warm = 0.0;
varying vec4 how;
varying float off;

void vertex() {
	how = INSTANCE_CUSTOM; vec3 mid = MODEL_MATRIX[3].xyz; float big = length(MODEL_MATRIX[0].xyz); mid += vec3(sin(TIME * 0.11 + how.x * 40.0), 0.6 * sin(TIME * 0.083 + how.x * 71.0), cos(TIME * 0.097 + how.x * 23.0)) * big * 0.10;
	vec4 v = VIEW_MATRIX * vec4(mid, 1.0); off = -v.z; float a = (how.x - 0.5) * 5.0 + TIME * 0.018 * (how.y - 0.5); vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; v.xy += q * big; POSITION = PROJECTION_MATRIX * v; NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0; float round_ = 1.0 - smoothstep(0.25, 1.0, length(p)); vec2 q = UV * 0.62 + how.x * vec2(3.7, 9.1); vec3 a = texture(billow, q + TIME * vec2(0.006, -0.009) * (0.5 + how.y)).rgb; float n = a.r * 0.6 + texture(billow, q * 2.1 - TIME * vec2(0.011, 0.004) + a.g * 0.08).g * 0.4;
	float there = clamp(round_ * 1.9 - (1.0 - n) * 1.05, 0.0, 1.0); there *= there * (3.0 - 2.0 * there);
	vec3 c = mix(vec3(0.020, 0.016, 0.032), vec3(0.105, 0.088, 0.165), n); c += vec3(0.20, 0.18, 0.34) * how.w * clamp(-p.y * 0.55 + 0.35, 0.0, 1.0) * n; c = mix(c, c * vec3(1.5, 1.05, 0.8), warm);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ALPHA = there * how.z * smoothstep(3.5, 9.0, off);
}
