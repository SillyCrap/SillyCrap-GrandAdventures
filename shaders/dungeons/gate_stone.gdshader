shader_type spatial;
render_mode diffuse_burley;
// A hidden gate's stone (scripts/dungeons/gate_stone.gd): old dark blocks, worn pale along the edges, snow or moss on what faces up, soot round the doorway, and cracks that
// what's in there shines out of, more the nearer, brightest when it strikes. Put on from the three sides, so it's as sharp on a dragon's nose as on a wall.
#include "res://shaders/dungeons/portal_pull.gdshaderinc"
uniform sampler2DArray ground : filter_linear_mipmap_anisotropic, repeat_enable;     // 6 snow
uniform sampler2DArray close : filter_linear_mipmap_anisotropic, repeat_enable;      // 0 broken stone, 1 river stone, 2 moss
uniform sampler2DArray close_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cold = 1.0;
uniform float reach = 1.2;            // how far it is from the middle of the hole to its edge
uniform float lite = 0.0;
uniform float whole = 0.0;            // 1 = steps: not laid of blocks each a bit another colour
varying highp vec3 at;
varying vec3 lay;
varying float block;                  // each stone in the wall's a bit another colour
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
vec4 wrapped(highp vec3 q, vec3 w, float layer, out vec3 lean, out float open) {
	vec4 c = vec4(0.0), t; lean = vec3(0.0); open = 0.0; float all = 0.0;
	if (w.x > 0.06) { highp vec3 u = vec3(q.z, -q.y, layer); c += texture(close, u) * w.x; t = texture(close_n, u); lean += vec3(0.0, t.y * 2.0 - 1.0, t.x * 2.0 - 1.0) * w.x; open += t.w * w.x; all += w.x; }
	if (w.y > 0.06) { highp vec3 u = vec3(q.xz, layer); c += texture(close, u) * w.y; t = texture(close_n, u); lean += vec3(t.x * 2.0 - 1.0, 0.0, 1.0 - t.y * 2.0) * w.y; open += t.w * w.y; all += w.y; }
	if (w.z > 0.06) { highp vec3 u = vec3(q.x, -q.y, layer); c += texture(close, u) * w.z; t = texture(close_n, u); lean += vec3(t.x * 2.0 - 1.0, t.y * 2.0 - 1.0, 0.0) * w.z; open += t.w * w.z; all += w.z; }
	lean /= all; open /= all; return c / all;
}
void vertex() {
	lay = normalize(MODEL_NORMAL_MATRIX * NORMAL); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	block = fract(sin(dot(floor(UV * 61.0), vec2(12.9898, 78.233))) * 43758.5453); block = mix(block, 0.62, whole);
}
void fragment() {
	vec3 n = normalize(lay); vec3 w = pow(abs(n), vec3(6.0)); w /= w.x + w.y + w.z; highp vec3 px = dFdx(at), py = dFdy(at); float far = max(length(px), length(py)), near = 1.0 - smoothstep(0.006, 0.030, far);
	float some = vn(at.xz * 0.9 + at.y * 1.3), small = vn(at.xz * 3.1 - at.y * 2.7);
	vec3 lean, lean2; float open, open2; vec4 big = wrapped(at * 0.46, w, 0.0, lean, open);
	// how it's carved: what bulges is worn pale, what's cut in keeps the dark (from how the surface turns under the picture's own dots)
	float bend = (dot(dFdx(n), px) + dot(dFdy(n), py)) / max(dot(px, px) + dot(py, py), 0.0000001); bend = clamp(bend * 0.075, -1.0, 1.0) * (1.0 - smoothstep(0.010, 0.040, far)); float carved = smoothstep(0.10, 0.55, abs(bend));
	vec3 col = vec3(0.335, 0.350, 0.375) * mix(vec3(1.0), big.rgb * 2.0, mix(0.72, 0.34, carved)) * mix(0.84, 1.16, block) * mix(vec3(0.94, 0.97, 1.03), vec3(1.04, 1.00, 0.93), some); float high = big.a;
	if (near > 0.01 && lite < 0.5) { vec4 f = wrapped(at * 1.55 + 0.37, w, 1.0, lean2, open2); col *= mix(vec3(1.0), f.rgb * 2.0, near * 0.60); lean += lean2 * near * 0.45; open *= mix(1.0, open2, near * 0.6); high = mix(high, f.a, near * 0.25); }
	// what's run down it, and frost or damp
	float run = smoothstep(0.52, 0.80, vn(vec2((at.x + at.z) * 5.0, at.y * 0.55))) * (1.0 - abs(n.y)); col *= 1.0 - 0.34 * run;
	col *= 1.0 + 0.45 * smoothstep(0.56, 0.86, high) * (0.5 + 0.5 * small) * (1.0 - carved); col *= bend > 0.0 ? 1.0 + 0.70 * bend : 1.0 + 0.62 * bend; lean *= mix(1.0, 0.45, carved);
	// the doorway: soot, streaming in towards it
	float d = length(at - mouth); float by = 1.0 - smoothstep(reach * 0.95, reach * 2.6, d + 0.5 * (some - 0.5)); col *= 1.0 - 0.52 * by;
	float rough = 0.88, shiny = 0.35;
	// snow on top (and moss where it's warm), blown off next to the hole
	float grip = (n.y - 0.52) * 1.15 + 0.26 * (small - 0.5) + 0.20 * (some - 0.5) - 0.16 * (high - 0.5) - 0.5 * by; float white = smoothstep(0.02, 0.10 + far * 0.4, grip) * cold;
	if (white > 0.01) { vec3 c = texture(ground, vec3(at.xz * 0.16, 6.0)).rgb * mix(vec3(0.60, 0.655, 0.74), vec3(0.755, 0.765, 0.785), clamp(n.y * 1.3 - 0.35 + 0.3 * (some - 0.5), 0.0, 1.0)); col = mix(col, c, white); lean *= 1.0 - 0.75 * white; rough = mix(rough, 0.72, white); }
	float pad = smoothstep(0.30, 0.42, 0.55 * n.y + 0.55 * (some - 0.35) + 0.35 * (small - 0.5) - 0.30 * (high - 0.5) - 0.4 * by) * (1.0 - cold); col = mix(col, vec3(0.20, 0.27, 0.13) * mix(vec3(0.7), vec3(1.35), small), pad * 0.85);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + lean * 1.05 * (1.0 - smoothstep(0.12, 0.8, far))), 0.0)).xyz); col *= mix(1.0, 0.36 + 0.64 * open, 0.85 * (1.0 - white));
	// the cracks: a thin line where the wall's split, lit from the inside, and the light runs in towards the hole
	float vein = vn(at.xy * 1.7 + at.z * 1.1 + 0.55 * vec2(small, some)), v2 = vn(at.zy * 2.9 - at.x * 1.9 + 0.40 * vec2(some, small)); float g1 = length(vec2(dFdx(vein), dFdy(vein))) / max(far, 0.0001), g2 = length(vec2(dFdx(v2), dFdy(v2))) / max(far, 0.0001);      // (as thin where it changes slowly as where it changes fast)
	float line = max(1.0 - abs(vein - 0.5) / max(g1, 0.3) / (0.016 + far * 0.9), 0.0) * smoothstep(0.35, 0.80, g1); line = max(line, 0.8 * max(1.0 - abs(v2 - 0.5) / max(g2, 0.3) / (0.011 + far * 0.8), 0.0) * smoothstep(0.55, 1.10, g2));
	float nigh = 1.0 - smoothstep(reach * 0.9, reach * 3.1, d); float wave = 0.5 + 0.5 * sin(d * 4.2 + TIME * 3.1 + some * 4.0); float beat = nigh * (0.42 + 0.80 * wave * wave) + 1.3 * flash * (1.0 - smoothstep(reach, reach * 4.2, d)) + 0.6 * surge * nigh;
	float hot = line * line * smoothstep(0.30, 0.62, small * 0.5 + some * 0.5) * beat * (1.0 - white) * mix(1.0, 0.5, pad); vec2 q = (at - mouth).xz; float side = 0.5 + 0.5 * sin(atan(at.y - mouth.y, dot(q, normalize(vec2(MODEL_MATRIX[0].x, MODEL_MATRIX[0].z)))) + 0.33 * TIME + 1.2);
	vec3 tint = mix(VIOLET, JADE, smoothstep(0.25, 0.75, side)); col *= 1.0 - 0.6 * line * nigh * (1.0 - white); vec3 glow = mix(tint, vec3(0.95, 1.0, 0.98), 0.45 * clamp(hot, 0.0, 1.0)) * clamp(hot, 0.0, 1.2);
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); ROUGHNESS = rough; SPECULAR = shiny; EMISSION = OUTPUT_IS_SRGB ? glow : pow(max(glow, vec3(0.0)), vec3(2.2)) * 2.4;
}
