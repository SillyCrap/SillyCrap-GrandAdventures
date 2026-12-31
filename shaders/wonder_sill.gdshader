shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// The light that comes out under a shut door, on the ground in front of it: 1 wide and 1 deep, the door along UV.y = 0. Somebody's standing on the other side of it. Their feet have got fingers.
uniform float much = 1.0;                                      // how bright (nothing: the door's open, or nobody's in)
uniform float stands = 0.5;                                    // where they are, along the door
uniform float apart = 0.10;                                    // half the way from one foot to the other
uniform vec3 tint = vec3(1.0, 0.60, 0.26);

float foot(vec2 p, float at, float side) {
	float x = (p.x - at) / (1.0 + p.y * 1.4), soft = 0.010 + 0.10 * p.y, palm = 1.0 - smoothstep(0.052 - soft * 0.4, 0.052 + soft, abs(x)), dark = palm;
	for (int k = 0; k < 4; k++) { float f = (float(k) - 1.5) * 0.040 + side * 0.006; dark = max(dark, (1.0 - smoothstep(0.011, 0.011 + soft * 0.7, abs(x - f * 1.45))) * 0.8); }
	return dark * (1.0 - smoothstep(0.20, 0.95, p.y));
}

void fragment() {
	vec2 p = UV; float wide = 1.0 - smoothstep(0.36 + 0.10 * p.y, 0.50, abs(p.x - 0.5)), far = pow(1.0 - clamp(p.y, 0.0, 1.0), 3.2) + 0.55 * smoothstep(0.055, 0.0, p.y);
	float dark = max(foot(p, stands - apart, -1.0), foot(p, stands + apart, 1.0)), flick = 0.90 + 0.07 * sin(TIME * 7.3) + 0.05 * sin(TIME * 17.9 + 1.0);
	vec3 c = tint * wide * far * (1.0 - dark * 0.94) * flick * much; ALBEDO = OUTPUT_IS_SRGB ? c * 0.62 : pow(c, vec3(1.8)) * 0.9; ALPHA = 1.0;
}
