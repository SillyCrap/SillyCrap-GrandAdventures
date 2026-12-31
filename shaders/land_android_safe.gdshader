shader_type spatial;
// The ground, painted. What's on it comes with each point: COLOR = road, wet, snow, green; UV2 = mud, loose stones (less than nothing: how much of the sky is hidden from here); UV = ash, tilled.
// All the colours in here are as you'd pick them in a paint box (sRGB); they're turned at the end if the renderer wants them linear.
render_mode diffuse_burley;
uniform sampler2DArray ground : filter_linear_mipmap_anisotropic, repeat_enable;       // colour, and how high: rock cobbles earth stones grass mud snow ash
uniform sampler2DArray ground_n : filter_linear_mipmap_anisotropic, repeat_enable;     // which way (xy), how rough, how open (tools/land/paint_ground.py)
uniform sampler2DArray close : filter_linear_mipmap_anisotropic, repeat_enable;        // the same with your nose to it: broken stone, river stone, moss, lichen; a metre of each (tools/land/paint_stone.py)
uniform sampler2DArray close_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 stone = vec4(1.0);      // what the rock is tinted
uniform float paved = 0.0;           // roads: earth, or cobbles
uniform float inside = 0.0;          // the walls of a cave
uniform float snowy = 0.0;           // how much lies on ledges too small to be on the map
uniform float lush = 0.6;            // how green the green is
#include "res://shaders/climate.gdshaderinc"      // (climate 1: lush, snowy and stone come from where it is instead)
uniform bool plain = false;          // for handhelds: the same picture with fewer looks at it
uniform sampler2DArray tread_pages : filter_linear, repeat_disable;      // who's walked here (scripts/land/tread.gd)
uniform sampler2D tread_where : filter_nearest, repeat_enable;
uniform bool trodden = false;
global uniform float tread_now;
global uniform bool snow_footprints_enabled;
varying highp vec3 at;
varying vec3 lay;
varying vec2 more;

// Android GLES: never derive from a zero length vector at grazing angles.
vec3 safe_unit(vec3 value, vec3 fallback) {
 float mag2 = dot(value, value);
 return mag2 > 1e-16 && mag2 < 1e18 ? value * inversesqrt(mag2) : fallback;
}
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
// One of the materials lying on the ground: colour and height, and its slope. Two looks at it, turned and sized differently and torn
// together along its own bumps, so that the eye never finds the edge of a tile.
vec4 seen(float i, highp vec2 p, highp vec2 dx, highp vec2 dy, float size, float tear, out vec4 way) {
	highp vec2 u = p / size; dx /= size; dy /= size; vec4 c = textureGrad(ground, vec3(u, i), dx, dy); way = textureGrad(ground_n, vec3(u, i), dx, dy); way.xy = way.xy * 2.0 - 1.0;
	if (!plain) { highp vec2 v = vec2(u.x * 0.545 - u.y * 0.485, u.x * 0.485 + u.y * 0.545) + 0.37; vec4 d = textureGrad(ground, vec3(v, i), dx * 0.73, dy * 0.73); float k = smoothstep(0.42, 0.58, tear + 0.45 * (d.a - c.a)); if (k > 0.004) { vec4 e = textureGrad(ground_n, vec3(v, i), dx * 0.73, dy * 0.73); e.xy = e.xy * 2.0 - 1.0; e.xy = vec2(e.x * 0.75 - e.y * 0.66, e.x * 0.66 + e.y * 0.75); c = mix(c, d, k); way = mix(way, e, k); } }
	return c;
}
// The same from whichever side it's seen (w: how much from the east, from above, from the south), so that nothing smears down a bank. tilt: how it leans.
// px, py: how far p goes from one pixel to the next. It has to be told: next to an "if" the card can't work it out.
vec4 lying(float i, highp vec3 p, highp vec3 px, highp vec3 py, vec3 w, float size, float tear, out vec4 way, out vec3 tilt) {
	vec4 c = vec4(0.0), v; way = vec4(0.0); tilt = vec3(0.0); w = max(w - 0.04, vec3(0.0)); w /= max(w.x + w.y + w.z, 1e-8);      // (each side comes in from nothing: a jump here shows up as a line of dots)
	if (w.y > 0.0) { c += seen(i, p.xz, px.xz, py.xz, size, tear, v) * w.y; way += v * w.y; tilt += vec3(v.x, 0.0, -v.y) * w.y; }
	if (w.x > 0.0) { c += seen(i, vec2(p.z, -p.y), vec2(px.z, -px.y), vec2(py.z, -py.y), size, tear, v) * w.x; way += v * w.x; tilt += vec3(0.0, v.y, v.x) * w.x; }
	if (w.z > 0.0) { c += seen(i, vec2(p.x, -p.y), vec2(px.x, -px.y), vec2(py.x, -py.y), size, tear, v) * w.z; way += v * w.z; tilt += vec3(v.x, v.y, 0.0) * w.z; }
	return c;
}
// How hard it's pressed at p, less what's filled in since. It stands up round the edge of a print and goes down in the middle.
float pressed(highp vec2 p, float page, highp vec2 cell, float over) {
	vec4 t = textureLod(tread_pages, vec3((p / 16.0 - cell) * (254.0 / 256.0) + 1.0 / 256.0, page), 0.0); float age = mod(tread_now - floor(t.g * 255.0 + 0.5), 256.0); return t.r * (1.0 - smoothstep(over * 0.25, over, age));
}
float dent(float p) { return smoothstep(0.03, 0.20, p) * (1.0 - smoothstep(0.22, 0.42, p)) * 0.35 - smoothstep(0.24, 0.80, p); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = MODEL_NORMAL_MATRIX * NORMAL; more = UV2; }

void fragment() {
	highp vec3 px = dFdx(at), py = dFdy(at); float far = max(length(px), length(py)); float mid = 1.0 - smoothstep(0.15, 1.1, far);
	vec3 n = safe_unit(lay, vec3(0.0, 1.0, 0.0)); vec3 face = safe_unit(cross(py, px), n); face *= dot(face, n) < 0.0 ? -1.0 : 1.0; float steep = 1.0 - n.y;
	float big = vn(at.xz * 0.035 + at.y * 0.02), some = vn(at.xz * 0.21 + 3.7), small = vn(at.xz * 1.15 - 8.1), tear = vn(at.xz * 0.33 + 11.3) * 0.7 + small * 0.3, crumb = far < 0.05 ? vn(at.xz * 6.3 + at.y * 3.1) * 0.6 + vn(at.zx * 15.0 - at.y * 7.0) * 0.4 : 0.5;      // (crumb: for ragged edges, close to)
	float lush_ = lush, snowy_ = snowy; vec3 stone_ = stone.rgb;
	if (climate > 0.5) { float c = chill(at + vec3(0.0, (some - 0.5) * 5.0, 0.0)) * (1.0 - smoothstep(0.45, 0.80, -more.y)); lush_ = mix(0.92, 0.24, c); snowy_ = mix(0.0, 0.72, smoothstep(0.25, 0.95, c)); stone_ = mix(vec3(0.99, 1.00, 0.97), vec3(0.92, 0.97, 1.05), c); }
	float road = COLOR.r, wet = COLOR.g, snow = COLOR.b, green = COLOR.a, mud = more.x, scree = max(more.y, 0.0), ash = UV.x, field = UV.y; vec4 t; vec4 way; vec3 tilt = vec3(0.0);

	// Footprints.
	float print = 0.0, rim = 0.0; vec2 dip = vec2(0.0);
	if (snow_footprints_enabled && trodden && far < 0.12 && inside < 0.5) { highp vec2 cell = floor(at.xz / 16.0); float page = texelFetch(tread_where, ivec2(mod(cell, 64.0)), 0).r * 255.0 - 1.0;
		if (page > -0.5 && page < 39.5) { float over = mix(200.0, 110.0, smoothstep(0.2, 0.5, mud)); const float e = 0.055; float soft = clamp(max(snow * 1.4, mud * 1.3), 0.15, 1.0); highp vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float p = pressed(at.xz, page, cell, over); highp vec2 z = at.xz + look.xz / max(look.y, 0.35) * dent(p) * 0.10 * soft; p = pressed(z, page, cell, over); float h = dent(p); dip = vec2(dent(pressed(z + vec2(e, 0.0), page, cell, over)) - h, dent(pressed(z + vec2(0.0, e), page, cell, over)) - h) * soft * 2.1 * (1.0 - smoothstep(0.05, 0.12, far)); print = max(-h, 0.0) * soft; rim = max(h, 0.0) * soft; } }

	vec3 w = pow(abs(safe_unit(mix(n, face, 0.5), n)), vec3(5.0)); w /= max(w.x + w.y + w.z, 1e-8); bool east = w.x > w.y && w.x > w.z, top = !east && w.y > w.z;
	highp vec2 hand = east ? vec2(at.z, -at.y) : top ? at.xz : vec2(at.x, -at.y), hx = east ? vec2(px.z, -px.y) : top ? px.xz : vec2(px.x, -px.y), hy = east ? vec2(py.z, -py.y) : top ? py.xz : vec2(py.x, -py.y);      // (the side that faces us)
	// Rock, seen three ways on so that it never smears down a cliff; and again much bigger, for the shape of the whole face.
	highp vec3 q = at + (vec3(big, some, big) - 0.5) * vec3(2.4, 0.8, 2.4); const float s = 0.120; vec4 rock = vec4(0.0); vec3 lean = vec3(0.0); float open_ = 0.0;
	if (w.x > 0.02) { highp vec3 u = vec3(q.z * s, -q.y * s, 0.0); rock += textureGrad(ground, u, vec2(px.z, -px.y) * s, vec2(py.z, -py.y) * s) * w.x; way = textureGrad(ground_n, u, vec2(px.z, -px.y) * s, vec2(py.z, -py.y) * s); lean += vec3(0.0, way.y * 2.0 - 1.0, way.x * 2.0 - 1.0) * w.x; open_ += way.a * w.x; }
	if (w.y > 0.02) { highp vec3 u = vec3(q.xz * s, 0.0); rock += textureGrad(ground, u, px.xz * s, py.xz * s) * w.y; way = textureGrad(ground_n, u, px.xz * s, py.xz * s); lean += vec3(way.x * 2.0 - 1.0, 0.0, 1.0 - way.y * 2.0) * w.y; open_ += way.a * w.y; }
	if (w.z > 0.02) { highp vec3 u = vec3(q.x * s, -q.y * s, 0.0); rock += textureGrad(ground, u, vec2(px.x, -px.y) * s, vec2(py.x, -py.y) * s) * w.z; way = textureGrad(ground_n, u, vec2(px.x, -px.y) * s, vec2(py.x, -py.y) * s); lean += vec3(way.x * 2.0 - 1.0, way.y * 2.0 - 1.0, 0.0) * w.z; open_ += way.a * w.z; }
	if (!plain) { highp vec3 r = vec3(q.x * 0.8 + q.z * 0.6, -q.y, q.z * 0.8 - q.x * 0.6) * 0.043 + 0.37; vec4 wide = texture(ground, vec3(r.zy, 0.0)) * w.x + texture(ground, vec3(r.xz, 0.0)) * w.y + texture(ground, vec3(r.xy, 0.0)) * w.z; rock.rgb = mix(rock.rgb, wide.rgb, 0.30) * (0.66 + 0.60 * wide.a); }
	float broad = rock.a;
	if (!plain) { float near_ = 1.0 - smoothstep(0.010, 0.045, far); if (near_ > 0.01) { rock.rgb = mix(rock.rgb, textureLod(ground, vec3(0.5, 0.5, 0.0), 8.0).rgb, near_ * 0.45); highp vec3 u = east ? vec3(q.z, -q.y, 0.0) : top ? vec3(q.xz, 0.0) : vec3(q.x, -q.y, 0.0); float worn_ = smoothstep(0.45, 0.8, wet + 0.3 * (some - 0.5)); u.xy = u.xy * 0.83 + 0.2; u.z = 0.0; vec4 fine = textureGrad(close, u, hx * 0.8, hy * 0.8); way = textureGrad(close_n, u, hx * 0.8, hy * 0.8); if (worn_ > 0.02) { u.z = 1.0; fine = mix(fine, textureGrad(close, u, hx * 0.8, hy * 0.8), worn_); way = mix(way, textureGrad(close_n, u, hx * 0.8, hy * 0.8), worn_); } rock.rgb *= mix(vec3(1.0), fine.rgb * 2.0, near_ * 0.85); rock.a = mix(rock.a, fine.a, near_ * 0.5); open_ *= mix(1.0, way.a, near_ * 0.9); vec2 g = (way.xy * 2.0 - 1.0) * near_ * 0.95;
		u.xy = u.xy * 0.9 + 0.4; u.z = 3.0; vec4 crust = textureGrad(close, u, hx * 0.8, hy * 0.8); float share = clamp(0.10 + 0.35 * lush_ - 0.7 * wet + 0.6 * (some - 0.5), 0.0, 0.6) * (1.0 - inside); rock.rgb = mix(rock.rgb, crust.rgb * 0.85, smoothstep(1.0 - share, 1.06 - share, crust.a) * 0.6 * near_ * step(0.02, share)); lean += east ? vec3(0.0, g.y, g.x) : top ? vec3(g.x, 0.0, -g.y) : vec3(g.x, g.y, 0.0); } }
	highp float bed = at.y + at.x * 0.16 - at.z * 0.11 + big * 3.2 + some * 0.9; float beds = vn(vec2(bed * 0.62, big * 4.0)); rock.rgb = mix(vec3(dot(rock.rgb, vec3(0.32, 0.56, 0.12))) * vec3(0.955, 1.0, 1.055), rock.rgb, 0.55);      // (cool, the way the mountains are)
	vec3 col = rock.rgb * stone_ * mix(vec3(0.86, 0.89, 0.95), vec3(1.05, 1.03, 1.00), beds); float high = rock.a;
	col *= mix(vec3(1.0), vec3(1.06, 0.98, 0.88), smoothstep(0.55, 0.8, vn(at.zx * 0.09 + at.y * 0.12)) * 0.6); col *= mix(1.0, 0.80 + 0.36 * vn(vec2((at.x * 0.8 + at.z * 0.6) * 5.5 + some * 2.0, at.y * 0.55)), smoothstep(0.30, 0.70, steep) * smoothstep(0.35, 0.7, vn(at.xz * 0.30 + at.y * 0.21)) * 0.8);      // rust; and streaks, where the wet runs down
	col = mix(col, mix(vec3(0.33, 0.36, 0.22), vec3(0.56, 0.56, 0.40), small), smoothstep(0.60, 0.78, vn(at.xz * 0.8 + at.y * 0.45) + 0.25 * (high - 0.5)) * 0.5 * (0.35 + 0.65 * lush_) * (1.0 - inside));      // lichen
	float rough = 0.88, shiny = 0.35, up = high; lean *= 1.0; float cover = 0.0;

	// What lies on it, each in its turn. The heights decide where one stops and the next begins: earth in the cracks, stones on top.
	float k = smoothstep(0.28, 0.46, scree + 0.30 * (some - 0.5) + 0.35 * (small - 0.5)) * (1.0 - smoothstep(0.10, 0.34, mix(steep, max(steep, 1.0 - face.y), 0.7) + 0.12 * (small - 0.5)));
	vec3 one = w * w * w; one /= max(one.x + one.y + one.z, 1e-8);      // (stones seen from two sides at once are two stones on top of each other: one side at a time)
	if (k > 0.01) { t = lying(3.0, at, px, py, one, 1.9, tear, way, tilt); k = smoothstep(0.34, 0.50, k + 0.8 * (t.a - up) + 0.22 * (crumb - 0.5)); if (!plain && far < 0.04) { float c = 1.0 - smoothstep(0.008, 0.04, far); highp vec3 u = vec3(hand * 1.7 + floor(t.a * 6.0) * 0.23, 1.0); t.rgb *= mix(vec3(1.0), textureGrad(close, u, hx * 1.7, hy * 1.7).rgb * 2.0, c * 0.9); vec2 g = (textureGrad(close_n, u, hx * 1.7, hy * 1.7).xy * 2.0 - 1.0) * c * 0.6; tilt += vec3(g.x, 0.0, -g.y) * w.y; } col = mix(col, t.rgb * mix(vec3(1.0), stone_, 0.7), k); lean = mix(lean, tilt, k); up = mix(up, t.a, k); open_ = mix(open_, way.a, k); cover = max(cover, k); }
	k = smoothstep(0.26, 0.46, green + 0.34 * (small - 0.5) + 0.26 * (some - 0.5)) * (1.0 - smoothstep(0.4, 0.7, road + field * 0.6)) * (1.0 - smoothstep(0.26, 0.56, steep + 0.22 * (small - 0.5) + 0.12 * (some - 0.5)));
	if (k > 0.01) { t = lying(4.0, at, px, py, w, 1.7, tear, way, tilt); if (!plain && far < 0.05) { vec4 m = textureGrad(close, vec3(hand * 0.9, 2.0), hx * 0.9, hy * 0.9); vec4 mw = textureGrad(close_n, vec3(hand * 0.9, 2.0), hx * 0.9, hy * 0.9); float turf = smoothstep(0.35, 0.65, some * 0.6 + small * 0.4 + 0.25 * (m.a - t.a) + 0.3 * wet) * (1.0 - smoothstep(0.02, 0.05, far)); t = mix(t, vec4(pow(m.rgb, vec3(0.75)) * vec3(1.02, 0.95, 0.9), m.a), turf); way = mix(way, vec4(mw.xy * 2.0 - 1.0, mw.zw), turf); tilt = mix(tilt, vec3(mw.x * 2.0 - 1.0, 0.0, 1.0 - mw.y * 2.0) * w.y, turf); } k = smoothstep(0.36, 0.52, k + 0.5 * (t.a - up) + 0.75 * (crumb - 0.5) * (1.0 - smoothstep(0.6, 1.0, k))); vec3 g = t.rgb * mix(vec3(1.18, 0.98, 0.78), vec3(0.84, 0.94, 0.76), lush_) * mix(0.50, 0.92, smoothstep(0.75, 1.0, lush_)) * (1.0 + 0.72 * some * (1.0 - 0.5 * smoothstep(0.75, 1.0, lush_))); g = mix(g, vec3(dot(g, vec3(0.3, 0.6, 0.1))) * vec3(1.12, 1.02, 0.78), 0.22 + 0.35 * smoothstep(0.45, 0.85, big)); col = mix(col, g, k); lean = mix(lean, tilt * 0.8, k); up = mix(up, t.a, k); open_ = mix(open_, way.a, k); rough = mix(rough, 0.95, k); shiny = mix(shiny, 0.15, k); cover = max(cover, k); }
	k = smoothstep(0.30, 0.55, max(road, field * 0.8) + 0.28 * (small - 0.5) + 0.18 * (some - 0.5)) * (1.0 - smoothstep(0.24, 0.50, max(steep, 1.0 - face.y) + 0.10 * (small - 0.5)));
	if (k > 0.01) { t = lying(2.0, at, px, py, w, 3.6, tear, way, tilt); if (paved > 0.01) { vec4 w2; vec3 tilt2; vec4 c2 = lying(1.0, at, px, py, w, 3.0, 0.0, w2, tilt2); float p = smoothstep(0.35, 0.65, paved * smoothstep(0.45, 0.85, road) * 1.3 - 0.35 * some); t = mix(t, c2, p); way = mix(way, w2, p); tilt = mix(tilt, tilt2, p); }
		k = smoothstep(0.30, 0.60, k + 0.45 * (t.a - up)); if (!plain && far < 0.05) { float c = 1.0 - smoothstep(0.010, 0.05, far); vec4 grit = textureGrad(close, vec3(hand * 1.35 + 0.3, 0.0), hx * 1.35, hy * 1.35); t.rgb *= mix(vec3(1.0), vec3(dot(grit.rgb, vec3(0.66))), c * 0.75); }
		vec3 g = mix(vec3(dot(t.rgb, vec3(0.32, 0.56, 0.12))) * vec3(1.03, 1.0, 0.96), t.rgb, mix(0.42, 0.85, lush_)) * mix(vec3(0.80, 0.82, 0.86), vec3(0.96), lush_) * (0.80 + 0.34 * some); g *= 1.0 - 0.28 * field * (1.0 - smoothstep(-0.6, 0.1, sin(at.x * 5.2 + small))); col = mix(col, g, k); lean = mix(lean, tilt + vec3(field * 0.5 * cos(at.x * 5.2 + small), 0.0, 0.0), k); up = mix(up, t.a, k); open_ = mix(open_, way.a, k); rough = mix(rough, 0.92, k); cover = max(cover, k); }
	k = smoothstep(0.30, 0.60, ash + 0.4 * (small - 0.5));
	if (k > 0.01) { t = lying(7.0, at, px, py, w, 4.0, tear, way, tilt); col = mix(col, t.rgb, k); lean = mix(lean, tilt, k); up = mix(up, t.a, k); open_ = mix(open_, way.a, k); cover = max(cover, k); }

	// Wet: darker, and it shines. Mud: slumped, sticky, with water standing in the low bits of it.
	float damp = smoothstep(0.15, 0.75, wet + 0.35 * (small - 0.5)); float slop = smoothstep(0.24, 0.48, mud + 0.30 * (small - 0.5) + 0.2 * (some - 0.5)); float pool = 0.0;
	if (slop > 0.01) { t = lying(5.0, at, px, py, w, 3.2, tear, way, tilt); slop = smoothstep(0.25, 0.60, slop + 0.4 * (t.a - up)); col = mix(col, t.rgb, slop); lean = mix(lean, tilt, slop); up = mix(up, t.a, slop); open_ = mix(open_, way.a, slop); rough = mix(rough, way.b, slop); shiny = mix(shiny, 0.55, slop); cover = max(cover, slop); pool = smoothstep(0.02, 0.16, mud * 0.42 + 0.3 * (wet - 0.3) + 0.12 * some - t.a) * slop; pool = max(pool, smoothstep(0.55, 0.95, print) * slop * smoothstep(0.2, 0.6, mud)); col *= 1.0 - 0.30 * print * slop; col *= 1.0 + 0.5 * rim * slop; }
	col *= 1.0 - 0.36 * damp * (1.0 - 0.8 * slop); rough = mix(rough, 0.34, damp * 0.75 * (1.0 - slop)); shiny = mix(shiny, 0.5, damp); col = mix(col, vec3(0.16, 0.165, 0.17), pool * 0.6); rough = mix(rough, 0.06, pool); lean *= 1.0 - pool; open_ = mix(open_, 1.0, pool);

	up = mix(mix(broad, 0.5, 0.35), up, max(cover, 0.25));      // (not every chip of the rock under it)
	// Snow, last: it lies thick with a clean edge, and stops short where something sticks out of it.
	float shelf = snowy_ * smoothstep(0.30, 0.62, n.y + 0.55 * (up - 0.5) + 0.3 * (small - 0.5) + 0.2 * (some - 0.5)) * smoothstep(0.15, 0.40, steep) * (1.0 - cover); float grip = max(snow * 1.25 - 0.55 * smoothstep(0.35, 0.62, steep), shelf * 0.95) + 0.26 * (some - 0.5) + 0.20 * (small - 0.5) - 0.50 * (up - 0.45) - print * mix(0.62, 0.10, smoothstep(0.35, 0.8, snow)) + rim * 0.3; float wall = smoothstep(0.26, 0.52, max(steep, mix(steep, 1.0 - face.y, 0.35)));
	if (wall > 0.01) { float sits = safe_unit(n * 1.6 + lean, n).y; float shelves = sits + 0.30 * (some - 0.5) + 0.34 * (crumb - 0.5) + 0.16 * (small - 0.5); grip -= wall * (0.62 - 1.05 * smoothstep(0.42, 0.80, shelves)); }      // (on a rock face it only lies where the rock sticks out enough to hold it: along the ledges and in the cracks, not in patches pasted on)
	grip -= 1.0 - smoothstep(0.0, 0.03, snow + snowy_);      // (where there's none there's none: not a flake in the cracks either)
	float white = smoothstep(0.34, 0.40 + far * 0.3 + wall * 0.10, grip), deep = smoothstep(0.34, 0.66, grip);
	// Round its edge it's half gone: soaked dark ground, with the last thin crust of it caught in the low bits and between the blades.
	float slush = smoothstep(-0.14, 0.26, grip) * smoothstep(0.02, 0.16, snow) * (1.0 - 0.7 * smoothstep(0.35, 0.7, steep)); if (slush > 0.01) { col *= 1.0 - 0.20 * slush; rough = mix(rough, 0.55, 0.5 * slush); float crust = smoothstep(0.50, 0.68, slush * 0.62 + 0.55 * (crumb - 0.5) + 0.30 * (0.5 - up) + 0.16 * (small - 0.5)); col = mix(col, vec3(0.60, 0.645, 0.71) * (0.86 + 0.24 * crumb), crust * 0.72); }
	// Compute the snow edge derivative in converged fragment control flow.
	float edge = smoothstep(0.30, 0.72, grip + 0.50 * (up - 0.45));
	highp vec2 edge_gradient = vec2(dFdx(edge), dFdy(edge));
	if (white > 0.01) { t = lying(6.0, at + vec3(n.x, 0.0, n.z) * 1.5, px, py, w, 7.0, tear, way, tilt); vec3 c = t.rgb * mix(vec3(0.545, 0.605, 0.69), vec3(0.725, 0.735, 0.755), clamp(0.15 + 0.6 * some + 0.5 * big - 0.9 * steep + 0.3 * (small - 0.5), 0.0, 1.0)); float tramped = smoothstep(0.22, 0.70, road + 0.25 * (small - 0.5)); c = mix(c, c * vec3(0.90, 0.875, 0.85) * (0.84 + 0.30 * crumb), tramped); c *= mix(vec3(1.0), vec3(0.72, 0.80, 0.92), print); col = mix(col, c * mix(0.90, 1.0, deep), white); lean = mix(lean, tilt * mix(1.3, 0.35, tramped) * (1.0 - smoothstep(0.08, 0.35, steep)) + tramped * mid * 0.5 * vec3(vn(at.xz * 5.3) - vn(at.xz * 5.3 + vec2(0.5, 0.0)), 0.0, vn(at.xz * 5.3) - vn(at.xz * 5.3 + vec2(0.0, 0.5))) + vec3(vn(at.xz * 0.55 + 3.0) - vn(at.xz * 0.55 + vec2(3.35, 3.0)), 0.0, vn(at.xz * 0.55 + 3.0) - vn(at.xz * 0.55 + vec2(3.0, 3.35))) * 0.8, white); open_ = mix(open_, 1.0, white * 0.8); rough = mix(rough, 0.72, white); shiny = mix(shiny, 0.4, white);
		vec3 ax = cross(py, n), ay = cross(n, px); float area = dot(px, ax); vec3 lip = (ax * edge_gradient.x + ay * edge_gradient.y) * sign(area) / max(abs(area), 1e-6) * 0.10; n = safe_unit(n - clamp(lip, -0.35, 0.35) * mid * white * (1.0 - smoothstep(0.05, 0.25, far)) * (1.0 - smoothstep(0.16, 0.34, steep)), n); }

	vec3 nn = safe_unit(mix(n, face, 0.22 * smoothstep(0.25, 0.5, steep) * (1.0 - white)), n); nn = safe_unit(nn + lean * mix(0.35, 1.0, mid) * (1.0 - 0.7 * print) - vec3(dip.x, 0.0, dip.y), n); NORMAL = safe_unit((VIEW_MATRIX * vec4(nn, 0.0)).xyz, NORMAL);
	col *= mix(1.0, 0.45 + 0.55 * open_, 0.7 * mid); if (inside > 0.5) col *= mix(0.62, 0.9, clamp(n.y, 0.0, 1.0));
	float hidden = max(-more.y, 0.0); col *= 1.0 - 0.45 * hidden;
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); ROUGHNESS = rough; SPECULAR = shiny; METALLIC = 0.0;
	AO = 1.0 - 0.75 * hidden; AO_LIGHT_AFFECT = 0.2;
}
