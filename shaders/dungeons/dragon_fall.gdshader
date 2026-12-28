shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
uniform vec3 tint : source_color=vec3(.64,.83,.77);
uniform float phase=0.;
uniform float breath : hint_range(0.0,1.0)=0.;
uniform float exhaling : hint_range(0.0,1.0)=0.;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f); return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);}
void vertex(){VERTEX.z+=(.018+.013*breath)*sin(UV.y*24.+UV.x*7.-TIME*1.8+phase)+.026*sin(UV.x*12.+TIME*.82);}
void fragment(){
 vec2 u=UV;
 float t=TIME*1.05+phase+breath*.22*(1.-2.*exhaling);
 float flow=n(vec2(u.x*9.+.7*n(vec2(u.x*4.,u.y*4.+t)),u.y*3.4+t*1.8));
 float threads=pow(.5+.5*sin(u.x*82.+flow*8.0+.7*sin(u.y*17.+t)),5.);
 float froth=smoothstep(.44,.87,n(vec2(u.x*22.,u.y*12.+t*3.8)));
 float edge=smoothstep(0.,.075,u.x)*smoothstep(0.,.075,1.-u.x);
 float neck=smoothstep(0.,.045,u.y);
 float splash=smoothstep(.57,.98,u.y);
 ALBEDO=mix(tint*.47,tint*1.23,flow*.58+threads*.28+froth*.14);
 EMISSION=ALBEDO*.23;
 ALPHA=edge*neck*(.22+.44*flow+.22*threads+.16*froth)*(1.-.25*splash);
 ROUGHNESS=.30;
 NORMAL_MAP=vec3(.5+.12*sin(82.*u.x+flow*8.),.5+.08*cos(u.y*27.+t),1.);
}
