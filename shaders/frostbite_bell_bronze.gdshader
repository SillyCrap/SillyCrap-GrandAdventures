shader_type spatial;
render_mode cull_disabled;

varying vec3 bell_point;

float hash3(vec3 p) {
	p = fract(p*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float cast_grain(vec3 p) {
	vec3 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),
		mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),
		mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
	bell_point=VERTEX;
}
void fragment() {
	float tarnish=smoothstep(.40,.76,cast_grain(bell_point*vec3(4.3,3.2,4.3))*.73+
		cast_grain(bell_point*14.0)*.27);
	float lip=1.0-smoothstep(.04,.20,abs(bell_point.y+1.72));
	float collar=1.0-smoothstep(.018,.051,abs(bell_point.y+.59));
	float a=atan(bell_point.z,bell_point.x+.00001);
	float braid=(1.0-smoothstep(.025,.079,abs(bell_point.y+1.47+.037*cos(a*12.0))))*
		smoothstep(-.4,.61,cos(a*12.0));
	float high_relief=max(lip*.83,max(collar*.65,braid*.78));
	float shoulder=(1.0-smoothstep(.08,.35,abs(bell_point.y+.69)))*.52;
	float burnish=max(high_relief,shoulder*(1.0-tarnish*.53));
	vec3 bronze=mix(vec3(.49,.29,.13),vec3(.19,.27,.21),tarnish*.76);
	float sand=cast_grain(bell_point*52.0);
	ALBEDO=mix(bronze,vec3(.63,.397,.193),high_relief)*(.88+.26*sand);
	METALLIC=mix(.59,.87,burnish);
	ROUGHNESS=mix(.56+.16*tarnish,.265,burnish);
}
