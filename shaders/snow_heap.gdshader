shader_type spatial;
// Loose snow, as deep as [heights] says: scripts/snow/snow_heap.gd moves it about. VERTEX.y is the ground under it; UV: where on the map.
// heights: r how deep (m), g how trodden (0 loose .. 1 packed).
render_mode diffuse_burley;
uniform highp sampler2D heights : filter_linear, repeat_disable;
uniform sampler2DArray ground : filter_linear_mipmap_anisotropic, repeat_enable;       // the land's own snow (layer 6), so it all looks the same
uniform sampler2DArray ground_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 cells = vec2(32.0);
uniform float cell = 0.18;
varying highp vec3 at;
varying vec2 k;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
// lumps in it: clods where it's been thrown about, smooth where it's lain
float lumps(highp vec2 p, float deep, float packed) { return (vn(p * 2.6) - 0.5) * 0.05 * smoothstep(0.05, 0.3, deep) + (vn(p * 7.0) - 0.5) * 0.030 * smoothstep(0.03, 0.2, deep) * (1.0 - 0.6 * packed); }
void vertex() { k = UV; vec2 q = textureLod(heights, UV, 0.0).rg; highp vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; VERTEX.y += q.x + lumps(w, q.x, q.y) - 0.022 - 0.03 * (1.0 - smoothstep(0.0, 0.05, q.x)); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = texture(heights, k).rg; float near = 1.0 - smoothstep(0.006, 0.022, length(dFdx(at)) + length(dFdy(at))); float ragged = (vn(at.xz * 9.0) - 0.5) * 0.030 + (vn(at.xz * 23.0) - 0.5) * 0.016; if (q.x + ragged < 0.022) discard;
	vec2 e = 1.0 / cells; float x0 = texture(heights, k - vec2(e.x, 0.0)).r, x1 = texture(heights, k + vec2(e.x, 0.0)).r, z0 = texture(heights, k - vec2(0.0, e.y)).r, z1 = texture(heights, k + vec2(0.0, e.y)).r; vec2 lean = vec2(x1 - x0, z1 - z0) / (2.0 * cell);
	const float d = 0.03; float l = lumps(at.xz, q.x, q.y); lean += vec2(lumps(at.xz + vec2(d, 0.0), q.x, q.y) - l, lumps(at.xz + vec2(0.0, d), q.x, q.y) - l) / d * (0.3 + 0.7 * near); float g = vn(at.xz * 31.0) - 0.5; lean += vec2(g, vn(at.zx * 29.0 + 7.0) - 0.5) * 0.06 * near;
	vec4 snow = texture(ground, vec3(at.xz * 0.42 + at.y * 0.2, 6.0)); vec4 which = texture(ground_n, vec3(at.xz * 0.42 + at.y * 0.2, 6.0)); lean -= (which.xy * 2.0 - 1.0) * 0.55;
	// (the ground it's lying on slopes too: that's in the mesh)
	vec3 n = normalize(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) - vec3(lean.x, 0.0, lean.y)); float hollow = clamp((x0 + x1 + z0 + z1 - 4.0 * q.x) / cell * 0.9, -0.5, 1.0); float steep = 1.0 - n.y;
	vec3 col = mix(vec3(0.545, 0.605, 0.69), vec3(0.725, 0.735, 0.755), clamp(0.75 - 1.1 * steep - 0.75 * hollow + 0.3 * (vn(at.xz * 1.1) - 0.5), 0.0, 1.0)); col *= mix(vec3(1.0), vec3(0.80, 0.86, 0.95), q.y * 0.8); col *= snow.rgb * (0.62 + 0.38 * which.a); col *= 1.0 + 0.06 * g * near;
	highp vec2 s = floor(at.xz * 120.0); vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float glint = step(0.985, h1(s)) * smoothstep(0.80, 1.0, sin(dot(look, vec3(37.0, 23.0, 41.0)) + h1(s + 3.0) * 40.0)) * near; col += glint * 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ROUGHNESS = 0.72; SPECULAR = 0.35; 
}
