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
	float ends=1.0-smoothstep(.31,.49,abs(uv.x-.5));
	vec4 tex=texture(photo,clamp(uv,vec2(.005),vec2(.995)));
	// Fade the actual crop margins before a fixed edge can show.
	float mask=tex.a*ends*smoothstep(.006,.057,uv.y)*(1.0-smoothstep(.59,.94,uv.y))*fade;
	float depth=smoothstep(.43,.93,uv.y);
	vec3 stone=mix(tex.rgb,vec3(dot(tex.rgb,vec3(.2126,.7152,.0722))),.17);
	stone*=mix(vec3(1.02,1.04,1.09),vec3(.47,.35,.50),dusk);
	return vec4(mix(stone,air,.26+depth*.58+overcast*.08),mask);
}

// Periodic compass weights; soft diagonal handoffs, no seam at south.
// North is glacial and tall, west is broken slate, east has softer folded
// shoulders, and the southern basin stays lower with room for the sky.
vec4 directions(vec2 heading) {
	vec4 w=max(vec4(-heading.y,-heading.x,heading.x,heading.y),vec4(0.0));
	w*=w;
	return w/max(.001,dot(w,vec4(1.0)));
}

vec4 foothill(vec3 near_ray, vec3 air) {
	vec2 heading=normalize(near_ray.xz+vec2(.00001,0.0));
	vec4 dir=directions(heading);
	float a=atan(heading.x,-heading.y);
	float h=near_ray.y;
	float cleft=alpine_noise(heading*6.7+vec2(4.0,-2.0));
	float chipped=alpine_noise(heading*20.0+vec2(1.0,7.0));
	float beds=alpine_noise(heading*12.0+vec2(h*21.0,2.1-h*38.0));
	float spine=clamp(cleft*.67+chipped*.33,0.0,1.0);
	float crags=pow(spine,1.74);
	float foothills=dot(dir,vec4(
		-.055+spine*.108,
		-.067+crags*.131,
		-.097+spine*.080,
		-.126+spine*.070))+.004*cos(a*15.0);
	float crest=foothills-h;
	float mask=(1.0-smoothstep(foothills-.0015,foothills+.0015,h))*
		smoothstep(-.28,-.10,h);
	// Make crest detail follow the hillside instead of its screen height.
	float gullies=alpine_noise(heading*27.0+vec2(crest*35.0,-crest*14.0));
	float strata=alpine_noise(heading*9.0+vec2(crest*17.0,crest*55.0));
	float foothill_shadow=.40+.30*beds+.16*gullies;
	float scree=smoothstep(.46,.76,strata)*smoothstep(-.003,.042,crest);
	vec3 north=vec3(.34,.46,.59);
	vec3 west=vec3(.245,.28,.35);
	vec3 east=vec3(.238,.334,.347);
	vec3 south=vec3(.34,.404,.418);
	vec3 tint=north*dir.x+west*dir.y+east*dir.z+south*dir.w;
	float thaw=smoothstep(.45,.72,beds)*smoothstep(-.10,.04,h);
	vec3 rock=tint*foothill_shadow+vec3(.28,.31,.36)*thaw*dir.x*.34;
	rock+=vec3(.055,.050,.044)*scree;
	rock*=mix(1.0,.61,dusk);
	float fade=.35+(1.0-smoothstep(-.24,-.11,h))*.32+overcast*.15;
	return vec4(mix(rock,air,fade),mask*(.83-overcast*.65));
}

// Each overlook borrows the same far horizon, but sees its own closer
// landform. World-space gates feather over the approach, independently
// for each split-screen camera. The bearings intentionally leave space
// beside the landmark rather than building a solid wall around the map.
vec4 regional_weight(vec2 eye) {
	return vec4(
		1.0-smoothstep(40.0,150.0,length(eye-vec2(-8.0,70.0))),
		1.0-smoothstep(46.0,164.0,length(eye-vec2(76.0,-3.0))),
		1.0-smoothstep(56.0,183.0,length(eye-vec2(-206.0,-907.0))),
		1.0-smoothstep(63.0,208.0,length(eye-vec2(0.0,-925.0))));
}

float massif(float offset, float left_span, float right_span) {
	float wing=abs(offset)/(offset<0.0?left_span:right_span);
	return 1.0-smoothstep(.02,1.0,wing);
}

vec4 regional_ridge(vec3 ray, vec4 weights, vec3 air) {
	vec2 heading=normalize(ray.xz+vec2(.00001,0.0));
	// Dot these bearings in angle space so the silhouettes keep a
	// continuous profile on both sides of the south compass seam.
	float bearing=atan(heading.x,-heading.y);
	vec4 angles=bearing-vec4(2.98,1.13,-1.56,-.17);
	angles=atan(sin(angles),cos(angles));
	vec4 support=(1.0-smoothstep(vec4(.29,.29,.26,.32),vec4(.96,1.03,.92,1.10),abs(angles)))*weights;
	float a=angles.x, b=angles.y, c=angles.z, d=angles.w;
	// Lantern's rolling basin, the stepped glacier headwall, Gloom's
	// eroded volcanic shoulder, and Bear's split snow spires.
	vec4 heights=vec4(
		-.119+.101*max(massif(a+.42,.46,.53),.63*massif(a-.36,.51,.49)),
		-.108+.185*max(massif(b+.23,.51,.39),.74*massif(b-.27,.32,.49)),
		-.113+.223*max(massif(c+.16,.72,.35),.56*massif(c-.41,.36,.45)),
		-.109+.249*max(massif(d+.21,.35,.27),.89*massif(d-.09,.22,.34)));
	float sum=max(dot(support,vec4(1.0)),.0001);
	vec4 w=support/sum;
	float h=ray.y;
	float broken=alpine_noise(heading*49.0+vec2(3.5,9.1));
	float height=dot(heights,w)+(broken-.5)*dot(w,vec4(.008,.027,.020,.034));
	float below=height-h;
	float mask=smoothstep(-.002,.004,below)*smoothstep(-.24,-.085,h)*min(sum,1.0);
	float gully=alpine_noise(heading*34.0+vec2(below*25.0,below*18.0));
	float stratum=alpine_noise(heading*13.0+vec2(below*15.0,below*71.0));
	float wear=.56+.31*gully+.15*stratum;
	float crest=1.0-smoothstep(.015,.114,below+gully*.057);
	float snow=crest*smoothstep(.38,.78,stratum)*(w.y*.69+w.w*.90);
	vec3 lithology=vec3(.27,.34,.35)*w.x+vec3(.30,.41,.49)*w.y+
		vec3(.34,.275,.259)*w.z+vec3(.25,.33,.42)*w.w;
	vec3 stone=mix(lithology*wear,vec3(.60,.68,.74),snow);
	stone*=mix(vec3(1.0),vec3(.75,.56,.61),dusk);
	float haze=.36+smoothstep(.0,.22,below)*.48+overcast*.11;
	return vec4(mix(stone,air,haze),mask*.87*(1.0-overcast*.71));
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
		vec4 coast=directions(normalize(ray.xz+vec2(.00001,0.0)));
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
		// Grade the ridge bands in projected space, with a feathered
		// camera-altitude guard so tall views cannot cut a straight line.
		float range_view=1.0-smoothstep(.27,.43,y);
		if (range_view>0.0) {
			vec3 far_ray=parallax_ray(ray,POSITION,5250.0);
			vec3 mid_ray=parallax_ray(ray,POSITION,3350.0);
			float afar=atan(far_ray.x,-far_ray.z);
			float amid=atan(mid_ray.x,-mid_ray.z);
			// Continuous support behind the photos. Anchor it to the far
			// shell too, so it doesn't slide independently underneath them.
			float peaks=.018+sin(afar*5.0+.5)*.014+sin(afar*11.0-.8)*.008+
				sin(afar*19.0+.7)*.005+sin(afar*37.0)*.003;
			float far_alpha=(1.0-smoothstep(peaks-.003,peaks+.002,far_ray.y))*
				smoothstep(-.23,-.03,far_ray.y)*(.67-overcast*.48)*range_view;
			sky_color=mix(sky_color,air*mix(.79,.58,dusk),far_alpha);
			float active=range_view*(1.0-overcast*.79);
			vec4 r=ridge(alpine,afar,far_ray.y,0.62,2.57,.123,air,.82,1.0);
			sky_color=mix(sky_color,r.rgb,r.a*active);
			if (four_ranges) {
				r=ridge(western_crags,afar,far_ray.y,-2.63,2.49,.099,air,.86,1.0);
			} else {
				r=ridge(alpine,afar,far_ray.y,-2.63,2.49,.098,air,.77,-1.0);
			}
			sky_color=mix(sky_color,r.rgb,r.a*active);
			// Composite both nearer photographs after both far ones. The
			// far western range mustn't cover the near glacier at the join.
			r=ridge(glacier,amid,mid_ray.y,2.12,2.38,.095,air,.92,1.0);
			sky_color=mix(sky_color,r.rgb,r.a*active);
			if (four_ranges) {
				r=ridge(northern_ridge,amid,mid_ray.y,-1.03,2.47,.142,air,.87,1.0);
			} else {
				r=ridge(glacier,amid,mid_ray.y,-1.03,2.47,.153,air,.85,-1.0);
			}
			sky_color=mix(sky_color,r.rgb,r.a*active);
		}
		float near_view=1.0-smoothstep(.09,.23,y);
		if (near_view>0.0) {
			vec3 near_ray=parallax_ray(ray,POSITION,2050.0);
			vec4 foot=foothill(near_ray,air);
			sky_color=mix(sky_color,foot.rgb,foot.a*near_view);
			vec4 regional=regional_weight(POSITION.xz);
			if (dot(regional,vec4(1.0))>.001) {
				vec4 landform=regional_ridge(parallax_ray(ray,POSITION,1540.0),regional,air);
				sky_color=mix(sky_color,landform.rgb,landform.a*near_view);
			}
			// A gentle, terrain-anchored bank covers the range bases. Its
			// edge follows the shore profile, not a camera-height cutoff.
			float ripple_scale=dot(coast,vec4(25.0,27.0,20.0,17.0));
			vec2 p=near_ray.xz*ripple_scale+vec2(0.0,near_ray.y*32.0);
			float sea=alpine_noise(p)*.70+alpine_noise(p*2.17)*.30;
			float bank_top=dot(coast,vec4(-.014,-.044,.048,.005));
			float bank=1.0-smoothstep(-.235,bank_top,near_ray.y+(sea-.5)*.091);
			vec3 deck=mix(air,mix(vec3(.64,.73,.82),vec3(.375,.226,.275),dusk),sea*.69);
			sky_color=mix(sky_color,deck,bank*.88*near_view);
		}
		COLOR=sky_color;
	}
}
