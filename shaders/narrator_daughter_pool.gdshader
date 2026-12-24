shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float strength : hint_range(0.0,1.0)=0.0;
uniform float progress : hint_range(0.0,1.0)=0.0;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);}
void fragment(){
	vec2 p=UV*2.-1.;
	float phase=atan(p.y,p.x);
	float contour=.68+.06*sin(phase*5.+progress*8.)+.085*(noise2(p*4.+progress*2.)-.5);
	float r=length(p);
	float puddle=(1.-smoothstep(contour-.09,contour+.13,r))*strength;
	float rim=(1.-smoothstep(.018,.085,abs(r-contour+.018)))*strength*.42;
	ALBEDO=mix(vec3(.012,.009,.023),vec3(.08,.032,.12),rim);
	ALPHA=clamp(puddle*.78+rim*.20,0.,.93);
}
