shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,unshaded;
void fragment(){
 float sweep=sin(UV.x*19.0+UV.y*13.0-TIME*2.1+sin(UV.y*11.0+TIME*.6)*1.9);
 float vein=pow(.5+.5*sweep,16.);
 float edge=pow(abs(UV.y*2.-1.),6.);
 vec3 flux=mix(vec3(.15,.80,.52),vec3(.82,.16,.64),.5+.5*sin(UV.x*4.0+TIME*.55));
 ALBEDO=flux*.20;
 EMISSION=flux*(vein*.88+edge*.22);
 ALPHA=.035+vein*.15+edge*.045;
}
