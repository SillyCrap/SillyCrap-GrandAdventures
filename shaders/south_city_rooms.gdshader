shader_type spatial;
render_mode shadows_disabled;

global uniform float window_dusk;

void fragment() {
	float room_face = 1.0 - step(.5,COLOR.a);
	vec3 interior = COLOR.rgb*mix(vec3(.59,.69,.85),vec3(1.30,.79,.39),window_dusk);
	ALBEDO = mix(COLOR.rgb,interior,room_face*.78);
	EMISSION = interior*room_face*mix(.21,.74,window_dusk);
	ROUGHNESS = .84;
}
