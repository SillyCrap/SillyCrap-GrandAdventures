#ifndef HONEY_LIGHT_INCLUDED
#define HONEY_LIGHT_INCLUDED
// Honey, however it's lying, hanging or running: you see what's behind it through it, bent like through a thick lens. A finger of it is gold, a hand of it
// amber, an arm of it nearly black-red. Wet and shiny on top. All the honey shaders use this, so it's all the same honey.
#include "res://shaders/liquid_light.gdshaderinc"
const vec3 HONEY_EATS = vec3(0.95, 3.5, 21.0);              // how fast red, green and blue are gone on their way through, per metre
const vec3 HONEY_OWN = vec3(0.50, 0.205, 0.012);           // the little that's cloudy in it, which catches the light itself
global uniform highp float liquid_now;
float hh1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float hvn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hh1(i), hh1(i + vec2(1, 0)), f.x), mix(hh1(i + vec2(0, 1)), hh1(i + vec2(1, 1)), f.x), f.y); }

// [thick]: how much honey there is to look through, m. If it's lying on something, that's found by looking (and [thick]'s added to it).
// albedo: what gets lit; light: what's seen through it; mirror: for RADIANCE.
void honey(highp vec3 from, inout vec3 n, vec3 look, highp vec2 uv, float thick, bool lies, float froth, highp mat4 proj, highp mat4 inv, highp mat4 world, out vec3 albedo, out vec3 light, out vec4 mirror) {
	n = facing(n, look, 0.22); highp vec3 there; vec4 behind = through(from, n, uv, lies ? 0.45 : 0.55, lies ? 1.5 : 3.0, inv, there); float came = lies ? min(behind.a, 1.2) + thick : thick; came = max(came, 0.004);
	vec3 left = exp(-HONEY_EATS * came); float own = 1.0 - exp(-came * 9.0); if (!lies) left *= vec3(1.0, 0.82, 0.6); float edge = exp(-pow((came - 0.045) / 0.035, 2.0));                      // (light gathers where it's thin, at the edge)
	float graze = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, look), 0.12, 1.0), 5.0); vec3 seen = behind.rgb * left * (1.0 + 0.7 * edge) * (1.0 - graze) * (1.0 - 0.25 * own);
	vec3 lit = HONEY_OWN * mix(vec3(1.25, 1.35, 1.2), vec3(0.30, 0.20, 0.08), smoothstep(0.04, 0.45, came)) * own * 0.62 + vec3(0.55, 0.26, 0.04) * froth; seen += lit * 0.05;
	albedo = out_(lit); light = OUTPUT_IS_SRGB ? max(out_(seen + lit * 0.7) - out_(lit * 0.7), vec3(0.0)) : seen;
	// Shine. Where it isn't something on the screen it's the sky, but never an even sheet of it: that would look like milk.
	graze = min(graze, 0.6); vec3 way = reflect(-look, n); if (lies) { vec3 high = (vec4(0.0, 1.0, 0.0, 0.0) * world).xyz; way = normalize(way + high * max(0.0, 0.04 - dot(way, high)) * 2.0); } mirror = graze > 0.05 ? mirrored(from, way, proj, inv, 0.5) : vec4(0.0); mirror.rgb = out_(mirror.rgb); vec3 up = (world * vec4(way, 0.0)).xyz; float patches = smoothstep(0.48, 0.62, hvn(up.xz * 2.2 / (0.35 + abs(up.y)) + 5.0)) * smoothstep(0.0, 0.5, up.y); float dark = mix(0.88, 0.62, smoothstep(0.1, 0.5, graze)) * (1.0 - 0.9 * patches); mirror = vec4(mirror.rgb * mirror.a, max(mirror.a, dark)); mirror.rgb /= max(mirror.a, 0.001);
}
#endif
