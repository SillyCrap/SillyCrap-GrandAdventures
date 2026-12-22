shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
uniform vec2 upwell;
uniform float whitewater_gain = 1.0;
uniform float meltwater_curtain : hint_range(0.0,1.0) = 0.0;
uniform vec4 lower_spill = vec4(-1e4, -1e4, 0.0, 0.0); // crest xz, crest and receiver Y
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
	float foam=mix(surface_bubbles,min(.83,nappe*whitewater_gain),COLOR.g);
	float curtain=meltwater_curtain*smoothstep(.17,.74,COLOR.b);
	foam=max(foam,curtain*(.34+.42*weave+.24*fine));
	// A bright, aerated vertical sheet under the trestle. It joins
	// gravity-fed water, not the shore vegetation or the broad lake.
	float lower_band=smoothstep(-.28,.34,w.x-lower_spill.x)*
		(1.0-smoothstep(3.6,5.1,w.x-lower_spill.x));
	lower_band*=smoothstep(lower_spill.w+.02,lower_spill.w+.82,at.y)*
		(1.0-smoothstep(lower_spill.z-.18,lower_spill.z+.09,at.y));
	lower_band*=smoothstep(.34,.96,COLOR.b)*COLOR.g;
	foam=max(foam,lower_band*(.53+.31*weave+.15*fine));
	// Steep curtains carry long, broken ribbons of entrained air from
	// the head to the toe. The fine channels drift at a different speed
	// from the broad lanes. Keep this strictly on the two lake cascades.
	float drop_mask=max(curtain,lower_band);
	float long_run=field(vec2(UV.x*35.0+field(vec2(UV.x*6.0,flow*.13))*2.1,flow*.19));
	float torn_foam=field(vec2(UV.x*71.0+long_run*.69,flow*.29+2.8));
	float froth_lane=smoothstep(.29,.72,long_run*.48+torn_foam*.32+weave*.20);
	float droplets=smoothstep(.65,.91,field(vec2(UV.x*116.0,flow*.78)));
	float aerated=clamp(.31+.54*froth_lane+.16*droplets,.0,.96);
	foam=max(foam,drop_mask*aerated);
	float grazing=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),4.0);
	float depth=COLOR.r;
	vec3 pool=mix(vec3(.125,.338,.362),vec3(.031,.195,.237),depth*.88);
	vec3 sheet=mix(vec3(.034,.235,.276),vec3(.33,.55,.60),COLOR.b*.57+weave*.25);
	vec3 water=mix(pool,sheet,COLOR.g);
	water=mix(water,vec3(.39,.57,.65),grazing*.70);
	ALBEDO=mix(water,vec3(.81,.91,.94),foam*.84);
	ALBEDO=mix(ALBEDO,mix(vec3(.19,.39,.44),vec3(.86,.94,.96),froth_lane),drop_mask*.48);
	float beams=sin(w.x*6.42+sin(w.y*5.5)+TIME*.66)+sin(w.y*6.7-TIME*.41)*.79;
	float caustic=pow(max(1.0-abs(beams)*3.8,0.0),2.2)*(1.0-depth)*COLOR.a*(1.0-COLOR.g);
	vec3 illuminated_rapids=mix(vec3(.055,.25,.28),vec3(.69,.84,.88),
		smoothstep(.28,.78,weave*.62+ribbon*.28+fine*.1));
	EMISSION=vec3(.077,.16,.17)*caustic*.15+vec3(.51,.63,.69)*foam*.073+
		mix(illuminated_rapids,vec3(.82,.91,.94),froth_lane*.82)*curtain*.65+
		lower_band*mix(vec3(.26,.39,.43),vec3(.80,.92,.95),smoothstep(.23,.78,weave*.68+ribbon*.32))*.60;
	// Wind areas and wavelengths break up the gridlike glare of two
	// constant waves on a large surface. Shore ice and whitewater stay lit.
	// Read the lake as a shallow shelf and a deeper basin, rather than
	// one cyan color. Stock streams keep their existing whitewater.
	float sheltered=(1.0-COLOR.g)*(1.0-smoothstep(.09,.48,depth));
	float beds=field(w*.26)+field(w*.63+vec2(6.9,1.5))*.57;
	ALBEDO=mix(ALBEDO,vec3(.20,.36,.39)+vec3(.082,.108,.093)*beds,sheltered*.52);
	EMISSION+=vec3(.098,.205,.218)*caustic*sheltered*.28;
	float drift=field(w*.086+vec2(TIME*.068,-TIME*.047));
	float gust=field(w*.235-vec2(TIME*.29,TIME*.10));
	float along=dot(w,vec2(1.58,.48))+TIME*.85+drift*5.2;
	float cross_wake=dot(w,vec2(-.76,2.1))-TIME*.65+gust*4.4;
	float quiet=mix(.012,.045,drift);
	vec2 tilts=vec2(cos(along)*.72+cos(cross_wake)*.23,sin(cross_wake)*.55+sin(along)*.33)*quiet;
	tilts+=(w-upwell)/max(radius,.12)*ring*agitation*.047;
	vec3 stirred=ripples(w)*(1.0-COLOR.g*.7);
	tilts-=clamp(stirred.yz,-.5,.5)*1.15;
	foam=max(foam,smoothstep(.025,.085,stirred.x)*.62);
	ALBEDO=mix(ALBEDO*(1.0+clamp(stirred.x*4.0,-.25,.25)),vec3(.84,.93,.96),smoothstep(.025,.085,stirred.x)*.5);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(tilts.x,0.,tilts.y,0.)).xyz);
	ROUGHNESS=mix(.25+drift*.09,.66,foam);
	SPECULAR=mix(.37,.24,foam);
	float body=mix(.42+depth*.24+grazing*.18,mix(.51,.74,ribbon),COLOR.g);
	body=mix(body,max(body,.68),clamp(whitewater_gain-1.0,0.0,1.0)*COLOR.g);
	ALPHA=COLOR.a*mix(mix(body,.94,foam),.98,max(curtain,lower_band));
}
