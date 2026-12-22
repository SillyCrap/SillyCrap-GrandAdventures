shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Viscous honey clings to curved tiles; restrained streaming highlights.
void fragment() {
 float s=sin(UV.y*18.0-TIME*.61+UV.x*4.1)*.5+.5;
 float edge=smoothstep(0.0,.16,UV.x)*(1.0-smoothstep(.84,1.0,UV.x));
 ALBEDO=mix(vec3(.99,.68,.12),vec3(.70,.31,.035),edge*.72+s*.18);
 ROUGHNESS=.235+.08*s;
 METALLIC=0.0;
 SPECULAR=.52;
 CLEARCOAT=.38;
 CLEARCOAT_ROUGHNESS=.13;
 EMISSION=mix(vec3(.55,.22,.018),vec3(.30,.075,.004),edge)*.36;
}
