shader_type spatial;
// Lily pads, lotus leaves and lotus (scripts/liquid/lily_pads.gd says what UV and UV2 are). They ride the dents in the honey round them.
// INSTANCE_CUSTOM: dice, how old it is, dice.
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/liquid_rings.gdshaderinc"
uniform float rides = 1.0;
global uniform vec3 wind;
varying vec4 own;
varying highp vec3 at;
varying highp vec2 mid;
varying float size;
float ph(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float pn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(ph(i), ph(i + vec2(1, 0)), f.x), mix(ph(i + vec2(0, 1)), ph(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	highp vec3 root = MODEL_MATRIX[3].xyz; mid = root.xz; size = length(MODEL_MATRIX[0].xyz); own = rides > 0.5 ? INSTANCE_CUSTOM : vec4(ph(root.xz), 0.25 + 0.4 * ph(root.zx), 0.5, 1.0);
	if (rides > 0.5) {
		vec3 d = dents(root.xz); highp vec2 rel = VERTEX.xz - root.xz; float t = mod(liquid_now, 3600.0); VERTEX.y += max(d.x, -0.12) - clamp(dot(rel, d.yz), -0.12, 0.12) * 0.5 + 0.006 * sin(t * 0.9 + own.x * 40.0);
		float high = UV2.y; if (high > 0.1) { float blow = length(wind.xz); VERTEX.xz += wind.xz * high * high * 0.012 + vec2(sin(t * 1.3 + own.x * 30.0), cos(t * 1.1 + own.z * 30.0)) * high * high * (0.012 + 0.006 * blow); }
	}
	at = VERTEX;
}
void fragment() {
	vec3 n = normalize(NORMAL); vec3 col; float rough = 0.42, spec = 0.4; vec3 back = vec3(0.0); float fade = 1.0 - smoothstep(9.0, 26.0, -VERTEX.z);
	if (UV2.x < 0.5) {                                                        // a leaf: veins from the middle that fork, wax, and a rim going brown
		float r = UV.y, big = 1.0 - step(0.5, rides); float many = mix(15.0, 24.0, big); float x = fract(UV.x * many) - 0.5; float across = 6.283 * r / many * mix(size, 1.28, big);
		float w = mix(0.0055, 0.011, big) * (1.35 - r); float vein = 1.0 - smoothstep(w * 0.4, w * 1.6 + 0.0005, abs(x) * across); float fork = 1.0 - smoothstep(w * 0.3, w * 1.2 + 0.0005, abs(abs(x) - (r - 0.45) * 0.62) * across); vein = max(vein, fork * step(0.45, r) * 0.8);
		float ring = big * (1.0 - smoothstep(0.0, 0.014, abs(fract(r * 7.0 + 0.10 * sin(UV.x * 6.283 * many)) - 0.5) / 7.0)) * 0.5; vein = max(vein, ring) * smoothstep(0.03, 0.16, r) * fade;
		float blotch = pn(at.xz * 5.0 + own.x * 60.0) * 0.6 + pn(at.xz * 17.0) * 0.4; vec3 young = vec3(0.36, 0.52, 0.17), old = vec3(0.55, 0.53, 0.17); col = mix(young, old, smoothstep(0.45, 1.0, own.y + 0.35 * (blotch - 0.5)));
		col *= 0.70 + 0.42 * blotch; col *= mix(0.86, 1.08, smoothstep(0.0, 0.5, r)); col = mix(col, col * 1.42 + vec3(0.03, 0.03, 0.0), vein * 0.75);
		float rim = smoothstep(0.90 - 0.10 * blotch, 1.0, r); col = mix(col, vec3(0.44, 0.24, 0.10), rim * mix(0.65, 0.85, big)); float hole = smoothstep(0.80, 0.86, pn(at.xz * 9.0 + own.z * 80.0)); col = mix(col, vec3(0.42, 0.30, 0.10), hole * 0.6);
		// honey that's been splashed on it: beads and a puddle or two
		float wet = pn((at.xz - mid) * 7.0 + own.x * 90.0) * 0.72 + pn((at.xz - mid) * 23.0 + 7.0) * 0.28; float film = smoothstep(0.735, 0.775, wet) * (1.0 - rim); float thick = smoothstep(0.735, 0.86, wet);
		col = mix(col, mix(col * vec3(1.05, 0.72, 0.25), vec3(0.86, 0.50, 0.06), 0.35 + 0.65 * thick), film); rough = mix(mix(0.36, 0.55, blotch), 0.07, film); spec = mix(0.42, 0.6, film); back = col * vec3(0.35, 0.42, 0.10);
		float h = (0.0035 * r * (1.0 - r * 0.6) * mix(1.0, 2.6, big) * (0.5 - 0.5 * cos(x * 6.283)) + 0.007 * smoothstep(0.70, 0.86, wet) * (1.0 - rim)) * (0.4 + size * 0.6);      // (it bulges between the veins)
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX); vec3 r1 = cross(dy, n), r2 = cross(n, dx); float det = dot(dx, r1); vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2); n = normalize(abs(det) * n - g * fade);
	} else if (UV2.x < 1.5) {                                                 // a petal: cream at the foot, pink at the tip, with lines in it
		float along = UV.y; float line = 0.5 + 0.5 * sin((UV.x - 0.5) * (1.0 - 0.45 * along) * 62.0); col = mix(vec3(0.97, 0.93, 0.76), vec3(0.95, 0.55, 0.66), smoothstep(0.18, 1.0, along + 0.12 * (own.y - 0.5))); col = mix(col, vec3(0.88, 0.34, 0.50), smoothstep(0.82, 1.0, along) * 0.65);
		col *= 1.0 - 0.09 * line * fade * smoothstep(0.05, 0.5, along); rough = 0.6; spec = 0.25; back = col * vec3(0.42, 0.26, 0.26);
	} else { col = mix(vec3(0.34, 0.42, 0.16), vec3(0.93, 0.74, 0.22), step(2.5, UV2.x)); if (UV2.x > 2.5) { float d = pn(at.xz * 160.0); col *= 0.8 + 0.35 * d; } rough = 0.6; }
	NORMAL = FRONT_FACING ? n : -n; ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); BACKLIGHT = OUTPUT_IS_SRGB ? back : pow(max(back, vec3(0.0)), vec3(1.6)); ROUGHNESS = rough; SPECULAR = spec;
}
