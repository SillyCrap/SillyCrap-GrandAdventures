shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Per-player viewport scene copy, before HUD. Visible hero rectangle(s) are
// conservative, pixel-padded exclusions on BOTH source and destination UVs.
uniform sampler2D view_source : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 actor_rects[5]; // left, top, right, bottom in normalized viewport coords
uniform int actor_count : hint_range(0,5) = 0;
uniform vec4 ground_heat_rect = vec4(0.0,0.45,1.0,1.0);
uniform float breathing : hint_range(0.0,1.0) = 0.0;
uniform float cycle_seconds = 0.0;
uniform float flow_direction : hint_range(-1.0,1.0) = 0.0;
uniform float intensity : hint_range(0.0,1.0) = 0.6;

float box_gate(vec2 uv,vec4 r,vec2 feather){
 vec2 outside=max(max(r.xy-uv,uv-r.zw),vec2(0.0));
 return smoothstep(0.0,1.0,length(outside/max(feather,vec2(0.000001))));
}
float character_guard(vec2 uv,vec2 px){
 float gate=1.0;
 for(int i=0;i<5;i++){
  if(i<actor_count){
   // Six-pixel source protection plus gentle 18-pixel outward feather.
   vec4 padded=actor_rects[i]+vec4(-6.0*px,6.0*px);
   gate*=box_gate(uv,padded,18.0*px);
  }
 }
 return gate;
}
float ground_mask(vec2 uv,vec4 r,vec2 px){
 vec2 edge=min(uv-r.xy,r.zw-uv);
 return smoothstep(0.0, max(9.0*px.x,.012), edge.x)*smoothstep(0.0,max(9.0*px.y,.012),edge.y);
}
void fragment(){
 vec2 uv=SCREEN_UV;vec2 px=SCREEN_PIXEL_SIZE;
 vec4 clean=texture(view_source,uv);
 // Fail closed until a real, current actor projection is supplied.
 if(actor_count<=0 || intensity<=.0001){ COLOR=clean; }
 else {
  float envelope=0.15+0.85*breathing;
  vec2 centered=uv-0.5;
  vec2 radial=normalize(centered+vec2(0.00001));
  float travel=flow_direction>0.0?sin(clamp(cycle_seconds/4.0,0.0,1.0)*3.14159265):(flow_direction<0.0?sin(clamp((cycle_seconds-6.0)/6.0,0.0,1.0)*3.14159265):0.0);
  // Positive source sampling shrinks the visible world into depth on inhale.
  // Full inhale holds; the exhale overshoots gently outward, then settles.
  float pull=breathing*2.7 - step(0.5,-flow_direction)*travel*2.6;
  vec2 lens=(centered*pull+vec2(sin(breathing*1.5707963)*0.85, breathing*.28))*px;
  float heat=ground_mask(uv,ground_heat_rect,px);
  float drift=flow_direction*travel;
  float wave=sin(uv.y*45.0-cycle_seconds*1.6+sin(uv.x*27.0+cycle_seconds*.55)*1.8);
  float ripple=sin(uv.y*92.0-cycle_seconds*2.4+uv.x*14.0);
  vec2 heat_shift=(vec2(1.4*wave+.6*ripple,.6*cos(uv.x*53.0+cycle_seconds*1.1))+radial*drift*.75)*px*heat*envelope*(0.23+0.77*travel);
  // Sparse, thin anime-like curved refraction lines travel to vanishing point
  // on inhale and out from it on exhale; no screen-border lines or HUD art.
  float radius=length(centered);
  float angle=atan(centered.y,centered.x+0.000001);
  float rays=pow(max(0.0,0.5+0.5*cos(angle*39.0+sin(angle*9.0)*1.4)),22.0);
  float wave_progress=flow_direction>0.0?cycle_seconds/4.0:(flow_direction<0.0?(cycle_seconds-6.0)/6.0:0.0);
  float streak=pow(max(0.0,0.5+0.5*sin(radius*32.0+flow_direction*wave_progress*9.0+sin(angle*13.0)*2.1)),3.4)*rays;
  streak*=smoothstep(.13,.33,radius)*(1.0-smoothstep(.53,.70,radius))*travel;
  vec2 offset=(lens+heat_shift+radial*drift*streak*1.3*px)*intensity;
  offset=clamp(offset,-4.0*px,4.0*px);
  vec2 sample_uv=clamp(uv+offset,px*.5,vec2(1.0)-px*.5);
  float allowed=character_guard(uv,px)*character_guard(sample_uv,px);
  // Preserve exact source where hero projection is protected; HUD is afterward.
  vec4 distorted=texture(view_source,sample_uv);
  vec3 traced=mix(distorted.rgb,distorted.rgb*0.82+vec3(0.024,0.012,0.035),streak*0.24*intensity);
  COLOR=mix(clean,vec4(traced,distorted.a),allowed);
 }
}
