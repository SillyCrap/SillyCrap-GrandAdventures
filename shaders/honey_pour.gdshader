shader_type spatial;
// Honey poured from a height: a rope that thins as it falls, then piles up on itself in coils. UV: x round it, y down it (0 the lip, 1 the heap).
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
global uniform highp float liquid_now;
uniform float fall = 2.0;
uniform float size = 0.09;
uniform float heap = 0.0;                                   // 1 for the heap it lands on
varying float fat;
void vertex() {
	float a = UV.x * 6.2832, t = UV.y; vec3 out_ = vec3(cos(a), 0.0, sin(a)), n = out_; float now = mod(liquid_now, 628.318);
	if (heap < 0.5) { float y = (1.0 - pow(1.0 - t, 2.2)) * fall, left = fall - y; float r = size / sqrt(1.0 + y * 2.4) * (1.0 + 0.10 * sin(y * 7.0 - now * 5.0)); float curl = smoothstep(0.42, 0.02, left) * size * 1.7; float w = now * 6.0 + left * 16.0; vec3 mid = vec3(cos(w) * curl + 0.012 * sin(now * 1.7 + y * 2.0), -y, sin(w) * curl + 0.012 * cos(now * 1.3 + y * 2.3)); r *= 1.0 + 0.5 * smoothstep(0.2, 0.0, left); VERTEX = mid + out_ * r; fat = 0.6; }
	else { float wide = size * 5.5 * pow(t, 0.9); float coil = fract(t * 5.0 + UV.x - now * 0.18); float bump = sqrt(max(1.0 - pow(coil * 2.0 - 1.0, 2.0), 0.0)); float high = size * 2.6 * pow(1.0 - t, 1.3); VERTEX = out_ * (wide + bump * size * 0.45 * (1.0 - t)) + vec3(0.0, -fall + high + bump * size * 0.35 * (1.0 - t * 0.9), 0.0); n = normalize(vec3(out_.x, 0.9 + 1.2 * t, out_.z) + (coil - 0.5) * vec3(out_.x, -0.8, out_.z) * 1.3 * (1.0 - t)); fat = 1.0 - t * 0.5; }
	NORMAL = n;
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), rim = pow(1.0 - face, 2.0); vec3 col = mix(vec3(0.74, 0.48, 0.14), vec3(0.50, 0.225, 0.032), clamp(fat * face, 0.0, 1.0)); col = mix(col, vec3(0.93, 0.66, 0.28), rim * 0.5); float streak = sin(UV.x * 31.0) * 0.5 + sin(UV.x * 57.0 + UV.y * 2.0) * 0.5; col *= 1.0 + 0.05 * streak;
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ROUGHNESS = 0.07; SPECULAR = 0.65; vec3 warm = vec3(0.42, 0.10, 0.012) * 0.14; EMISSION = OUTPUT_IS_SRGB ? warm : pow(warm, vec3(2.2)); BACKLIGHT = vec3(0.40, 0.16, 0.03);
}
