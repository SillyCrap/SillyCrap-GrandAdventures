shader_type spatial;
// The walls of the Ice Canyon: old, thick glacier ice, scalloped by the wind. COLOR (tools/land/sculpt_canyon.py): snow on it, how much of the sky it gets, how thick it is
// (light comes through where it's thin), how near the frozen stream. You look a good way into it: the same cracks and bubbles show again deeper in, bluer and dimmer.
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#define SOLID
#include "res://shaders/ice_light.gdshaderinc"
global uniform float window_dusk;
uniform float fell = 0.0;                                   // 1: a waterfall that froze (no years in it: milky, drawn out downwards, white where it sticks out and blue between)
uniform float plain = 0.0;                                  // 1 on phones: one look into it instead of three
varying highp vec3 at; varying vec3 lay; varying vec4 is; varying float bend;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = MODEL_NORMAL_MATRIX * NORMAL; is = COLOR; bend = UV2.x; }
vec4 look3(highp vec3 p, vec3 w, float size) { return texture(ice_tex, p.zy * size) * w.x + texture(ice_tex, p.xz * size + 0.37) * w.y + texture(ice_tex, p.xy * size + 0.71) * w.z; }
void fragment() {
	vec3 n = normalize(lay), eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z; float face = clamp(dot(n, eye), 0.0, 1.0), away = length(dFdx(at)) + length(dFdy(at)), near = 1.0 - smoothstep(0.03, 0.16, away);
	vec3 in_ = -normalize(eye + n * 0.9);                  // (bent on its way in)
	vec4 top = look3(at, w, 0.17), mid = look3(at + in_ * 0.45, w, 0.23); vec4 low = plain > 0.5 ? mid : look3(at + in_ * 1.5, w, 0.12), far = plain > 0.5 ? top.barg : look3(at + in_ * 3.2, w, 0.07);
	// a year's snow, a year's dust: the layers it's made of, bent by its own weight
	highp float lie = at.y + 0.10 * at.x - 0.07 * at.z + 0.9 * (far.b - 0.5) + 0.25 * (low.b - 0.5); float year = 0.5 + 0.5 * sin(lie * 2.3) , fine = 0.5 + 0.5 * sin(lie * 9.0 + far.b * 5.0); float white = smoothstep(0.62, 1.0, year * 0.8 + 0.35 * low.b * fine);
	float thin = 1.0 - is.b, sky = is.g; float deep = clamp(is.b * 0.85 + 0.35 * low.b - 0.25 * thin, 0.0, 1.0);
	const vec3 OLD = vec3(0.008, 0.062, 0.135), BLUE = vec3(0.036, 0.178, 0.285), PALE = vec3(0.235, 0.430, 0.520);
	vec3 c = mix(PALE, BLUE, smoothstep(0.05, 0.60, deep)); c = mix(c, OLD, smoothstep(0.55, 1.05, deep + 0.22 * (far.b - 0.5)) * 0.8); c = mix(c, PALE * 1.05, white * 0.42); c = mix(c, FROST * 1.05, smoothstep(0.15, 1.0, bend) * 0.55); c *= mix(1.0, 0.62, smoothstep(-0.1, -0.9, bend));
	if (fell > 0.5) {
		vec4 run = look3(at * vec3(1.0, 0.13, 1.0), w, 0.60), long_ = look3(at * vec3(1.0, 0.09, 1.0) + 5.0, w, 0.20); float milk = 0.46 + 0.62 * (run.b - 0.5) + 0.70 * (long_.b - 0.5) + 0.34 * bend + 0.40 * (sky - 0.72) - 0.10 * low.b;
		c = mix(vec3(0.050, 0.190, 0.290), vec3(0.185, 0.385, 0.475), smoothstep(0.00, 0.46, milk)); c = mix(c, vec3(0.41, 0.53, 0.60), smoothstep(0.34, 1.00, milk)); c *= mix(1.0, 0.55, smoothstep(-0.15, -0.95, bend));
		c *= 0.80 + 0.70 * (run.b - 0.18) * (0.6 + 0.8 * long_.b);      // (streaky all the way through, so its shady side isn't one flat grey)
	}
	float crack = max(top.r * 0.75 * near, max(mid.r * 0.45, low.r * 0.16 * low.b)), air = max(mid.g * 0.55, top.g * 0.30) * near; c = mix(c, FROST * 1.25, clamp(crack * 0.62 + air * 0.55, 0.0, 0.85));
	float rime = smoothstep(0.56, 0.9, top.a * 0.6 + 0.5 * top.b) * 0.20 + smoothstep(0.35, 0.95, n.y) * 0.25; c = mix(c, FROST * 1.1, rime * (1.0 - is.a));
	vec4 drift = look3(at + vec3(3.0, 0.0, 7.0), w, 0.045), grain = look3(at, w, 0.62); float snow = smoothstep(0.34, 0.56, is.r + 0.42 * (top.b - 0.5) + 0.34 * (grain.b - 0.5) + 0.16 * (top.a - 0.5) - 0.12 * top.r);      // (blown thin in places: the ice shows through it)
	c = mix(c, BLOWN * mix(vec3(0.76, 0.84, 0.95), vec3(1.04, 1.02, 1.00), clamp(0.15 + 0.8 * drift.b + 0.5 * (grain.b - 0.5) + 0.3 * (top.b - 0.5), 0.0, 1.0)), snow);
	// the light that comes in at the top wanders about in there: it glows a little of its own, more where it's thin, and less the further down you are
	vec3 glow = (PALE * (thin * 0.55 + 0.16 * smoothstep(0.1, 1.0, bend)) + BLUE * 0.30 * (0.4 + 0.6 * low.b) * mix(1.0, 0.5, smoothstep(0.0, -0.9, bend))) * (0.25 + 0.75 * sky) * mix(1.0, 0.10, window_dusk) * (1.0 - snow) * (0.55 + 0.45 * face) * (1.0 - 0.25 * fell);
	const vec2 e = vec2(0.02, 0.0); float h0 = top.a + top.r * 0.5; vec3 t1 = normalize(cross(n, vec3(0.13, 1.0, 0.07))), t2 = cross(n, t1); vec4 a = look3(at + t1 * 0.03, w, 0.17), b = look3(at + t2 * 0.03, w, 0.17); vec3 bent = normalize(n - (t1 * (a.a + a.r * 0.5 - h0) + t2 * (b.a + b.r * 0.5 - h0)) * 0.55 * near * (1.0 - snow));
	if (snow > 0.02) { float d0 = drift.b * 1.6 + grain.b * 0.10; vec4 d1 = look3(at + t1 * 0.35 + vec3(3.0, 0.0, 7.0), w, 0.045), d2 = look3(at + t2 * 0.35 + vec3(3.0, 0.0, 7.0), w, 0.045), g1 = look3(at + t1 * 0.05, w, 0.62), g2 = look3(at + t2 * 0.05, w, 0.62); bent = normalize(bent - (t1 * (d1.b * 1.6 + g1.b * 0.10 - d0) + t2 * (d2.b * 1.6 + g2.b * 0.10 - d0)) * 0.9 * snow); }      // (wind-packed: long low waves, and a rough skin)
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz); ALBEDO = out_(c); EMISSION = OUTPUT_IS_SRGB ? out_(glow + c * 0.35) - out_(c * 0.35) : glow; ROUGHNESS = mix(mix(0.13, 0.42, clamp(rime * 2.0 + crack * 0.6, 0.0, 1.0)), 0.92, snow); SPECULAR = mix(0.5, 0.2, snow);
	AO = mix(0.35, 1.0, sky); AO_LIGHT_AFFECT = 0.25; BACKLIGHT = out_(BLUE * 0.6) * (1.0 - snow);
}
