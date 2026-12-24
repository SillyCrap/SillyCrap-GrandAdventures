shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_toon, specular_toon, shadows_disabled;

uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic;
uniform float close_amount = 0.0;
uniform vec4 eye_yz = vec4(0.440, 0.453, 0.440, 0.453);
uniform vec4 lid_left : source_color = vec4(0.43, 0.47, 0.52, 1.0);
uniform vec4 lid_right : source_color = vec4(0.43, 0.47, 0.52, 1.0);
varying vec3 rest_position;

void vertex() {
	rest_position = vec3(COLOR.r * 2.0 - 1.0, UV2.x, UV2.y);
	VERTEX += NORMAL * 0.00135;
}

void fragment() {
	bool right = rest_position.x > 0.0;
	vec2 p = (rest_position.yz - (right ? eye_yz.zw : eye_yz.xy)) / vec2(0.0175, 0.0255);
	float rr = length(p);
	// The upper lid follows the painted eye contour and settles into a soft crease.
	float lid_edge = mix(1.20, -0.84, close_amount) + 0.15 * p.y * p.y;
	if (rr >= 0.999 || p.x < lid_edge - 0.11) {
		discard;
	}
	float feather = (1.0 - smoothstep(0.66, 1.0, rr)) * smoothstep(-0.11, 0.12, p.x - lid_edge);
	vec3 eyelid = right ? lid_right.rgb : lid_left.rgb;
	float crease = 1.0 - 0.43 * exp(-abs(p.x - lid_edge - 0.13) * 19.0);
	ALBEDO = eyelid * crease * mix(0.89, 1.10, smoothstep(-0.6, 0.95, p.x));
	ALPHA = feather;
	ROUGHNESS = 0.78;
	SPECULAR = 0.28;
}

