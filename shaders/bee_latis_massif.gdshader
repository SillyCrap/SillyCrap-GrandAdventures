shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/bee_latis_dome_gate.gdshaderinc"
uniform sampler2D crown_photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wall_rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool photograph = false;
uniform vec3 card_center = vec3(.0,42.0,70.0);
uniform vec2 card_size = vec2(126.0,86.0);
uniform vec3 join_eye = vec3(0.0,3.0,-19.0);
varying vec3 world_at;
varying vec3 world_normal;

void vertex() {
	world_at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

vec3 shifted_photo(vec3 color) {
	float gray=dot(color,vec3(.220,.666,.114));
	vec3 stone=mix(vec3(gray),color,.70)*vec3(1.0,.90,.74);
	return mix(stone,vec3(.80,.45,.175),.22);
}

void fragment() {
	if (!camera_inside_honey_city(CAMERA_POSITION_WORLD)) { discard; }
	vec3 diff=world_at-city_origin;
	vec3 side=cross(city_forward,vec3(0.0,1.0,0.0));
	vec3 p=vec3(dot(diff,side),diff.y,-dot(diff,city_forward));
	vec3 ray=p-join_eye;
	vec3 coord=photograph ? p : join_eye+ray*(card_center.z-join_eye.z)/max(1.0,ray.z);
	vec2 uv=vec2(.5+(coord.x-card_center.x)/card_size.x,.5-(coord.y-card_center.y)/card_size.y);
	vec4 atlas=texture(crown_photo,clamp(uv,vec2(.002),vec2(.998)));
	vec3 image_color=shifted_photo(atlas.rgb);
	if (photograph) {
		vec3 camera_delta=CAMERA_POSITION_WORLD-city_origin;
		vec3 eye=vec3(dot(camera_delta,side),camera_delta.y,-dot(camera_delta,city_forward));
		vec3 to_peak=p-eye;
		float throat_t=(3.7-eye.z)/max(.001,to_peak.z);
		vec3 throat=eye+to_peak*throat_t;
		if (throat_t>0.0 && throat_t<1.0 && abs(throat.x)<2.48 && throat.y>-.14 && throat.y<4.49) { discard; }
		float live_edge=smoothstep(.009,.071,uv.x)*(1.0-smoothstep(.933,.993,uv.x));
		// Secondary broken ribs in the honey haze hold the lower join and sides.
		float bottom=1.0-smoothstep(.88,1.0,uv.y);
		float mask=atlas.a*live_edge*bottom;
		float dither=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if (mask<max(.013,dither)) { discard; }
		float rim=smoothstep(.58,.98,uv.y);
		ALBEDO=mix(image_color,vec3(.88,.55,.26),.10+rim*.35);
	} else {
		// The foot sinks into the honey layer instead of exposing the
		// bottom edges of the scenic rock sheets over the lower cloud sea.
		float swell=sin(p.x*.22)*1.4+cos(p.z*.19+p.x*.09)*.72;
		float outer= smoothstep(10.6,17.9,abs(p.x));
		float rooted=smoothstep(mix(-7.4,6.7,outer),mix(2.4,15.7,outer),p.y+swell);
		// Feather the seam to the photo silhouette at high angles, not a
		// hard edge where the farthest carved roof meets its crown.
		rooted *= mix(1.0,smoothstep(.09,.50,atlas.a),smoothstep(27.0,48.0,p.y));
		float grain=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if (rooted < max(.015,grain)) { discard; }
		vec3 local_n=vec3(dot(world_normal,side),world_normal.y,-dot(world_normal,city_forward));
		vec3 n=normalize(local_n+vec3(.00013,.00029,.00011));
		vec3 weights=pow(abs(n)+vec3(.001),vec3(3.5));
		weights/=dot(weights,vec3(1.0));
		vec3 q=p*vec3(.137,.164,.147);
		vec3 rock=texture(wall_rock,q.zy).rgb*weights.x+
			texture(wall_rock,q.xz).rgb*weights.y+texture(wall_rock,q.xy).rgb*weights.z;
		float l=dot(rock,vec3(.24,.65,.11));
		float stratum=.85+.15*sin(p.y*.88+p.x*.053+sin(p.x*.19+p.z*.26)*1.28);
		float facing=.63+.37*max(.0,dot(n,normalize(vec3(-.48,.64,-.60))));
		vec3 base=mix(vec3(.37,.157,.053),vec3(.89,.48,.164),smoothstep(.09,.64,l))*stratum*facing;
		vec3 coat=mix(base,image_color,smoothstep(12.0,41.0,p.y)*atlas.a*.86);
		float honey_mist=(1.0-smoothstep(-11.,10.,p.y))*.64;
		ALBEDO=mix(coat,vec3(.85,.48,.174),.10+honey_mist*.88);
	}
}
