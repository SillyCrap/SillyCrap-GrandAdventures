shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled;
// Offline taught Larry appearance. No original RGB, albedo/normal/roughness,
// shadow or screen colour sampled. Geometry remains the real rigged model.
uniform sampler2D weights : filter_nearest, repeat_disable;
uniform sampler2D latent_a : filter_nearest, repeat_disable;
uniform sampler2D latent_b : filter_nearest, repeat_disable;
uniform bool full_model = true;
uniform int material_id = 1;
uniform float phase = 0.0;
uniform float motion_id = 0.0;
uniform vec3 light_world = vec3(0.5,0.6,0.5);
// Model root rigid reference, excluding the scale correction because
// world-space geometry has already been restored to teacher units.
uniform vec3 reference_origin = vec3(0.0);
uniform vec3 reference_right = vec3(1.0,0.0,0.0);
uniform vec3 reference_up = vec3(0.0,1.0,0.0);
uniform vec3 reference_back = vec3(0.0,0.0,1.0);
varying vec3 p_world;
varying vec3 n_world;
varying vec3 rest_local;
const float PI_F=3.141592653589793;
vec3 teacher_axis(vec3 world_dir) {
	return vec3(dot(world_dir,reference_right),-dot(world_dir,reference_back),dot(world_dir,reference_up));
}
void vertex(){
	p_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	n_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	// Derived lab-only rest-space CUSTOM0. Stable even with character skin
	// and scarf transport skin; not a sampled source paint texture.
	rest_local=CUSTOM0.xyz;
}
vec4 latent_lookup(sampler2D atlas, vec2 uv, int id){
	vec2 p=clamp(uv,vec2(0.0),vec2(1.0))*127.0;
	ivec2 lo=ivec2(floor(p));ivec2 hi=min(lo+ivec2(1),ivec2(127));
	vec2 f=fract(p);int off=id*128;
	vec4 a=texelFetch(atlas,ivec2(lo.x,lo.y+off),0);
	vec4 b=texelFetch(atlas,ivec2(hi.x,lo.y+off),0);
	vec4 c=texelFetch(atlas,ivec2(lo.x,hi.y+off),0);
	vec4 d=texelFetch(atlas,ivec2(hi.x,hi.y+off),0);
	return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
// Shared core extracted verbatim by the GLES numerical parity harness.
vec3 predict_appearance(vec3 p,vec3 n,vec3 l,vec3 view,vec3 rest,vec2 uv,int id,float motion_phase,float action,bool full){
	float f[93];
	for(int i=0;i<3;i++){f[i]=p[i];f[3+i]=n[i];f[6+i]=l[i];f[9+i]=view[i];}
	for(int i=0;i<6;i++){f[12+i]=float(id==i+1);}
	f[18]=dot(n,l);f[19]=sin(motion_phase*2.0*PI_F);f[20]=cos(motion_phase*2.0*PI_F);f[21]=action;
	int idx=22;
	for(int j=0;j<3;j++){
		float freq=exp2(float(j))*PI_F;
		vec3 a=sin(p*freq);vec3 b=cos(p*freq);
		for(int k=0;k<3;k++){f[idx+k]=a[k];f[idx+3+k]=b[k];}
		idx+=6;
	}
	if(full){
		for(int k=0;k<3;k++){f[40+k]=rest[k];}
		f[43]=uv.x;f[44]=uv.y;idx=45;
		for(int j=0;j<4;j++){
			float freq=exp2(float(j))*PI_F;
			vec3 rs=sin(rest*freq);vec3 rc=cos(rest*freq);
			vec2 us=sin(uv*freq*2.0);vec2 uc=cos(uv*freq*2.0);
			for(int k=0;k<3;k++){f[idx+k]=rs[k];f[idx+3+k]=rc[k];}
			f[idx+6]=us.x;f[idx+7]=us.y;f[idx+8]=uc.x;f[idx+9]=uc.y;idx+=10;
		}
		vec4 a=latent_lookup(latent_a,uv,id);vec4 b=latent_lookup(latent_b,uv,id);
		for(int k=0;k<4;k++){f[85+k]=a[k];f[89+k]=b[k];}
	}
	int count=full?93:40;
	float h0[96];float h1[96];
	for(int j=0;j<96;j++){
		float sum=texelFetch(weights,ivec2(96,j),0).r;
		for(int i=0;i<count;i++){sum+=f[i]*texelFetch(weights,ivec2(i,j),0).r;}
		h0[j]=max(sum,0.0);
	}
	for(int j=0;j<96;j++){
		float sum=texelFetch(weights,ivec2(96,j+96),0).r;
		for(int i=0;i<96;i++){sum+=h0[i]*texelFetch(weights,ivec2(i,j+96),0).r;}
		h1[j]=max(sum,0.0);
	}
	vec3 rgb=vec3(0.0);
	for(int j=0;j<3;j++){
		float sum=texelFetch(weights,ivec2(96,j+192),0).r;
		for(int i=0;i<96;i++){sum+=h1[i]*texelFetch(weights,ivec2(i,j+192),0).r;}
		rgb[j]=clamp(sum,0.0,1.0);
	}
	return rgb;
}
void fragment(){
	vec3 p=clamp(teacher_axis(p_world-reference_origin),vec3(-1.5),vec3(1.5));
	vec3 n=normalize(teacher_axis(FRONT_FACING?n_world:-n_world));
	vec3 l=normalize(teacher_axis(light_world));
	vec3 v=normalize(teacher_axis(CAMERA_POSITION_WORLD-reference_origin)-p);
	vec2 uv=fract(vec2(UV.x,1.0-UV.y));
	vec3 rgb=predict_appearance(p,n,l,v,rest_local,uv,material_id,phase,motion_id,full_model);
	vec3 linear_rgb=mix(rgb/12.92,pow((rgb+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),rgb));
	ALBEDO=OUTPUT_IS_SRGB?rgb:linear_rgb;
}
