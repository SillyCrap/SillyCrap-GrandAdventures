shader_type spatial;
// Water, going somewhere or lying still. You see the bottom through it, bent, greener the deeper it is, with the light the ripples throw on it;
// it mirrors what's over it; where it's shallow, fast or falling it's white with foam. The ripples and foam are from tools/liquid/paint_liquid.py.
// COLOR: how fast, how white, how near the bank, how deep. UV: across and along, in metres. UV2: how long it's been on its way (as metres at 1.25 a second), 1 if it's going anywhere.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/liquid_rings.gdshaderinc"
#include "res://shaders/ice_light.gdshaderinc"
uniform sampler2DArray waves : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 drinks = vec3(0.62, 0.115, 0.135);             // how much of the red, green and blue is gone after a metre
uniform vec3 milk = vec3(0.012, 0.085, 0.082);              // the colour that's in it: rock flour, off the ice
uniform float cold = 0.0;                                   // how much of it has frozen: from the banks in, and slow water first
varying highp vec3 at;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
// a moment of rippled water: slopes, height, light on the bottom
vec4 rippled(highp vec2 p, highp float t) { t = fract(t / 3.2) * 32.0; float a = floor(t); return mix(texture(waves, vec3(p, a)), texture(waves, vec3(p, mod(a + 1.0, 32.0))), t - a); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (COLOR.g < 0.3) VERTEX.y += clamp(ripples(at.xz).x * 0.5, -0.07, 0.07) * (1.0 - COLOR.b); }
void fragment() {
	float fast = COLOR.r, white = COLOR.g, bank = COLOR.b; highp vec2 u = UV; highp float now = mod(TIME, 480.0);      // (everything in here comes round in that time)
	vec3 n0 = normalize(NORMAL);
	// which way is across and which along, here
	highp vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); highp vec2 ux = dFdx(UV), uy = dFdy(UV); highp float turn = ux.x * uy.y - ux.y * uy.x; turn = abs(turn) < 1e-9 ? 1e-9 : turn; vec3 across = normalize((px * uy.y - py * ux.y) / turn), along = normalize((py * ux.x - px * uy.x) / turn);
	// The pattern goes along with it: drawn out where the water's quick, bunched up where it's slow.
	float away = length(px) + length(py); highp vec2 go = UV2.y > 0.5 ? vec2(u.x, UV2.x - now * 1.25) : u; float lake = UV2.y > 0.5 ? 0.0 : 1.0;
	vec4 big = rippled(go * 0.24, now), small = rippled(go.yx * 0.61 + 0.3, now * 1.2);
	vec2 lean = (big.xy - 0.5) * 1.4 * (0.45 + 1.1 * fast + 1.2 * white) + (small.yx - 0.5) * 1.4 * (0.35 + 0.9 * fast + 0.8 * white); lean *= 1.0 / (1.0 + away * 3.0); vec3 rung = ripples(at.xz);
	vec3 n = normalize(n0 - across * lean.x * 0.42 - along * lean.y * 0.42 - (VIEW_MATRIX * vec4(clamp(rung.y, -0.5, 0.5), 0.0, clamp(rung.z, -0.5, 0.5), 0.0)).xyz * 0.9); n = facing(n, VIEW, 0.16);
	// the bottom
	highp vec3 bed; vec4 under = through(VERTEX, (n - n0) * 1.0, SCREEN_UV, 0.62, 0.0, INV_PROJECTION_MATRIX, bed); highp vec3 bed_at = (INV_VIEW_MATRIX * vec4(bed, 1.0)).xyz; float sunk = max(at.y - bed_at.y, 0.0); float shore = smoothstep(0.0, 0.05, min(under.a, sunk + 0.4 * white + 0.02 * bank));
	float net = rippled(bed_at.xz * 0.36 + vec2(0.0, 0.0), now * 0.8).a * 4.0, lit = smoothstep(0.02, 0.35, bright(under.rgb)); under.rgb *= 1.0 + (min(net, 3.2) - 0.92) * 0.55 * smoothstep(0.03, 0.25, sunk) * exp(-sunk * 0.7) * lit * (1.0 - white);
	under.rgb *= mix(1.0, 0.72, shore);                         // (wet things are darker)
	// Near freezing it carries less flour and goes steel blue.
	vec3 body = mix(milk, milk * vec3(1.25, 0.47, 0.92), cold), eats = mix(drinks, drinks * vec3(0.74, 1.75, 0.92), cold); vec3 left = exp(-eats * min(under.a + sunk * 0.6, 30.0) * (1.0 + 0.6 * fast)); float cloudy = 1.0 - exp(-min(under.a, 30.0) * (0.20 + 0.5 * fast));
	// foam: where it falls, where it's fast, where it runs up against something
	float rough = clamp(white * 1.05 + 0.40 * smoothstep(0.35, 0.95, fast) * (0.35 + big.b) + fast * 0.75 * smoothstep(0.32, 0.03, sunk) + 0.10 * bank * fast, 0.0, 1.0); rough = max(rough, smoothstep(0.05, 0.16, rung.x) * 0.5);
	vec3 f0 = texture(foam_tex, go * 0.42 + lean * 0.03).rgb, f1 = texture(foam_tex, vec2(go.x * 1.13 + 0.4, go.y) * vec2(-0.62, 0.62) + lean * 0.05).rgb; float order = mix(f0.r, f1.r, 0.3 + 0.3 * big.b), gather = texture(foam_tex, go * 0.12).b, bubbly = f1.g; float share = rough * (0.55 + 0.9 * gather); float foam = smoothstep(share + 0.10, share - 0.16, order) * smoothstep(0.03, 0.16, rough);
	foam = max(foam, white * smoothstep(0.35, 0.9, white) * (0.55 + 0.45 * smoothstep(0.9, 0.3, order))); float thin = foam * (0.62 + 0.38 * smoothstep(0.0, 0.25, share - order));
	vec3 froth = vec3(0.80, 0.845, 0.87) * (0.72 + 0.28 * mix(bubbly, 0.6, clamp(away * 6.0, 0.0, 1.0))) * (0.86 + 0.28 * smoothstep(0.9, 0.2, order));
	// the ice
	float skin = 0.0, dust = 0.0, rough_ice = 0.1; vec3 ice = vec3(0.0);
	if (cold > 0.05) { float wide = vn(at.xz * 0.45), mid = vn(at.xz * 1.7), tiny = vn(at.xz * 7.0); float lip = cold * 1.15 - 1.12 * (1.0 - bank) - 0.9 * fast * (1.0 - bank * 0.6) - white + 0.75 * (wide - 0.5) + 0.2 * (mid - 0.5) + 0.05 * (tiny - 0.5) + (fast < 0.01 ? 0.95 * smoothstep(0.66, 0.78, cold) : 0.0);
		skin = smoothstep(0.0, 0.012 + away * 0.3, lip); float slush = smoothstep(-0.16, 0.0, lip) * (1.0 - skin) * smoothstep(0.35, 0.65, mid * 0.5 + tiny * 0.5); under.rgb *= 1.0 - 0.35 * smoothstep(-0.10, 0.0, lip) * (1.0 - skin);
		if (skin > 0.01) { float thick = 0.03 + 0.22 * smoothstep(0.0, 0.6, lip), clear, r; vec2 slope; ice_top(at.xz, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), thick, away, ice, clear, slope, r); float rim = 1.0 - smoothstep(0.015, 0.06, lip); ice = mix(ice, FROST * 1.1, rim * 0.8); clear *= 1.0 - rim * 0.7;
			dust = smoothstep(0.0, 0.10, wide * 0.30 + mid * 0.38 + tiny * 0.12 + 0.20 * texture(ice_tex, at.xz * 0.31).a - 0.80 + 0.36 * cold + 0.14 * bank); ice = mix(ice, BLOWN, dust * 0.95); clear *= 1.0 - dust; left *= mix(vec3(1.0), exp(-ICE_EATS * thick * 1.3) * clear, skin); rough_ice = mix(r, 0.8, dust); n = normalize(mix(n, n0 - (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz, skin)); }
		thin = max(thin * (1.0 - skin), slush * 0.7); }
	// put together. What's seen through it is light already; what's in it and on it gets lit.
	float graze = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, VIEW), 0.12, 1.0), 5.0); vec3 see = under.rgb * left * (1.0 - graze) * (1.0 - thin); vec3 own = body * cloudy * (1.0 - thin); vec3 top = mix(own + pow(froth, vec3(2.2)) * thin, ice + own * 0.5 * (1.0 - dust), skin);
	ALBEDO = out_(top); EMISSION = OUTPUT_IS_SRGB ? max(out_(see + top * 0.7) - out_(top * 0.7), vec3(0.0)) : see;
	if (graze > 0.035 && thin < 0.8) { vec3 way = reflect(-VIEW, normalize(mix(n, n0, clamp(away * 4.0, 0.0, 0.7)))); way += n0 * max(0.0, 0.04 - dot(way, n0)) * 2.0; vec4 m = mirrored(VERTEX, normalize(way), PROJECTION_MATRIX, INV_PROJECTION_MATRIX, 0.5); RADIANCE = vec4(out_(m.rgb), m.a * (1.0 - skin * dust)); }
	NORMAL = n; ALPHA = max(shore, skin); ROUGHNESS = mix(mix(0.045 + clamp(away * 0.6, 0.0, 0.18), 0.75, thin), rough_ice, skin); SPECULAR = mix(0.36, 0.25, max(thin, skin));
}
