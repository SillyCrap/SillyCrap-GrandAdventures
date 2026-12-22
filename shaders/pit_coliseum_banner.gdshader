shader_type spatial;
render_mode cull_disabled;
uniform vec4 cloth_tint : source_color = vec4(.6,.2,.1,1.);
uniform float phase=0.;
varying vec2 fabric_uv;
void vertex(){
	fabric_uv=UV;
	float tail=pow(UV.y,1.35);
	VERTEX.z+=tail*(.19*sin(TIME*2.7+UV.y*5.7+UV.x*3.1+phase)+.055*sin(TIME*4.3+UV.x*17.));
	VERTEX.x+=tail*.085*sin(TIME*2.3+UV.y*4.1+phase);
	VERTEX.y+=tail*.043*sin(TIME*2.7+UV.x*3.+phase);
}
void fragment(){
	float warp=.5+.5*sin(fabric_uv.x*240.);
	float weft=.5+.5*cos(fabric_uv.y*400.);
	float border=max(1.-smoothstep(.045,.074,fabric_uv.x),smoothstep(.926,.955,fabric_uv.x));
	border=max(border,1.-smoothstep(.025,.052,1.-fabric_uv.y));
	vec2 p=(fabric_uv-vec2(.5,.43))*vec2(1.,2.3);
	float circle=1.-smoothstep(.015,.036,abs(length(p)-.23));
	float diamond=1.-smoothstep(.006,.018,abs(abs(p.x)+abs(p.y)-.18));
	float ink=max(border,max(circle,diamond));
	ALBEDO=mix(cloth_tint.rgb*(.86+.07*warp+.07*weft),vec3(.79,.51,.15),ink*.82);
	ROUGHNESS=.94;
	SPECULAR=.12;
}
