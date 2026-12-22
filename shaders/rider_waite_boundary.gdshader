shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
// Local transparent dimension boundary. Camera-local gating preserves each
// player's view inside the house and avoids a global screen overlay.
varying vec3 unit_pos;
varying vec3 camera_local;
float hash3(vec3 p) {
 p=fract(p*.3183099+.1)*17.0;
 return fract(p.x*p.y*p.z*(p.x+p.y+p.z));
}
float grain(vec3 p) {
 vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
 unit_pos=VERTEX;
 camera_local=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz;
}
void fragment() {
 vec3 p=normalize(unit_pos);
 // No bubble occlusion inside, including a rooftop viewpoint and an
 // independent split-screen player already beyond the boundary.
 float exterior=smoothstep(1.015,1.15,length(camera_local));
 float above=smoothstep(-.97,-.70,p.y);
 float facing=abs(dot(normalize(NORMAL),normalize(VIEW)));
 float rim=pow(1.0-facing,3.7);
 float f=grain(p*5.3+vec3(.15,.17,-.21))+grain(p*17.0)*.23;
 float chrome=smoothstep(.71,.76,f)*smoothstep(-.21,.35,p.y+.14*grain(p*9.));
 float seam=(1.0-smoothstep(.008,.048,abs(f-.73)))*(.25+.75*grain(p*35.+vec3(0,TIME*.21,0)));
 float pulse=.62+.38*sin(TIME*1.5+grain(p*9.)*12.);
 vec3 reflected=normalize((INV_VIEW_MATRIX*vec4(reflect(-normalize(VIEW),normalize(NORMAL)),0.0)).xyz);
 float sky= smoothstep(-.35,.52,reflected.y);
 float band=grain(reflected*3.7);
 vec3 mirror=mix(vec3(.075,.095,.13),vec3(.79,.84,.92),sky)*(.76+.24*band);
 mirror+=vec3(.21,.12,.29)*seam;
 ALBEDO=mix(vec3(.22,.105,.46),mirror,chrome);
 METALLIC=chrome*.78;
 ROUGHNESS=mix(.35,.14,chrome);
 SPECULAR=.65;
 EMISSION=vec3(.65,.31,1.)*(rim*.62+seam*.83*pulse)+mirror*chrome*.37;
 ALPHA=clamp(.020+.25*rim+chrome*.63+seam*.18,0.,.90)*exterior*above;
 if (ALPHA<.005) discard;
}
