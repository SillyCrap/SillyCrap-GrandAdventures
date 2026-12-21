shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/bee_latis_dome_gate.gdshaderinc"
uniform bool stone_floor = false;

void fragment() {
	if (!camera_inside_honey_city(CAMERA_POSITION_WORLD)) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	METALLIC = stone_floor ? 0.0 : 0.36;
	ROUGHNESS = stone_floor ? 0.94 : 0.49;
	// A restrained floor bounce preserves the bright, distinct court even
	// when the art is otherwise being illuminated from the city outside.
	EMISSION = COLOR.rgb * (stone_floor ? 0.055 : 0.09);
}
