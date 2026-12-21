shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying highp vec3 world_at;
varying vec3 world_norm;

float hash21(vec2 p) { vec3 h=fract(vec3(p.xyx)*.1031); h+=dot(h,h.yzx+19.19); return fract((h.x+h.y)*h.z); }
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.,1.)),f.x),f.y);
}
void vertex() {
	world_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	// Retain the existing mesh coverage and dither, including the exact
	// powder margin used by FrostbitePackedEdges.
	float cover=COLOR.r;
	float noise_w=noise2(UV*5.8);
	if (cover<.98 && cover<.16+noise_w*.64) discard;
	highp vec2 site=world_at.xz + vec2(79.7,767.4);
	vec3 src=texture(stone_tex,UV).rgb;
	float stone=src.r;
	vec3 face=texture(mineral,mat2(vec2(.81,.59),vec2(-.59,.81))*site*.68).rgb;
	vec3 joints=texture(grit,site*1.31).rgb*vec3(.83,.86,.90);
	float crest=smoothstep(.13,.63,stone);
	vec3 gray=face*vec3(.95,1.02,1.09)*mix(.78,1.37,crest);
	vec3 base=mix(joints,gray,.18+.82*crest);
	vec2 slope=texture(relief_map,UV).rg*2.-1.;
	vec3 n=normalize(world_norm);
	vec3 tilt=vec3(slope.x,0.,-slope.y);
	tilt-=n*dot(tilt,n);
	float nearby=1.-smoothstep(.055,.25,max(length(dFdx(site)),length(dFdy(site))));
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(tilt,0.)).xyz*nearby*smoothstep(.4,.9,cover)*.83);
	float powder = (1.-smoothstep(.34,.90,cover))*(.69+noise_w*.22);
	ALBEDO = mix(base,vec3(.74,.80,.92),powder);
	ROUGHNESS = .96;
}
