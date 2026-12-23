// The air over Bee-lantis, shared by its sky, its clouds and the haze over the mountain behind it, so that they run into one another without a seam.
// Colours are written the way they come out on the screen (sRGB): paint() last.
global uniform float window_dusk;                       // 0 day .. 1 the lamps are lit
const vec3 BEE_SUN = vec3(-0.858, 0.400, -0.322);       // low on the left, as you come out of the cave

// What to give so that it comes out as [c] after the game's own film curve (main.gd: filmic, exposure 0.85, white 6).
vec3 paint(vec3 c) {
	if (isnan(c.r + c.g + c.b)) c = vec3(0.96, 0.87, 0.70);
	c = clamp(c, vec3(0.0), vec3(1.0));
	vec3 y = pow(min(c, vec3(0.965)), vec3(2.2)) * 0.8462 + 0.03333;      // (the curve at white, and its foot)
	const float fa = 0.88; const float fb = 0.6; const float fc = 0.06; const float fd = 0.002; const float fe = 0.06;
	vec3 a = fa * (1.0 - y); vec3 b = fc - y * fb; vec3 k = fd - y * fe;
	vec3 out_ = max((-b + sqrt(max(b * b - 4.0 * a * k, vec3(0.0)))) / (2.0 * a) / 0.85, vec3(0.0));
	return OUTPUT_IS_SRGB ? pow(out_, vec3(0.4545)) : out_;                // (phones take it already coded, and brighter than 1 as well)
}

// The air itself, that way, with nothing in it.
vec3 bee_air(vec3 d) {
	float up = max(d.y, 0.0); float s = max(dot(d, BEE_SUN), 0.0);
	vec3 c = mix(vec3(0.975, 0.880, 0.715), vec3(0.900, 0.895, 0.790), smoothstep(0.0, 0.20, up));
	c = mix(c, vec3(0.560, 0.785, 0.770), smoothstep(0.10, 0.44, up)); c = mix(c, vec3(0.255, 0.560, 0.640), smoothstep(0.36, 0.95, up));
	c = mix(c, vec3(1.0, 0.930, 0.720), 0.60 * pow(s, 9.0)); c = mix(c, vec3(1.0, 0.975, 0.880), 0.9 * pow(s, 90.0));
	vec3 n = mix(vec3(0.560, 0.390, 0.330), vec3(0.290, 0.270, 0.390), smoothstep(0.0, 0.22, up)); n = mix(n, vec3(0.085, 0.120, 0.240), smoothstep(0.12, 0.7, up));
	n = mix(n, vec3(0.760, 0.480, 0.300), 0.45 * pow(s, 4.0) * (1.0 - smoothstep(0.1, 0.6, up)));
	return mix(c, n, window_dusk);
}

// Something [far] off that way, through all that air.
vec3 bee_haze(vec3 c, vec3 d, float far, float thick) { return mix(c, bee_air(vec3(d.x, abs(d.y) * 0.35, d.z)), (1.0 - exp(-far / 165.0)) * thick); }
