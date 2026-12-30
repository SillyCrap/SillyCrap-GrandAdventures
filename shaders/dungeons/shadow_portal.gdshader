shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The hole in a hidden gate: a funnel of black smoke going round and in, that you can look down into from either side. Depth-tested, no screen textures, no light of its own.
// (What it does to everything round it: scripts/dungeons/portal_pull.gd.)
uniform float pattern_seed = 0.0;
uniform vec2 opening = vec2(0.825, 1.175);      // half as wide and high as the way through, in metres
uniform float flash = 0.0;
uniform float surge = 0.0;
uniform int deep = 6;
uniform sampler2D billow : repeat_enable, filter_linear_mipmap;
varying vec3 spot;
varying vec3 eye;
const vec3 JADE = vec3(0.30, 0.98, 0.70);
const vec3 VIOLET = vec3(0.66, 0.24, 1.0);

void vertex() {
	spot = VERTEX;
	eye = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

vec3 lumps(float around, float in_, float seed) { return textureLod(billow, vec2(around, in_) + vec2(seed * 0.37, seed * 0.71), 0.6).rgb; }

uniform float framed = 0.0;      // 1: it stands in a doorway that hides its edges
float ridge(float v, float thin) { return pow(clamp(1.0 - abs(v * 2.0 - 1.0) * 1.12, 0.0, 1.0), thin); }

vec4 portal_sample(vec2 at, vec2 slope, float t, float seed) {
	vec2 q = at / opening; float a = atan(q.y, q.x + 0.000001) / 6.28318530718; vec2 q2 = abs(q);
	float r = pow(pow(q2.x, 2.7) + pow(q2.y, 2.7), 0.37037);          // (a doorway's no circle: it fills the corners a bit)
	float ln = log(max(length(q), 0.03));
	// the edge: torn along the way it turns, and always being torn somewhere else
	vec3 rag = lumps(a + 0.75 * ln + 0.030 * t, ln * 1.25 + 0.20 * t, seed);
	vec3 rag2 = lumps(a * 2.0 + 1.70 * ln + 0.055 * t, ln * 2.9 + 0.40 * t, seed + 2.0);
	vec3 rag3 = lumps(a * 3.0 + 2.60 * ln - 0.040 * t, ln * 4.6 + 0.62 * t, seed + 4.0);
	float torn = (rag.r - 0.5) * 0.46 + (rag2.r - 0.5) * 0.17 - 0.05 * surge;
	float edge = r + torn; float hole = 1.0 - smoothstep(0.88, 1.08, edge);
	// one side of it's jade and the other violet, and that goes round too
	float side = 0.5 + 0.5 * sin(a * 6.28318530718 + 1.9 * ln + 0.33 * t + seed + (rag.g - 0.5) * 3.4);
	vec3 tint = mix(VIOLET, JADE, smoothstep(0.22, 0.78, side));
	// down the funnel, one ring of smoke behind the other, each a bit narrower, faster and darker
	vec3 seen = vec3(0.0); float full = 0.0;
	for (int k = 0; k < deep; k++) {
		float f = float(k) * 5.0 / float(max(deep - 1, 1)); float d = 0.10 + 0.34 * f + 0.085 * f * f; float narrow = 1.0 / (1.0 + 0.42 * d);
		vec2 p = (at + slope * d) / opening / narrow; float ra = length(p); float an = atan(p.y, p.x + 0.000001) / 6.28318530718; float lr = log(max(ra, 0.03));
		vec3 n = lumps(an + 0.95 * lr + t * (0.050 + 0.020 * f), lr * 1.15 + t * (0.24 + 0.05 * f), seed + f * 1.7);
		vec3 m = lumps(an * 3.0 + 2.30 * lr + t * (0.09 + 0.02 * f), lr * 2.7 + t * (0.46 + 0.07 * f), seed + f * 2.9 + 5.0);
		float body = smoothstep(0.32, 0.80, n.r * 0.68 + m.r * 0.32 + 0.26 * smoothstep(0.45, 1.05, ra) - 0.10);
		float ring = smoothstep(0.22, 0.95, ra) * body * 0.88;
		float shade = 1.0 / (1.0 + 0.70 * f);
		vec3 smoke = mix(vec3(0.028, 0.014, 0.050), vec3(0.34, 0.23, 0.46), smoothstep(0.25, 0.95, (n.g * 0.65 + m.g * 0.35) * body)) * shade;
		// lit from the edge on its way in, and by lightning somewhere further down
		vec3 lamp = mix(VIOLET, JADE, smoothstep(0.25, 0.75, 0.5 + 0.5 * sin(an * 6.28318530718 + 1.9 * lr + 0.33 * t + seed + f * 0.8)));
		smoke += lamp * smoothstep(0.55, 1.10, ra) * body * 0.30 * shade;
		float beat = smoothstep(0.62, 0.95, fract(sin(floor(t * 2.3 + f * 1.3) * 12.9898 + f * 78.2 + seed) * 43758.5453)) * (1.0 - fract(t * 2.3 + f * 1.3));
		smoke += lamp * (ridge(m.b, 7.0) * smoothstep(0.25, 0.80, ra) * (0.20 + 1.4 * beat) + 0.13 * beat * body + flash * 0.30 * body) * shade;
		seen += (1.0 - full) * ring * smoke; full += (1.0 - full) * ring;
	}
	vec3 c = seen + (1.0 - full) * mix(vec3(0.006, 0.003, 0.012), vec3(0.24, 0.72, 0.60), 0.30 * surge);
	// the light along the edge: a soft band, threads drawn out round it, and where they cross the very edge they're white
	float band = smoothstep(0.52, 0.94, edge) * (1.0 - smoothstep(0.98, 1.22, edge));
	float skin = exp(-pow((edge - 0.975) / 0.050, 2.0));
	float thread = max(ridge(rag2.g, 6.0), 0.75 * ridge(rag3.g, 7.0));
	float bright = clamp(band * (0.20 + 0.85 * thread) + skin * (0.45 + 0.40 * rag3.r), 0.0, 1.0);
	c = mix(c, tint * (0.72 + 0.28 * rag2.r), bright); c = mix(c, vec3(0.93, 1.0, 0.98), clamp(skin * thread * 1.5 + skin * 0.14 + flash * bright * 0.35, 0.0, 0.92));
	// and dark smoke hanging in what's left of the doorway
	float haze = (1.0 - smoothstep(mix(0.98, 1.36, framed), mix(1.42, 1.95, framed), r + (rag.g - 0.5) * 0.4)) * (0.62 + 0.38 * smoothstep(0.35, 0.75, rag.r * 0.6 + rag2.r * 0.4));
	float over = max(hole * 0.99, clamp(bright, 0.0, 1.0)); vec3 dark = vec3(0.060, 0.038, 0.088) + tint * (0.07 + 0.22 * flash);
	float alpha = over + (1.0 - over) * haze * 0.94;
	return vec4(mix(dark, c, over / max(alpha, 0.001)), alpha);
}

void fragment() {
	vec3 ray = spot - eye; vec2 slope = ray.xy / max(abs(ray.z), 0.05); slope *= min(1.0, 1.5 / max(length(slope), 0.001));
	vec4 pixel = portal_sample(spot.xy, slope, TIME * (1.0 + surge), pattern_seed);
	vec2 rim = abs(UV * 2.0 - 1.0); pixel.a *= 1.0 - smoothstep(0.84, 0.995, max(rim.x, rim.y));      // (never the edge of a square)
	if (pixel.a < 0.004) discard;
	ALBEDO = OUTPUT_IS_SRGB ? pixel.rgb : pow(pixel.rgb, vec3(2.2)) * mix(1.0, 1.8, smoothstep(0.5, 0.95, max(pixel.r, pixel.g)));
	ALPHA = pixel.a;
}
