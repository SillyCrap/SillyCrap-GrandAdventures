shader_type spatial;
// Ice that's hung or frozen where it fell. COLOR: dice, how high up it (1 at the top), how thick.
render_mode diffuse_burley, cull_back;
varying highp vec3 at;
varying vec3 lay;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(lay); highp float across = at.x * 0.8 + at.z * 0.6 + COLOR.r * 9.0; float far = max(length(dFdx(at)), length(dFdy(at)));
	float ribs = vn(vec2(across * 7.0, at.y * 0.8)), fine = vn(vec2(across * 23.0, at.y * 3.1)); float cloud = vn(vec2(across * 1.6, at.y * 1.1 + 4.0));
	float frost = clamp(smoothstep(0.35, 0.8, cloud * 0.6 + ribs * 0.4 + 0.25 * COLOR.g + 0.3 * n.y) + 0.25 * (fine - 0.5) * (1.0 - smoothstep(0.03, 0.12, far)), 0.0, 1.0);
	vec3 col = mix(mix(vec3(0.33, 0.52, 0.62), vec3(0.50, 0.69, 0.77), ribs), vec3(0.72, 0.79, 0.84), frost); col = mix(vec3(0.62, 0.76, 0.83), col, mix(0.4, 1.0, COLOR.b));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); col = mix(col, vec3(0.78, 0.89, 0.95), rim * 0.55);
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ROUGHNESS = mix(0.16, 0.7, frost); SPECULAR = mix(0.7, 0.35, frost); EMISSION = (OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2))) * 0.06;
}
