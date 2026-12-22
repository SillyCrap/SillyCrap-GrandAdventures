shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always;
uniform vec2 upwell;
varying vec3 at;
#include "res://shaders/liquid_rings.gdshaderinc"
float h(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
void vertex(){ at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 w=at.xz;
	float radius=length(w-upwell);
	float ring=sin(radius*16.7-TIME*5.4+field(w*3.8)*1.2);
	float agitation=(1.0-smoothstep(.23,2.18,radius))*.55;
	float mid=field(w*1.90+vec2(TIME*.22,TIME*.32));
	float lane=UV.x*19.0+field(UV*vec2(3.1,.72))*.61;
	float flow=UV.y-TIME*(1.4+COLOR.b*3.4);
	float weave=field(vec2(lane,flow*1.08))*.63+
		field(vec2(lane*.76+4.0,flow*.39))*.37;
	float spreading=1.0-smoothstep(.14,.96,abs(UV.x*2.0-1.0));
	float ribbon=field(vec2(lane*.51+sin(UV.y*.37)*.31,flow*.26));
	float fine=field(vec2(lane*2.6+.48,ribbon+flow*.93));
	float nappe=smoothstep(.47,.85,weave*.69+ribbon*.31)*(.26+COLOR.b*.72)*spreading;
	nappe+=smoothstep(.65,.92,fine)*COLOR.b*spreading*.12;
	float surface_bubbles=agitation*smoothstep(.57,.82,mid*.75+ring*.16+.12);
	float foam=mix(surface_bubbles,nappe,COLOR.g);
	float grazing=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),4.0);
	float depth=COLOR.r;
	vec3 pool=mix(vec3(.125,.338,.362),vec3(.031,.195,.237),depth*.88);
	vec3 sheet=mix(vec3(.034,.235,.276),vec3(.33,.55,.60),COLOR.b*.57+weave*.25);
	vec3 water=mix(pool,sheet,COLOR.g);
	water=mix(water,vec3(.39,.57,.65),grazing*.70);
	ALBEDO=mix(water,vec3(.80,.91,.94),foam*.84);
	float beams=sin(w.x*6.42+sin(w.y*5.5)+TIME*.66)+sin(w.y*6.7-TIME*.41)*.79;
	float caustic=pow(max(1.0-abs(beams)*3.8,0.0),2.2)*(1.0-depth)*COLOR.a*(1.0-COLOR.g);
	EMISSION=vec3(.077,.16,.17)*caustic*.15+vec3(.51,.63,.69)*foam*.073;
	vec2 tilts=vec2(cos(w.x*4.5+w.y*2.05+TIME*1.6),cos(w.y*5.2-w.x*.95-TIME*.82))*.045;
	tilts+=(w-upwell)/max(radius,.12)*ring*agitation*.075;
	vec3 stirred=ripples(w)*(1.0-COLOR.g*.7);
	tilts-=clamp(stirred.yz,-.5,.5)*1.15;
	foam=max(foam,smoothstep(.025,.085,stirred.x)*.62);
	ALBEDO=mix(ALBEDO*(1.0+clamp(stirred.x*4.0,-.25,.25)),vec3(.84,.93,.96),smoothstep(.025,.085,stirred.x)*.5);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(tilts.x,0.,tilts.y,0.)).xyz);
	ROUGHNESS=mix(.19,.66,foam);
	SPECULAR=mix(.49,.24,foam);
	float body=mix(.42+depth*.24+grazing*.18,mix(.51,.74,ribbon),COLOR.g);
	ALPHA=COLOR.a*mix(body,.94,foam);
}
