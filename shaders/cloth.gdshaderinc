// What cloth's made of, out of nothing but numbers: thread by thread close to, and calm from far off. Used by quilt.gdshader (every patch its own) and silk.gdshader (one piece).
// cloth_print(kind, p, a, b, dice, px, up, sheen) -> its colour at p (metres along the cloth). a, b: its two dyes. px: metres to a pixel. up: how raised it is (metres). sheen: 0 wool .. 1 silk.
// Kinds: 0 plain linen  1 ticking  2 gingham  3 spots  4 waves  5 coins  6 blossom  7 comb, and a bee here and there  8 cord  9 velvet  10 diamonds  11 zigzag
float c1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float cn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(c1(i), c1(i + vec2(1, 0)), f.x), mix(c1(i + vec2(0, 1)), c1(i + vec2(1, 1)), f.x), f.y); }
float cf(highp vec2 p) { return cn(p) * 0.55 + cn(p * 2.1 + 7.0) * 0.30 + cn(p * 4.3 + 19.0) * 0.15; }
float line_(float d, float half_, float px) { return 1.0 - smoothstep(half_ - px * 0.7, half_ + px * 0.7, abs(d)); }
vec3 cloth_print(int kind, highp vec2 p, vec3 a, vec3 b, float dice, float px, out float up, out float sheen) {
	up = 0.0; sheen = 0.12; vec3 col = a; float ink = 0.0;
	if (kind == 1) { float t = mod(p.x, 0.14) - 0.07; ink = max(line_(t, 0.018, px), max(line_(abs(t) - 0.036, 0.004, px), line_(abs(t) - 0.050, 0.002, px))); }
	else if (kind == 2) { vec2 t = abs(fract(p / 0.13) - 0.5) * 0.13; ink = 0.5 * line_(t.x, 0.0325, px) + 0.5 * line_(t.y, 0.0325, px); }
	else if (kind == 3) { vec2 q = p / 0.115; q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = (fract(q) - 0.5) * 0.115; ink = line_(length(f), 0.021 + 0.006 * c1(floor(q)), px); }
	else if (kind == 4) {                                                          // waves, one behind another
		float r = 0.115; highp vec2 q = p; float best = 0.0; float row = floor(q.y / (r * 0.5));
		for (int k = 1; k >= -1; k--) { float w = row + float(k); vec2 f = vec2(mod(q.x + 0.5 * r * 2.0 * mod(w, 2.0), 2.0 * r) - r, q.y - w * r * 0.5); float d = length(f); if (d < r) { best = max(line_(d - r * 0.95, r * 0.05, px), max(line_(d - r * 0.70, r * 0.05, px), max(line_(d - r * 0.45, r * 0.05, px), line_(d, r * 0.18, px)))); } }
		ink = best; }
	else if (kind == 5) { vec2 f = mod(p, 0.15) - 0.075; float d = 1.0; for (int k = 0; k < 4; k++) { vec2 at = vec2(k < 2 ? -0.075 : 0.075, k == 0 || k == 2 ? -0.075 : 0.075); d = min(d, abs(length(f - at) - 0.075)); } ink = max(line_(d, 0.0055, px), line_(max(abs(f.x), abs(f.y)), 0.010, px)); }
	else if (kind == 6) {                                                          // plum blossom, scattered
		highp vec2 cell = floor(p / 0.24); vec2 own = vec2(c1(cell + dice * 9.0), c1(cell + 31.0)); vec2 f = (fract(p / 0.24) - 0.5) * 0.24 - (own - 0.5) * 0.09; float turn = own.x * 6.3; float d = length(f), an = atan(f.y, f.x) + turn; float r = 0.050 * (0.72 + 0.30 * abs(cos(an * 2.5)));
		ink = step(0.22, own.y) * (1.0 - smoothstep(r - px, r + px, d)); up = ink * 0.0009; b = mix(b, b * 0.45 + vec3(0.25, 0.10, 0.02), line_(d, 0.011, px) + 0.35 * smoothstep(0.018, 0.0, d)); }
	else if (kind == 7) {                                                          // comb, stitched
		vec2 R = vec2(1.0, 1.7320508); highp vec2 q = p / 0.12; vec2 g = mod(q, R) - R * 0.5, h = mod(q - R * 0.5, R) - R * 0.5; vec2 f = dot(g, g) < dot(h, h) ? g : h; highp vec2 id = floor((q - f) * 4.0 + 0.5); f = abs(f); float e = 0.5 - max(f.x, dot(f, vec2(0.5, 0.8660254))); ink = line_(e, 0.045, px / 0.12);
		if (c1(id + dice * 50.0) > 0.80) { vec2 t = dot(g, g) < dot(h, h) ? g : h; float body = length(t / vec2(0.115, 0.20)); float wing = min(length((vec2(abs(t.x), t.y) - vec2(0.17, 0.07)) / vec2(0.15, 0.085)), 9.0); float pp = px / 0.12; float in_ = 1.0 - smoothstep(1.0 - pp * 6.0, 1.0 + pp * 6.0, body); a = mix(a, vec3(0.78, 0.76, 0.68), (1.0 - smoothstep(0.85, 1.1, wing)) * 0.85); a = mix(a, mix(vec3(0.82, 0.50, 0.08), vec3(0.03, 0.02, 0.015), step(0.5, fract(t.y * 7.5 + 0.2))), in_); up = in_ * 0.0012; } col = a; }
	else if (kind == 8) { float t = abs(fract(p.x / 0.022) - 0.5) * 2.0; float seen = 1.0 - smoothstep(0.004, 0.012, px); up = 0.0022 * (1.0 - t * t) * seen; col = a * mix(0.85, 0.55 + 0.55 * (1.0 - t * t), seen); sheen = 0.45; }
	else if (kind == 9) { float nap = cf(p * 5.0 + dice * 20.0); col = a * (0.70 + 0.55 * nap); sheen = 0.85; }
	else if (kind == 10) { vec2 q = vec2(p.x + p.y * 0.62, p.x - p.y * 0.62) / 0.19; vec2 f = abs(fract(q) - 0.5); float on = mod(floor(q.x) + floor(q.y), 2.0); float soft = clamp((0.5 - max(f.x, f.y)) * 0.19 / px + 0.5, 0.0, 1.0); ink = mix(0.5, on, soft); }
	else if (kind == 11) { float jit = 0.006 * (c1(vec2(floor(p.x / 0.007), dice)) - 0.5); float t = p.y + jit + 0.05 * abs(fract(p.x / 0.17) - 0.5) * 2.0; float w = mod(t, 0.15); ink = max(line_(w - 0.04, 0.020, px), 0.65 * line_(w - 0.105, 0.007, px)); }
	col = mix(col, b, clamp(ink, 0.0, 1.0));
	if (kind != 8 && kind != 9) {                                                  // over one, under one; no two threads as thick, or dyed as well
		float seen = 1.0 - smoothstep(0.0022, 0.0070, px); highp vec2 t = p / 0.0085; vec2 f = fract(t) - 0.5; highp vec2 id = floor(t); float over = mod(id.x + id.y, 2.0); float round_ = 1.0 - 3.4 * (over > 0.5 ? f.y * f.y : f.x * f.x); float own = c1(over > 0.5 ? vec2(id.y, 3.0) : vec2(id.x, 71.0));
		col *= mix(1.0, (0.56 + 0.50 * round_) * (0.84 + 0.30 * own), seen); up += round_ * 0.0014 * seen; }
	return col;
}
