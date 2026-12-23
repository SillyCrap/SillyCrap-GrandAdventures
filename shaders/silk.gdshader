shader_type spatial;
// One piece of cloth of one sort (cloth.gdshaderinc): the Queen's cushion, her parasol, the drapes. Two-sided; what light's behind it comes through.
// UV: metres along it. With [hem] the last bit of UV2.x (metres to its edge) is a border in the second dye.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/cloth.gdshaderinc"
uniform int sort_ = 9;
uniform vec3 dye = vec3(0.34, 0.012, 0.010);                                       // (these two in linear light)
uniform vec3 thread = vec3(0.70, 0.36, 0.045);
uniform float satin = 0.6;
uniform float through = 0.0;
uniform float hem = 0.0;
uniform float worn = 0.3;
uniform float big = 1.0;
void fragment() {
	highp vec3 r1 = dFdx(VERTEX), r2 = dFdy(VERTEX); vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL); float px = (max(length(dFdx(UV)), length(dFdy(UV))) * 0.75 + 1e-5) / big; float up, sheen; float old = cf(UV * 1.3 + 5.0), fold = cf(UV * 3.1 + 2.0);
	vec3 col = cloth_print(sort_, UV / big, dye, thread, 0.37, px, up, sheen); sheen = max(sheen, satin); float relief = up + 0.006 * fold * worn;
	if (hem > 0.0) { float d = UV2.x; float in_ = 1.0 - smoothstep(hem - px, hem + px, d); float cord = line_(d - hem * 0.80, 0.0055, px) + line_(d - hem * 0.22, 0.0055, px); float key = line_(abs(fract((UV.x + UV.y) / 0.07) - 0.5) * 0.07 - 0.012, 0.005, px) * line_(d - hem * 0.5, hem * 0.18, px); col = mix(col, mix(thread * 0.30, thread, clamp(cord + key, 0.0, 1.0)), in_); relief += in_ * 0.0010; }
	col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(1.15, 1.0, 0.85), worn * 0.35 * old); col *= 0.82 + 0.30 * fold; col = mix(col, col * 0.45, worn * smoothstep(0.62, 0.80, old));
	vec3 s1 = cross(r2, n), s2 = cross(n, r1); float det = dot(r1, s1); vec3 lean = sign(det) * (dFdx(relief) * s1 + dFdy(relief) * s2); NORMAL = normalize(mix(n, normalize(abs(det) * n - lean), 0.9));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float rim = pow(1.0 - facing, sort_ == 9 ? 1.6 : 3.0); col += (dye * 0.8 + col * 0.6) * rim * sheen * (sort_ == 9 ? 0.85 : 0.5);
	ROUGHNESS = mix(0.93, sort_ == 9 ? 0.78 : 0.42, sheen); SPECULAR = mix(0.2, 0.42, sheen); ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : max(col, vec3(0.0));
	BACKLIGHT = col * through * 1.6;
}
