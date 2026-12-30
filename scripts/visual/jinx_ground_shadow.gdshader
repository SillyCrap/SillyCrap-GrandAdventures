shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float strength = 0.28;
void fragment(){
 vec2 p=(UV-vec2(.5))*2.0;
 ALBEDO=vec3(.105,.15,.18);
 ALPHA=strength*(1.0-smoothstep(.08,1.,dot(p,p)));
}
