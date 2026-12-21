shader_type spatial;
uniform sampler2D stone_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_detail : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float grain(vec2 p) {
	return sin(p.x*2.77+p.y*1.53)*.51+sin(p.y*2.95-p.x*1.64)*.32;
}
void fragment() {
	vec3 n=normalize(wn);
	vec3 blend=pow(abs(n),vec3(4.0));
	blend/=max(dot(blend,vec3(1.0)),.0001);
	vec3 bed=vec3(wp.x,wp.y+.16*wp.x-.12*wp.z,wp.z);
	vec3 rock=(texture(stone_color,bed.zy*.63).rgb*blend.x
		+texture(stone_color,bed.xz*.63).rgb*blend.y+texture(stone_color,bed.xy*.63).rgb*blend.z);
	float cap=smoothstep(.46,.85,n.y+grain(wp.xz)*.23);
	vec3 snow=texture(snow_color,wp.xz*.70).rgb;
	ALBEDO=mix(rock*vec3(.83,.91,1.0),snow*vec3(.91,.95,1.0),cap*.97);
	ROUGHNESS=mix(.82,.96,cap);
	vec2 bumps=texture(snow_detail,wp.xz*.70).rg*2.0-1.0;
	vec3 detail=vec3(bumps.x,0.,-bumps.y);
	detail-=n*dot(n,detail);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(detail,0.)).xyz*cap*.40);
}
