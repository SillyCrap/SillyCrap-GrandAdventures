shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A depth-tested local shadow tear. Not a billboard, screen filter, light,
// map marker or copy of the rift practice doorway. No sampled scene textures.
uniform float pattern_seed = 0.0;

float hash2(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453123);
}
float grain(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),u.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),u.x),u.y);
}
vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),c));
}
// Entire local membrane/sparks function, also independently renderable for
// validation on a real GLES3 raster pipeline without a Godot display.
vec4 portal_sample(vec2 uv,float t,float seed) {
	vec2 p=(uv-vec2(0.5))*2.0;
	p.y=-p.y; // Godot QuadMesh UV top-left, portal feet are local -Y.
	// Uneven elliptical silhouette, narrow near base, wider at shoulder.
	vec2 q=p/vec2(0.69,0.78);
	q.x*=1.0+0.095*max(-q.y,0.0);
	q.x+=0.038*sin(q.y*6.7+seed);
	float a=atan(q.y,q.x+0.000001);
	float r=length(q);
	float rip=0.023*sin(a*7.0+seed+0.64*t)+0.018*sin(a*11.0-seed*1.3-0.39*t)+0.010*sin(a*19.0+seed+0.86*t);
	float bend=r+0.035*sin(a*3.0+seed)+rip;
	float aperture=1.0-smoothstep(0.95,1.015,bend);
	// Swirling ink smoke is strongest at the ragged perimeter. The void
	// stays dark and the opposing color fringes never fill the membrane.
	float warp=grain(q*3.4+vec2(0.16*t,-0.08*t)+seed);
	float wisps=grain(vec2(a*2.8+0.7*warp+seed,bend*6.2-0.32*t));
	float smoke=grain(q*6.1+vec2(warp*1.9-0.13*t,0.18*t));
	float w=smoothstep(0.35,0.93,bend);
	vec3 ink=mix(vec3(0.010,0.007,0.018),vec3(0.093,0.038,0.125),w*(0.18+0.48*wisps));
	ink+=vec3(0.015,0.022,0.026)*smoke*0.34;
	float jade_bias=smoothstep(-0.55,0.55,sin(a*3.0+seed+0.39*t)+0.45*sin(a*8.0-0.21*t));
	vec3 jade=vec3(0.33,0.98,0.74);
	vec3 pink=vec3(1.0,0.49,0.83);
	vec3 neon=mix(pink,jade,jade_bias);
	// Broken inner thread and tightly layered chromatic rim, not a thick
	// perfect ring. Different cuts of the slit pulse at different speeds.
	float split=smoothstep(0.18,0.71,grain(vec2(a*13.0+seed,-0.42*t)));
	float rim=(1.0-smoothstep(0.012,0.057,abs(bend-0.974)))*(0.36+0.60*split);
	float inner_line=(1.0-smoothstep(0.008,0.028,abs(bend-0.89-0.014*sin(a*13.0+0.86*t))))*smoothstep(0.50,0.79,wisps)*0.51;
	float closer_thread=(1.0-smoothstep(0.005,0.020,abs(bend-0.992-0.01*sin(a*16.0-1.2*t))))*split;
	float membrane_alpha=aperture*(0.90+0.05*smoke);
	vec3 membrane=mix(ink,neon,clamp(rim*0.64+inner_line*0.48,0.0,0.86));
	membrane=mix(membrane,vec3(0.83,1.0,0.96),closer_thread*0.41*jade_bias);
	float edge_alpha=max(membrane_alpha,rim*0.85);
	// 22 stable angular cells, each with one tiny outward-moving shard.
	// No particle system, CPU per-frame work, or large emissive bursts.
	float sector_full=(a+3.14159265359)/6.28318530718*22.0;
	float sector=floor(sector_full);
	float lane=fract(sector_full);
	float h=hash2(vec2(sector+seed,seed*1.37));
	float cycle=fract(t*(0.35+0.13*h)+hash2(vec2(sector,seed+3.0)));
	float spark_r=0.995+0.29*cycle;
	float lane_center=0.24+0.50*h+0.11*sin(t*1.1+sector*2.7);
	float dr=bend-spark_r;
	float da=(lane-lane_center)*6.28318530718/22.0*max(r,0.1);
	float side=(da+dr*0.32)/(0.008+0.007*h);
	float along=dr/(0.030+0.046*h);
	float spark_shape=max(abs(side),abs(along));
	float alive=smoothstep(0.03,0.13,cycle)*(1.0-smoothstep(0.45,1.0,cycle));
	float spark=(1.0-smoothstep(0.48,1.0,spark_shape))*alive*step(0.20,h);
	float core=(1.0-smoothstep(0.18,0.48,spark_shape))*alive*step(0.20,h);
	vec3 sparks=mix(pink,jade,step(0.47,h));
	sparks=mix(sparks,vec3(0.92,0.98,0.96),core*0.65);
	float out_alpha=max(edge_alpha,spark);
	float spark_weight=spark/max(out_alpha,0.001);
	vec3 out_color=mix(membrane,sparks,clamp(spark_weight,0.0,1.0));
	// Source quad boundaries have no alpha, avoiding a rectangular decal.
	float clear_edge=1.0-smoothstep(0.975,0.999,max(abs(p.x),abs(p.y)));
	return vec4(out_color,out_alpha*clear_edge);
}
void fragment() {
	vec4 pixel=portal_sample(UV,TIME,pattern_seed);
	if (pixel.a<0.002) discard;
	// The user PC Forward+ output is linear, Android's Compatibility
	// output is sRGB. Colors use the established dimension-anime palette.
	ALBEDO=OUTPUT_IS_SRGB ? pixel.rgb : srgb_to_linear(pixel.rgb);
	ALPHA=pixel.a;
}
