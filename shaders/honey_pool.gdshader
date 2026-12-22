shader_type spatial;
// Honey lying in something, or on something: fat and rounded, deep amber with a red glow in the thick of it, and very shiny.
// COLOR: 1 if it lies on top of something and can't be pushed down through it (g), how near the edge (b), how deep (a).
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;
#include "res://shaders/liquid_rings.gdshaderinc"
uniform vec4 tint = vec4(1.0);
uniform float glow = 1.0;
varying highp vec3 at;
varying vec3 lay;
varying float dented;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); dented = 0.0; if (lay.y > 0.4) { dented = dents(at.xz).x; float was = VERTEX.y; VERTEX.y += dented * (1.0 - COLOR.b); if (COLOR.g > 0.5) VERTEX.y = max(VERTEX.y, was * 0.3); } }
// a slow roll over the top of it, never quite level
float swell(highp vec2 p) { float t = liquid_now * 0.10; return vn(p * 0.8 + vec2(t, -t * 0.7)) * 0.65 + vn(p * 1.9 - vec2(t * 1.3, t * 0.4)) * 0.35; }
void fragment() {
	vec3 n = normalize(lay); float top = smoothstep(0.3, 0.8, n.y); vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float s0 = swell(at.xz); vec2 lean = vec2(swell(at.xz + vec2(0.12, 0.0)) - s0, swell(at.xz + vec2(0.0, 0.12)) - s0) * 0.55; vec3 d = dents(at.xz); n = normalize(n - vec3(lean.x + d.y, 0.0, lean.y + d.z) * top);
	float deep = clamp(COLOR.a * 1.25 + d.x * 1.8 + 0.25 * (s0 - 0.5), 0.02, 1.5); vec3 body = vec3(0.74, 0.47, 0.125) * exp2(-deep * vec3(0.85, 1.62, 3.0)); 
	// what's in it: a few bubbles, some near the top and some further down
	float froth = 0.0; for (int i = 0; i < 2; i++) { highp vec2 q = (at.xz - look.xz / max(look.y, 0.3) * (0.05 + 0.13 * float(i))) * (5.5 - 2.0 * float(i)) + vec2(liquid_now * 0.02, 0.0); highp vec2 c = floor(q); float r = h1(c + float(i) * 17.0); vec2 o = fract(q) - 0.5 - 0.28 * vec2(h1(c + 3.1) - 0.5, h1(c + 7.7) - 0.5); float size = 0.07 + 0.15 * h1(c + 9.3), l = length(o) / size; froth += step(0.80, r) * (smoothstep(1.0, 0.86, l) * (0.35 + 0.65 * smoothstep(0.5, 0.95, l)) + 1.3 * smoothstep(0.35, 0.0, length(o + vec2(0.4, 0.4) * size) / size)) * (0.75 - 0.35 * float(i)); }
	froth *= top * (1.0 - smoothstep(0.02, 0.06, length(dFdx(at))));
	float face = clamp(dot(n, look), 0.0, 1.0), rim = pow(1.0 - face, 3.0); vec3 col = body + vec3(0.50, 0.29, 0.07) * froth * 0.6; col = mix(col, vec3(0.70, 0.45, 0.13), smoothstep(0.55, 1.0, COLOR.b) * 0.5);
	// a sky to shine in, wherever it is
	vec3 back = reflect(-look, n); float sky = smoothstep(-0.05, 0.9, back.y); vec3 shine = mix(vec3(0.42, 0.20, 0.06), vec3(1.0, 0.90, 0.72), sky); col = mix(col, shine, 0.05 + 0.55 * rim); col += vec3(1.0, 0.93, 0.78) * smoothstep(0.90, 0.985, vn(back.xz * 2.2 + 4.0) * 0.4 + back.y * 0.72) * 0.35 * top;
	col *= tint.rgb; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); vec3 warm = vec3(0.42, 0.09, 0.012) * (0.05 + 0.20 * smoothstep(0.3, 1.2, deep)) * glow * (0.6 + 0.6 * rim);
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); EMISSION = OUTPUT_IS_SRGB ? warm : pow(warm, vec3(2.2)); ROUGHNESS = 0.07; SPECULAR = 0.62; BACKLIGHT = vec3(0.5, 0.22, 0.05);
}
