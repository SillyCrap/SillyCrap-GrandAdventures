shader_type spatial;
// Worker bees, going about it: each flies between two of the [stops], hangs about there, and goes back. It's all sums, nothing's moved by a script.
// UV as in tiny_bee.gdshader. INSTANCE_CUSTOM: (from, to: which stop, 0..1; how fast; a die).
render_mode cull_disabled, diffuse_burley;
uniform vec3 stops[8];
uniform int many = 8;
varying float wing;
vec3 where(float t, vec3 a, vec3 b, float d) {
	float u = abs(fract(t) * 2.0 - 1.0); float go = smoothstep(0.16, 0.84, u); vec3 p = mix(a, b, go); p.y += 4.5 * sin(go * 3.14159) * (0.4 + d); float loose = 0.7 + 1.4 * sin(go * 3.14159);
	return p + vec3(sin(t * 61.0 + d * 9.0) + 0.5 * sin(t * 143.0), 0.7 * sin(t * 83.0 + d * 5.0), cos(t * 53.0 + d * 7.0)) * loose * (0.6 + d * 0.8);
}
void vertex() {
	wing = abs(UV.x); vec3 v = VERTEX; if (wing > 0.5) v.y += sin(TIME * 150.0 + INSTANCE_CUSTOM.w * 40.0) * 0.09 * UV.y;
	int i = int(INSTANCE_CUSTOM.x * float(many)); int j = int(INSTANCE_CUSTOM.y * float(many)); float d = INSTANCE_CUSTOM.w; float t = TIME * mix(0.016, 0.034, INSTANCE_CUSTOM.z) + d * 17.0;
	vec3 at = where(t, stops[i], stops[j], d); vec3 way = where(t + 0.0006, stops[i], stops[j], d) - at; way = normalize(way + vec3(0.0001, 0.0, 0.0)); vec3 side = normalize(cross(way, vec3(0.0, 1.0, 0.0))); vec3 up = cross(side, way); float big = (2.0 + 1.0 * d) * smoothstep(2.0, 5.5, distance(at, (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz));      // (they keep out of your face)
	VERTEX = at + (side * v.x + up * v.y - way * v.z) * big; NORMAL = normalize(side * NORMAL.x + up * NORMAL.y - way * NORMAL.z);
}
void fragment() {
	float far_ = smoothstep(9.0, 26.0, -VERTEX.z);                              // (from over there you don't see stripes, only a brown and gold bee: otherwise it falls to bits)
	vec3 c = mix(vec3(0.95, 0.62, 0.08), vec3(0.20, 0.11, 0.045), smoothstep(0.42, 0.52, fract(UV.y * 3.2 + 0.25)) * step(0.22, UV.y)); c = mix(c, vec3(0.26, 0.15, 0.06), step(UV.y, 0.2)); c = mix(c, vec3(0.74, 0.46, 0.09), far_); c = mix(c, mix(vec3(0.80, 0.80, 0.76), vec3(0.50, 0.42, 0.30), far_), step(0.5, wing));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = 0.6; EMISSION = ALBEDO * (wing > 0.5 ? 0.35 : 0.22);
}
