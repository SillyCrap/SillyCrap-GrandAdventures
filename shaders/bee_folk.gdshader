shader_type spatial;
// A little bee of Bee-lantis: velvet body, stripes, big shiny eyes that blink, and whatever it's carrying.
render_mode diffuse_burley;
#include "res://shaders/bee_folk.gdshaderinc"
void vertex() { NOTE move(VERTEX, NORMAL, UV, UV2, INSTANCE_CUSTOM); }
float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	int what = int(part + 0.5);                    // (in between two corners it is never quite a whole number)
	if (-VERTEX.z < 1.3 && grain(FRAGCOORD.xy) > (-VERTEX.z - 0.5) / 0.8) discard;                    // (one that flies into your face isn't there)
	vec3 c = vec3(0.93, 0.66, 0.20); float rough = 0.85; float velvet = 1.0; float glow = 0.0; float round_ = atan(mine.x, mine.y);
	float fuzz = grain(vec2(round_ * 22.0, along_ * 60.0)); float near = 1.0 - smoothstep(4.0, 14.0, -VERTEX.z);
	if (what == 0) c = mix(vec3(0.98, 0.80, 0.40), vec3(0.90, 0.60, 0.17), smoothstep(0.2, 0.9, along_)) * (1.0 - 0.16 * fuzz * near);
	else if (what == 1) { float s = along_ * 4.2 + 0.10 * (fuzz - 0.5) * near; float band = smoothstep(0.44, 0.56, abs(fract(s) - 0.5) * 2.0); c = mix(vec3(0.24, 0.12, 0.05), vec3(0.97, 0.68, 0.17), band); c = mix(c, vec3(0.24, 0.12, 0.05), smoothstep(0.90, 0.95, along_)); c *= 1.0 - 0.12 * fuzz * near; }
	else if (what == 2) c = vec3(0.95, 0.72, 0.30) * (1.0 - 0.10 * fuzz * near);
	else if (what == 3) { bool lid = shut > 0.5 || fract(TIME * (0.16 + 0.08 * dice) + dice * 7.0) < 0.022; c = lid ? vec3(0.80, 0.53, 0.18) : mix(vec3(0.05, 0.025, 0.02), vec3(0.34, 0.15, 0.05), smoothstep(0.35, 0.95, along_)); rough = lid ? 0.8 : 0.06; velvet = lid ? 0.6 : 0.0; if (lid && abs(along_ - 0.62) < 0.05) c = vec3(0.16, 0.08, 0.04); }
	else if (what == 4) { bool lid = shut > 0.5 || fract(TIME * (0.16 + 0.08 * dice) + dice * 7.0) < 0.022; if (lid) discard; c = vec3(1.0); glow = 0.6; velvet = 0.0; }
	else if (what == 6) { c = vec3(0.19, 0.10, 0.05); velvet = 0.4; rough = 0.6; }
	else if (what == 7) { c = vec3(0.96, 0.52, 0.40); velvet = 0.6; }
	else if (what == 8) { c = mix(vec3(0.90, 0.76, 0.46), vec3(0.72, 0.54, 0.26), step(0.55, fract(along_ * 7.0)) * near); velvet = 0.2; }
	else if (what == 9) { c = mix(vec3(0.50, 0.30, 0.15), vec3(0.36, 0.20, 0.10), step(0.86, fract(round_ * 3.0))); velvet = 0.0; rough = 0.7; }
	else if (what == 10) { c = vec3(1.0, 0.62, 0.10); velvet = 0.0; rough = 0.07; glow = 0.28; }
	else if (what == 11) { c = mix(vec3(0.98, 0.46, 0.14), vec3(1.0, 0.80, 0.42), 0.5 + 0.5 * cos(along_ * 6.28)); velvet = 0.0; glow = 0.55 + 1.6 * window_dusk; }
	else if (what == 12) { c = mix(vec3(0.86, 0.70, 0.38), vec3(0.60, 0.42, 0.18), fuzz); velvet = 0.0; }
	else if (what == 13) { float d = fract(dice * 5.0); c = d < 0.25 ? vec3(0.78, 0.17, 0.12) : d < 0.5 ? vec3(0.16, 0.50, 0.50) : d < 0.75 ? vec3(0.93, 0.88, 0.76) : vec3(0.42, 0.20, 0.46); velvet = 0.5; }
	else if (what == 14) { c = vec3(0.94, 0.90, 0.80); velvet = 0.0; }
	else if (what == 15) { c = vec3(1.0, 0.36, 0.08); glow = 1.6; velvet = 0.0; }
	vec3 lin = pow(c, vec3(2.2)); ALBEDO = OUTPUT_IS_SRGB ? c : lin; ROUGHNESS = rough; SPECULAR = rough < 0.2 ? 0.7 : 0.25;
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2) * velvet;
	EMISSION = (OUTPUT_IS_SRGB ? c : lin) * (glow + 0.10) + (OUTPUT_IS_SRGB ? vec3(1.0, 0.86, 0.56) * 0.42 : vec3(1.0, 0.71, 0.27) * 0.42) * edge * mix(1.0, 0.35, window_dusk);
}
