shader_type spatial;
// Loose rock and crags, in the same paint as the ground (land.gdshader). INSTANCE_CUSTOM: dice, how snowy it is there, how wet, how mossy.
render_mode diffuse_burley;
uniform sampler2DArray ground : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 stone = vec4(1.0);
uniform float lush = 0.6;
varying highp vec3 at;
varying vec3 lay;
varying vec4 own;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); own = INSTANCE_CUSTOM; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// (the snow on top has thickness)
	float top = smoothstep(0.5, 0.9, COLOR.b) * smoothstep(0.1, 0.6, own.y) * step(own.y, 2.0); float up = length(MODEL_MATRIX[1].xyz); VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0)) * top * min(own.y, 1.0) * 0.13 * min(up, 1.5);
}
void fragment() {
	vec3 n = normalize(lay); highp vec3 px = dFdx(at), py = dFdy(at); float far = max(length(px), length(py)); float small = vn(at.xz * 1.3 + at.y * 0.7), some = vn(at.xz * 0.3 + at.y * 0.2 + own.x * 7.0);
	vec3 w = pow(abs(n), vec3(6.0)); w /= w.x + w.y + w.z; const float s = 0.14; vec4 rock = vec4(0.0); vec3 lean = vec3(0.0); vec4 way; float open_ = 0.0; highp vec3 q = at + own.x * 13.0;
	if (w.x > 0.03) { highp vec3 u = vec3(q.z * s, -q.y * s, 0.0); rock += texture(ground, u) * w.x; way = texture(ground_n, u); lean += vec3(0.0, way.y * 2.0 - 1.0, way.x * 2.0 - 1.0) * w.x; open_ += way.a * w.x; }
	if (w.y > 0.03) { highp vec3 u = vec3(q.xz * s, 0.0); rock += texture(ground, u) * w.y; way = texture(ground_n, u); lean += vec3(way.x * 2.0 - 1.0, 0.0, 1.0 - way.y * 2.0) * w.y; open_ += way.a * w.y; }
	if (w.z > 0.03) { highp vec3 u = vec3(q.x * s, -q.y * s, 0.0); rock += texture(ground, u) * w.z; way = texture(ground_n, u); lean += vec3(way.x * 2.0 - 1.0, way.y * 2.0 - 1.0, 0.0) * w.z; open_ += way.a * w.z; }
	rock /= w.x + w.y + w.z; vec3 col = rock.rgb * stone.rgb * mix(0.84, 1.16, fract(COLOR.r * 7.3 + own.x)) * mix(vec3(0.95, 0.98, 1.05), vec3(1.05, 1.01, 0.95), fract(COLOR.r * 3.1)); float rough = 0.88, shiny = 0.35;
	col *= mix(0.62, 1.0, smoothstep(0.0, 0.28, COLOR.g + 0.12 * small));                                     // (earth and shade about its foot)
	float moss = smoothstep(0.62, 0.80, own.a * 0.75 + 0.45 * n.y + 0.35 * (small - 0.5) + 0.3 * (some - 0.5) - 0.25 * (rock.a - 0.5)); vec3 green = mix(vec3(0.17, 0.21, 0.12), vec3(0.36, 0.40, 0.20), clamp(small * 0.7 + 0.3 * rock.a + 0.2 * n.y, 0.0, 1.0)); col = mix(col, green, moss * 0.9); rough = mix(rough, 0.98, moss);
	col = mix(col, vec3(0.50, 0.51, 0.40), smoothstep(0.66, 0.78, vn(at.xz * 2.3 + at.y * 2.0 + 5.0)) * 0.35 * lush * (1.0 - moss));
	col *= 1.0 - 0.34 * own.z; rough = mix(rough, 0.36, own.z * 0.8); shiny = mix(shiny, 0.5, own.z);
	float grip = own.y * 1.1 + 0.95 * (n.y - 0.62) + 0.22 * (small - 0.5) - 0.18 * (rock.a - 0.5); float white = own.y > 2.0 ? 1.0 : smoothstep(0.46, 0.52 + far * 0.2, grip) * step(0.05, own.y);
	if (white > 0.01) { vec3 c = texture(ground, vec3(at.xz * 0.14, 6.0)).rgb * mix(vec3(0.56, 0.615, 0.70), vec3(0.725, 0.735, 0.755), clamp(n.y * 1.3 - 0.35 + 0.3 * (some - 0.5), 0.0, 1.0)); col = mix(col, c, white); lean *= 1.0 - white; open_ = mix(open_, 1.0, white); rough = mix(rough, 0.78, white); }
	vec3 nn = normalize(n + lean * 0.75 * (1.0 - smoothstep(0.15, 0.9, far))); NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz); col *= mix(1.0, 0.5 + 0.5 * open_, 0.7 * (1.0 - white));
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); ROUGHNESS = rough; SPECULAR = shiny;
}
