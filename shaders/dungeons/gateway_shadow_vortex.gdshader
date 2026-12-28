shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float pattern_seed=1.731;

float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453123);}
float grain(vec2 p){
 vec2 i=floor(p),f=fract(p),u=f*f*(3.0-2.0*f);
 return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),u.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.,1.)),u.x),u.y);
}
float fBm(vec2 p){
 return grain(p)*.57+grain(mat2(vec2(.80,.60),vec2(-.60,.80))*p*2.12+4.9)*.28+grain(p*4.31+12.2)*.15;
}
vec3 srgb_to_linear(vec3 c){return mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(.04045),c));}
// Authored rectangular inner aperture. Frame clips the UV card; no
// free-standing halo, no projection marker, no screen capture required.
vec4 portal_sample(vec2 uv,float t,float seed){
 vec2 p=(uv-.5)*2.;
 p.y=-p.y;
 vec2 q=p*vec2(1.04,1.0);
 float r=length(q);
 float theta=atan(q.y,q.x+.00001);
 float inward=log(r+.12);
 float twist=theta+3.3*inward-.49*t;
 vec2 warp=vec2(cos(twist),sin(twist))*(r*3.0+1.2);
 float flow=fBm(warp*2.6+vec2(.15*t,-.11*t)+seed);
 float curl=twist+0.84*(flow-.5);
 float spoke=sin(6.*curl + 0.5*sin(11.*curl+seed) + r*2.7);
 float spoke2=sin(3.*curl+0.8*cos(r*9.-t*.55)+seed);
 float structure=pow(clamp(.50+.50*spoke,0.,1.),5.0);
 float second=pow(clamp(.50+.50*spoke2,0.,1.),4.0);
 float filament=smoothstep(.34,.85,flow)*structure;
 float sheets=fBm(vec2(cos(theta+.95*inward),sin(theta+.95*inward))*(r*7.0+1.0)+seed-t*.15);
 float outer=smoothstep(.09,.40,r);
 float perimeter=smoothstep(.58,1.30,r);
 vec3 dark=vec3(.006,.004,.014);
 vec3 purple=vec3(.135,.041,.243);
 vec3 lilac=vec3(.53,.43,.69);
 float density=(.10+.60*structure+.30*second)*outer*(.55+.45*sheets);
 vec3 color=mix(dark,purple,clamp(density,0.,.88));
 color=mix(color,lilac,pow(filament,.6)*outer*.78);
 color+=vec3(.11,.09,.14)*smoothstep(.49,.8,sheets)*second*perimeter*.5;
 // Fine intermittent pink and jade sparks caught in (not outlining) the
 // spiral. External branching dimensional arcs are a separate mesh.
 vec2 point=warp*8.3;
 vec2 cell=floor(point),f=fract(point)-.5;
 float h=hash2(cell+seed);
 float spark=(1.-smoothstep(.04,.16,length(f*vec2(1.0,2.2))))*step(.957,h)*smoothstep(.14,.5,r)*(.35+.65*sin(h*40.+2.*t)*sin(h*40.+2.*t));
 vec3 accent=mix(vec3(1.,.49,.83),vec3(.33,.98,.74),step(.978,h));
 color=mix(color,accent,spark);
 // Occluding dark center; invisible at the rectangular card boundary.
 float edge=1.-smoothstep(.974,.998,max(abs(p.x),abs(p.y)));
 return vec4(color,edge*.98);
}
void fragment() {
 vec4 sample_=portal_sample(UV,TIME,pattern_seed);
 if(sample_.a<.002)discard;
 ALBEDO=OUTPUT_IS_SRGB ? sample_.rgb : srgb_to_linear(sample_.rgb);
 ALPHA=sample_.a;
}
