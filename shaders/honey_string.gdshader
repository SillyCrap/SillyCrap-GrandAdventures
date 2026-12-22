shader_type spatial;
// A string of honey between something and what it's stuck to. The instance's y axis is the string. INSTANCE_CUSTOM: how long (m), 0..1 since it snapped, how fat.
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
varying float fat;
void vertex() {
	float len = INSTANCE_CUSTOM.x, gone = INSTANCE_CUSTOM.y, size = INSTANCE_CUSTOM.z, a = UV.x * 6.2832, t = UV.y; float thin = 1.0 / (1.0 + len * 3.2); float r = size * (thin * 0.55 + 1.1 * exp(-t * 9.0) + 0.45 * exp(-(1.0 - t) * 12.0)); 
	if (gone > 0.0) { t *= (1.0 - gone); r = size * (1.25 * exp(-UV.y * 5.0) + 0.5 * thin) * (1.0 - gone * 0.85) * (1.0 - smoothstep(0.9, 1.0, UV.y)); }
	r *= sqrt(clamp(UV.y * 14.0, 0.0, 1.0) * clamp((1.0 - UV.y) * 14.0, 0.0, 1.0));
	vec3 out_ = vec3(cos(a), 0.0, sin(a)); VERTEX = out_ * r + vec3(0.0, t * len, 0.0) + (inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0)) * 0.16 * len * len * t * (1.0 - t) * 4.0 * 0.35; NORMAL = out_; fat = r / max(size, 0.001);
}
void fragment() { float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); vec3 col = mix(vec3(0.76, 0.51, 0.15), vec3(0.54, 0.25, 0.037), clamp(fat * face, 0.0, 1.0)); col = mix(col, vec3(0.93, 0.68, 0.30), pow(1.0 - face, 2.0) * 0.5); ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ROUGHNESS = 0.08; SPECULAR = 0.65; vec3 warm = vec3(0.05, 0.012, 0.002); EMISSION = OUTPUT_IS_SRGB ? warm : pow(warm, vec3(2.2)); BACKLIGHT = vec3(0.40, 0.16, 0.03); }
