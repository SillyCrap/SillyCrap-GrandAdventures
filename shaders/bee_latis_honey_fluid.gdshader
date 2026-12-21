shader_type spatial;
render_mode cull_disabled, depth_draw_always, diffuse_burley, specular_schlick_ggx;

// The city uses authored basins, not a second game-wide fluid simulation.
// Round, damped impacts adapt the Honey Sluice lab's ring-and-flow treatment.
uniform vec4 catch_centers = vec4(-5.25,-34.7,8.05,-35.75);
// Sample the opaque scene in this player's viewport without alpha-blending
// the many overlapping syrup surfaces against one another.
uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
uniform float clarity : hint_range(0.0, 1.0) = 1.0;
uniform float flow_speed : hint_range(.15, 3.0) = 1.02;
varying vec3 local_point;
varying vec3 local_normal;
varying float drip_age;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float syrup(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i), hash21(i+vec2(1,0)), f.x),
		mix(hash21(i+vec2(0,1)), hash21(i+1.0), f.x), f.y);
}

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
	if (UV.y > 1.5 && UV.y < 3.1) {
		float down = clamp(UV.y - 2.0, 0.0, 1.0);
		float held = smoothstep(0.0,.12,down) * (1.0-smoothstep(.8,1.0,down));
		float drift = sin(VERTEX.y * .94 + TIME * flow_speed * 1.7) * .024;
		float bulge = sin(VERTEX.y * 1.45 + TIME * flow_speed * 2.2 + UV.x * 6.28318) * .017;
		VERTEX.xz += (vec2(drift,drift*.37) + NORMAL.xz * bulge) * held;
	} else if (UV.y >= 9.0 && UV.y < 10.1) {
		drip_age = fract(TIME * .54 + UV2.x);
		VERTEX.y = UV2.y + (VERTEX.y-UV2.y)*mix(.65,1.25,drip_age)
			- .12 - 1.72 * drip_age * drip_age;
	} else if (UV.y >= 7.0 && UV.y < 8.1) {
		float sag = UV.y-7.0;
		float free = smoothstep(.62,.97,sag)*(1.0-smoothstep(.965,.999,sag));
		VERTEX += NORMAL*.036*free*sin(sag*21.0-TIME*flow_speed*2.1+UV2.x);
	} else if (UV.y > 5.05 && UV.y < 6.2) {
		float rope = smoothstep(5.1,5.28,UV.y) * (1.0-smoothstep(5.9,6.1,UV.y));
		VERTEX += NORMAL * sin(UV.y*17.0-TIME*flow_speed*2.1) * (.017*rope);
	}
}

void fragment() {
	bool bead = UV.y >= 9.0 && UV.y < 10.1;
	bool wash = UV.y >= 11.0 && UV.y < 12.1;
	bool home_glaze = UV.y >= 13.0 && UV.y < 14.1;
	bool rock_glaze = UV.y >= 15.0;
	bool district_glaze = home_glaze || rock_glaze;
	bool spill = UV.y >= 7.0 && UV.y < 8.1;
	bool curtain = UV.y > 1.5 && UV.y < 3.1;
	bool mound = UV.y > 3.5;
	float mound_strength = UV.y >= 5.05 ? 1.0 : (mound ? 1.0-smoothstep(4.63,4.99,UV.y) : 0.0);
	float transmission = 0.0;
	vec3 filter_tint = vec3(1.0,.84,.52);
	float t = TIME * flow_speed;
	vec3 normal = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float rim = pow(1.0 - abs(dot(normal, normalize(VIEW))), 2.5);
	vec3 dark = vec3(.18,.063,.013);
	vec3 amber = vec3(.93,.54,.089);
	vec3 gold = vec3(1.0,.86,.42);
	if (district_glaze) {
		float down = UV.y - (home_glaze ? 13.0 : 15.0);
		float lane = UV.x;
		float gloss = syrup(vec2(lane*14.0+UV2.x,down*7.5-t*.43));
		float weight = home_glaze ? mix(1.0,.43,down) :
			smoothstep(.01,.14,lane)*(1.0-smoothstep(.86,.99,lane))
				*smoothstep(.0,.12,down)*(1.0-smoothstep(.79,1.0,down));
		if (weight < .04) {
			discard;
		}
		float thread = pow(max(0.0,sin(lane*27.0+gloss*2.1)),7.0);
		ALBEDO = mix(dark,amber,.49+gloss*.32);
		ALBEDO = mix(ALBEDO,gold,.18*rim+.17*thread);
		ROUGHNESS = mix(.21,.07,weight*(.35+.36*thread));
		SPECULAR = .60*weight;
		EMISSION = mix(amber,gold,.65)*weight*(.06+.12*thread+.11*rim);
		transmission = mix(1.0,(home_glaze ? .56 : .49)-.17*gloss,weight);
		filter_tint = mix(vec3(1.0),vec3(1.0,.81,.47),weight);
	} else if (wash) {
		float down = UV.y-11.0;
		// The meniscus already covers the top. A screen-color wash over
		// it would sample through the syrup itself since screen copy is opaque-only.
		if (down < .105) {
			discard;
		}
		float u = UV.x;
		float fine = syrup(vec2(u*42.0,down*8.0-t*.91));
		float slow = syrup(vec2(u*23.0+fine*.40,down*4.7-t*.48));
		float edge = smoothstep(.0,.135,u)*(1.0-smoothstep(.87,1.0,u))
			* smoothstep(.0,.14,down)*(1.0-smoothstep(.77,1.0,down));
		float body = smoothstep(.24,.79,.68*slow+.32*fine);
		if (edge < .022) {
			discard;
		}
		float coat = edge * (.56+.44*body);
		float seam = pow(max(0.0,sin(u*111.0+fine*3.0)),9.0)*body;
		ALBEDO = mix(amber,gold,.18+.30*seam);
		ROUGHNESS = mix(.30,.13,coat);
		SPECULAR = .63*edge;
		EMISSION = gold*(.061+seam*.17+rim*.08)*edge;
		transmission = 1.0-coat*(.41+.20*body);
		filter_tint = mix(vec3(1.0),vec3(1.0,.80,.48),coat);
	} else if (bead || spill) {
		if (bead && (drip_age < .055 || drip_age > .94)) {
			discard;
		}
		float bright = syrup(vec2(local_point.x*14.5, local_point.y*3.8+t*1.6));
		float sheen = pow(max(0.0,cos(UV.x*18.85+bright*.9)),9.0);
		float strand = smoothstep(.43,.82,bright);
		ALBEDO = mix(dark,amber,.41+strand*.42);
		ALBEDO = mix(ALBEDO,gold,rim*.32+sheen*.09);
		ROUGHNESS = mix(.19,.07,sheen*.52+rim*.23);
		SPECULAR = .62;
		EMISSION = gold*(.052+strand*.11+rim*.16) + vec3(1.0,.93,.75)*sheen*.16;
		transmission = mix(.63,.28,strand) * (1.0-.57*rim);
	} else if (curtain) {
		float cross_strip = local_point.x + local_point.z*.24;
		vec2 p = vec2(cross_strip*9.2, local_point.y*.52+t);
		float fold = syrup(vec2(p.x, p.y*.58));
		float strand = syrup(vec2(p.x*1.66+fold*.65, p.y*.88));
		float wave = smoothstep(.43,.83,.53*fold+.47*strand);
		float lip = max(1.0-smoothstep(.0,.09,UV.y-2.0), smoothstep(.95,1.0,UV.y-2.0));
		float glint = pow(max(0.0, sin(p.x*3.05+fold*2.3)), 6.0) * (.24 + .76*strand);
		float mass = clamp(.23 + wave*.61 + glint*.25 + lip*.14,0.,1.);
		float satin = pow(max(0., cos((cross_strip + .10*fold) * 22.0)), 16.0)
			* smoothstep(.27,.73,strand);
		ALBEDO = mix(dark, amber, mass);
		ALBEDO = mix(ALBEDO, gold, rim*.52+glint*.18+lip*.08);
		// Clearer seams, but keep the thick folds and shiny grazing edges.
		transmission = mix(.55,.16,smoothstep(.34,.86,mass))
			* (1.0-.69*rim) * (1.0-.64*lip) * (1.0-.42*satin);
		ROUGHNESS = mix(.25,.06,glint*.52+rim*.29+satin*.12);
		SPECULAR = .64;
		EMISSION = mix(amber,gold,.55) * (.055+wave*.081+rim*.13+glint*.09)
			+ vec3(1.0,.94,.76) * (satin*.24+rim*.14*smoothstep(.32,.8,fold));
	} else {
		vec2 p = local_point.xz;
		vec2 delta_a = p - catch_centers.xy;
		vec2 delta_b = p - catch_centers.zw;
		vec2 delta = dot(delta_a,delta_a) < dot(delta_b,delta_b) ? delta_a : delta_b;
		float broad = syrup(p*.79+vec2(t*.12,-t*.075));
		float impact_depth = 1.0-smoothstep(-20.0,-17.0,local_point.y);
		float horizontal = smoothstep(.38,.77,abs(normalize(local_normal).y));
		float dist = length(delta);
		float impact = (1.0-smoothstep(.4,2.85,dist))*impact_depth*horizontal;
		float skew = (.16*sin(delta.x*1.4+.45*delta.y)+.10*sin(delta.y*2.24))
			*smoothstep(.45,1.8,dist);
		float rolling = (dist+.055*(broad-.5)+skew)*8.2-t*4.2;
		float pulse = pow(.5+.5*cos(rolling),6.0)*impact;
		// Compressed ivory caustics on the folded surface: uneven, broken
		// arcs near the drip, not concentric emissive outline circles.
		vec2 neck = (delta-vec2(0.0,.1))*vec2(.85,1.28);
		float a = atan(neck.y,neck.x);
		float rr = length(neck);
		float curl_time = t*.84;
		float arc0 = .36 + .071*sin(a*2.0 + curl_time) + .028*cos(a*5.0-curl_time);
		float arc1 = .62 + .083*cos(a*2.0 - curl_time) + .032*sin(a*5.0+curl_time);
		float slit0 = 1.0-smoothstep(.009,.043,abs(rr-arc0));
		float slit1 = 1.0-smoothstep(.012,.062,abs(rr-arc1));
		float cutoff0 = smoothstep(.19,.70,cos(a*2.0 + .69 + curl_time*.48)+.29*sin(a*5.0-.95));
		float cutoff1 = smoothstep(.32,.86,sin(a*3.0 + .91 - curl_time*.58)+.19*cos(a*7.0));
		float caustic = (slit0*cutoff0*.88 + slit1*cutoff1*.55)*impact_depth*horizontal;
		float deep_body = .13*(1.0-smoothstep(.28,1.1,dist))*mound_strength;
		float color_shift = .30 + .34*broad + .19*pulse + .12*rim - deep_body;
		ALBEDO = mix(dark,amber,color_shift);
		ALBEDO = mix(ALBEDO,gold,pulse*.15+rim*.30+caustic*.28);
		// Raised mound gets a small curved snaking highlight, while
		// local roughness keeps the surrounding cup a quiet polished liquid.
		float curl = mound_strength*pow(.5+.5*sin(atan(delta.y,delta.x)*2.0-dist*7.0-t*.64),11.0);
		float coat = mix(pulse*.32+rim*.22, .26 + rim*.45 + curl*.17 + caustic*.28, mound_strength);
		ROUGHNESS = mix(.28,.065,clamp(coat,0.0,1.0));
		SPECULAR = .63;
		// The landing coil stays dense and keeps its bright curved highlights.
		transmission = mix(.45,.09,max(mound_strength,.64*impact))
			* (1.0-.72*rim) * (1.0-.47*clamp(caustic,0.0,1.0));
		EMISSION = amber*(.065+broad*.052+pulse*.047)
			+ vec3(1.0,.95,.81)*(curl*.18 + caustic*.58 + mound_strength*rim*.19);
	}
	float through = transmission * clarity;
	vec3 background = textureLod(scene_color, SCREEN_UV, 0.0).rgb;
	ALBEDO *= 1.0-through;
	EMISSION += background * filter_tint * through;
}
