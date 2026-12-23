shader_type canvas_item;
render_mode unshaded;
// Only the already-rendered preview is sampled. Transparent outer halo;
// opaque pixels remain the original live character drawn by its viewport.
void fragment(){
 vec2 step_uv=TEXTURE_PIXEL_SIZE*2.5;
 float center=texture(TEXTURE,UV).a;
 float edge=0.0;
 edge=max(edge,texture(TEXTURE,UV+vec2(step_uv.x,0)).a);
 edge=max(edge,texture(TEXTURE,UV-vec2(step_uv.x,0)).a);
 edge=max(edge,texture(TEXTURE,UV+vec2(0,step_uv.y)).a);
 edge=max(edge,texture(TEXTURE,UV-vec2(0,step_uv.y)).a);
 edge=max(edge,texture(TEXTURE,UV+step_uv*.7).a);
 edge=max(edge,texture(TEXTURE,UV-step_uv*.7).a);
 edge=max(edge,texture(TEXTURE,UV+vec2(-step_uv.x,step_uv.y)*.7).a);
 edge=max(edge,texture(TEXTURE,UV+vec2(step_uv.x,-step_uv.y)*.7).a);
 float falloff=clamp(edge-center,0.,1.);
 vec3 tint=mix(vec3(.18,.76,.66),vec3(.94,.63,.24),.5+.5*sin(UV.y*4.0-TIME*1.4));
 float pulse=.42+.16*sin(TIME*1.6+UV.y*7.0);
 COLOR=vec4(tint,falloff*pulse);
}

