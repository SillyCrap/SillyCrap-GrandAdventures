#ifndef ICE_LIGHT_INCLUDED
#define ICE_LIGHT_INCLUDED
// Ice, however it froze: clear and dark where it's thin, blue-green where it's thick, white where it's cracked, full of air or scuffed. What's under it shows
// through. Sheets, frozen banks, icicles and frozen falls all use this. The cracks and the air are from tools/liquid/paint_liquid.py.
#include "res://shaders/liquid_light.gdshaderinc"
uniform sampler2D ice_tex : filter_linear_mipmap_anisotropic, repeat_enable;      // cracks, air, cloud, scuffs; 4 m of it
const vec3 ICE_EATS = vec3(2.7, 0.78, 0.46);                // how fast red, green and blue are gone on their way through, per metre
const vec3 ICE_OWN = vec3(0.075, 0.190, 0.270);             // the colour of a lot of it (linear)
const vec3 FROST = vec3(0.38, 0.475, 0.55);
const vec3 BLOWN = vec3(0.41, 0.445, 0.505);                // snow that's blown onto it: the same as on the ground (land.gdshader)

// The top of a sheet at [p] (m), seen along [look] (world, towards the eye). own: what gets lit (linear); clear: how much of what's under it shows;
// slope: how its top leans. [away]: how big a pixel is there, m.
void ice_top(highp vec2 p, vec3 look, float thick, float away, out vec3 own, out float clear, out vec2 slope, out float rough) {
	vec2 slant = look.xz / max(look.y, 0.28) * 0.75; float near = 1.0 - smoothstep(0.02, 0.10, away); vec4 top = texture(ice_tex, p * 0.25), mid = texture(ice_tex, (p - slant * thick * 0.45) * 0.25 + 0.013), low = texture(ice_tex, (p - slant * thick * 0.95).yx * 0.19 + 0.37);
	float air = texture(ice_tex, (p - slant * thick * 0.3) * 0.41 + 0.6).g; float crack = max(top.r, max(mid.r * 0.62, low.r * 0.45)); float cloud = smoothstep(0.45, 0.95, mid.b * 0.65 + low.b * 0.35); float scuff = smoothstep(0.55, 0.85, top.a * 0.75 + 0.25 * top.b);
	float white = clamp(crack * 0.85 + air * 0.55 + cloud * 0.42 + scuff * 0.30, 0.0, 1.0); float deep = 1.0 - exp(-thick * 5.5); clear = (1.0 - white * 0.88) * (1.0 - deep * 0.55);
	own = mix(ICE_OWN * deep * (0.75 + 0.5 * low.b), FROST * (0.80 + 0.2 * top.a), white); const vec2 e = vec2(0.006, 0.0); slope = near > 0.01 ? vec2(texture(ice_tex, p * 0.25 + e.xy).a - top.a, texture(ice_tex, p * 0.25 + e.yx).a - top.a) * near * 0.8 + (vec2(texture(ice_tex, p * 0.25 + e.xy * 0.35).r, texture(ice_tex, p * 0.25 + e.yx * 0.35).r) - top.r) * near * 0.35 : vec2(0.0); rough = mix(0.07, 0.55, clamp(scuff * 0.8 + crack * 0.4, 0.0, 1.0));
}
#endif
