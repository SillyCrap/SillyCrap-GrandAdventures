shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// UV.x runs outward from the gate. UV.y across each wispy sheet.
uniform float phase_seed = 1.0;
uniform float opacity_scale : hint_range(0.0,1.0) = 0.72;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p){ vec2 i=floor(p),f=fract(p),u=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),u.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),u.x),u.y); }
float fbm(vec2 p){ return noise2(p)*0.56+noise2(p*2.09+4.3)*0.29+noise2(p*4.17-7.1)*0.15; }
vec3 srgb_to_linear(vec3 c){return mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(.04045),c));}
void vertex(){
 float pulse=sin(TIME*0.64+phase_seed+UV.x*4.0);
 VERTEX.y += sin(UV.x*5.8-TIME*0.9+phase_seed)*0.11 + pulse*0.06;
}
vec4 smoke_sample(vec2 uv,float t,float seed){
 float along=uv.x;
 float wave=sin(along*8.6-t*0.85+seed)*0.09+sin(along*14.0-t*0.4+seed*1.7)*0.035;
 float y=(uv.y-0.5-wave)*2.0;
 vec2 p=vec2(along*5.1-t*0.66, y*2.55)+vec2(seed*0.19,seed*0.3);
 float warped=fbm(p+vec2(0.,fbm(p*0.83+4.0)-0.5)*1.25);
 float detail=fbm(p*1.7+vec2(-t*0.12,0.3*t));
 float edge=(1.0-smoothstep(0.36,0.91,abs(y)))*smoothstep(0.0,0.20,along)*(1.0-smoothstep(0.77,1.0,along));
 edge*=smoothstep(0.0,0.12,uv.y)*(1.0-smoothstep(0.88,1.0,uv.y));
 float curl=smoothstep(0.2,0.74,warped)*smoothstep(0.24,0.65,detail);
 float passing=0.33+0.67*smoothstep(0.16,0.76,noise2(vec2(t*0.19+seed,4.1)));
 float a=edge*curl*passing*0.78*opacity_scale;
 vec3 ink=mix(vec3(0.045,0.036,0.060),vec3(0.11,0.085,0.135),smoothstep(.32,.80,detail));
 // Very rare muted jade/pink flecks, not a luminous directional arrow.
 vec2 gp=vec2(along*22.0-t*1.15,(uv.y-0.5)*7.0+seed);
 float rnd=h(floor(gp));
 float tiny=(1.-smoothstep(.045,.10,length(fract(gp)-.5)))*step(.986,rnd)*edge*step(.33,passing);
 vec3 accent=mix(vec3(.44,.71,.58),vec3(.65,.37,.55),step(.993,rnd));
 return vec4(mix(ink,accent,tiny*.62),max(a,tiny*.21*opacity_scale));
}
void fragment(){
 vec4 s=smoke_sample(UV,TIME,phase_seed);
 if(s.a<.008)discard;
 ALBEDO=OUTPUT_IS_SRGB?s.rgb:srgb_to_linear(s.rgb);
 ALPHA=s.a;
}
