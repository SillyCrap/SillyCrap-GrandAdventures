shader_type spatial;
// Their wings: clear, with veins, and light in the edges.
render_mode cull_disabled, blend_mix, depth_draw_never, unshaded, shadows_disabled;
#include "res://shaders/bee_folk.gdshaderinc"
varying vec2 on;
void vertex() { NOTE on = vec2(UV2.y, UV.y); move(VERTEX, NORMAL, UV, vec2(0.0, UV2.y), INSTANCE_CUSTOM); }
void fragment() {
	float rim_ = smoothstep(0.74, 0.98, on.y); float vein = 1.0 - smoothstep(0.03, 0.09, abs(fract(on.x * 7.0 + on.y * 1.5) - 0.5)); float cross_ = 1.0 - smoothstep(0.02, 0.07, abs(fract(on.x * 3.0 - on.y * 2.0) - 0.5));
	float near = 1.0 - smoothstep(3.0, 10.0, -VERTEX.z); vec3 c = mix(vec3(0.98, 0.96, 0.88), vec3(0.72, 0.52, 0.26), max(max(vein, cross_) * 0.6 * near, rim_ * 0.7)); c *= mix(1.0, 0.55, window_dusk);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ALPHA = clamp(0.34 + 0.34 * rim_ + 0.22 * max(vein, cross_) * near, 0.0, 0.85) * smoothstep(0.5, 1.4, -VERTEX.z);
}
