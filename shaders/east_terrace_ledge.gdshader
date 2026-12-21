shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_normal : hint_normal, filter_linear_mipmap, repeat_enable;
varying highp vec3 world_at;
varying vec3 world_normal;
varying float rim_y;

// Reuse the original standing slab. Only the visible face changes.
void vertex() {
	world_at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	rim_y=VERTEX.y;
}

float rock_hash(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float grit(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(rock_hash(i),rock_hash(i+vec2(1,0)),f.x),
		mix(rock_hash(i+vec2(0,1)),rock_hash(i+1.0),f.x),f.y);
}

void fragment() {
	vec3 n=normalize(world_normal);
	bool top=abs(n.y)>.75;
	bool x_face=abs(n.x)>abs(n.z);
	vec3 across=(!top && x_face) ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
	vec3 up=top ? vec3(0.,0.,1.) : vec3(0.,1.,0.);
	vec2 p=vec2(dot(world_at,across),dot(world_at,up));
	float broad=grit(p*vec2(1.2,.75));
	float grains=grit(p*vec2(6.1,7.6));
	float rough_edge=grit(p*vec2(3.2,3.0)+vec2(2.1,7.6));
	float top_snow=smoothstep(.024,.132,rim_y+(broad-.5)*.078+(rough_edge-.5)*.050);
	if (top) {
		top_snow=n.y>0. ? 1.0 : 0.0;
	}
	// Splash trails line up with the face of the existing waterfall.
	// They darken the stone rather than bleaching the whole band the same color.
	float wet=(1.-smoothstep(.80,1.96,abs(world_at.z-33.)+rough_edge*.22))*
		smoothstep(.25,.91,-n.x);
	top_snow*=1.0-wet*.90;
	vec2 rock_uv=vec2(p.x*.85+p.y*.19,p.y*1.33-p.x*.12)
		+vec2(broad,rough_edge)*.11;
	vec2 snow_uv=p*vec2(.96,1.38)+vec2(rough_edge,grains)*.12;
	vec3 mineral=texture(stone_color,rock_uv).rgb;
	vec3 rock=mineral*mix(vec3(.89,.92,.92),vec3(.54,.65,.67),wet);
	float powder=dot(texture(snow_color,snow_uv).rgb,vec3(.2126,.7152,.0722));
	vec3 snow=mix(vec3(.64,.696,.76),vec3(.88,.916,.96),broad)*clamp(.51+powder*.94,.64,1.08);
	ALBEDO=mix(rock,snow,top_snow);
	vec3 relief=texture(stone_relief,rock_uv).rgb;
	float near_=1.0-smoothstep(.07,.32,max(length(dFdx(p)),length(dFdy(p))));
	vec2 tilt=mix(relief.rg*2.0-1.0,texture(snow_normal,snow_uv).rg*2.0-1.0,top_snow);
	vec3 lean=across*tilt.x-up*tilt.y;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(lean,0.)).xyz*near_*.61);
	ROUGHNESS=mix(mix(clamp(relief.b,.75,.97),.57,wet*.75),.96,top_snow);
	SPECULAR=mix(.24,.17,top_snow);
}
