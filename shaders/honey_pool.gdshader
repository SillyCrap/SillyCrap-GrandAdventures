shader_type spatial;
// Honey lying in something, or on something: fat and rounded, and you can see down into it.
// COLOR: 1 if it lies on top of something and can't be pushed down through it (g), how near the edge (b), how deep (a).
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/honey_light.gdshaderinc"
#include "res://shaders/liquid_rings.gdshaderinc"
uniform float below = 0.0;                                  // how much deeper it is than what's built underneath it, m
varying highp vec3 at;
varying vec3 lay;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (lay.y > 0.4) { float was = VERTEX.y; VERTEX.y += dents(at.xz).x * (1.0 - COLOR.b); if (COLOR.g > 0.5) VERTEX.y = max(VERTEX.y, was * 0.3); } }
// a slow roll over the top of it, never quite level
float swell(highp vec2 p) { float t = mod(liquid_now, 3600.0) * 0.07; return hvn(p * 0.7 + vec2(t, -t * 0.7)) * 0.7 + hvn(p * 1.6 - vec2(t * 1.3, t * 0.4)) * 0.3; }
void fragment() {
	vec3 n = normalize(lay); float top = smoothstep(0.3, 0.8, n.y); vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float s0 = swell(at.xz); vec2 lean = vec2(swell(at.xz + vec2(0.12, 0.0)) - s0, swell(at.xz + vec2(0.0, 0.12)) - s0) * 0.42; vec3 d = dents(at.xz); n = normalize(n - vec3(lean.x + d.y, 0.0, lean.y + d.z) * top); vec3 v = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 a, l; vec4 m; honey(VERTEX, v, VIEW, SCREEN_UV, below * COLOR.a + max(d.x, 0.0) * 0.5, true, mod(liquid_now, 3600.0) * 0.012, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l, m);
	ALBEDO = a; EMISSION = l; RADIANCE = m; NORMAL = v; ROUGHNESS = 0.06; SPECULAR = 0.5; BACKLIGHT = out_(vec3(0.16, 0.045, 0.002));
}
