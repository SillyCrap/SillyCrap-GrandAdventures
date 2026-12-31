shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Jelly (scripts/world/wonder_red.gd): light goes into it and comes out somewhere else, there are bubbles in it and something you'd rather not make out, and it hasn't quite stopped wobbling.
uniform vec4 deep = vec4(0.24, 0.012, 0.030, 1.0);
uniform vec4 thin = vec4(0.86, 0.10, 0.12, 1.0);
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
varying vec3 own;

void vertex() {
	own = VERTEX; float up = max(VERTEX.y, 0.0); float t = TIME + dot(MODEL_MATRIX[3].xyz, vec3(0.7, 0.0, 0.3)); VERTEX.x += up * up * 0.012 * sin(t * 2.3); VERTEX.z += up * up * 0.010 * sin(t * 2.9 + 1.0);
}

void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim = pow(1.0 - face, 2.2); vec3 into = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz; float high = clamp(own.y / 2.8, 0.0, 1.0);
	float spots = 0.0, inside = 0.0;
	for (int k = 0; k < 3; k++) { vec3 q = own + into * (0.25 + 0.45 * float(k)); vec2 g = vec2(atan(q.x, q.z) * 4.0, q.y * 2.6) + float(k) * 3.7; vec2 c = floor(g), f = fract(g) - 0.5; float d = fract(sin(dot(c, vec2(12.99, 78.23))) * 43758.5); spots += smoothstep(0.05 + 0.10 * d, 0.02, abs(length(f - (vec2(d, fract(d * 7.0)) - 0.5) * 0.5) - 0.09 * d - 0.04)) * step(0.62, d) * (0.7 - 0.2 * float(k)); inside += texture(dust, q.xz * 0.16 + q.y * 0.21).r / 3.0; }
	vec3 c = mix(deep.rgb, thin.rgb, clamp(0.16 + 0.50 * rim + 0.30 * high - 0.55 * smoothstep(0.50, 0.70, inside) * face, 0.0, 1.0)); c += thin.rgb * spots * 0.30;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c, vec3(0.0)), vec3(2.2)); vec3 e = c * (0.16 + 0.42 * rim); EMISSION = OUTPUT_IS_SRGB ? e : pow(max(e, vec3(0.0)), vec3(2.2)) * 1.4; ROUGHNESS = 0.07; SPECULAR = 0.75;
}
