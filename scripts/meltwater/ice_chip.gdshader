shader_type spatial;
uniform sampler2D frost_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frost_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 on_chip;
void vertex() { on_chip=VERTEX; }
float h(vec2 p) { return fract(sin(dot(p,vec2(217.67,47.36)))*21857.97); }
float n(vec2 p) {
	vec2 q=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(h(q),h(q+vec2(1,0)),f.x),mix(h(q+vec2(0,1)),h(q+1.0),f.x),f.y);
}
void fragment() {
	vec2 p=UV*2.6+on_chip.xz*1.5;
	float frost=smoothstep(.32,.83,n(p*2.67)+.18*COLOR.r);
	float vein=pow(1.0-abs(sin(p.x*9.0+p.y*7.2+n(p*2.2)*5.1)),13.0);
	float bubbles=pow(n(p*19.0),9.0)*.37;
	vec3 snow=texture(frost_detail,p*.86).rgb*vec3(.87,.98,1.0);
	vec3 blue=mix(vec3(.11,.32,.44),vec3(.43,.68,.73),COLOR.r*.64);
	ALBEDO=mix(blue,snow,frost*.65)+vec3(.45,.68,.75)*(vein*.24+bubbles);
	ROUGHNESS=mix(.19,.74,frost);
	SPECULAR=.52;
	NORMAL_MAP=texture(frost_normal,p*.86).rgb;
	NORMAL_MAP_DEPTH=mix(.20,.54,frost);
}
