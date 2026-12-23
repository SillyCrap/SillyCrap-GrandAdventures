shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, shadows_disabled;
// The cloud that lies in the bowl of peaks, for everybody who hasn't come in by the gate (scripts/world/hollow_cloud.gd). Ordinary mountain cloud... but there's something
// golden under it. UV.x is how shut in a spot is (tools/land/sculpt_cloud.py).
global uniform float window_dusk;
uniform vec3 gold_at;                    // in the world
varying vec3 at;
varying vec3 n;
void vertex() {
	if (!(dot(NORMAL, NORMAL) > 0.01)) NORMAL = vec3(0.0, 1.0, 0.0);
	vec3 own = MODEL_MATRIX[3].xyz; float dice = fract(sin(dot(own.xz, vec2(12.9, 78.2))) * 43758.5);
	VERTEX += NORMAL * 0.022 * (sin(VERTEX.x * 4.1 + VERTEX.y * 3.3 + TIME * 0.35 + dice * 6.3) + 0.6 * sin(VERTEX.z * 5.7 - VERTEX.y * 2.9 - TIME * 0.27 + dice * 11.0)); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = mat3(MODEL_MATRIX) * NORMAL; n = n / max(length(n), 1e-5) + vec3(0.0, 0.45, 0.0);
}
void fragment() {
	NORMAL = (VIEW_MATRIX * vec4(dot(n, n) > 1e-4 ? normalize(n) : vec3(0.0, 1.0, 0.0), 0.0)).xyz; float fold = clamp(UV.x, 0.0, 1.0) * mix(1.0, 0.6, smoothstep(40.0, 160.0, length(VERTEX))); vec3 c = mix(vec3(0.95, 0.955, 0.965), vec3(0.66, 0.70, 0.80), smoothstep(0.1, 0.95, fold)); vec3 d = at - gold_at; float near = exp(-dot(d.xz, d.xz) / 760.0);
	c = mix(c, vec3(1.0, 0.86, 0.60), near * 0.85); vec3 e = vec3(1.0, 0.60, 0.16) * near * (0.20 + 0.75 * fold) * mix(0.55, 1.0, window_dusk) * (0.88 + 0.12 * sin(TIME * 0.7));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); EMISSION = OUTPUT_IS_SRGB ? e : pow(e, vec3(2.2)) * 1.6; ROUGHNESS = 1.0;
}
