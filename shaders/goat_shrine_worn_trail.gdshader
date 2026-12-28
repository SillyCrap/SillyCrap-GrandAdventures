shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
// Original photographic ground material, softly feathered into the native
// snow. This is a visual tread only; actual collision is the existing land.
uniform sampler2D tread_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tread_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tread_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec3 world_point;
void vertex() {
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 uv=world_point.xz*0.55;
	vec3 c=texture(tread_color,uv).rgb;
	float wear=0.82+0.14*sin(world_point.x*7.1+world_point.z*3.3)*cos(world_point.z*6.6-world_point.x*4.7);
	ALBEDO=c*vec3(0.83,0.86,0.91);
	NORMAL_MAP=texture(tread_normal,uv).rgb;
	NORMAL_MAP_DEPTH=0.72;
	ROUGHNESS=clamp(texture(tread_rough,uv).r,0.72,1.0);
	ALPHA=COLOR.a*wear*0.86;
}
