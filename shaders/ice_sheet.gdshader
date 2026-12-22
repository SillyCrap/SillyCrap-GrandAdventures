shader_type spatial;
// A sheet of ice afloat. COLOR: dice (r), how near its edge (g), 1 on its sides (b), how far down its side (a). UV: where on it, in metres. scripts/land/ice_sheets.gd
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/ice_light.gdshaderinc"
uniform float snowy = 0.5;                                  // how much has blown onto it
instance uniform float thick = 0.2;
varying vec3 lay;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { lay = NORMAL; }
void fragment() {
	highp vec2 p = UV + COLOR.r * 37.0; vec3 n = normalize(NORMAL); vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float away = length(dFdx(VERTEX)) + length(dFdy(VERTEX)); vec3 own; float clear, rough; vec2 slope; float edge = COLOR.g, side = COLOR.b;
	if (side < 0.5) { ice_top(p, look, thick, away, own, clear, slope, rough); n = normalize(n - (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz); }
	else { float grain = texture(ice_tex, vec2(p.x * 0.6, p.y * 1.3)).b, vein = texture(ice_tex, vec2(p.x * 0.5, p.y * 0.8 + 0.3)).r; own = mix(ICE_OWN * 1.7, FROST, clamp(0.18 + 0.35 * grain + 0.6 * vein, 0.0, 1.0)); clear = 0.42 * (1.0 - vein); rough = 0.18; }
	// a pale broken rim, then the snow that's blown on it, thickest away from the wind
	float rim = smoothstep(0.80, 0.97, edge + 0.10 * (vn(p * 9.0) - 0.5)) * (1.0 - side); own = mix(own, FROST * 1.12, rim * 0.75); clear *= 1.0 - rim * 0.7; float some = vn(p * 0.9 + 3.0) * 0.62 + vn(p * 3.1) * 0.25 + 0.13 * texture(ice_tex, p * 0.31).a; float snow = side > 0.5 ? 0.0 : smoothstep(0.0, 0.10, some - 1.0 + snowy * 0.85); own = mix(own, BLOWN, snow * 0.95); clear *= 1.0 - snow; rough = mix(rough, 0.80, max(snow, rim * 0.6));
	highp vec3 there; vec4 under = through(VERTEX, n, SCREEN_UV, 0.18, 1.0, INV_PROJECTION_MATRIX, there); vec3 left = exp(-ICE_EATS * thick * (side > 0.5 ? 2.2 : 1.3)); float graze = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, VIEW), 0.1, 1.0), 5.0); vec3 see = under.rgb * left * clear * (1.0 - graze);
	ALBEDO = out_(own); EMISSION = OUTPUT_IS_SRGB ? max(out_(see + own * 0.7) - out_(own * 0.7), vec3(0.0)) : see; if (graze > 0.05 && snow < 0.5 && side < 0.5) { vec4 m = mirrored(VERTEX, reflect(-VIEW, n), PROJECTION_MATRIX, INV_PROJECTION_MATRIX, 0.5); RADIANCE = vec4(out_(m.rgb), m.a * (1.0 - rough)); }
	NORMAL = n; ROUGHNESS = rough; SPECULAR = mix(0.45, 0.25, snow); BACKLIGHT = out_(ICE_OWN * 0.6) * (1.0 - snow);
}
