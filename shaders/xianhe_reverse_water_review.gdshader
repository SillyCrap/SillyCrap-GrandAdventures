shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,unshaded;
varying vec3 authored;
void vertex(){authored=VERTEX;}
void fragment(){
 // Existing authored lake/cascade vertex color and UV delimit real water.
 // The current appears to climb back uphill, with jade and orchid shears.
 float flow=UV.y+TIME*(.9+COLOR.b*2.8);
 float bands=sin(UV.x*17.0+flow*3.2+sin(flow*.6)*2.3);
 float filament=pow(.5+.5*sin(UV.x*39.0-flow*5.5),8.);
 float rim=pow(.5+.5*sin(authored.x*.35+authored.z*.47+TIME*1.7),6.);
 float energetic=mix(.20,.76,COLOR.g*.75+COLOR.b*.25);
 vec3 depth=mix(vec3(.025,.03,.095),vec3(.19,.065,.30),.5+.5*bands);
 vec3 jade=vec3(.12,.88,.60);
 vec3 orchid=vec3(.82,.17,.69);
 vec3 glow=mix(jade,orchid,.5+.5*sin(flow*.8+UV.x*11.));
 ALBEDO=depth+glow*(filament*.16+rim*.04);
 EMISSION=glow*(filament*.48+rim*.13)*energetic;
 ALPHA=clamp(COLOR.a*(.88+filament*.08),0.0,.94);
}
