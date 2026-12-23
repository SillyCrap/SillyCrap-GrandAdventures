shader_type canvas_item;
render_mode unshaded;
uniform float strength=1.0;
uniform bool hero_mode=false;
uniform int finish=0;
// Internal native A/B probe; not a gameplay/graphics setting.
uniform float swirl_strength=1.0;
// A faint magical projection: relief contours, inked compass rings and honey
// motes. No screen texture or viewport sampling, safe in any player rectangle.
float ring(vec2 p,float r,float w){return 1.0-smoothstep(w,w+0.0015,abs(length(p)-r));}
float hash(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float seal(vec2 p){
 float r=length(p);
 float a=atan(p.y,p.x);
 float ticks=pow(abs(cos(a*24.0)),12.0)*(smoothstep(.18,.182,r)*(1.0-smoothstep(.202,.205,r)));
 float rose=(1.0-smoothstep(.003,.006,abs(sin(a*4.0))))*(1.0-smoothstep(.10,.15,r))*smoothstep(.012,.02,r);
 return ring(p,.214,.0012)*.8+ring(p,.202,.0011)*.8+ring(p,.169,.0008)*.65+ticks*.9+rose*.5+ring(p,.021,.0013);
}
// One low-frequency, open spiral ribbon with soft shoulders. Keeping the
// centers in the exposed flanks of the fieldbook makes its curl legible
// even when a wide inventory card covers the middle of the viewport.
float flank_swirl(vec2 q,float direction,float phase){
 float r=length(q);
 float a=atan(q.y,q.x);
 float wave=.5+.5*cos(2.0*a-direction*r*10.5+phase);
 float ribbon=smoothstep(.28,.94,wave);
 float envelope=smoothstep(.035,.16,r)*(1.-smoothstep(.42,.71,r));
 return ribbon*envelope;
}
void fragment(){
 vec2 p=UV;
 float x=p.x-.5;float y=p.y-.5;
 float edge=smoothstep(.15,.62,length(vec2(x*1.32,y)));
 float tone=sin(p.x*14.0+sin(p.y*7.0)*2.0)+sin(p.y*12.0+p.x*4.0)+sin((p.x+p.y)*19.0)*.24;
 float contour=pow(1.0-abs(sin(tone*8.5)),14.0);
 float fog=(.30+.70*edge);
 vec3 color=mix(vec3(.028,.057,.067),vec3(.035,.104,.107),fog);
 color+=vec3(.07,.22,.20)*contour*.31*edge;
 vec2 a=vec2((p.x-.13)*1.1,(p.y-.50)*.8);
 vec2 b=vec2((p.x-.88)*1.1,(p.y-.50)*.8);
 color+=vec3(.15,.38,.29)*(seal(a)+seal(b))*.56;
 float sweep=pow(max(0.,cos(atan(a.y,a.x)-TIME*.21)),17.0)*ring(a,.213,.005);
 color+=vec3(.16,.28,.12)*sweep;
 vec2 grid=p*vec2(30.,18.);
 vec2 id=floor(grid);
 vec2 f=fract(grid);float seed=hash(id);
 vec2 m=vec2(hash(id+1.),hash(id+3.));
 m.y=fract(m.y-TIME*(.025+seed*.02));
 float spark=(1.-smoothstep(.022,.064,length(f-m)))*step(.81,seed)*(.4+.6*sin(TIME*1.3+seed*11.)*.5);
 color+=vec3(.65,.47,.16)*spark*edge;
 if(hero_mode){
  // A recessed hero display: gold projector glow on the lower edge,
  // ghosted topography, concentric moving ripples and a soft outer aura.
  vec2 h=vec2((UV.x-.5)*1.15,(UV.y-.71)*2.8);
  float rr=length(h);
  float aura=exp(-rr*rr*13.);
  float pulse=ring(h,.18+fract(TIME*.22)*.26,.0035)*(1.-fract(TIME*.22));
  vec2 crest=(UV-vec2(.5,.42))*vec2(1.05,1.);
  float c=seal(crest)*.48;
  float halo=exp(-length(crest)*4.7)*.22;
  vec3 warm=vec3(.94,.54,.13)*(aura*.24+pulse*.20);
  vec3 teal=vec3(.10,.48,.39)*(c+halo+contour*.13);
  COLOR=vec4(warm+teal,clamp(aura*.42+c*.33+halo+contour*.10+pulse*.16,0.,.8));
 }else{
  // Slow drifting, six-point frost crystals near the perimeter. This
  // existing pause-only projection stays behind the journal and its text.
  vec2 drift=vec2(TIME*.013,-TIME*.023);
  if(finish==1) drift=vec2(sin(TIME*.22)*.009,-TIME*.017);
  else if(finish==2) drift=vec2(-TIME*.011,TIME*.016);
  else if(finish==3) drift=vec2(TIME*.009+sin(TIME*.18)*.020,cos(TIME*.24)*.018);
  vec2 snow_grid=(p+drift)*vec2(23.,15.);
  vec2 snow_id=floor(snow_grid);
  vec2 snow_cell=fract(snow_grid)-vec2(.5);
  float snow_seed=hash(snow_id+vec2(41.,17.));
  vec2 flake_point=snow_cell-(vec2(hash(snow_id+6.),hash(snow_id+8.))-.5)*.43;
  float flake_radius=length(flake_point);
  float flake_angle=atan(flake_point.y,flake_point.x)+snow_seed*6.283;
  float flake_ray=(1.-smoothstep(.009,.045,abs(sin(flake_angle*3.))*flake_radius));
  float flake_shape=flake_ray*(1.-smoothstep(.06,.125,flake_radius));
  float flake_twinkle=.58+.42*sin(TIME*.85+snow_seed*17.);
  float flakes=flake_shape*step(.88,snow_seed)*flake_twinkle*smoothstep(.32,.70,edge);
  // Every material keeps the same dark presentation and low density.
  // The regional tint is confined to the edges, outside the reading area.
  vec3 rim_color=vec3(.12,.32,.40);
  vec3 mote_color=vec3(.42,.78,1.);
  if(finish==1){
   rim_color=vec3(.46,.21,.045);mote_color=vec3(1.,.62,.17);
   flakes=(1.-smoothstep(.065,.13,length(flake_point*vec2(1.45,.85))))*step(.89,snow_seed)*flake_twinkle*smoothstep(.32,.70,edge);
  }else if(finish==2){
   rim_color=vec3(.075,.35,.20);mote_color=vec3(.31,1.,.61);
   flakes=(1.-smoothstep(.07,.125,abs(flake_point.x)+abs(flake_point.y)*.75))*step(.89,snow_seed)*flake_twinkle*smoothstep(.32,.70,edge);
  }else if(finish==3){
   rim_color=vec3(.29,.12,.40);mote_color=vec3(.76,.47,1.);
   flakes=(1.-smoothstep(.012,.045,abs(flake_point.x+flake_point.y*.65)))*(1.-smoothstep(.055,.13,abs(flake_point.y)))*step(.88,snow_seed)*flake_twinkle*smoothstep(.32,.70,edge);
  }
  // A slow change of depth across the existing relief, plus the opposite
  // compass seal's restrained reflected glow. No new screen texture.
  float breathe=.52+.48*sin(TIME*.27+float(finish)*1.4);
  float relief=pow(max(0.,sin((p.x*.8+p.y)*15.0-TIME*.34)),8.0)*contour*edge;
  float echo=pow(max(0.,cos(atan(b.y,b.x)+TIME*.18)),19.0)*ring(b,.214,.0035);
  color+=rim_color*edge*(.17+.05*breathe)+mote_color*flakes*.62;
  color+=rim_color*(relief*.12+echo*.29);
  // Soft open swirls live on the exposed flanks of even the widest
  // journal, not in a broad field hidden under its opaque central paper.
  // Opposite rotation and a slow phase offset reveal a recognizable
  // curling ribbon over a few seconds, without a moving spotlight.
  vec2 left_veil=(p-vec2(.115,.48))*vec2(1.16,1.);
  vec2 right_veil=(p-vec2(.885,.52))*vec2(1.16,1.);
  float left_swirl=flank_swirl(left_veil,1.,TIME*.38);
  float right_swirl=flank_swirl(right_veil,-1.,-TIME*.34+1.7);
  float flank=smoothstep(.08,.34,abs(p.x-.5));
  float veil=max(left_swirl,right_swirl)*flank*(.78+.22*edge);
  vec3 veil_hue=mix(rim_color,vec3(.18,.28,.33),.08);
  color+=veil_hue*veil*.42*clamp(swirl_strength,0.,1.);
  // Alpha is deliberately identical to the old translucent projection.
  COLOR=vec4(color,clamp(strength*(.24+.27*edge),0.,1.));
 }
}
