shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D fresh : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D packed : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D churned : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fresh_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D packed_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D churned_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 local_xz;
varying vec2 world_xz;
void vertex() {
	local_xz = VERTEX.xz;
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 uv = world_xz * 0.53;
	// Native streaming feedback follows the exact sampling coordinates of all six maps.
	// It does not alter texture sampling, PBR channels, alpha, depth, or geometry.
	vec2 uv_dx = dFdx(uv);
	vec2 uv_dy = dFdy(uv);
	float dx_sq = dot(uv_dx, uv_dx);
	float dy_sq = dot(uv_dy, uv_dy);
	STREAMING_LOD = clamp(0.5 * log2(max(max(min(dx_sq, dy_sq), max(dx_sq, dy_sq) / 256.0), 1e-12)) + 12.0, 0.0, 13.0);
	vec2 delta = local_xz - vec2(-6.85, 4.8);
	float noise = sin(local_xz.x * 3.79) * sin(local_xz.y * 2.99);
	float outer = length(delta / vec2(3.75, 2.75));
	float lane = abs(delta.y + delta.x * 0.17 + noise * 0.12);
	float tread = 1.0 - smoothstep(0.46, 1.16, lane);
	float edge = smoothstep(0.65, 1.10, lane) * (1.0 - smoothstep(1.22, 1.71, lane));
	edge *= smoothstep(0.04, 0.87, delta.x + noise * 0.41) * 0.19;
	vec3 snow = mix(texture(fresh, uv).rgb, texture(packed, uv).rgb, tread * 0.72);
	ALBEDO = mix(snow, texture(churned, uv).rgb, edge) * vec3(0.95, 0.98, 1.0);
	NORMAL_MAP = mix(mix(texture(fresh_normal, uv).rgb, texture(packed_normal, uv).rgb, tread), texture(churned_normal, uv).rgb, edge);
	NORMAL_MAP_DEPTH = 0.28;
	ROUGHNESS = mix(0.94, 0.81, tread);
	ALPHA = (1.0 - smoothstep(0.54, 1.01, outer + noise * 0.07)) * 0.92;
}
