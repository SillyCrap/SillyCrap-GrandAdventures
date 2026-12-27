shader_type canvas_item;
render_mode unshaded;
uniform sampler3D base_field : filter_linear, repeat_disable;
uniform sampler3D residual_field : filter_linear, repeat_disable;
uniform sampler2D reference_photo : filter_linear, repeat_disable;
uniform sampler2D fallback_rows : filter_nearest, repeat_disable;
uniform float residual_scale = 0.000404418;
uniform vec3 field_lo=vec3(-1.06);
uniform vec3 field_hi=vec3(1.06);
uniform float azimuth=0.0;
uniform float elevation=15.0;
uniform vec3 field_light=vec3(-0.6,-1.0,1.35);
uniform int display_mode=0;
uniform float panel_aspect=1.0;
const float SPAN=2.38;
const vec3 BACKGROUND=vec3(0.10,0.14,0.18);
float implicit_sample(vec3 p){
	vec3 q=clamp((p-field_lo)/(field_hi-field_lo),vec3(0.),vec3(1.));
	float a=textureLod(base_field,(q*27.+.5)/28.,0.).r;
	float b=(textureLod(residual_field,(q*111.+.5)/112.,0.).r*255.-128.)*residual_scale;
	return a+b;
}
void make_camera(float az,float el,out vec3 cam,out vec3 right,out vec3 up,out vec3 f){
	float a=radians(az),e=radians(el);
	cam=3.5*vec3(cos(e)*sin(a),-cos(e)*cos(a),sin(e));
	f=normalize(-cam);right=normalize(cross(f,vec3(0,0,1)));up=cross(right,f);
}
bool field_trace(vec3 o,vec3 f,out float depth,out vec3 normal){
	vec3 safe=vec3(abs(f.x)<1e-9?1e-9:f.x,abs(f.y)<1e-9?1e-9:f.y,abs(f.z)<1e-9?1e-9:f.z);
	vec3 a=(field_lo-o)/safe,b=(field_hi-o)/safe;
	vec3 lower=min(a,b),upper=max(a,b);
	float t=max(0.,max(lower.x,max(lower.y,lower.z)));float end=min(upper.x,min(upper.y,upper.z));
	bool hit=false;
	normal=vec3(0.);depth=0.;
	for(int i=0;i<440;i++){
		if(t>=end)break;
		float sd=implicit_sample(o+f*t);
		if(sd<.008){hit=true;break;}
		t+=clamp(max(sd,0.)*.68,.0015,.13);
	}
	if(!hit)return false;
	vec3 p=o+f*t;
	normal=normalize(vec3(
		implicit_sample(p+vec3(.012,0,0))-implicit_sample(p-vec3(.012,0,0)),
		implicit_sample(p+vec3(0,.012,0))-implicit_sample(p-vec3(0,.012,0)),
		implicit_sample(p+vec3(0,0,.012))-implicit_sample(p-vec3(0,0,.012))));
	float closest=t;float best=implicit_sample(p);
	for(int j=1;j<=21;j++){
		float dt=float(j)*.0015;float z=implicit_sample(p+dt*f);
		if(z<best){best=z;closest=t+dt;}
		if(z>=best+.0012)break;
	}
	depth=closest;return true;
}
vec3 field_photo(vec3 p,vec3 n,vec3 light){
	vec3 cam,right,up,f;make_camera(0.,15.,cam,right,up,f);
	vec3 v=p-cam;
	vec2 uv=vec2(dot(v,right)/SPAN+.5,.5-dot(v,up)/SPAN);
	vec4 photo=vec4(0.);
	float refdepth=0.;vec3 refn;bool found=false;
	if(all(greaterThanEqual(uv,vec2(.5/384.)))&&all(lessThanEqual(uv,vec2(1.-.5/384.)))){
		photo=textureLod(reference_photo,uv,0.);
		// Projected origin is another ray through the *learned field*.
		// No teacher depth/image atlas used for this visibility test.
		vec3 o=cam+(uv.x-.5)*SPAN*right+(.5-uv.y)*SPAN*up;
		found=field_trace(o,f,refdepth,refn);
	}
	float coverage=found?photo.a*clamp(1.-abs(dot(v,f)-refdepth)/.06,0.,1.)*clamp(dot(n,-f)*3.,0.,1.):0.;
	int row=int(clamp(uv.y*384.-.5,0.,383.));
	vec3 fallback=texelFetch(fallback_rows,ivec2(0,row),0).rgb;
	float sh=.64+.36*max(dot(n,normalize(light)),0.);
	return mix(fallback*sh,photo.rgb,coverage);
}
vec4 draw_field(vec2 uv,int mode){
	if(mode==0){
		vec4 img=textureLod(reference_photo,uv,0.);
		return vec4(mix(BACKGROUND,img.rgb,img.a),img.a);
	}
	vec3 cam,right,up,f;make_camera(azimuth,elevation,cam,right,up,f);
	vec3 o=cam+(uv.x-.5)*SPAN*right+(.5-uv.y)*SPAN*up;
	float depth;vec3 n;
	if(!field_trace(o,f,depth,n))return vec4(BACKGROUND,0.);
	vec3 rgb;
	if(mode==2){float d=clamp((4.5-depth)/2.,0.,1.);rgb=vec3(d);}
	else if(mode==3){rgb=field_photo(o+f*depth,n,field_light);}
	else {float sh=.21+.79*max(dot(n,normalize(field_light)),0.);rgb=sh*vec3(.9,.77,.57);}
	return vec4(rgb,1.);
}
void fragment(){
	vec2 sample_uv=(UV-.5)*vec2(max(panel_aspect,1.),max(1./panel_aspect,1.))+.5;
	if(any(lessThan(sample_uv,vec2(0.)))||any(greaterThan(sample_uv,vec2(1.)))){COLOR=vec4(BACKGROUND,1.);}
	else{vec4 result=draw_field(sample_uv,display_mode);COLOR=vec4(result.rgb,1.);}
}
