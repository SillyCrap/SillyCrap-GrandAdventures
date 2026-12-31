shader_type spatial;
render_mode unshaded, shadows_disabled;
// What's painted behind every judge there's ever been: the sea, with the sun about to come up. It's been about to for a very long time (scripts/world/wonder_court.gd). UV: metres, from the middle, up from the floor.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform float dawn = 0.0;
uniform float sun = 0.0;                                               // how high its middle is
uniform float dim = 1.0;

void fragment() {
	vec2 u = UV; float soft = max(fwidth(u.x), fwidth(u.y)) + 1e-5, big = texture(dust, u * 0.04).r, mid = texture(dust, u * 0.16).r, fine = texture(dust, u * 0.8).r; float up = u.y;
	vec3 night = mix(vec3(0.130, 0.190, 0.235), vec3(0.060, 0.075, 0.125), smoothstep(3.0, 14.0, up)), day = mix(vec3(1.00, 0.60, 0.26), vec3(0.62, 0.20, 0.20), smoothstep(3.0, 14.0, up)); vec3 c = mix(night, day, dawn); vec2 s = vec2(u.x, up - sun); float r = length(s), a = atan(s.y, s.x);
	c += vec3(0.95, 0.42, 0.12) * dawn * exp(-r * 0.20) * 0.9; float ray = smoothstep(-0.06, 0.06, sin(a * 18.0)); c = mix(c, c * vec3(1.18, 1.08, 0.92) + vec3(0.05, 0.02, 0.0), ray * dawn * 0.8); c = mix(c, c * 1.25, ray * (1.0 - dawn) * 0.35);
	// clouds, one line round each
	float cl = 9.0; for (int k = 0; k < 6; k++) { float f = float(k); vec2 m = vec2(-7.2 + 2.9 * f + 0.7 * sin(f * 5.0), 9.4 + 2.2 * sin(f * 2.3)); vec2 p = u - m; float d = min(length(p) - 0.62, min(length(p - vec2(0.75, -0.18)) - 0.46, min(length(p + vec2(0.78, 0.20)) - 0.42, max(abs(p.y + 0.42) - 0.16, abs(p.x) - 1.5)))); cl = min(cl, d); }
	c = mix(c, mix(vec3(0.150, 0.180, 0.225), vec3(1.0, 0.80, 0.55), dawn), (1.0 - smoothstep(0.0, soft, cl)) * 0.8); c = mix(c, mix(vec3(0.62, 0.47, 0.24), vec3(1.0, 0.90, 0.60), dawn), 1.0 - smoothstep(0.0, soft, abs(cl) - 0.025));
	// the sea: scales of it, ring in ring
	float sea = 4.2 + 0.25 * sin(u.x * 1.1); if (up < sea) { float row = floor((sea - up) / 0.55); float best = -1.0; vec3 w = vec3(0.0); for (int k = 1; k >= -1; k--) { float n = row + float(k); if (n < 0.0) continue; float x = u.x / 1.5 + 0.5 * mod(n, 2.0); vec2 p = vec2((fract(x) - 0.5) * 1.5, up - (sea - n * 0.55 - 0.78)); float d = length(p); if (d < 0.76) { float ring = abs(fract(d / 0.19) - 0.5); float l = 1.0 - smoothstep(0.07, 0.07 + soft * 6.0, ring - 0.0); w = mix(mix(vec3(0.080, 0.170, 0.205), vec3(0.42, 0.26, 0.26), dawn), mix(vec3(0.62, 0.60, 0.48), vec3(1.0, 0.86, 0.62), dawn), l * 0.75) * (0.75 + 0.35 * fract(n * 0.37)); best = 1.0; } } if (best > 0.0) c = w; }
	// it's lacquer, and it's old
	float crack = abs(texture(dust, u * 0.23 + 0.4).r - 0.5) + abs(fine - 0.5) * 0.05; c *= mix(0.75, 1.0, smoothstep(0.0, 0.006 + soft * 0.2, crack)); c *= (0.62 + 0.55 * mid) * (0.8 + 0.3 * big); c = mix(c, vec3(0.05, 0.045, 0.045), smoothstep(0.70, 0.75, mid + 0.08 * fine) * 0.55 * (1.0 - 0.5 * dawn));
	c *= mix(dim, 1.0, dawn); ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c, vec3(0.0)), vec3(2.2));
}
