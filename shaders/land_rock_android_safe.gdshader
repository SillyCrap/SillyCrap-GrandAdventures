shader_type spatial;
// Loose rock and crags. From afar in the same paint as the ground (land.gdshader); up close in stone, moss and lichen (tools/land/paint_stone.py).
// INSTANCE_CUSTOM: dice, how snowy it is there, how wet, how mossy. COLOR and UV: scripts/land/rocks.gd, mesh().
render_mode diffuse_burley;
uniform sampler2DArray ground : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray close : filter_linear_mipmap_anisotropic, repeat_enable;      // broken stone, river stone, moss, lichen; a metre of each
uniform sampler2DArray close_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 stone = vec4(1.0);
uniform float lush = 0.6;
#include "res://shaders/climate.gdshaderinc"
varying highp vec3 at;
varying vec3 lay;
varying vec4 own;
// Android GLES: never derive from a zero length vector at grazing angles.
vec3 safe_unit(vec3 value, vec3 fallback) {
 float mag2 = dot(value, value);
 return mag2 > 1e-16 && mag2 < 1e18 ? value * inversesqrt(mag2) : fallback;
}
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
// A picture put on from the three sides, whichever face it most. way: which way it leans there, how rough, how open.
vec4 wrapped(sampler2DArray pic, sampler2DArray pic_n, highp vec3 q, highp vec3 qx, highp vec3 qy, vec3 w, float layer, out vec3 lean, out vec2 more) {
	vec4 c = vec4(0.0), t; lean = vec3(0.0); more = vec2(0.0); float all = 0.0;
	if (w.x > 0.04) { highp vec3 u = vec3(q.z, -q.y, layer); c += textureGrad(pic, u, vec2(qx.z, -qx.y), vec2(qy.z, -qy.y)) * w.x; t = textureGrad(pic_n, u, vec2(qx.z, -qx.y), vec2(qy.z, -qy.y)); lean += vec3(0.0, t.y * 2.0 - 1.0, t.x * 2.0 - 1.0) * w.x; more += t.zw * w.x; all += w.x; }
	if (w.y > 0.04) { highp vec3 u = vec3(q.xz, layer); c += textureGrad(pic, u, vec2(qx.xz), vec2(qy.xz)) * w.y; t = textureGrad(pic_n, u, vec2(qx.xz), vec2(qy.xz)); lean += vec3(t.x * 2.0 - 1.0, 0.0, 1.0 - t.y * 2.0) * w.y; more += t.zw * w.y; all += w.y; }
	if (w.z > 0.04) { highp vec3 u = vec3(q.x, -q.y, layer); c += textureGrad(pic, u, vec2(qx.x, -qx.y), vec2(qy.x, -qy.y)) * w.z; t = textureGrad(pic_n, u, vec2(qx.x, -qx.y), vec2(qy.x, -qy.y)); lean += vec3(t.x * 2.0 - 1.0, t.y * 2.0 - 1.0, 0.0) * w.z; more += t.zw * w.z; all += w.z; }
	all = max(all, 1e-8); lean /= all; more /= all; return c / all;
}
void vertex() {
	lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); own = INSTANCE_CUSTOM; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// (the snow on top has thickness)
	float top = smoothstep(0.5, 0.9, COLOR.b) * smoothstep(0.1, 0.6, own.y) * step(own.y, 2.0); float up = length(MODEL_MATRIX[1].xyz); VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0)) * top * min(own.y, 1.0) * 0.13 * min(up, 1.5);
}
void fragment() {
	vec3 n = safe_unit(lay, vec3(0.0, 1.0, 0.0)); highp vec3 px = dFdx(at), py = dFdy(at); float far = max(length(px), length(py)), near = 1.0 - smoothstep(0.008, 0.035, far); float small = vn(at.xz * 1.3 + at.y * 0.7), some = vn(at.xz * 0.3 + at.y * 0.2 + own.x * 7.0); float kind = UV.x, edge = UV.y * 2.0 - 1.0, dice = fract(COLOR.r * 5.7 + own.x * 3.1);
	float lush_ = lush, freeze = 0.0; vec3 stone_ = stone.rgb; if (climate > 0.5) { freeze = chill(at + vec3(0.0, (some - 0.5) * 5.0, 0.0)); lush_ = mix(0.92, 0.24, freeze); stone_ = mix(vec3(0.99, 1.00, 0.97), vec3(0.92, 0.97, 1.05), freeze); }
	vec3 w = pow(abs(n), vec3(6.0)); w /= max(w.x + w.y + w.z, 1e-8); highp vec3 q = at + (own.x + COLOR.r * 3.0) * 13.0; highp vec3 qx = dFdx(q), qy = dFdy(q); vec3 lean, lean2; vec2 more, more2; vec4 rock;
	// The stone. A cliff is split in tall blocks; a rock is one piece of it; a river stone is smooth, and comes from who knows where.
	vec3 plain = textureLod(ground, vec3(0.5, 0.5, 0.0), 9.0).rgb;
	if (kind < 0.25) rock = wrapped(ground, ground_n, q * 0.14, qx * 0.14, qy * 0.14, w, 0.0, lean, more);
	else { rock = wrapped(close, close_n, q * 0.36, qx * 0.36, qy * 0.36, w, 0.0, lean, more); rock.rgb = plain * vec3(0.86, 0.865, 0.875) * mix(vec3(1.0), rock.rgb * 2.0, 0.85); if (kind > 0.9) { lean *= 0.25; more.y = mix(more.y, 1.0, 0.75); rock.rgb = mix(plain, rock.rgb, 0.4); } }
	rock.rgb = mix(vec3(dot(rock.rgb, vec3(0.32, 0.56, 0.12))) * vec3(0.955, 1.0, 1.055), rock.rgb, kind > 0.9 ? 0.75 : 0.38);      // (cool, like the ground: land.gdshader)
	vec3 col = rock.rgb * stone_; float rough = 0.88, shiny = 0.35, open_ = more.y, high = rock.a;
	if (kind > 0.7) col *= dice < 0.42 ? vec3(0.96, 0.985, 1.03) : dice < 0.60 ? vec3(1.22, 1.18, 1.10) : dice < 0.76 ? vec3(0.68, 0.70, 0.73) : dice < 0.90 ? vec3(1.20, 1.03, 0.82) : vec3(0.92, 1.00, 0.88);
	else col *= mix(0.86, 1.14, fract(COLOR.r * 7.3 + own.x)) * mix(vec3(0.91, 0.94, 0.99), vec3(1.00, 0.97, 0.92), fract(COLOR.r * 3.1));
	if (near > 0.01) { vec4 c = wrapped(close, close_n, q * (kind > 0.9 ? 1.9 : 1.15), qx * (kind > 0.9 ? 1.9 : 1.15), qy * (kind > 0.9 ? 1.9 : 1.15), w, kind > 0.7 ? 1.0 : 0.0, lean2, more2); col *= mix(vec3(1.0), c.rgb * 2.0, near * 0.85); lean = lean * (1.0 - 0.3 * near) + lean2 * near * 0.85; high = mix(high, c.a, 0.6 * near); open_ *= mix(1.0, more2.y, near); rough = mix(rough, more2.x, near * 0.7); }
	// Edges are rubbed pale, crevices keep the dirt.
	col *= 1.0 + 0.42 * smoothstep(0.05, 0.6, edge + 0.4 * (high - 0.5)) * (1.0 - 0.5 * own.z); float nook = smoothstep(0.0, 0.7, -edge); col *= 1.0 - 0.45 * nook;
	float foot = 1.0 - smoothstep(0.0, 0.30, COLOR.g + 0.16 * (small - 0.5) + 0.12 * (high - 0.5)); col = mix(col, col * vec3(0.62, 0.55, 0.47), foot * 0.75);
	// Lichen, on what's dry and has lain a while. Then moss: in the hollows and on top, thicker where it's damp, never on every one.
	float moss = own.a * 0.52 + 0.62 * n.y - 0.10 + 0.34 * nook + 0.95 * (some - 0.5) + 0.45 * (small - 0.5) + 0.75 * (dice - 0.70) - 0.12 * edge - 0.55 * freeze; float share = clamp(0.20 + 0.42 * lush_ - 0.6 * own.z + 0.5 * (some - 0.5) + 0.4 * (dice - 0.5), 0.0, 0.75);
	if (share > 0.02 && far < 0.12) { vec3 l3; vec2 m3; vec4 c = wrapped(close, close_n, q * 0.85 + 0.31, qx * 0.85, qy * 0.85, w, 3.0, l3, m3); float k = smoothstep(1.0 - share, 1.06 - share, c.a) * 0.72; col = mix(col, c.rgb * (0.75 + 0.35 * high), k); lean = mix(lean, lean + l3 * 0.5, k * near); rough = mix(rough, 0.95, k); }
	if (moss > 0.30) { vec4 c = wrapped(close, close_n, q * 0.80 + 0.17, qx * 0.80, qy * 0.80, w, 2.0, lean2, more2); float pad = moss + 0.34 * (c.a - 0.5) - 0.22 * (high - 0.5), k = smoothstep(0.52, 0.58 + far, pad); col *= 1.0 - 0.45 * smoothstep(0.36, 0.52, pad) * (1.0 - k);
		vec3 green = pow(max(c.rgb, vec3(0.0)), vec3(0.80)); green = mix(vec3(dot(green, vec3(0.3, 0.6, 0.1))) * vec3(1.02, 1.0, 0.72), green, 0.62) * mix(vec3(1.0, 0.90, 0.84), vec3(0.92, 0.96, 0.88), lush_) * (0.78 + 0.35 * small); float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0); green += vec3(0.07, 0.08, 0.04) * rim; col = mix(col, green, k); lean = mix(lean, lean2 * 1.25, k); open_ = mix(open_, mix(1.0, more2.y, 0.35 + 0.65 * near), k); rough = mix(rough, 0.97, k); shiny = mix(shiny, 0.12, k); moss = k; } else moss = 0.0;
	float damp = own.z * (1.0 - 0.55 * smoothstep(0.35, 0.9, COLOR.g)); col *= 1.0 - 0.42 * damp; rough = mix(rough, 0.30, damp * 0.85 * (1.0 - moss)); shiny = mix(shiny, 0.5, damp * (1.0 - moss));
	float grip = own.y * 1.1 + 0.95 * (n.y - 0.62) + 0.22 * (small - 0.5) - 0.18 * (high - 0.5) - 0.10 * edge; float white = own.y > 2.0 ? 1.0 : smoothstep(0.46, 0.52 + far * 0.2, grip) * step(0.05, own.y);
	if (white > 0.01) { vec3 c = textureGrad(ground, vec3(at.xz * 0.14, 6.0), px.xz * 0.14, py.xz * 0.14).rgb * mix(vec3(0.56, 0.615, 0.70), vec3(0.725, 0.735, 0.755), clamp(n.y * 1.3 - 0.35 + 0.3 * (some - 0.5), 0.0, 1.0)); col = mix(col, c, white); lean *= 1.0 - white; open_ = mix(open_, 1.0, white); rough = mix(rough, 0.78, white); }
	vec3 nn = safe_unit(n + lean * 0.95 * (1.0 - smoothstep(0.15, 0.9, far)), n); NORMAL = safe_unit((VIEW_MATRIX * vec4(nn, 0.0)).xyz, NORMAL); col *= mix(1.0, 0.42 + 0.58 * open_, 0.8 * (1.0 - white));
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); ROUGHNESS = rough; SPECULAR = shiny;
}
