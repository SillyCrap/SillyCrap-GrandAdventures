shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never, blend_mix;
// Honey haze standing round Bee-lantis: whatever's behind it (the mountain it lies in) goes soft and warm, more the lower down. Only who's in the city sees it.
#include "res://shaders/bee_latis_dome_gate.gdshaderinc"
#include "res://shaders/bee_sky.gdshaderinc"
uniform sampler2D billow : repeat_enable, filter_linear_mipmap;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	if (!camera_inside_honey_city(CAMERA_POSITION_WORLD)) discard;
	float up = at.y - city_origin.y; float drift = texture(billow, UV * vec2(5.0, 1.3) + vec2(TIME * 0.0011, 0.0)).r - 0.5;
	vec3 d = normalize(at - CAMERA_POSITION_WORLD); ALBEDO = paint(bee_air(vec3(d.x, d.y * 0.5, d.z)));
	ALPHA = mix(0.46, 0.05, smoothstep(-22.0, 20.0, up + drift * 14.0)) * (1.0 - smoothstep(66.0, 92.0, up + drift * 20.0)) * (1.0 - exp(-pow(distance(at, CAMERA_POSITION_WORLD) / 62.0, 2.0)));
}
