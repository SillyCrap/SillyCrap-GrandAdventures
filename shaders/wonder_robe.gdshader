shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// The judge's robe (scripts/world/wonder_court.gd). There's nobody in it, and it's breathing. UV: metres round and metres up. COLOR.r: how much it gives when it breathes, COLOR.g: 1 on a hem.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform vec4 cloth = vec4(0.200, 0.030, 0.042, 1.0);
uniform vec4 thread = vec4(0.560, 0.390, 0.160, 1.0);
uniform float breath = 0.0;                                            // -1 out, 1 in
uniform float gone = 0.0;                                              // 0: somebody's in it, or might as well be. 1: nobody is
uniform float foot = -14.0;

void vertex() { VERTEX += NORMAL * COLOR.r * breath * 0.16; float up = VERTEX.y - foot; VERTEX.y = foot + up * mix(1.0, 0.16 + 0.05 * sin(VERTEX.x * 2.1 + VERTEX.z * 1.3), gone); VERTEX.xz *= 1.0 + 0.16 * gone; }

void fragment() {
	vec2 u = UV; float soft = max(fwidth(u.x), fwidth(u.y)) + 1e-5, mid = texture(dust, u * 0.13).r, fine = texture(dust, u * 1.7).r; vec3 c = cloth.rgb * (0.65 + 0.55 * mid + 0.12 * fine);
	// medallions, woven in: a ring, and clouds in it
	vec2 g = u / 1.35; g.x += 0.5 * mod(floor(g.y), 2.0); vec2 p = (fract(g) - 0.5) * 1.35; float r = length(p), a = atan(p.y, p.x); float ring = min(abs(r - 0.44), abs(r - 0.38)) - 0.010, curl = abs(r - 0.20 - 0.075 * sin(a * 3.0 + r * 16.0)) - 0.016, dot_ = r - 0.055;
	float gold = 1.0 - smoothstep(0.0, soft * 1.3, min(ring, min(curl, dot_))); vec2 v = abs(fract(g + 0.5) - 0.5) * 1.35; gold = max(gold, 1.0 - smoothstep(0.0, soft * 1.3, abs(v.x + v.y - 0.12) - 0.012));
	float hem = COLOR.g; float key = 1.0 - smoothstep(0.0, soft * 1.5, min(abs(abs(fract(u.x * 2.2) - 0.5) - 0.25) - 0.05, abs(abs(fract(u.y * 4.4) - 0.5) - 0.38) - 0.04)); c = mix(c, vec3(0.040, 0.036, 0.050) * (0.7 + 0.6 * mid), step(0.5, hem)); gold = mix(gold * 0.72, key, step(0.5, hem));
	gold *= smoothstep(0.16, 0.44, mid + 0.25 * fine); c = mix(c, thread.rgb * (0.55 + 0.8 * fine), gold); float side = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0); c += vec3(0.16, 0.05, 0.05) * side;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = mix(0.72, 0.42, gold); METALLIC = 0.35 * gold; SPECULAR = 0.4; if (!FRONT_FACING) { ALBEDO *= 0.10; NORMAL = -NORMAL; }
}
