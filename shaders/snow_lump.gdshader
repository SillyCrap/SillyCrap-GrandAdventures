shader_type spatial;
// A lump of packed snow. (Snowballs: scripts/snow)
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
varying vec3 own;
float h1(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { own = VERTEX; }
void fragment() {
	float near = 1.0 - smoothstep(0.02, 0.08, length(dFdx(own))); float a = vn(own * 4.0 + 20.0), b = vn(own * 13.0 + 50.0), c = vn(own * 34.0 + 90.0); vec3 g = vec3(vn(own * 13.0 + vec3(50.6, 50.0, 50.0)) - b, vn(own * 13.0 + vec3(50.0, 50.6, 50.0)) - b, vn(own * 13.0 + vec3(50.0, 50.0, 50.6)) - b); vec3 n = normalize(NORMAL - (VIEW_MATRIX * MODEL_MATRIX * vec4(g, 0.0)).xyz / length(MODEL_MATRIX[0].xyz) * 0.9 * near); NORMAL = n;
	vec3 col = mix(vec3(0.60, 0.66, 0.74), vec3(0.745, 0.755, 0.775), clamp(0.25 + 0.5 * a + 0.5 * b, 0.0, 1.0)); col *= 1.0 + 0.10 * (c - 0.5) * near; col *= vec3(0.865, 0.90, 0.95); ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ROUGHNESS = 0.75; SPECULAR = 0.3; BACKLIGHT = vec3(0.02, 0.025, 0.035);
}
