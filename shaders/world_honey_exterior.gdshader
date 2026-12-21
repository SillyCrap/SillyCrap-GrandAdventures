shader_type spatial;
render_mode cull_disabled, depth_draw_always;

#include "res://shaders/world_honey_optics.gdshaderinc"
uniform sampler2D honey_scene : hint_screen_texture, filter_linear, repeat_disable;
varying vec3 stone_p;

void vertex() {
	stone_p = VERTEX;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float rim = pow(1.0-abs(dot(n,normalize(VIEW))),2.45);
	float flow = honey_fold(vec2(stone_p.x, -stone_p.y),TIME*.58);
	float line = pow(.5+.5*cos(stone_p.x*19.0+flow*1.8),11.0);
	float liquid = 1.0-smoothstep(.80,.96,COLOR.a);
	float optical = .31+flow*.72+UV.x*.12;
	float through = liquid*honey_transmission(optical,rim)*.77;
	ALBEDO = mix(COLOR.rgb*vec3(.77,.46,.148),honey_body(optical,rim*.55+line*.41),liquid)*(1.0-through);
	EMISSION = vec3(.82,.39,.06)*(.035+liquid*(.036+.062*rim))
		+honey_cream_light(liquid*line*.11)
		+textureLod(honey_scene,SCREEN_UV,0.0).rgb*honey_filter(optical)*through;
	ROUGHNESS = mix(.52,.14+flow*.064,liquid);
	SPECULAR = mix(.35,.63,liquid);
}
