shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;
uniform sampler2D weights : filter_nearest, repeat_disable;
uniform sampler2D latent_a : filter_nearest, repeat_disable;
uniform sampler2D latent_b : filter_nearest, repeat_disable;
uniform sampler2D proxy_depth : filter_nearest, repeat_disable;
uniform vec3 light_blender = vec3(0.0, 0.7, 0.7);
uniform int material_id = 1;
varying vec3 p_world;
varying vec3 n_world;
const float PI_F = 3.141592653589793;

vec3 blender_axis(vec3 v) { return vec3(v.x, -v.z, v.y); }
void vertex() {
	p_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
float soft_visibility(vec3 p, vec3 n, vec3 light_dir) {
	vec3 h = normalize(cross(vec3(0.0,0.0,1.0), light_dir));
	vec3 v = cross(light_dir,h);
	vec3 q = p + n*0.025;
	vec2 uv = vec2(dot(q,h),dot(q,v))/10.8 + 0.5;
	if (any(lessThan(uv,vec2(0.0))) || any(greaterThan(uv,vec2(1.0)))) { return 1.0; }
	vec2 pt = uv*96.0 - 0.5;
	ivec2 i = ivec2(floor(pt));
	vec2 a = fract(pt);
	float z = dot(q,light_dir)+0.04;
	float vis = 0.0;
	for (int y=0;y<2;y++) {
		for (int x=0;x<2;x++) {
			ivec2 at = clamp(i+ivec2(x,y),ivec2(0),ivec2(95));
			float wd = (x==0?1.0-a.x:a.x)*(y==0?1.0-a.y:a.y);
			vis += wd*step(texelFetch(proxy_depth,at,0).r,z);
		}
	}
	return vis;
}
vec4 latent_lookup(sampler2D atlas, vec2 uv, int id) {
	vec2 p = clamp(uv,vec2(0.0),vec2(1.0))*63.0;
	ivec2 lo = ivec2(floor(p));
	ivec2 hi = min(lo+ivec2(1),ivec2(63));
	vec2 w = fract(p);
	int offset = id*64;
	vec4 a = texelFetch(atlas,ivec2(lo.x,lo.y+offset),0);
	vec4 b = texelFetch(atlas,ivec2(hi.x,lo.y+offset),0);
	vec4 c = texelFetch(atlas,ivec2(lo.x,hi.y+offset),0);
	vec4 d = texelFetch(atlas,ivec2(hi.x,hi.y+offset),0);
	return mix(mix(a,b,w.x),mix(c,d,w.x),w.y);
}
void fragment() {
	// ONLY rasterized geometry and the learned dataset. No albedo, normal,
	// roughness, lighting, high-quality shadows or screen color are sampled.
	vec3 p = blender_axis(p_world);
	vec3 n = normalize(blender_axis(n_world));
	vec2 uv = vec2(UV.x, 1.0-UV.y);
	vec3 l = normalize(light_blender);
	vec3 view = normalize(blender_axis(CAMERA_POSITION_WORLD)-p);
	float f[66];
	for (int i=0;i<3;i++) { f[i]=p[i]/4.0; f[i+3]=n[i]; f[i+8]=l[i]; f[i+11]=view[i]; }
	f[6]=uv.x; f[7]=uv.y;
	for (int i=0;i<4;i++) { f[14+i]=float(material_id==i+1); }
	f[18]=dot(n,l); f[19]=soft_visibility(p,n,l);
	int idx=20;
	for (int j=0;j<3;j++) {
		float freq=exp2(float(j))*PI_F;
		vec3 a=sin(p*freq);vec3 b=cos(p*freq);
		for (int k=0;k<3;k++) { f[idx+k]=a[k];f[idx+3+k]=b[k]; }
		idx+=6;
	}
	for (int j=0;j<5;j++) {
		float freq=exp2(float(j))*2.0*PI_F;
		vec2 a=sin(uv*freq);vec2 b=cos(uv*freq);
		f[idx]=a.x;f[idx+1]=a.y;f[idx+2]=b.x;f[idx+3]=b.y;
		idx+=4;
	}
	vec4 ea=latent_lookup(latent_a,uv,material_id);
	vec4 eb=latent_lookup(latent_b,uv,material_id);
	for(int i=0;i<4;i++){f[58+i]=ea[i];f[62+i]=eb[i];}
	float h0[64]; float h1[64];
	for(int j=0;j<64;j++){
		float sum=texelFetch(weights,ivec2(66,j),0).r;
		for(int i=0;i<66;i++){sum+=f[i]*texelFetch(weights,ivec2(i,j),0).r;}
		h0[j]=max(sum,0.0);
	}
	for(int j=0;j<64;j++){
		float sum=texelFetch(weights,ivec2(64,j+64),0).r;
		for(int i=0;i<64;i++){sum+=h0[i]*texelFetch(weights,ivec2(i,j+64),0).r;}
		h1[j]=max(sum,0.0);
	}
	vec3 rgb=vec3(0.0);
	for(int j=0;j<3;j++){
		float sum=texelFetch(weights,ivec2(64,j+128),0).r;
		for(int i=0;i<64;i++){sum+=h1[i]*texelFetch(weights,ivec2(i,j+128),0).r;}
		rgb[j]=clamp(sum,0.0,1.0);
	}
	vec3 linear_rgb=mix(rgb/12.92,pow((rgb+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),rgb));
	ALBEDO = OUTPUT_IS_SRGB ? rgb : linear_rgb;
}
