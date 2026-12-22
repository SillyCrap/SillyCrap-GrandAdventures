shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
void fragment() {
 float w=abs(UV.x-.5)*2.;
 float feather=1.0-smoothstep(.82,1.0,w);
 float inner=1.0-smoothstep(.06,.24,w);
 float pulse=.72+.28*sin(TIME*1.9+UV.y*17.0);
 ALBEDO=mix(vec3(.024,.017,.031),vec3(.27,.11,.38),inner*.8);
 ROUGHNESS=.9;
 EMISSION=vec3(.45,.13,.90)*inner*pulse*.85;
 ALPHA=feather*.93;
}
