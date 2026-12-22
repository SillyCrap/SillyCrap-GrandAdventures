shader_type spatial;
// The ground, painted. What's on it comes with each point: COLOR = road, wet, snow, green; UV2 = mud, loose stones; UV = ash, tilled.
// All the colours in here are as you'd pick them in a paint box (sRGB); they're turned at the end if the renderer wants them linear.
render_mode diffuse_burley;
uniform sampler2DArray ground : filter_linear_mipmap_anisotropic, repeat_enable;       // colour, and how high: rock cobbles earth stones grass mud snow ash
uniform sampler2DArray ground_n : filter_linear_mipmap_anisotropic, repeat_enable;     // which way (xy), how rough, how open (tools/land/paint_ground.py)
uniform vec4 stone = vec4(1.0);      // what the rock is tinted
uniform float paved = 0.0;           // roads: earth, or cobbles
uniform float inside = 0.0;          // the walls of a cave
uniform float snowy = 0.0;           // how much lies on ledges too small to be on the map
uniform float lush = 0.6;            // how green the green is
uniform bool plain = false;          // for handhelds: the same picture with fewer looks at it
varying highp vec3 at;
varying vec3 lay;
varying vec2 more;

float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
// One of the materials lying on the ground: colour and height, and its slope. Two looks at it, turned and sized differently and torn
// together along its own bumps, so that the eye never finds the edge of a tile.
vec4 lying(float i, highp vec2 p, float size, float tear, out vec4 way) {
	highp vec2 u = p / size; vec4 c = texture(ground, vec3(u, i)); way = texture(ground_n, vec3(u, i)); way.xy = way.xy * 2.0 - 1.0;
	if (!plain) { highp vec2 v = vec2(u.x * 0.545 - u.y * 0.485, u.x * 0.485 + u.y * 0.545) + 0.37; vec4 d = texture(ground, vec3(v, i)); float k = smoothstep(0.42, 0.58, tear + 0.45 * (d.a - c.a)); if (k > 0.004) { vec4 e = texture(ground_n, vec3(v, i)); e.xy = e.xy * 2.0 - 1.0; e.xy = vec2(e.x * 0.75 - e.y * 0.66, e.x * 0.66 + e.y * 0.75); c = mix(c, d, k); way = mix(way, e, k); } }
	return c;
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = MODEL_NORMAL_MATRIX * NORMAL; more = UV2; }

void fragment() {
	highp vec3 px = dFdx(at), py = dFdy(at); float far = max(length(px), length(py)); float mid = 1.0 - smoothstep(0.15, 1.1, far);
	vec3 n = normalize(lay); vec3 face = normalize(cross(py, px)); face *= sign(dot(face, n)); float steep = 1.0 - n.y;
	float big = vn(at.xz * 0.035 + at.y * 0.02), some = vn(at.xz * 0.21 + 3.7), small = vn(at.xz * 1.15 - 8.1), tear = vn(at.xz * 0.33 + 11.3) * 0.7 + small * 0.3;
	float road = COLOR.r, wet = COLOR.g, snow = COLOR.b, green = COLOR.a, mud = more.x, scree = more.y, ash = UV.x, field = UV.y; vec4 t; vec4 way;

	// Rock, seen three ways on so that it never smears down a cliff; and again much bigger, for the shape of the whole face.
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z; highp vec3 q = at + (vec3(big, some, big) - 0.5) * vec3(2.4, 0.8, 2.4); const float s = 0.120; vec4 rock = vec4(0.0); vec3 lean = vec3(0.0); float open_ = 0.0;
	if (w.x > 0.02) { highp vec3 u = vec3(q.z * s, -q.y * s, 0.0); rock += texture(ground, u) * w.x; way = texture(ground_n, u); lean += vec3(0.0, way.y * 2.0 - 1.0, way.x * 2.0 - 1.0) * w.x; open_ += way.a * w.x; }
	if (w.y > 0.02) { highp vec3 u = vec3(q.xz * s, 0.0); rock += texture(ground, u) * w.y; way = texture(ground_n, u); lean += vec3(way.x * 2.0 - 1.0, 0.0, 1.0 - way.y * 2.0) * w.y; open_ += way.a * w.y; }
	if (w.z > 0.02) { highp vec3 u = vec3(q.x * s, -q.y * s, 0.0); rock += texture(ground, u) * w.z; way = texture(ground_n, u); lean += vec3(way.x * 2.0 - 1.0, way.y * 2.0 - 1.0, 0.0) * w.z; open_ += way.a * w.z; }
	if (!plain) { highp vec3 r = vec3(q.x * 0.8 + q.z * 0.6, -q.y, q.z * 0.8 - q.x * 0.6) * 0.043 + 0.37; vec4 wide = texture(ground, vec3(r.zy, 0.0)) * w.x + texture(ground, vec3(r.xz, 0.0)) * w.y + texture(ground, vec3(r.xy, 0.0)) * w.z; rock.rgb = mix(rock.rgb, wide.rgb, 0.30) * (0.66 + 0.60 * wide.a); }
	if (!plain) { float close = 1.0 - smoothstep(0.012, 0.06, far); if (close > 0.01) { highp vec3 u = (w.x > w.y && w.x > w.z) ? vec3(q.z, -q.y, 0.0) : w.y > w.z ? vec3(q.xz, 0.0) : vec3(q.x, -q.y, 0.0); u.xy = u.xy * 0.61 + 0.2; vec4 fine = texture(ground, u); way = texture(ground_n, u); rock.rgb *= mix(1.0, 0.62 + 0.76 * fine.a, close * 0.8); vec2 g = (way.xy * 2.0 - 1.0) * close * 0.55; lean += (w.x > w.y && w.x > w.z) ? vec3(0.0, g.y, g.x) : w.y > w.z ? vec3(g.x, 0.0, -g.y) : vec3(g.x, g.y, 0.0); } }
	highp float bed = at.y + at.x * 0.16 - at.z * 0.11 + big * 3.2 + some * 0.9; float beds = vn(vec2(bed * 0.62, big * 4.0)); vec3 col = rock.rgb * stone.rgb * mix(vec3(0.86, 0.89, 0.95), vec3(1.05, 1.03, 1.00), beds); float high = rock.a;
	col *= mix(vec3(1.0), vec3(1.06, 0.98, 0.88), smoothstep(0.55, 0.8, vn(at.zx * 0.09 + at.y * 0.12)) * 0.6); col *= mix(1.0, 0.74 + 0.5 * vn(vec2((at.x * 0.8 + at.z * 0.6) * 1.7, at.y * 0.15)), clamp(steep * 1.4, 0.0, 1.0) * 0.6);      // rust; and streaks, where the wet runs down
	col = mix(col, mix(vec3(0.33, 0.36, 0.22), vec3(0.56, 0.56, 0.40), small), smoothstep(0.60, 0.78, vn(at.xz * 0.8 + at.y * 0.45) + 0.25 * (high - 0.5)) * 0.5 * (0.35 + 0.65 * lush) * (1.0 - inside));      // lichen
	float rough = 0.88, shiny = 0.35, up = high; lean *= 1.0; float cover = 0.0;

	// What lies on it, each in its turn. The heights decide where one stops and the next begins: earth in the cracks, stones on top.
	float k = smoothstep(0.28, 0.46, scree + 0.30 * (some - 0.5) + 0.35 * (small - 0.5)) * (1.0 - smoothstep(0.24, 0.38, steep));
	if (k > 0.01) { t = lying(3.0, at.xz, 3.4, tear, way); k = smoothstep(0.30, 0.55, k + 0.6 * (t.a - up)); col = mix(col, t.rgb * mix(vec3(1.0), stone.rgb, 0.7), k); lean = mix(lean, vec3(way.x, 0.0, -way.y), k); up = mix(up, t.a, k); open_ = mix(open_, way.a, k); cover = max(cover, k); }
	k = smoothstep(0.26, 0.46, green + 0.34 * (small - 0.5) + 0.26 * (some - 0.5)) * (1.0 - smoothstep(0.4, 0.7, road + field * 0.6));
	if (k > 0.01) { t = lying(4.0, at.xz, 2.6, tear, way); k = smoothstep(0.32, 0.55, k + 0.5 * (t.a - up)); vec3 g = t.rgb * mix(vec3(1.18, 0.98, 0.78), vec3(0.84, 0.94, 0.76), lush) * (0.50 + 0.36 * some); g = mix(g, vec3(dot(g, vec3(0.3, 0.6, 0.1))) * vec3(1.12, 1.02, 0.78), 0.22 + 0.35 * smoothstep(0.45, 0.85, big)); col = mix(col, g, k); lean = mix(lean, vec3(way.x, 0.0, -way.y) * 0.8, k); up = mix(up, t.a, k); open_ = mix(open_, way.a, k); rough = mix(rough, 0.95, k); shiny = mix(shiny, 0.15, k); cover = max(cover, k); }
	k = smoothstep(0.30, 0.55, max(road, field * 0.8) + 0.28 * (small - 0.5) + 0.18 * (some - 0.5));
	if (k > 0.01) { t = lying(2.0, at.xz, 3.6, tear, way); if (paved > 0.01) { vec4 w2; vec4 c2 = lying(1.0, at.xz, 3.0, 0.0, w2); float p = smoothstep(0.35, 0.65, paved * smoothstep(0.45, 0.85, road) * 1.3 - 0.35 * some); t = mix(t, c2, p); way = mix(way, w2, p); }
		k = smoothstep(0.30, 0.60, k + 0.45 * (t.a - up)); vec3 g = t.rgb * mix(vec3(0.88, 0.90, 0.96), vec3(1.0), lush) * (0.84 + 0.3 * some); g *= 1.0 - 0.28 * field * smoothstep(0.1, -0.6, sin(at.x * 5.2 + small)); col = mix(col, g, k); lean = mix(lean, vec3(way.x + field * 0.5 * cos(at.x * 5.2 + small), 0.0, -way.y), k); up = mix(up, t.a, k); open_ = mix(open_, way.a, k); rough = mix(rough, 0.92, k); cover = max(cover, k); }
	k = smoothstep(0.30, 0.60, ash + 0.4 * (small - 0.5));
	if (k > 0.01) { t = lying(7.0, at.xz, 4.0, tear, way); col = mix(col, t.rgb, k); lean = mix(lean, vec3(way.x, 0.0, -way.y), k); up = mix(up, t.a, k); open_ = mix(open_, way.a, k); cover = max(cover, k); }

	// Wet: darker, and it shines. Mud: slumped, sticky, with water standing in the low bits of it.
	float damp = smoothstep(0.15, 0.75, wet + 0.35 * (small - 0.5)); float slop = smoothstep(0.24, 0.48, mud + 0.30 * (small - 0.5) + 0.2 * (some - 0.5)); float pool = 0.0;
	if (slop > 0.01) { t = lying(5.0, at.xz, 3.2, tear, way); slop = smoothstep(0.25, 0.60, slop + 0.4 * (t.a - up)); col = mix(col, t.rgb, slop); lean = mix(lean, vec3(way.x, 0.0, -way.y), slop); up = mix(up, t.a, slop); open_ = mix(open_, way.a, slop); rough = mix(rough, way.b, slop); shiny = mix(shiny, 0.55, slop); cover = max(cover, slop); pool = smoothstep(0.02, 0.16, mud * 0.42 + 0.3 * (wet - 0.3) + 0.12 * some - t.a) * slop; }
	col *= 1.0 - 0.36 * damp * (1.0 - 0.8 * slop); rough = mix(rough, 0.34, damp * 0.75 * (1.0 - slop)); shiny = mix(shiny, 0.5, damp); col = mix(col, vec3(0.16, 0.165, 0.17), pool * 0.6); rough = mix(rough, 0.06, pool); lean *= 1.0 - pool; open_ = mix(open_, 1.0, pool);

	// Snow, last: it lies thick with a clean edge, and stops short where something sticks out of it.
	float shelf = snowy * smoothstep(0.30, 0.62, n.y + 0.55 * (up - 0.5) + 0.3 * (small - 0.5) + 0.2 * (some - 0.5)) * smoothstep(0.15, 0.40, steep) * (1.0 - cover); float grip = max(snow * 1.25 - 0.55 * smoothstep(0.35, 0.62, steep), shelf * 0.95) + 0.26 * (some - 0.5) + 0.20 * (small - 0.5) - 0.50 * (up - 0.45); float white = smoothstep(0.34, 0.40 + far * 0.3, grip), deep = smoothstep(0.34, 0.66, grip);
	if (white > 0.01) { t = lying(6.0, at.xz + n.xz * 1.5, 7.0, tear, way); vec3 c = t.rgb * mix(vec3(0.60, 0.655, 0.735), vec3(0.79, 0.80, 0.815), clamp(0.15 + 0.6 * some + 0.5 * big - 0.9 * steep + 0.3 * (small - 0.5), 0.0, 1.0)); c = mix(c, c * vec3(0.80, 0.77, 0.74), clamp(road * 0.6 * (0.5 + small), 0.0, 1.0)); col = mix(col, c * mix(0.90, 1.0, deep), white); lean = mix(lean, vec3(way.x, 0.0, -way.y) * 1.3 * (1.0 - smoothstep(0.08, 0.35, steep)) + vec3(vn(at.xz * 0.55 + 3.0) - vn(at.xz * 0.55 + vec2(3.35, 3.0)), 0.0, vn(at.xz * 0.55 + 3.0) - vn(at.xz * 0.55 + vec2(3.0, 3.35))) * 0.8, white); open_ = mix(open_, 1.0, white * 0.8); rough = mix(rough, 0.72, white); shiny = mix(shiny, 0.4, white);
		vec3 ax = cross(py, n), ay = cross(n, px); float area = dot(px, ax); vec3 lip = (ax * dFdx(deep) + ay * dFdy(deep)) * sign(area) / max(abs(area), 1e-6) * 0.10; n = normalize(n - clamp(lip, -0.8, 0.8) * mid * white); }

	vec3 nn = normalize(mix(n, face, 0.22 * smoothstep(0.25, 0.5, steep) * (1.0 - white))); nn = normalize(nn + lean * mix(0.35, 1.0, mid)); NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	col *= mix(1.0, 0.45 + 0.55 * open_, 0.7 * mid); if (inside > 0.5) col *= mix(0.62, 0.9, clamp(n.y, 0.0, 1.0));
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); ROUGHNESS = rough; SPECULAR = shiny; METALLIC = 0.0;
}
