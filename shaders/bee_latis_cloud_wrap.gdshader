shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_opaque;
// The sky over Bee-lantis: teal up high, honey low down, the sun coming in from the left in long rays, and thin brushed cloud. (The fat clouds are real:
// scripts/world/fun_clouds.gd.) Only who's in the city sees it.

#include "res://shaders/bee_latis_dome_gate.gdshaderinc"
#include "res://shaders/bee_sky.gdshaderinc"

uniform sampler2D billow : repeat_enable, filter_linear_mipmap;

void vertex() {
	// Just ahead of clear depth. A screen quad covers down/upward corners
	// even when the normal environment or a small camera far plane changes.
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	POSITION = vec4(VERTEX.xy, -0.99996, 1.0);
	#else
	POSITION = vec4(VERTEX.xy, 0.00002, 1.0);
	#endif
}

void fragment() {
	if (!camera_inside_honey_city(CAMERA_POSITION_WORLD)) discard;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 view_ray = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, -0.94, 1.0);
	#else
	vec4 view_ray = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.06, 1.0);
	#endif
	vec3 d = normalize((INV_VIEW_MATRIX * vec4(normalize(view_ray.xyz), 0.0)).xyz);
	vec3 c = bee_air(d); float s = max(dot(d, BEE_SUN), 0.0); float day = 1.0 - window_dusk;
	// thin cloud, brushed out along the wind, in two heights
	vec2 p = d.xz / (max(d.y, 0.0) + 0.22); vec2 bend = vec2(textureLod(billow, p * 0.031 + TIME * 0.0004, 0.0).r, textureLod(billow, p * 0.027 + 0.4, 0.0).r) - 0.5;
	float high = textureLod(billow, vec2(p.x * 0.050 + p.y * 0.018, p.y * 0.17 - p.x * 0.05) + bend * 0.16 + TIME * 0.0009, 0.0).r * 0.68 + textureLod(billow, vec2(p.x * 0.17, p.y * 0.46) + bend * 0.30 + TIME * 0.0013, 0.0).r * 0.32;
	float wisp = smoothstep(0.50, 0.74, high) * smoothstep(0.03, 0.30, d.y);
	c = mix(c, mix(mix(vec3(0.985, 0.925, 0.810), vec3(1.0, 0.965, 0.870), s), vec3(0.340, 0.290, 0.390), window_dusk), wisp * 0.72);
	// the sun, and its rays
	vec3 e = normalize(cross(BEE_SUN, vec3(0.0, 1.0, 0.0))); vec3 f = cross(e, BEE_SUN); float turn = atan(dot(d, f), dot(d, e)) / 6.2832;
	float ray = textureLod(billow, vec2(turn * 2.0, 0.21 + TIME * 0.0016), 0.0).r * 0.6 + textureLod(billow, vec2(turn * 5.0, 0.67 - TIME * 0.0011), 0.0).r * 0.4;
	c = mix(c, vec3(1.0, 0.955, 0.790), smoothstep(0.42, 0.66, ray) * smoothstep(0.25, 0.92, s) * (1.0 - smoothstep(0.985, 1.0, s)) * 0.50 * day);
	c = mix(c, vec3(1.0, 0.985, 0.925), smoothstep(0.9975, 0.9988, s) * day);
	// stars
	vec3 g = d * 90.0; vec3 q = floor(g); float dice = fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	c += vec3(0.9, 0.85, 0.7) * step(0.985, dice) * smoothstep(0.32, 0.05, length(g - q - 0.5)) * smoothstep(0.12, 0.5, d.y) * (0.65 + 0.35 * sin(TIME * 2.0 + dice * 900.0)) * window_dusk * window_dusk * (1.0 - wisp);
	ALBEDO = paint(clamp(c, vec3(0.0), vec3(1.0)));
}
