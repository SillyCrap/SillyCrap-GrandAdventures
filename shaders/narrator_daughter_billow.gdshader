shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
uniform float strength:hint_range(0.,1.)=0.;
uniform float phase:hint_range(0.,1.)=0.;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);}
void fragment(){
	vec2 p=UV*2.-1.;
	float field=noise2(p*3.+vec2(phase*3.,-phase*2.))*.50+noise2(p*7.+phase*1.8)*.22;
	float envelope=1.-smoothstep(.15,.97,length(p)+(.42-field)*.3);
	float body=pow(max(0.,envelope),1.45)*smoothstep(.17,.60,field);
	ALBEDO=mix(vec3(.025,.013,.042),vec3(.115,.055,.16),smoothstep(.48,.70,field)*.38);
	ALPHA=body*strength*.38;
}
