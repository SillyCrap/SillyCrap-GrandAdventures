shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_tint : source_color = vec4(.58,.31,.15,1.);
uniform sampler2D wear_mask : repeat_enable, filter_linear_mipmap;
uniform float metal_content = .58;
uniform float dry_roughness = .35;
uniform bool is_slate = false;
varying vec3 sample_point;

void vertex() {
	sample_point = VERTEX;
}

float hash31(vec3 p) {
	return fract(sin(dot(p,vec3(127.1,113.7,74.7)))*43758.5453);
}

float grain3(vec3 p) {
	vec3 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(
		mix(mix(hash31(i),hash31(i+vec3(1,0,0)),f.x),mix(hash31(i+vec3(0,1,0)),hash31(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash31(i+vec3(0,0,1)),hash31(i+vec3(1,0,1)),f.x),mix(hash31(i+vec3(0,1,1)),hash31(i+vec3(1,1,1)),f.x),f.y),f.z);
}

vec3 micro_normal(vec3 normal,vec3 point,float height) {
	vec3 dx=dFdx(point), dy=dFdy(point);
	vec3 rx=cross(dy,normal), ry=cross(normal,dx);
	float det=dot(dx,rx);
	float sign_det=det<0.0?-1.0:1.0;
	vec3 rough_n=abs(det)*normal-sign_det*(dFdx(height)*rx+dFdy(height)*ry);
	return mix(normal,normalize(rough_n+vec3(.000000001)),step(.000000002,abs(det)));
}

void fragment() {
	vec3 p=sample_point;
	float bump=0.0;
	if (is_slate) {
		float grain=grain3(p*39.0);
		float fleck=grain3(p*188.0);
		float lean=p.y*157.0+p.x*12.4+p.z*3.4+grain*1.25;
		float bedding=smoothstep(.57,.95,abs(sin(lean)));
		float mica=smoothstep(.75,.94,fleck);
		ALBEDO=base_tint.rgb*mix(.60,1.16,grain)*mix(.94,1.14,bedding)+vec3(.024,.027,.036)*mica;
		ROUGHNESS=mix(.78,.88,grain)-mica*.13;
		METALLIC=.025;
		bump=(grain*.0015+fleck*.00065+bedding*.001);
	} else {
		// Cylindrical UVs measured in the prop's local space. Two repeats put
		// one map over roughly a metre of the bowl instead of swimming in world UV.
		vec2 uv=vec2(atan(p.z,p.x)*.318309886,p.y/0.64);
		vec3 defect=texture(wear_mask,uv).rgb;
		float scratch=defect.r;
		float finger=defect.g;
		float tarnish=defect.b;
		float edge=abs(sin(p.y*2180.0))*smoothstep(.45,.83,tarnish);
		float veil=smoothstep(.22,.80,tarnish);
		vec3 stain=mix(base_tint.rgb*.77,base_tint.rgb*1.10,veil);
		stain=mix(stain,stain*vec3(.66,.69,.60),finger*.35);
		stain=mix(stain,base_tint.rgb*1.18+vec3(.035,.018,.006),scratch*.51);
		ALBEDO=stain;
		ROUGHNESS=clamp(dry_roughness+(veil-.50)*.20+finger*.24-scratch*.19+edge*.024,.19,.82);
		METALLIC=clamp(metal_content-finger*.10+(scratch-veil)*.05,.0,.9);
		bump=-(scratch*.0010+finger*.00033)+edge*.000015;
	}
	NORMAL=micro_normal(normalize(NORMAL),VERTEX,bump);
}
