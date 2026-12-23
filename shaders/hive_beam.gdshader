shader_type spatial;
// Daylight coming down through a hole in a cave's roof, on whatever's in the air. UV.y: 0 at the hole, 1 where it lands.
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.90, 0.70);
uniform float much = 0.55;
uniform sampler2D billow : repeat_enable, filter_linear_mipmap;
varying vec3 here;
void vertex() { here = VERTEX; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float a = atan(here.z, here.x); float rays = 0.62 + 0.38 * sin(a * 9.0 + sin(TIME * 0.11) * 1.4) * sin(a * 23.0 - TIME * 0.07);
	float drift = texture(billow, vec2(a * 0.32 + TIME * 0.004, UV.y * 1.3 - TIME * 0.010)).r;
	float k = edge * rays * mix(0.45, 1.25, drift) * smoothstep(1.0, 0.45, UV.y) * smoothstep(0.0, 0.04, UV.y) * smoothstep(2.0, 9.0, -VERTEX.z);
	vec3 c = tint * k * much; ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(1.5));
}
