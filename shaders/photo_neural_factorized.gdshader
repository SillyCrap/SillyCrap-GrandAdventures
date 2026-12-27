shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled;
// Factorized genuine learned neural material + learned lighting. Runtime
// inputs are geometry, UV, class, light, view and optional learned atlases
// and coarse geometric proxy. No teacher/photo/normal-map or RGB samples.
uniform sampler2D weights : filter_nearest, repeat_disable;
uniform sampler2D e_a : filter_nearest, repeat_disable;
uniform sampler2D e_b : filter_nearest, repeat_disable;
uniform sampler2D f_a : filter_nearest, repeat_disable;
uniform sampler2D f_b : filter_nearest, repeat_disable;
uniform sampler2D proxy_depth : filter_nearest, repeat_disable;
uniform vec3 light_blender=vec3(0.0,0.7,0.7);
uniform int material_id=1;
uniform int model_mode=1; // 1 full, 2 no atlas/visibility, 3 geometry
uniform bool show_albedo=false;
varying vec3 p_world;
varying vec3 n_world;
const float PI_F=3.141592653589793;
vec3 blender_axis(vec3 v){return vec3(v.x,-v.z,v.y);}
void vertex(){
	p_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	n_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float soft_visibility(vec3 p,vec3 raw_n,vec3 light_dir){
	vec3 h=normalize(cross(vec3(0.0,0.0,1.0),light_dir));
	vec3 v=cross(light_dir,h);
	vec3 q=p+raw_n*0.025;
	vec2 uv=vec2(dot(q,h),dot(q,v))/10.8+0.5;
	if(any(lessThan(uv,vec2(0.0)))||any(greaterThan(uv,vec2(1.0)))){return 1.0;}
	vec2 pt=uv*96.0-0.5;
	ivec2 i=ivec2(floor(pt));vec2 a=fract(pt);
	float z=dot(q,light_dir)+0.04;float vis=0.0;
	for(int y=0;y<2;y++){
		for(int x=0;x<2;x++){
			ivec2 at=clamp(i+ivec2(x,y),ivec2(0),ivec2(95));
			float wd=(x==0?1.0-a.x:a.x)*(y==0?1.0-a.y:a.y);
			vis+=wd*step(texelFetch(proxy_depth,at,0).r,z);
		}
	}
	return vis;
}
vec4 latent_lookup(sampler2D atlas,vec2 uv,int id){
	vec2 p=clamp(uv,vec2(0.0),vec2(1.0))*127.0;
	ivec2 lo=ivec2(floor(p));ivec2 hi=min(lo+ivec2(1),ivec2(127));
	vec2 f=fract(p);int off=id*128;
	vec4 a=texelFetch(atlas,ivec2(lo.x,lo.y+off),0);
	vec4 b=texelFetch(atlas,ivec2(hi.x,lo.y+off),0);
	vec4 c=texelFetch(atlas,ivec2(lo.x,hi.y+off),0);
	vec4 d=texelFetch(atlas,ivec2(hi.x,hi.y+off),0);
	return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
// Shared exact factorized inference core; GLES verifier extracts verbatim.
vec3 predict_photo(vec3 p,vec3 n,vec2 raw_uv,vec3 light_dir,vec3 view,int id,float visibility,int mode,out vec3 albedo){
	bool atlas=(mode==1);
	vec2 uv=mode==3?vec2(0.0):raw_uv;
	float scale=id==2?2.0:(id==3?3.0:(id==4?12.0:1.0));
	vec2 tile=mode==3?vec2(0.0):fract(uv*scale);
	float mx[88];float lx[44];
	for(int k=0;k<3;k++){mx[k]=p[k]/4.0;mx[3+k]=n[k];lx[k]=p[k]/4.0;lx[3+k]=n[k];lx[6+k]=light_dir[k];lx[9+k]=view[k];}
	mx[6]=uv.x;mx[7]=uv.y;mx[8]=tile.x;mx[9]=tile.y;
	for(int k=0;k<4;k++){mx[10+k]=float(id==k+1);lx[12+k]=float(id==k+1);}
	lx[16]=dot(n,light_dir);lx[17]=mode==1?visibility:1.0;
	int m_idx=14;int l_idx=18;
	for(int j=0;j<3;j++){
		float freq=exp2(float(j))*PI_F;
		vec3 a=sin(p*freq);vec3 b=cos(p*freq);
		for(int k=0;k<3;k++){mx[m_idx+k]=a[k];mx[m_idx+3+k]=b[k];lx[l_idx+k]=a[k];lx[l_idx+3+k]=b[k];}
		m_idx+=6;l_idx+=6;
	}
	for(int j=0;j<5;j++){
		float freq=exp2(float(j))*2.0*PI_F;
		vec2 a=sin(uv*freq);vec2 b=cos(uv*freq);vec2 c=sin(tile*freq);vec2 d=cos(tile*freq);
		mx[m_idx]=a.x;mx[m_idx+1]=a.y;mx[m_idx+2]=b.x;mx[m_idx+3]=b.y;
		mx[m_idx+4]=c.x;mx[m_idx+5]=c.y;mx[m_idx+6]=d.x;mx[m_idx+7]=d.y;m_idx+=8;
	}
	if(atlas){
		vec4 u_a=latent_lookup(e_a,uv,id);vec4 u_b=latent_lookup(e_b,uv,id);
		vec4 t_a=latent_lookup(f_a,tile,id);vec4 t_b=latent_lookup(f_b,tile,id);
		for(int k=0;k<4;k++){mx[72+k]=u_a[k];mx[76+k]=u_b[k];mx[80+k]=t_a[k];mx[84+k]=t_b[k];}
	}
	float h0[96];float h1[96];int count=atlas?88:72;
	for(int j=0;j<96;j++){
		float sum=texelFetch(weights,ivec2(96,j),0).r;
		for(int k=0;k<count;k++){sum+=mx[k]*texelFetch(weights,ivec2(k,j),0).r;}
		h0[j]=max(0.0,sum);
	}
	for(int j=0;j<96;j++){
		float sum=texelFetch(weights,ivec2(96,j+96),0).r;
		for(int k=0;k<96;k++){sum+=h0[k]*texelFetch(weights,ivec2(k,j+96),0).r;}
		h1[j]=max(0.0,sum);
	}
	// Eight actual learned material features; raw outputs (not clipped)
	// feed lighting net exactly as trained. First three are explicitly
	// albedo supervised during training, target only.
	for(int j=0;j<8;j++){
		float sum=texelFetch(weights,ivec2(96,j+192),0).r;
		for(int k=0;k<96;k++){sum+=h1[k]*texelFetch(weights,ivec2(k,j+192),0).r;}
		lx[36+j]=sum;
	}
	albedo=clamp(vec3(lx[36],lx[37],lx[38]),vec3(0.0),vec3(1.0));
	for(int j=0;j<96;j++){
		float sum=texelFetch(weights,ivec2(96,j+200),0).r;
		for(int k=0;k<44;k++){sum+=lx[k]*texelFetch(weights,ivec2(k,j+200),0).r;}
		h0[j]=max(0.0,sum);
	}
	for(int j=0;j<96;j++){
		float sum=texelFetch(weights,ivec2(96,j+296),0).r;
		for(int k=0;k<96;k++){sum+=h0[k]*texelFetch(weights,ivec2(k,j+296),0).r;}
		h1[j]=max(0.0,sum);
	}
	vec3 rgb=vec3(0.0);
	for(int j=0;j<3;j++){
		float sum=texelFetch(weights,ivec2(96,j+392),0).r;
		for(int k=0;k<96;k++){sum+=h1[k]*texelFetch(weights,ivec2(k,j+392),0).r;}
		rgb[j]=clamp(sum,0.0,1.0);
	}
	return rgb;
}
void fragment(){
	vec3 p=blender_axis(p_world);
	vec3 raw_n=blender_axis(FRONT_FACING?n_world:-n_world);
	vec3 n=normalize(raw_n);
	vec2 uv=vec2(UV.x,1.0-UV.y);
	vec3 l=normalize(light_blender);
	vec3 view=normalize(blender_axis(CAMERA_POSITION_WORLD)-p);
	float vis=model_mode==1?soft_visibility(p,raw_n,l):1.0;
	vec3 mat_albedo;
	vec3 rgb=predict_photo(p,n,uv,l,view,material_id,vis,model_mode,mat_albedo);
	if(show_albedo){rgb=mat_albedo;}
	vec3 linear_rgb=mix(rgb/12.92,pow((rgb+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),rgb));
	ALBEDO=OUTPUT_IS_SRGB?rgb:linear_rgb;
}
