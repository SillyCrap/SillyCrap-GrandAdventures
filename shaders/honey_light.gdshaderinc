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

vec3 hh3(highp vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }

// Air that got caught in it: round pockets, some as big as a walnut, most like peas, in clouds, each at its own depth. Looks from [p] along [dir] for [deep] metres (world).
// x: the dark round its edge; y: the glints on it; z: light caught in the bottom of it; w: that it's there.
vec4 air(highp vec3 p, vec3 dir, float deep, float px) {
	vec4 o = vec4(0.0); float first = deep; const vec3 SUN = vec3(-0.40, 0.75, 0.53);
	for (int j = 0; j < 2; j++) {
		highp float f = j == 0 ? 3.6 : 9.5; float seen = 1.0 - smoothstep(0.05, 0.16, px * f); if (seen < 0.01) continue; highp vec3 was = vec3(1e6);
		for (int k = 0; k < 4; k++) {
			float t = (float(k) + 0.25) * 0.62 / f; if (t > first) break; highp vec3 c = floor((p + dir * t) * f); if (all(equal(c, was))) continue; was = c;
			vec3 d = hh3(mod(c, 512.0) + float(j) * 31.0); float some = hvn(c.xz * 0.23 * (j == 0 ? 1.0 : 0.6) + 9.0); if (d.x > 0.16 + 0.75 * smoothstep(0.35, 0.8, some)) continue;
			vec3 e = hh3(mod(c, 512.0) + 71.0); float rad = mix(0.07, 0.25, pow(fract(d.x * 91.7), 2.5)) / f; highp vec3 v = (c + 0.5 + (e - 0.5) * 0.48) / f - p; float tc = dot(v, dir); if (tc < -rad * 0.3 || tc > first) continue; vec3 side = dir * tc - v; side.y *= 1.12; float x = length(side) / rad; if (x > 1.05) continue;
			first = tc; float body = smoothstep(1.05, 0.96, x); vec3 n = side / rad - dir * sqrt(max(1.0 - x * x, 0.0)); float up = dot(n, SUN);
			o = vec4(smoothstep(0.55, 0.93, x) * body, smoothstep(0.965, 0.993, up) + 0.22 * smoothstep(0.86, 0.98, dot(n, vec3(0.55, -0.50, 0.67))), smoothstep(0.1, 0.9, -n.y) * smoothstep(0.95, 0.6, x), body) * vec4(1.0, 1.0, 1.0, 1.0) * seen; o.yz *= exp(-tc * 5.0); }
	}
	return o;
}

// [thick]: how much honey there is to look through, m. If it's lying on something, that's found by looking (and [thick]'s added to it).
// albedo: what gets lit; light: what's seen through it; mirror: for RADIANCE.
void honey(highp vec3 from, inout vec3 n, vec3 look, highp vec2 uv, float thick, bool lies, float rise, highp mat4 proj, highp mat4 inv, highp mat4 world, out vec3 albedo, out vec3 light, out vec4 mirror) {
	n = facing(n, look, 0.22); highp vec3 there; vec4 behind = through(from, n, uv, lies ? 0.45 : 0.55, lies ? 1.5 : 3.0, inv, there); float came = lies ? min(behind.a, 1.2) + thick : thick; came = max(came, 0.004);
	vec3 left = exp(-HONEY_EATS * came); float own = 1.0 - exp(-came * 9.0); if (!lies) left *= vec3(1.0, 0.82, 0.6); float off = (came - 0.045) / 0.035, edge = 0.6 * exp(-off * off);                      // (light gathers where it's thin, at the edge)
	float graze = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, look), 0.12, 1.0), 5.0); vec3 seen = behind.rgb * left * (1.0 + 0.7 * edge) * (1.0 - graze) * (1.0 - 0.25 * own);
	vec3 lit = HONEY_OWN * mix(vec3(1.25, 1.35, 1.2), vec3(0.30, 0.20, 0.08), smoothstep(0.04, 0.45, came)) * own * 0.62 ; seen += lit * 0.05;
	// the air in it; [rise]: how far it's come up by now (or down, if the honey's running)
	vec3 into = (world * vec4(refract(-look, n, 0.67), 0.0)).xyz; highp vec3 place = (world * vec4(from, 1.0)).xyz; place.y -= rise; vec4 pocket = air(place, into, came, -from.z * 0.0016); seen *= (1.0 + 0.55 * pocket.w * (1.0 - pocket.x)) * (1.0 - 0.62 * pocket.x); vec3 gold = vec3(0.80, 0.34, 0.035); seen += gold * (0.16 * pocket.z + 0.05 * pocket.w) * bright(behind.rgb + 0.12) + vec3(1.0, 0.80, 0.45) * 0.55 * pocket.y * bright(behind.rgb + 0.12);
	albedo = out_(lit); light = OUTPUT_IS_SRGB ? max(out_(seen + lit * 0.7) - out_(lit * 0.7), vec3(0.0)) : seen;
	// Shine. The rounded edge glows, it doesn't go white with sky. Where it isn't something on the screen it's the sky, but never an even sheet of it: that would look like milk.
	graze = min(graze, 0.6); vec3 way = reflect(-look, n); if (lies) { vec3 high = (vec4(0.0, 1.0, 0.0, 0.0) * world).xyz; way = normalize(way + high * max(0.0, 0.04 - dot(way, high)) * 2.0); } mirror = graze > 0.05 ? mirrored(from, way, proj, inv, 0.5) : vec4(0.0); mirror.rgb = out_(mirror.rgb); vec3 up = (world * vec4(way, 0.0)).xyz; float patches = smoothstep(0.48, 0.62, hvn(up.xz * 2.2 / (0.35 + abs(up.y)) + 5.0)) * smoothstep(0.0, 0.5, up.y); float flat_ = lies ? smoothstep(0.62, 0.90, dot(n, (vec4(0.0, 1.0, 0.0, 0.0) * world).xyz)) : 0.5 + 0.5 * smoothstep(0.02, 0.08, came); float dark = mix(0.88, 0.62, smoothstep(0.1, 0.5, graze)) * (1.0 - 0.9 * patches); dark = mix(0.97, dark, flat_); mirror.a *= mix(0.3, 1.0, flat_);  mirror = vec4(mirror.rgb * mirror.a, max(mirror.a, dark)); mirror.rgb /= max(mirror.a, 0.001);
}
#endif
