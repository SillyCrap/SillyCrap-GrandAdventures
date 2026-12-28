shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
uniform bool puddle = false;
#include "res://shaders/liquid_rings.gdshaderinc"
varying highp vec2 where;
void vertex() { where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
uniform sampler2D mud_scan : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_roughness : hint_roughness_r, filter_linear_mipmap, repeat_enable;
float h(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float n(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
void fragment() {
	vec2 p=UV;
	float clay=n(p*vec2(2.90,1.73));
	float stirred=n(p*5.7+vec2(TIME*.075,0.0));
	float shine=pow(1.0-max(0.0,abs(dot(NORMAL,VIEW))),3.4);
	vec3 earth=texture(mud_scan,p*.87).rgb*vec3(.47,.39,.30);
	vec3 bog=mix(vec3(.105,.099,.070),vec3(.133,.166,.135),clay);
	bog=mix(bog,vec3(.28,.35,.37),shine*.56);
	ALBEDO=mix(earth*mix(.65,1.16,clay),bog,puddle?1.0:0.0);
	if(puddle) {
		vec2 ripple=vec2(cos(p.x*3.9+p.y*1.94+TIME*.79+stirred),sin(p.y*2.6-TIME*.64+clay))*.018;
		vec3 rung=ripples(where);
		ripple-=clamp(rung.yz,-.5,.5);
		ALBEDO=mix(ALBEDO,vec3(.46,.50,.44),smoothstep(.02,.09,rung.x)*.6);
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(ripple.x,0.,ripple.y,0.)).xyz);
		ALPHA=COLOR.a*(.64+COLOR.r*.22+shine*.12);
		ROUGHNESS=.38+.19*clay;
		SPECULAR=.27;
	} else {
		ALPHA=COLOR.a*mix(.72,.98,clay);
		ROUGHNESS=mix(.60,.87,clay);
		// Both land builders already unwrap their skirts in world XZ.
		// Match the color sample exactly; no mesh tangent/UV rewrite.
		highp vec2 scan_uv=p*.87;
		vec2 dx=dFdx(scan_uv),dy=dFdy(scan_uv);
		float detail=(1.0-smoothstep(.028,.105,max(length(dx),length(dy))))*smoothstep(.16,.72,COLOR.a);
		// On distant/feathered pixels retain the original cheap clay finish.
		if(detail>.01) {
			vec2 rg=textureGrad(mud_normal,scan_uv,dx,dy).rg*2.0-1.0;
			vec2 slope=rg/sqrt(max(1.0-dot(rg,rg),.18));
			vec3 perturb=(VIEW_MATRIX*vec4(slope.x,0.0,-slope.y,0.0)).xyz;
			perturb-=NORMAL*dot(perturb,NORMAL);
			NORMAL=normalize(NORMAL+perturb*(.66*detail));
			float scan_rough=textureGrad(mud_roughness,scan_uv,dx,dy).r;
			ROUGHNESS=clamp(mix(ROUGHNESS,scan_rough*.86+.07,.55*detail),.54,.94);
		}
		SPECULAR=.17;
	}
}
