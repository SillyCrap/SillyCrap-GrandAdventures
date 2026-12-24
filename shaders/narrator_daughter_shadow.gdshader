shader_type spatial;
render_mode cull_back,diffuse_burley;
uniform sampler2D source_albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 base_tint : source_color=vec4(1.0);
uniform float source_roughness : hint_range(0.0,1.0)=0.7;
uniform float shadow_amount : hint_range(0.0,1.0)=0.0;
uniform vec3 actor_origin=vec3(0.0);
varying vec3 body_pos;
float hash3(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453123);}
float noise3(vec3 p){
	vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1.,0.,0.)),f.x),mix(hash3(i+vec3(0.,1.,0.)),hash3(i+vec3(1.,1.,0.)),f.x),f.y),
		mix(mix(hash3(i+vec3(0.,0.,1.)),hash3(i+vec3(1.,0.,1.)),f.x),mix(hash3(i+vec3(0.,1.,1.)),hash3(i+vec3(1.,1.,1.)),f.x),f.y),f.z);
}
void vertex(){
	vec3 initial=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-actor_origin;
	float warp=sin(initial.y*15.0+initial.x*8.0-shadow_amount*15.0)*sin(initial.z*22.0+initial.y*6.0);
	// Only the already-dark silhouette warps, never the authentic visible face/pose.
	VERTEX+=NORMAL*warp*0.014*sin(shadow_amount*3.14159265)*smoothstep(.12,.35,shadow_amount);
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	body_pos=world-actor_origin;
	// Once fully ink-black, let the silhouette sink into its own grounded shadow.
	// The imported skeleton and actual mesh are untouched; the reverse expands in place.
	float sink=smoothstep(.28,.89,shadow_amount)*.91;
	world.y-=max(0.,body_pos.y)*sink;
	world.xz=actor_origin.xz+body_pos.xz*(1.+.12*sink);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.0)).xyz;
}
void fragment(){
	vec4 base=texture(source_albedo,UV)*base_tint;
	float shade=smoothstep(0.0,0.19,shadow_amount);
	float raw=clamp(body_pos.y/1.90,0.0,1.0);
	vec3 flow=body_pos*vec3(5.0,3.8,5.0)+vec3(sin(body_pos.y*7.0+shadow_amount*8.)*.74,shadow_amount*1.8,cos(body_pos.y*6.0-shadow_amount*7.)*.54);
	float organic=noise3(flow)*.64+noise3(body_pos*17.0+vec3(0.,shadow_amount*2.5,0.))*.17;
	// Billowing uneven fronts across the whole dark silhouette. No horizontal body slice.
	float field=clamp(raw*.19+organic,0.0,1.);
	float front=mix(1.10,-.08,smoothstep(.40,.96,shadow_amount));
	float edge_gap=front-field;
	float pores=noise3(body_pos*46.0+vec3(shadow_amount*3.,0.,0.));
	if (base.a<.40 || edge_gap<0.0 || shadow_amount>=.9999 || (edge_gap<.085 && pores<(1.0-smoothstep(0.0,.085,edge_gap))*.58)){discard;}
	float rim=1.0-smoothstep(.004,.047,front-field);
	rim*=smoothstep(.24,.40,shadow_amount);
	ALBEDO=mix(base.rgb,vec3(.009,.006,.018),shade);
	ROUGHNESS=mix(source_roughness,.88,shade);
	float fresnel=pow(clamp(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),0.,1.),2.4);
	EMISSION=vec3(.018,.009,.033)*shade+vec3(.14,.065,.205)*rim+vec3(.060,.033,.095)*fresnel*shade;
}
