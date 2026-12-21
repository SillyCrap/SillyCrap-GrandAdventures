shader_type sky;
#include "res://shaders/alpine_cloud_field.gdshaderinc"

// The same hand-masked high-resolution photography already used by the
// title and vista cards. These ranges form the backdrop beyond the map,
// never displacing the real terrain or landmark-specific parallax.
uniform sampler2D alpine : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D glacier : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D western_crags : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D northern_ridge : source_color, filter_linear_mipmap, repeat_disable;
uniform bool four_ranges = false;
uniform vec3 sun_dir = vec3(-.54,.45,.71);
uniform float dusk : hint_range(0.0, 1.0) = 0.0;
uniform float overcast : hint_range(0.0, 1.0) = .28;

vec4 cloud_layer(vec2 p, vec2 sun_step, float mask, float warmth) {
	float density=alpine_billows(p);
	float cutoff=alpine_cloud_cutoff(overcast);
	float cover=smoothstep(cutoff-.035,cutoff+.064,density)*mask;
	float toward_light=alpine_billows(p+sun_step);
	float edge=clamp(.42+(density-toward_light)*3.55,0.0,1.0);
	float belly=smoothstep(cutoff+.028,cutoff+.19,density);
	float shade=clamp(edge*(1.0-belly*.56),0.0,1.0);
	vec3 day=mix(vec3(.235,.32,.43),vec3(1.15,1.18,1.20),shade);
	vec3 red=mix(vec3(.025,.018,.042),mix(vec3(.58,.068,.067),vec3(1.25,.255,.072),warmth),shade*shade);
	return vec4(mix(day,red,dusk),cover);
}

// Intersect a virtual sphere around the map, not a static view-direction
// decal. A walk on the ridge produces less motion than a ferry, and the
// nearer silhouettes shift more than the ranges behind them.
vec3 parallax_ray(vec3 view, vec3 eye, float radius) {
	vec3 offset=eye-vec3(0.0,62.0,-417.0);
	float d=dot(offset,view);
	float reach=-d+sqrt(max(1.0,d*d+radius*radius-dot(offset,offset)));
	return normalize(offset+view*reach);
}

vec4 ridge(sampler2D photo, float a, float y, float center, float width,
		float height, vec3 air, float fade, float mirror) {
	float d=atan(sin(a-center),cos(a-center));
	vec2 uv=vec2(.5+mirror*d/width, .35+(height-y)/.36);
	float ends=1.0-smoothstep(.37,.49,abs(uv.x-.5));
	vec4 tex=texture(photo,clamp(uv,vec2(.005),vec2(.995)));
	float mask=tex.a*ends*smoothstep(.002,.04,uv.y)*(1.0-smoothstep(.68,.97,uv.y))*fade;
	float depth=smoothstep(.43,.93,uv.y);
	vec3 stone=mix(tex.rgb,vec3(dot(tex.rgb,vec3(.2126,.7152,.0722))),.17);
	stone*=mix(vec3(1.02,1.04,1.09),vec3(.47,.35,.50),dusk);
	return vec4(mix(stone,air,.26+depth*.58+overcast*.08),mask);
}

void sky() {
	vec3 ray=EYEDIR;
	float y=ray.y;
	float glow=max(0.0,dot(ray,sun_dir));
	vec3 day_low=vec3(.37,.57,.77);
	vec3 dusk_low=mix(vec3(.171,.093,.215),vec3(1.05,.245,.098),pow(glow,4.5));
	vec3 horizon=mix(day_low,dusk_low,dusk);
	vec3 high=mix(vec3(.078,.277,.58),vec3(.045,.033,.125),dusk);
	vec3 sky_color=mix(horizon,high,smoothstep(-.02,.79,y));
	vec3 storm=mix(vec3(.50,.59,.70),vec3(.26,.21,.31),dusk);
	sky_color=mix(sky_color,storm,overcast*.54);
	if (AT_CUBEMAP_PASS) {
		// Use a soft radiance gradient, not the painted ranges or moving
		// cloud edges. Metal and snow get steady light, no flickering detail.
		COLOR=mix(sky_color,storm,smoothstep(-.45,.02,-y)*.31);
	} else {
		float a=atan(ray.x,-ray.z);
		float veils = alpine_noise(ray.xz*17.0+vec2(1.8,y*32.0))*.72+
			alpine_noise(ray.xz*32.0-vec2(7.2,y*44.0))*.28;
		float thin = smoothstep(.46,.79,veils)*smoothstep(.014,.073,y)*
			(1.0-smoothstep(.11,.245,y))*.30;
		sky_color=mix(sky_color,mix(vec3(.55,.64,.76),vec3(.39,.11,.17),dusk),thin);
		vec3 air=mix(horizon,mix(vec3(.54,.67,.77),vec3(.31,.20,.31),dusk),.57);
		float disc=smoothstep(.99983,.999937,glow);
		sky_color+=mix(vec3(.17,.148,.119),vec3(.40,.074,.016),dusk)*pow(glow,19.0);
		sky_color+=disc*mix(vec3(4.0,3.62,2.82),vec3(3.1,.83,.23),dusk)*(1.0-overcast*.96);
		if (y>.105) {
			vec2 p=alpine_cloud_coord(POSITION,ray,TIME);
			vec2 toward=alpine_cloud_coord(POSITION,sun_dir,TIME);
			vec2 step_to_sun=(toward-p)/(length(toward-p)+.1)*.30;
			vec4 cloud=cloud_layer(p,step_to_sun,smoothstep(.105,.255,y),pow(glow,3.0));
			sky_color=mix(sky_color,cloud.rgb,cloud.a);
		}
		if (y < .30) {
			vec3 far_ray=parallax_ray(ray,POSITION,5250.0);
			vec3 mid_ray=parallax_ray(ray,POSITION,3350.0);
			float afar=atan(far_ray.x,-far_ray.z);
			float amid=atan(mid_ray.x,-mid_ray.z);
			// A low continuous skyline fills the gaps between the photo
			// ranges. Composition is periodic and wraps while turning.
			float peaks=.016+sin(a*5.0+.5)*.014+sin(a*11.0-.8)*.008+
				sin(a*19.0+.7)*.005+sin(a*37.0)*.003;
			float far_alpha=(1.0-smoothstep(peaks-.003,peaks+.002,y))*
				smoothstep(-.23,-.03,y)*(.67-overcast*.48);
			sky_color=mix(sky_color,air*mix(.79,.58,dusk),far_alpha);
			vec4 r=ridge(alpine,afar,far_ray.y,0.62,2.57,.123,air,.82,1.0);
			sky_color=mix(sky_color,r.rgb,r.a*(1.0-overcast*.79));
			r=ridge(glacier,amid,mid_ray.y,2.12,2.38,.095,air,.92,1.0);
			sky_color=mix(sky_color,r.rgb,r.a*(1.0-overcast*.79));
			if (four_ranges) {
				r=ridge(western_crags,afar,far_ray.y,-2.63,2.49,.099,air,.86,1.0);
			} else {
				r=ridge(alpine,afar,far_ray.y,-2.63,2.49,.098,air,.77,-1.0);
			}
			sky_color=mix(sky_color,r.rgb,r.a*(1.0-overcast*.79));
			if (four_ranges) {
				r=ridge(northern_ridge,amid,mid_ray.y,-1.03,2.47,.142,air,.87,1.0);
			} else {
				r=ridge(glacier,amid,mid_ray.y,-1.03,2.47,.153,air,.85,-1.0);
			}
			sky_color=mix(sky_color,r.rgb,r.a*(1.0-overcast*.79));
		}
		// Thin banks sit in front of the distant range bases rather than
		// cutting them off into one blank fog-colored floor.
		if (y<.055) {
			vec2 p=ray.xz*22.0+vec2(0.0,y*32.0);
			float sea=alpine_noise(p)*.70+alpine_noise(p*2.17)*.30;
			float bank=(1.0-smoothstep(-.22,.052,y+(sea-.5)*.091));
			vec3 deck=mix(air,mix(vec3(.64,.73,.82),vec3(.375,.226,.275),dusk),sea*.69);
			sky_color=mix(sky_color,deck,bank*.88);
		}
		COLOR=sky_color;
	}
}
