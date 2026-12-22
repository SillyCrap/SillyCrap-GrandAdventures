shader_type spatial;
// Honey that's come over an edge and is creeping down in tongues. (Liquid.ooze)
// UV: metres along the edge, metres down. UV2: 0..1 down this bit of it, how far round the tongue (0 its middle, 1 its side). COLOR.a: how thick. NORMAL's the way out from the wall.
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
global uniform highp float liquid_now;
varying float fat;
varying vec2 down;
float h1(vec2 p) { vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
// lumps creeping down it
float lumps(vec2 p) { float t = mod(liquid_now, 3600.0); return vn(vec2(p.x * 3.0, p.y * 2.2 - t * 0.16)) * 0.65 + vn(vec2(p.x * 6.5 + 9.0, p.y * 4.6 - t * 0.27)) * 0.35; }
void vertex() { down = UV; fat = COLOR.a; float slow = sin(mod(liquid_now, 628.318) * 0.35 + UV.x * 3.1) * 0.035 * UV2.x; VERTEX.y -= UV.y * slow; VERTEX += normalize(vec3(NORMAL.x, 0.0, NORMAL.z) + 0.0001) * (lumps(UV) - 0.45) * 0.05 * smoothstep(0.15, 0.35, UV2.x) * (1.0 - smoothstep(0.85, 1.0, UV2.x)) * (1.0 - UV2.y * UV2.y); }
void fragment() {
	float e = 0.03, l = lumps(down); vec2 g = vec2(lumps(down + vec2(e, 0.0)) - l, lumps(down + vec2(0.0, e)) - l) / e * 0.055; vec3 n = normalize(NORMAL + (g.x * -TANGENT + g.y * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 1.2); if (!FRONT_FACING) n = NORMAL; NORMAL = n;
	float face = clamp(dot(n, VIEW), 0.0, 1.0), rim = pow(1.0 - face, 2.5); float deep = clamp((fat - 0.25) * (0.35 + 0.9 * l) * 1.0, 0.05, 1.4); vec3 col = vec3(0.76, 0.49, 0.135) * exp2(-deep * vec3(0.72, 1.45, 2.8)); vec3 up = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz; float sky = smoothstep(-0.2, 0.9, up.y); col = mix(col, mix(vec3(0.42, 0.20, 0.06), vec3(1.0, 0.88, 0.66), sky), 0.05 + 0.45 * rim); col += vec3(1.0, 0.92, 0.75) * smoothstep(0.62, 0.80, up.y * 0.8 + 0.25 * l) * 0.26;
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); vec3 warm = vec3(0.42, 0.09, 0.012) * (0.05 + 0.18 * smoothstep(0.3, 1.2, deep)); EMISSION = OUTPUT_IS_SRGB ? warm : pow(warm, vec3(2.2)); ROUGHNESS = 0.08; SPECULAR = 0.62; BACKLIGHT = vec3(0.45, 0.19, 0.04);
}
