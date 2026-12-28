shader_type spatial;
render_mode cull_disabled;
uniform vec3 color_deep : source_color=vec3(.43,.26,.09);
uniform vec3 color_gold : source_color=vec3(.91,.62,.18);
uniform float flow=.45;
uniform float breath : hint_range(0.0,1.0)=0.;
uniform float exhaling : hint_range(0.0,1.0)=0.;
uniform float vertical=0.;
uniform vec3 chamber_origin=vec3(0.);
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),x=fract(p),u=x*x*(3.-2.*x);return mix(mix(h(i),h(i+vec2(1,0)),u.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),u.x),u.y);}
float eddy(vec2 world_xz,vec2 center,float radius,float seed){
 vec2 p=(world_xz-center)/radius;p.x*=1.18;
 float r=length(p);float a=atan(p.y,p.x);
 float swirl=a*2.0-r*11.8+1.4*noise(p*4.+vec2(seed,.3*TIME*flow))+TIME*flow*.45;
 float threads=pow(.5+.5*sin(swirl),2.8)*.63+pow(.5+.5*cos(swirl*.48+2.*r),12.)*.37;
 float edge=smoothstep(.20,.45,r)*(1.-smoothstep(.75,1.18,r));
 return edge*threads;
}
void fragment(){
 vec2 q=mix(world.xz,vec2((world.x+world.z)*3.,world.y*.33),vertical);
 float t=TIME*flow;
 vec2 warp=vec2(noise(q*.29+vec2(.09*t,1.1)),noise(q*.32+vec2(2.1,-.11*t)));
 vec2 p=q+(warp-.5)*(1.8+.27*breath);p.y+=.16*breath*(1.-2.*exhaling);
 float a=sin(p.x*2.5+p.y*1.1+t*.55);
 float b=sin(p.x*1.3-p.y*1.9-t*.66);
 float c=sin(p.x*.42+p.y*3.3+t*.72+noise(p*.6)*3.0);
 float f=pow(1.-abs(.49*a+.33*b+.18*c),7.)*(.30+.70*noise(p*.52));
 float shoal=noise(p*.11)+.19*sin(p.y*.21+sin(p.x*.13));
 float stripes=pow(.5+.5*sin(p.x*3.5+noise(p*.38+vec2(0,t*.8))*5.5),3.);
 vec3 col=mix(color_deep,color_gold,clamp(shoal*.63+f*.27,0.,1.));
 col=mix(col,mix(color_deep,color_gold,.67+.29*stripes),vertical);
 // Sparse dimensional filaments follow local golden currents; they are not
 // lava, a full-screen purple filter, or a different reservoir height.
 vec2 lp=world.xz-chamber_origin.xz;
 float violet=max(eddy(lp,vec2(-13.8,10.1),5.7,2.3),
                  max(eddy(lp,vec2(12.9,24.2),7.1,7.6),eddy(lp,vec2(.7,44.4),11.5,4.1)));
 violet=max(violet,max(eddy(lp,vec2(-6.7,10.4),4.2,8.0),eddy(lp,vec2(6.9,10.6),4.8,3.0)));
 violet*=1.-vertical;
 col=mix(col,vec3(.36,.13,.52),violet*(.78+.10*breath));
 // Match nine actual bounded sub-surface amber/jadeite light positions.
 float amber=0.;float purple=0.;
 amber+=exp(-dot(lp-vec2(-8.,7.5),lp-vec2(-8.,7.5))*.10);
 amber+=exp(-dot(lp-vec2(8.,8.4),lp-vec2(8.,8.4))*.10);
 purple+=exp(-dot(lp-vec2(-9.4,30.1),lp-vec2(-9.4,30.1))*.11);
 purple+=exp(-dot(lp-vec2(-15.8,22.2),lp-vec2(-15.8,22.2))*.10);
 amber+=exp(-dot(lp-vec2(16.4,31.5),lp-vec2(16.4,31.5))*.10);
 purple+=exp(-dot(lp-vec2(-9.5,17.5),lp-vec2(-9.5,17.5))*.105);
 purple+=exp(-dot(lp-vec2(9.2,19.3),lp-vec2(9.2,19.3))*.105);
 purple+=exp(-dot(lp-vec2(9.6,34.1),lp-vec2(9.6,34.1))*.105);
 purple+=exp(-dot(lp-vec2(0.,50.2),lp-vec2(0.,50.2))*.105);
 ALBEDO=col;
 EMISSION=col*.18+f*.027+vec3(.34,.10,.65)*violet*(.45+.12*breath);
 EMISSION+=(vec3(.72,.32,.046)*min(1.,amber)*.24+vec3(.34,.09,.65)*min(1.,purple)*.19)*(1.-vertical);
 NORMAL_MAP=vec3(.5+.11*a,.5+.10*b,1.);
 ROUGHNESS=mix(.36,.53,f); SPECULAR=.50; METALLIC=.05;
}
