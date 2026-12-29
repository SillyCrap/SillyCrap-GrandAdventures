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
 // Mirror combat shell remains visible from inside. Keep the near-camera
 // exterior logic of the mansion untouched; this derivative is site-local.
 float exterior=max(.66,smoothstep(1.015,1.15,length(camera_local)));
 float above=smoothstep(-.97,-.70,p.y);
 // Local dynamic fracture only from nearby exterior views. Far rim
 // remains a recognizable authored landmark, not a global weather layer.
 float storm=1.0-smoothstep(1.45,2.45,length(camera_local));
 float facing=abs(dot(normalize(NORMAL),normalize(VIEW)));
 float rim=pow(1.0-facing,3.7);
 float f=grain(p*5.3+vec3(.15,.17,-.21))+grain(p*17.0)*.23;
 float chrome=smoothstep(.71,.76,f)*smoothstep(-.21,.35,p.y+.14*grain(p*9.));
 float shear=grain(p*17.0+vec3(TIME*.43,-TIME*.28,TIME*.19))*storm;
 float seam=(1.0-smoothstep(.009,.053,abs(f-.73+(shear-.5)*.035*storm)))*(.25+.75*grain(p*35.+vec3(0,TIME*.31*storm,0)));
 float pulse=.72+.28*sin(TIME*1.6*storm+grain(p*9.)*12.);
 float hue=smoothstep(.30,.72,grain(p*12.0+vec3(TIME*.13*storm,0,-TIME*.09*storm)));
 vec3 flux=mix(vec3(.94,.19,.72),vec3(.15,.84,.53),hue);
 vec3 reflected=normalize((INV_VIEW_MATRIX*vec4(reflect(-normalize(VIEW),normalize(NORMAL)),0.0)).xyz);
 float sky= smoothstep(-.35,.52,reflected.y);
 float band=grain(reflected*3.7);
 vec3 mirror=mix(vec3(.075,.095,.13),vec3(.79,.84,.92),sky)*(.76+.24*band);
 mirror+=vec3(.21,.12,.29)*seam;
 ALBEDO=mix(vec3(.22,.105,.46),mirror,chrome);
 METALLIC=chrome*.78;
 ROUGHNESS=mix(.35,.14,chrome);
 SPECULAR=.65;
 EMISSION=flux*(rim*.48+seam*1.12*pulse)+mirror*chrome*.28;
 ALPHA=clamp(.018+.20*rim+chrome*.48+seam*.17,0.,.75)*exterior*above;
 if (ALPHA<.005) discard;
}
