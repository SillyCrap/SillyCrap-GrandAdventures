shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The one light that gets down into Wonderland, through the hollow of the tree: what you see of it is the dust. (scripts/world/wonderland.gd _lights())
uniform vec4 tint : source_color = vec4(0.74, 0.82, 0.66, 1.0);
uniform float much = 0.16;
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
varying vec3 at;

void vertex() { at = VERTEX; }

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 2.2), turn = atan(at.z, at.x) / 6.2831853;
	float streak = texture(dust, vec2(turn * 2.0 + TIME * 0.0021, 0.13)).r * 0.6 + texture(dust, vec2(turn * 5.0 - TIME * 0.0034, at.y * 0.004 + TIME * 0.002)).r * 0.6, motes = texture(dust, vec2(turn * 3.0, at.y * 0.03 - TIME * 0.006)).r;
	float a = edge * smoothstep(0.30, 0.95, streak) * mix(0.75, 1.25, motes) * smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.45, 0.98, UV.y)) * much;
	ALBEDO = tint.rgb * (OUTPUT_IS_SRGB ? pow(a, 0.75) * 0.8 : a);
}
