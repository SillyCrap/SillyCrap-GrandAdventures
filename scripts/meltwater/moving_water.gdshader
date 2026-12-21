shader_type spatial;
render_mode cull_disabled, diffuse_burley, blend_mix, depth_draw_never;
varying vec3 wpos;
varying vec4 surface;
uniform vec2 impact_origin=vec2(0.0);
uniform float impact_age=10.0;
uniform float impact_gain=0.0;

float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+1.0),f.x),f.y);
}
void vertex() {
	wpos=VERTEX;
	surface=COLOR;
}
void fragment() {
	float depth=surface.r*1.65;
	float speed=(surface.g-.5)*5.2;
	float edge=surface.b;
	float gate_fizz=surface.a;
	vec2 p=vec2(wpos.x-TIME*.57,wpos.z);
	float broad=noise2(p*vec2(1.6,3.8));
	float fine=noise2(p*vec2(5.2,10.0)+broad*.8+vec2(-TIME*.27,0.0));
	float dither=clamp((fine-.5)*.013,-.006,.006);
	if (depth<.014+dither) {discard;}
	float rings=sin(11.2*p.x+2.6*sin(5.5*p.y+1.4*TIME)+1.3*broad);
	float rock_bank=pow(edge,6.0)*smoothstep(.06,.63,abs(speed));
	float threads=smoothstep(.52,.80,.52*broad+.48*fine);
	float churn=smoothstep(.40,.79,.48*fine+.44*broad+.08*rings);
	float gate_crest=smoothstep(.31,.76,gate_fizz)*churn;
	float distance_from_hit=distance(wpos.xz,impact_origin);
	float ring=1.0-smoothstep(.018,.082,abs(distance_from_hit-impact_age*1.55));
	float hit_fade=(1.0-smoothstep(.08,1.05,impact_age))*impact_gain;
	float foam=clamp(rock_bank*(.26+threads*.68)+gate_crest*.72+ring*hit_fade*.49,0.0,.91);
	vec3 upper_color=vec3(.051,.33,.35);
	vec3 deep_color=vec3(.021,.15,.20);
	vec3 water=mix(upper_color,deep_color,smoothstep(.11,.69,depth));
	water*=.89+.20*broad+.055*rings;
	ALBEDO=mix(water,vec3(.72,.86,.86),foam);
	ROUGHNESS=mix(.245,.63,foam);
	SPECULAR=mix(.44,.18,foam);
	// Shallow water reveals the real textured bed; the surge retains body.
	float span = smoothstep(.018,.62,depth);
	float rim = pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),3.0);
	ALPHA=clamp(mix(.31,.86,span)+rim*.115+foam*.52,.24,.97);
}
