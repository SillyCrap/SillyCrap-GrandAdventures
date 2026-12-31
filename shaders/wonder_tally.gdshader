shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The courtroom under Wonderland (scripts/world/wonder_court.gd): old plaster over panelling, and all over it somebody's been counting. Or its floor. UV: in metres. COLOR.a: how dirty, COLOR.r: how much counting's been done there.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform vec4 plaster = vec4(0.300, 0.310, 0.270, 1.0);
uniform vec4 panel = vec4(0.150, 0.080, 0.062, 1.0);
uniform float dado = 2.4;                                             // how high the panelling goes
uniform bool floor_ = false;
uniform float dawn = 0.0;
varying vec3 at;

float dice(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float line(vec2 p, vec2 a, vec2 b, float w) { vec2 d = b - a; float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * t) - w * (0.6 + 0.4 * sin(t * 3.0)); }

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 u = UV; float soft = max(fwidth(u.x), fwidth(u.y)) + 1e-5, big = texture(dust, u * 0.045).r, mid = texture(dust, u * 0.17 + 0.3).r, fine = texture(dust, u * 0.9).r; vec3 c; float rough = 0.9, bump = 0.0;
	if (floor_) {
		vec2 s = u / vec2(1.7, 1.15); s.x += 0.5 * mod(floor(s.y), 2.0) + 0.16 * dice(vec2(floor(s.y), 3.0)); vec2 cell = floor(s), f = (fract(s) - 0.5) * vec2(1.7, 1.15); float d = dice(cell), gap = min(0.85 - abs(f.x), 0.575 - abs(f.y)) - 0.012 - 0.03 * (mid - 0.5), seam = 1.0 - smoothstep(0.0, 0.02 + soft * 1.5, gap);
		c = vec3(0.205, 0.198, 0.200) * (0.72 + 0.5 * d) * (0.7 + 0.6 * mid); c = mix(c, c * vec3(1.18, 1.0, 0.86), step(0.7, dice(cell + 9.0))); c *= 0.75 + 0.5 * fine; c = mix(c, vec3(0.028, 0.026, 0.028), seam); rough = mix(0.55, 0.95, max(seam, smoothstep(0.35, 0.7, mid)));
		float crack = abs(texture(dust, u * 0.11 + d).r - 0.5) / (length(vec2(dFdx(texture(dust, u * 0.11 + d).r), dFdy(texture(dust, u * 0.11 + d).r))) + 1e-5) * soft; c *= mix(1.0, 0.45, (1.0 - smoothstep(0.006, 0.014 + soft, crack)) * step(0.72, d));
	} else {
		float up = u.y; c = plaster.rgb * (0.72 + 0.42 * big + 0.24 * mid); c = mix(c, c * vec3(0.62, 0.72, 0.60), smoothstep(0.50, 0.72, big) * 0.8); c = mix(c, vec3(0.34, 0.20, 0.14) * (0.6 + 0.6 * fine), smoothstep(0.71, 0.75, mid + 0.10 * fine));   // (damp; and where it's come off, brick)
		// counting. Four and one across, over and over
		vec2 g = u / vec2(0.70, 0.56); g.x += dice(vec2(floor(g.y), 1.0)); vec2 cell = floor(g); float d = dice(cell), m = 9.0; vec2 p = ((fract(g) - 0.5) + vec2(dice(cell + 3.0) - 0.5, dice(cell + 5.0) - 0.5) * vec2(0.20, 0.26)) * vec2(0.70, 0.56) * (1.0 + 0.45 * dice(cell + 8.0)); p = mat2(vec2(1.0, 0.30 * (d - 0.5)), vec2(-0.30 * (d - 0.5), 1.0)) * p;
		for (int k = 0; k < 4; k++) { float e = dice(cell + float(k) * 3.1); if (d > 0.90 && k > 1) break; float x = (float(k) - 1.5) * 0.095; m = min(m, line(p, vec2(x + 0.02 * (e - 0.5), -0.13 - 0.02 * e), vec2(x + 0.03 * (e - 0.5), 0.13 + 0.02 * e), 0.007)); }
		if (d < 0.86) m = min(m, line(p, vec2(-0.22, -0.09), vec2(0.21, 0.10), 0.007));
		float here = step(1.0 - COLOR.r * (0.15 + 1.5 * smoothstep(0.40, 0.62, texture(dust, cell * 0.031).r)), dice(cell + 40.0)) * smoothstep(dado, dado + 0.5, up); float cut = (1.0 - smoothstep(0.0, 0.006 + soft, m)) * here, lip = (1.0 - smoothstep(0.004, 0.022 + soft, m)) * here; c = mix(c, vec3(0.52, 0.50, 0.42), lip * 0.55); c = mix(c, vec3(0.055, 0.045, 0.040), cut * 0.9);
		// the panelling
		float wood = 1.0 - smoothstep(dado - soft, dado + soft, up); vec2 q = vec2(mod(u.x, 1.5) - 0.75, up - dado * 0.5); vec2 b = abs(q) - vec2(0.55, dado * 0.5 - 0.30); float e = max(b.x, b.y); float mould = smoothstep(0.045 + soft, 0.0, abs(e)); float grain = texture(dust, u * vec2(2.2, 0.16)).r;
		vec3 w = panel.rgb * (0.55 + 0.9 * grain) * (0.85 + 0.3 * mid) * (e < 0.0 ? 0.82 : 1.0); w += vec3(0.10, 0.055, 0.035) * mould * (0.5 + 0.5 * sign(-e * q.y)); w *= mix(1.0, 0.35, smoothstep(0.02 + soft, 0.0, abs(e + 0.05))); c = mix(c, w, wood); rough = mix(0.92, 0.48, wood);
		float rail = 1.0 - smoothstep(0.05, 0.05 + soft, abs(up - dado)); c = mix(c, vec3(0.20, 0.115, 0.080) * (0.7 + 0.6 * grain), rail);
		c *= mix(0.45, 1.0, smoothstep(0.0, 0.7, up));
	}
	c *= 1.0 - 0.62 * COLOR.a * smoothstep(0.15, 0.75, mid + 0.25 * big); c = mix(c, c * vec3(1.25, 1.02, 0.80), dawn * 0.6);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = rough; SPECULAR = 0.35;
}
