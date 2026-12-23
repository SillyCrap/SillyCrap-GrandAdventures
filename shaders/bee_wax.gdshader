shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Wax: the comb hanging under the islands of Bee-lantis. Pale and dull along the walls of the cells, amber and wet down in them, and light comes through it. UV2.y: how much of the
// sky a spot can't see (below 0), which is how deep in a cell it is (tools/land/sculpt_isles.py).
#include "res://shaders/bee_sky.gdshaderinc"
uniform sampler2D billow : repeat_enable, filter_linear_mipmap;
varying vec3 at; varying vec3 n;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float deep = smoothstep(0.10, 0.62, -UV2.y); float w = texture(billow, at.xz * 0.09 + at.y * vec2(0.05, 0.11)).r; float drip = texture(billow, vec2(at.x * 0.35 + at.z * 0.3, at.y * 0.05)).r;
	vec3 wax = mix(vec3(0.90, 0.66, 0.31), vec3(0.70, 0.41, 0.13), smoothstep(0.35, 0.75, w)); vec3 honey = mix(vec3(0.86, 0.45, 0.06), vec3(0.46, 0.17, 0.02), smoothstep(0.35, 1.0, deep)); vec3 c = mix(wax, honey, deep); c = mix(c, vec3(0.88, 0.52, 0.12), 0.55 * smoothstep(0.55, 0.75, drip));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at); float back = pow(max(dot(-eye, BEE_SUN), 0.0), 2.0); vec3 own = honey * (0.16 + 0.5 * back) * (0.5 + 0.8 * deep) + vec3(0.42, 0.20, 0.03) * window_dusk * (0.25 + deep);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = mix(0.62, 0.16, max(deep, smoothstep(0.55, 0.7, drip))); SPECULAR = 0.5; EMISSION = OUTPUT_IS_SRGB ? own : pow(own, vec3(2.2)) * 1.6; RIM = 0.3; RIM_TINT = 0.8;
}
