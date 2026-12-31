shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Eyes in the dark, and sometimes what's under them (scripts/world/wonder_dread.gd). One square each, 2.4 across, turned towards whoever they're looking at.
// INSTANCE_CUSTOM: how far open; where they look, across and up (-1..1); how much of a grin. COLOR: what colour they shine, and how much of them you see.
varying vec4 how;
varying vec4 shine;

void vertex() { how = INSTANCE_CUSTOM; shine = COLOR; }

// one eye round (0, 0), 1 wide either way: how much of it's there, and how bright
vec2 eye(vec2 p, float open, vec2 look, float side) {
	p.y -= 0.22 * p.x * side;                                       // (up at the outside)
	float lid = 0.62 * open * pow(max(1.0 - p.x * p.x, 0.0), 0.75), soft = fwidth(p.y) * 1.3 + 0.012;
	float here = smoothstep(-soft, soft, min(lid * 0.92 - p.y, p.y + lid * 0.80)) * step(abs(p.x), 1.0);
	vec2 q = p - look * vec2(0.42, 0.20); float iris = 1.0 - smoothstep(0.30, 0.62, length(q)), slit = 1.0 - smoothstep(0.045, 0.045 + soft, abs(q.x) - 0.075 * (1.0 - q.y * q.y * 3.0));
	return vec2(here, (0.30 + 0.90 * iris) * (1.0 - 0.96 * slit));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.4, -2.4), e = p - vec2(0.0, 0.42); float side = sign(e.x);
	vec2 a = eye((e - vec2(side * 0.56, 0.0)) / 0.42, how.x, how.yz, side);
	float seen = a.x, bright = a.y; vec3 c = shine.rgb;
	if (how.w > 0.01) {                                              // the grin: wider than a face has room for, and it comes from the middle outwards
		float x = p.x / 1.12, low = -0.98 + 0.86 * x * x, top = -0.66 + 0.62 * x * x, soft = fwidth(p.y) * 1.3 + 0.01;
		float there = smoothstep(-soft, soft, min(top - p.y, p.y - low)) * (1.0 - smoothstep(how.w - 0.04, how.w + 0.02, abs(x)));
		float n = x * 8.5 + 0.5, tooth = abs(fract(n) - 0.5) * 2.0, between = mix(low, top, 0.47) + 0.035 * (tooth - 0.5) * (mod(floor(n), 2.0) * 2.0 - 1.0);
		float gap = smoothstep(0.86, 0.98, tooth) + 1.0 - smoothstep(0.004, 0.018, abs(p.y - between)), root = smoothstep(0.0, 0.16, min(top - p.y, p.y - low));
		if (there > seen) { seen = there; bright = 0.95 * root * (1.0 - clamp(gap, 0.0, 1.0) * 0.9); c = mix(shine.rgb, vec3(1.0, 0.95, 0.80), 0.75); }
	}
	c *= bright; ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c, vec3(0.0)), vec3(2.2)) * 1.6; ALPHA = seen * shine.a;
}
