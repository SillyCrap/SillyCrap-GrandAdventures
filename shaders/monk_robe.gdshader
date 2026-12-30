shader_type spatial;
// A monk's robe (tools/art/dress_monks.py): sewn, dyed and hung there; here it's lit, dyed another colour if it's the Teacher's, and it stirs.
// COLOR: r how loose it hangs (0 on the back, 1 at the hem), g 1 = the outer robe, 0 = the shirt, b some noise.
render_mode cull_disabled, diffuse_toon, specular_toon;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 outer = vec4(0.0);      // another colour (as painted, sRGB), and how much of it (0: saffron over wine, as made)
uniform vec4 shirt = vec4(0.0);
uniform float wet = 0.0;
uniform float swing = 1.0;
global uniform vec3 wind;
varying float loose;
varying float is_outer;

void vertex() {
	loose = COLOR.r; is_outer = COLOR.g;
	vec3 w = (inverse(MODEL_MATRIX) * vec4(wind, 0.0)).xyz; float t = TIME * 2.1 + COLOR.b * 5.0 + NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z;
	float hang = loose * loose * swing;
	VERTEX += clamp(w * 0.006, vec3(-0.03), vec3(0.03)) * hang * (0.7 + 0.5 * sin(t));
	VERTEX += NORMAL * hang * (0.004 + 0.0012 * min(length(wind), 6.0)) * sin(t * 1.7 + VERTEX.z * 21.0);
}

void fragment() {
	vec3 c = texture(skin, UV).rgb; if (!OUTPUT_IS_SRGB) c = pow(max(c, vec3(0.0001)), vec3(1.0 / 2.2));
	vec4 dye = is_outer > 0.5 ? outer : shirt; float light = dot(c, vec3(0.45, 0.45, 0.10)) / (is_outer > 0.5 ? 0.65 : 0.26);
	float thread = smoothstep(0.17, 0.27, c.b) * smoothstep(0.62, 0.74, c.g);      // (the gold stitching stays gold)
	c = mix(c, clamp(dye.rgb * mix(light, 1.0, 0.18), 0.0, 1.0), dye.a * (1.0 - thread)); if (!OUTPUT_IS_SRGB) c = pow(c, vec3(2.2));
	if (!FRONT_FACING) c *= vec3(0.42, 0.34, 0.32);
	ALBEDO = c * mix(1.0, 0.55, wet);
	NORMAL_MAP = texture(relief, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(0.86, 0.35, wet); SPECULAR = 0.25; RIM = 0.25; RIM_TINT = 0.7;
}
