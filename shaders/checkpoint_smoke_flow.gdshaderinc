// Shared local-space spine for solid-looking folds INSIDE the checkpoint vapor.
// Heights are normalized by the proxy height; drift and returned offsets are metres.
vec2 checkpoint_smoke_spine(float h, vec2 wind_m, float clock) {
	float phase = h * 12.4 - clock * 3.8;
	float swell = h * (.105 + .034 * sin(h * 6.7 - clock * 2.6));
	vec2 bend = wind_m * pow(max(0.0,h), 1.16);
	vec2 roll = vec2(sin(phase), cos(phase * .81 + 1.1)) * swell;
	return bend + roll;
}
