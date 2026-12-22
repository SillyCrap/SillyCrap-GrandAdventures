shader_type spatial;
// Ice that's hung or frozen where it fell. COLOR: dice, how high up it (1 at the top), how thick.
render_mode blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/ice_light.gdshaderinc"
varying highp vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize(NORMAL); highp float across = at.x * 0.8 + at.z * 0.6 + COLOR.r * 9.0; float away = max(length(dFdx(at)), length(dFdy(at))), near = 1.0 - smoothstep(0.02, 0.12, away), face = clamp(dot(n, VIEW), 0.0, 1.0);
	vec4 run = texture(ice_tex, vec2(across * 0.9, at.y * 0.07)), fine = texture(ice_tex, vec2(across * 1.7, at.y * 0.35 + 0.4)); float ribs = run.b, vein = fine.r * near, air = fine.g * near;
	// ridged where one run froze over another; milky at the root and where the wind got at it
	vec3 lean = normalize(cross(n, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) + 1e-4); n = normalize(n + lean * (texture(ice_tex, vec2(across * 0.9 + 0.012, at.y * 0.07)).b - ribs) * 3.2 * near); float milky = clamp(smoothstep(0.55, 1.0, ribs * 0.55 + fine.b * 0.35 + 0.30 * COLOR.g) * 0.75 + vein * 0.5 + air * 0.4 + 0.10, 0.0, 1.0);
	float thick = (0.05 + 0.55 * COLOR.b) * (0.35 + 0.65 * face); highp vec3 there; vec4 under = through(VERTEX, n, SCREEN_UV, 0.45, 2.0, INV_PROJECTION_MATRIX, there); vec3 left = exp(-ICE_EATS * thick * 1.4); float graze = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, VIEW), 0.14, 1.0), 5.0);
	float deep = 1.0 - exp(-thick * 4.0); vec3 own = mix(ICE_OWN * deep * 1.5, FROST, milky); vec3 see = under.rgb * left * (1.0 - milky * 0.85) * (1.0 - 0.35 * deep) * (1.0 - graze) * (1.0 + 0.35 * exp(-pow((face - 0.35) / 0.15, 2.0)));
	ALBEDO = out_(own); EMISSION = OUTPUT_IS_SRGB ? max(out_(see + own * 0.7) - out_(own * 0.7), vec3(0.0)) : see; NORMAL = n; ROUGHNESS = mix(0.07, 0.55, milky); SPECULAR = 0.45; BACKLIGHT = out_(ICE_OWN);
}
