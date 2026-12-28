// Local, discontinuous dimensional interference on the authentic skin.
// No opacity ramp, silhouette sink, organic dissolve or screen effect.
uniform sampler2D source_albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 base_tint : source_color=vec4(1.0);
uniform float source_roughness=0.65;
uniform float source_metallic=0.0;
uniform float glitch_phase=0.0;
uniform vec3 actor_origin=vec3(0.0);
varying float band_id;
varying float band_mask;
varying float band_sgn;
varying float strength;
varying float detail_scan;
float pattern(float n){return fract(sin(n*91.732+19.193)*43758.5453);}
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vec3 local=world-actor_origin;
	float clock_tick=floor(glitch_phase*32.0);
	// Alternating thin and broad horizontal slices across the full body,
	// stepped in time rather than elastically warping a fading silhouette.
	float h=0.105+0.025*mod(clock_tick,3.0);
	band_id=floor((local.y+0.019*mod(clock_tick,4.0))/h);
	float seed=band_id*13.0+clock_tick*7.0;
	float jitter=pattern(seed);
	band_mask=step(0.43,jitter);
	band_sgn=step(0.5,pattern(seed+4.0))*2.0-1.0;
	float midpoint=1.0-abs(glitch_phase-0.24)/0.34;
	strength=mix(0.52,0.96,clamp(midpoint,0.0,1.0));
	float jump=(0.025+0.19*pattern(seed+8.0))*band_sgn*band_mask*strength;
	float uniform_jitter=(pattern(clock_tick+20.0)-0.5)*0.028;
	// Local world-space offset along the current scene camera's horizontal
	// axis. Original body transform, skeleton and animation stay untouched.
	vec3 right=normalize(MAIN_CAM_INV_VIEW_MATRIX[0].xyz);
	world+=right*(jump+uniform_jitter);
	detail_scan=local.y;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.0)).xyz;
}
void fragment(){
	vec4 base=texture(source_albedo,UV)*base_tint;
	float clock_tick=floor(glitch_phase*32.0);
	float stripe=step(0.77,fract(detail_scan*33.0+clock_tick*0.37));
	float color_split=0.008*band_sgn*strength;
	vec3 shifted=vec3(texture(source_albedo,UV+vec2(color_split,0.0)).r,base.g,texture(source_albedo,UV-vec2(color_split,0.0)).b)*base_tint.rgb;
	vec3 signal_color=band_sgn>0.0?vec3(0.91,0.09,0.43):vec3(0.10,0.84,0.36);
	float interference=band_mask*strength*(0.20+0.27*stripe);
	ALBEDO=mix(mix(base.rgb,shifted,band_mask*0.58),signal_color,interference);
	ROUGHNESS=source_roughness;METALLIC=source_metallic;
	EMISSION=signal_color*band_mask*strength*(0.035+0.105*stripe);
#ifdef GLITCH_SOURCE_ALPHA
	// Only the genuine source eyelid patch uses its original alpha mask.
	ALPHA=base.a;
#endif
}
