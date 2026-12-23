shader_type spatial;
render_mode cull_disabled;
uniform sampler2D original_color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool super_form=false;
uniform float phase=0.0;
uniform float stride=0.0;
uniform float flex_pose=0.0;
uniform float left_angle=0.0;
uniform float sip_weight=0.0;
uniform float right_angle=0.0;
uniform float flight=0.0;
vec2 rotate2(vec2 v,float t) {
	float c=cos(t),s=sin(t);
	return vec2(c*v.x-s*v.y,s*v.x+c*v.y);
}
void vertex(){
	vec3 v=VERTEX;
	vec3 n=NORMAL;
	if(super_form){
		// Deform the authentic posed mesh in limited body regions. The heavy
		// shell/cape remain fixed, and the bottle and hand travel together.
		float front=smoothstep(-0.12,0.06,v.z);
		float arm=smoothstep(0.13,0.31,-v.x);
		float bottle=smoothstep(0.20,0.28,-v.x);
		float left=mix(arm,bottle,smoothstep(.67,.77,v.y))*smoothstep(0.33,0.49,v.y)*front;
		float right=smoothstep(0.06,0.22,v.x)*(1.0-smoothstep(.32,.39,v.x))*smoothstep(0.24,0.35,v.y)*(1.0-smoothstep(0.60,0.72,v.y))*smoothstep(.035,.14,v.z);
		vec2 l=vec2(-0.18,0.57);
		vec2 r=vec2(0.15,0.56);
		v.xy=mix(v.xy,l+rotate2(v.xy-l,left_angle)+vec2(-.09,-.105)*sip_weight,left);
		v.z+=left*.035*sip_weight;
		v.xy=mix(v.xy,r+rotate2(v.xy-r,right_angle),right);
		n.xy=rotate2(n.xy,left*left_angle+right*right_angle);
		float leg=(1.0-smoothstep(0.13,0.31,v.y))*smoothstep(-0.12,0.08,v.z);
		v.z+=leg*stride*0.048*sin(phase*7.2+sign(v.x)*1.57);
		v.y+=leg*stride*0.022*max(0.0,sin(phase*7.2+sign(v.x)*1.57));
		float chest=smoothstep(.3,.5,v.y)*(1.0-smoothstep(.65,.75,v.y))*front;
		v.z+=chest*(0.009*sin(phase*3.2)+0.022*flex_pose);
		v.x+=0.022*flight*(1.0-smoothstep(.12,.32,v.y))*sin(phase*4.1+v.z*13.);
	}else{
		float foot=1.0-smoothstep(0.03,0.37,v.y);
		v.y+=0.016*stride*foot*smoothstep(0.015,.10,v.y)*sin(phase*4.5+v.z*17.0);
		v.z+=0.022*stride*foot*sin(phase*4.5+v.z*17.0);
		float feeler=smoothstep(0.58,0.94,v.y)*smoothstep(0.0,.38,v.z);
		v.x+=0.011*feeler*sin(phase*2.7);
	}
	VERTEX=v; NORMAL=normalize(n);
}
void fragment(){
	ALBEDO=texture(original_color,UV).rgb;
	ROUGHNESS=0.66;
	METALLIC=0.0;
}
