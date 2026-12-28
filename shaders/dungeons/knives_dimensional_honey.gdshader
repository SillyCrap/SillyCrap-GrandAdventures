shader_type spatial;
// Mountain of Knives dimensional honey derivative of the exact shared honey_pool shader.
// Keeps source optics and material. Localized dim purple eddies travel through real amber syrup.
// Honey lying in something, or on something: fat and rounded, and you can see down into it.
// COLOR: 1 if it lies on top of something and can't be pushed down through it (g), how near the edge (b), how deep (a).
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/honey_light.gdshaderinc"
#include "res://shaders/liquid_rings.gdshaderinc"
uniform float below = 0.0;                                  // how much deeper it is than what's built underneath it, m
uniform float lake = 0.0;                                   // 1: a whole lake of it. It's younger and cloudier then: gold, with darker, older honey turning over in it
uniform float purple_strength = 0.24;
uniform float dimensional_breath = 0.0;
uniform float dimensional_exhale = 0.0;
uniform vec2 comes = vec2(0.0, 1.0);                        // which way it's going, slowly
varying highp vec3 at;
varying vec3 lay;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (lay.y > 0.4) { float was = VERTEX.y; VERTEX.y += dents(at.xz).x * (1.0 - COLOR.b); if (COLOR.g > 0.5) VERTEX.y = max(VERTEX.y, was * 0.3); } }
// a slow roll over the top of it, never quite level
float swell(highp vec2 p) { float t = mod(liquid_now, 3600.0) * 0.07; return hvn(p * 0.7 + vec2(t, -t * 0.7)) * 0.7 + hvn(p * 1.6 - vec2(t * 1.3, t * 0.4)) * 0.3; }
void fragment() {
	vec3 n = normalize(lay); float top = smoothstep(0.3, 0.8, n.y); vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float s0 = swell(at.xz); vec2 lean = vec2(swell(at.xz + vec2(0.12, 0.0)) - s0, swell(at.xz + vec2(0.0, 0.12)) - s0) * 0.42; vec3 d = dents(at.xz); n = normalize(n - vec3(lean.x + d.y, 0.0, lean.y + d.z) * top); vec3 v = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 a, l; vec4 m; honey(VERTEX, v, VIEW, SCREEN_UV, below * COLOR.a + max(d.x, 0.0) * 0.5, true, mod(liquid_now, 3600.0) * 0.012, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l, m);
	if (lake > 0.0) {
		highp vec2 p = at.xz; float t = mod(liquid_now, 7200.0); vec2 side = vec2(-comes.y, comes.x); highp vec2 q = vec2(dot(p, side), dot(p, comes) - t * 0.045); vec2 bend = vec2(hvn(q * 0.11 + 3.0), hvn(q * 0.11 + 41.0)) * 7.0;
		float old = hvn((q + bend) * vec2(0.42, 0.13)) * 0.6 + hvn((q + bend * 1.6) * vec2(1.3, 0.36) + 17.0) * 0.4; float vein = smoothstep(0.35, 1.0, 1.0 - abs(hvn((q + bend * 1.3) * vec2(0.75, 0.16) + 60.0) * 2.0 - 1.0)) * hvn(q * 0.35 + 90.0);
		float deep = smoothstep(0.1, 0.9, COLOR.a) * 0.5; vec3 body = mix(vec3(0.80, 0.350, 0.018), vec3(0.40, 0.120, 0.004), clamp(old * 1.25 - 0.32 + deep, 0.0, 1.0)); body = mix(body, vec3(0.92, 0.50, 0.07), vein * 0.5);
		float much = lake * smoothstep(0.03, 0.4, COLOR.a) * 0.86; a = mix(a, out_(body), much); l = mix(l, l * 0.35 + out_(body * 0.075), much); m.rgb *= mix(vec3(1.0), vec3(0.74, 0.52, 0.26), lake); m.a = max(m.a, lake * 0.9);
	}
	// Local, moving dimensional eddies; the liquid is still predominantly
	// the project's original amber honey, not a fluorescent full-plane fill.
	vec2 cell = floor(at.xz / 7.4);
	vec2 v0 = fract(at.xz / 7.4) - 0.5;
	float rad = length(v0);
	float tick = mod(liquid_now, 3600.0);
	float angle = atan(v0.y, v0.x + 0.0001);
	float perturb = hvn(at.xz * 0.60 + vec2(tick * 0.045, -tick * 0.036)) * mix(1.05,1.5,dimensional_breath);
	float wave = pow(0.5 + 0.5 * sin(angle * 2.0 + rad * 31.0 + perturb + dimensional_breath * 2.6 - tick * 0.17 + hh1(cell) * 6.28318), 7.0);
	float eddy = purple_strength * mix(0.72,1.12,dimensional_breath) * mix(1.0,1.13,dimensional_exhale) * wave * smoothstep(0.035, 0.13, rad) * (1.0 - smoothstep(0.43, 0.59, rad)) * top;
	a = mix(a, out_(vec3(0.22, 0.035, 0.31)), eddy);
	// Gentle localized subsurface amber light, never an ambient room fill.
	l += out_(vec3(0.18, 0.062, 0.009)) * (0.28 + 0.72 * smoothstep(0.04, 0.8, COLOR.a)) * top;
	l += out_(vec3(0.10, 0.019, 0.19)) * eddy;
	ALBEDO = a; EMISSION = l; RADIANCE = m; NORMAL = v; ROUGHNESS = 0.06; SPECULAR = 0.5; BACKLIGHT = out_(vec3(0.16, 0.045, 0.002));
}
