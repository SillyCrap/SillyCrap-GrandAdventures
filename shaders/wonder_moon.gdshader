shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, blend_mix;
// The moon, on its back. It's only when you've looked away and looked again that it's got teeth (scripts/world/wonder_smoke.gd).
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform float teeth = 0.0;                                      // 0: a moon. 1: a grin
uniform float eyes = 0.0;                                       // and the rest of it, how far open
uniform float shine = 1.0;

float eye(vec2 p, float open, float s, out float slit) { p.y -= 0.22 * p.x * s; float lid = 0.62 * open * pow(max(1.0 - p.x * p.x, 0.0), 0.75), soft = fwidth(p.y) * 1.5 + 0.01; slit = 1.0 - smoothstep(0.06, 0.10, abs(p.x) + 0.10 * p.y * p.y); return smoothstep(-soft, soft, min(lid * 0.92 - p.y, p.y + lid * 0.80)) * step(abs(p.x), 1.0); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(3.2, -3.2); p.y += 0.15; float d1 = length(p - vec2(0.0, 0.25)) - 0.95, d2 = 0.93 - length(p - vec2(0.0, 0.59)), d = max(d1, d2), soft = fwidth(p.x) * 1.5;
	float here = 1.0 - smoothstep(-soft, soft, d), pock = texture(dust, p * 0.35 + 0.2).r, fine = texture(dust, p * 1.3).r; vec3 c = mix(vec3(0.70, 0.70, 0.92), vec3(1.0, 0.98, 0.94), smoothstep(0.30, 0.62, pock * 0.7 + fine * 0.3));
	float a = atan(p.x, 0.62 - p.y), n = a * 7.0 + 0.5, k = abs(fract(n) - 0.5) * 2.0, mid = abs(d1 - d2 + 0.03 * (k - 0.5) * (mod(floor(n), 2.0) * 2.0 - 1.0)); float line = max(smoothstep(0.84, 0.95, k), 1.0 - smoothstep(0.010, 0.030, mid)); float root = smoothstep(0.0, 0.07, -d);
	c = mix(c, vec3(1.0, 0.95, 0.82) * (0.62 + 0.38 * root), teeth); c *= 1.0 - 0.90 * line * teeth;
	float halo = exp(-max(d, 0.0) * 3.6) * 0.34 * (1.0 - smoothstep(0.9, 1.55, length(p))); vec3 out_ = mix(vec3(0.42, 0.38, 0.72) , c, here); float much = max(here, halo);
	if (eyes > 0.01) {
		float s = sign(p.x), slit; float e = eye((p - vec2(s * 0.42, 0.62)) / 0.27, eyes, s, slit); vec3 gold = vec3(1.0, 0.70, 0.18) * (1.0 - 0.95 * slit); out_ = mix(out_, gold, e); much = max(much, e); float near = exp(-max(length((p - vec2(s * 0.42, 0.62)) / 0.27) - 0.7, 0.0) * 2.2) * 0.30 * eyes; out_ = mix(out_, vec3(1.0, 0.62, 0.16), (1.0 - much) * near); much = max(much, near);
	}
	out_ *= shine; ALBEDO = OUTPUT_IS_SRGB ? out_ : pow(max(out_, vec3(0.0)), vec3(2.2)) * 1.25; ALPHA = much;
}
