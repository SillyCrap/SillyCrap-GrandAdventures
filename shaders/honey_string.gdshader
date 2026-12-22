shader_type spatial;
// A string of honey between something and what it's stuck to. The instance's y axis is the string. INSTANCE_CUSTOM: how long (m), 0..1 since it snapped, how fat.
render_mode blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/honey_light.gdshaderinc"
varying float fat;
void vertex() {
	float len = INSTANCE_CUSTOM.x, gone = INSTANCE_CUSTOM.y, size = INSTANCE_CUSTOM.z, a = UV.x * 6.2832, t = UV.y; float thin = 1.0 / (1.0 + len * 3.2); float r = size * (thin * 0.55 + 1.1 * exp(-t * 9.0) + 0.45 * exp(-(1.0 - t) * 12.0)); 
	if (gone > 0.0) { t *= (1.0 - gone); r = size * (1.25 * exp(-UV.y * 5.0) + 0.5 * thin) * (1.0 - gone * 0.85) * (1.0 - smoothstep(0.9, 1.0, UV.y)); }
	r *= sqrt(clamp(UV.y * 14.0, 0.0, 1.0) * clamp((1.0 - UV.y) * 14.0, 0.0, 1.0));
	vec3 out_ = vec3(cos(a), 0.0, sin(a)); VERTEX = out_ * r + vec3(0.0, t * len, 0.0) + (inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0)) * 0.16 * len * len * t * (1.0 - t) * 4.0 * 0.35; NORMAL = out_; fat = r / max(size, 0.001);
}
void fragment() { vec3 n = normalize(NORMAL), a, l; vec4 m; honey(VERTEX, n, VIEW, SCREEN_UV, 0.07 + 0.07 * fat * clamp(dot(n, VIEW), 0.0, 1.0), false, 0.0, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l, m); ALBEDO = a; EMISSION = l; RADIANCE = m; NORMAL = n; ROUGHNESS = 0.06; SPECULAR = 0.5; BACKLIGHT = out_(vec3(0.30, 0.085, 0.004)); }
