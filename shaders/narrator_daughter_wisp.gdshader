shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
uniform float strength : hint_range(0.0,1.0)=0.0;
uniform float progress : hint_range(0.0,1.0)=0.0;
void fragment(){
	float along=UV.x;
	float center=UV.y*2.-1.;
	float warp=.19*sin(along*23.+progress*9.)+.10*sin(along*45.-progress*12.);
	float strand=pow(max(0.,1.-abs(center+warp)),2.05);
	float taper=pow(max(0.,sin(along*3.14159265)),1.3);
	float grain=.80+.20*sin(along*57.+center*7.-progress*18.);
	ALBEDO=mix(vec3(.022,.013,.038),vec3(.15,.064,.22),pow(strand,5.)*.35);
	float halo=pow(max(0.,1.-abs(center+warp)),.90);
	ALPHA=(strand*.43+halo*.10)*taper*grain*strength;
}
