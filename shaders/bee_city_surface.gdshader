shader_type spatial;
render_mode cull_disabled;

uniform sampler2D detail_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float meters_to_uv = 0.43;
uniform float texture_strength : hint_range(0.0,1.0) = .57;
uniform float surface_roughness = .88;
uniform bool flowing_honey = false;
// The rest of the world and the closed gate keep the original grade.
// Only the campaign's live Bee-lantis uses the wax/lacquer families.
uniform bool honey_finish = false;
uniform int batch_finish = 0; // 0 tagged architecture, 1 island stone, 2 cast comb/finials
varying vec3 local_point;
varying vec3 local_normal;

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
}

float grain_hash(vec2 p) {
	p=fract(p*vec2(.0793,.1089));
	p+=dot(p,p.yx+31.81);
	return fract(p.x*p.y);
}

float wax_mottle(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(grain_hash(i),grain_hash(i+vec2(1.0,0.0)),f.x),
		mix(grain_hash(i+vec2(0.0,1.0)),grain_hash(i+1.0),f.x),f.y);
}

vec2 comb_tiles(vec2 p) {
	vec2 stride=vec2(1.0,1.7320508);
	vec2 a=mod(p,stride)-stride*.5;
	vec2 b=mod(p+stride*.5,stride)-stride*.5;
	vec2 tile=dot(a,a)<dot(b,b)?a:b;
	vec2 uv=abs(tile);
	float rim=max(uv.x,uv.x*.5+uv.y*.8660254);
	return vec2(rim,grain_hash(floor((p-tile)*2.0+.2)));
}

vec3 bump_detail(vec3 n, vec3 view_point, float h) {
	vec3 dx=dFdx(view_point), dy=dFdy(view_point);
	vec3 a=cross(dy,n), b=cross(n,dx);
	float k=dot(dx,a);
	if (abs(k)<.0000004) { return n; }
	return normalize(n*abs(k)-sign(k)*(dFdx(h)*a+dFdy(h)*b));
}

void fragment() {
	if (flowing_honey) {
		float channel = sin(local_point.x * 26.0 + sin(local_point.y * .92) * .75);
		float pulse = pow(max(0.0,sin(local_point.y * 3.2 + TIME * 2.8 + channel)),6.0);
		float thread = .56 + .31 * smoothstep(-.38,.68,channel) + .16 * pulse;
		ALBEDO = mix(vec3(.31,.105,.018),COLOR.rgb * vec3(.83,.49,.16),thread);
		ROUGHNESS = .31;
		SPECULAR = .61;
		EMISSION = vec3(.18,.074,.009) * (.56 + pulse * .49);
	} else {
		vec3 p=local_point*meters_to_uv;
		vec3 raw_n=normalize(local_normal+vec3(.00001));
		vec3 w=pow(abs(raw_n),vec3(4.0));
		w/=max(.001,w.x+w.y+w.z);
		vec3 grain = texture(detail_map,p.zy).rgb*w.x
			+texture(detail_map,p.xz).rgb*w.y
			+texture(detail_map,p.xy).rgb*w.z;
		float value=dot(grain,vec3(.22,.68,.10));
		float grit=clamp(.50+value*1.12,.52,1.18);
		vec3 base=COLOR.rgb*mix(1.0,grit,texture_strength);
		float rough=clamp(surface_roughness+(.4-value)*.19,.45,1.0);
		float gloss=.24;
		float relief=0.0;
		vec3 lamp=vec3(0.0);
		if (honey_finish) {
			vec3 v=local_point;
			float tag=COLOR.a;
			vec2 panel=abs(raw_n.z)>abs(raw_n.x)?v.xy:v.zy;
			float macro=wax_mottle(panel*.72+vec2(1.8,4.7));
			float speck=wax_mottle(panel*13.6+vec2(v.y*.36,-v.y*.17));
			float band=.5+.5*sin(v.y*19.6+macro*3.4+v.x*.17);
			float tail=.5+.5*sin(panel.x*11.0+macro*4.2+v.y*.10);
			float rim_wet=smoothstep(.918,.992,tail)*smoothstep(.30,.80,macro);
			vec3 custard=vec3(.72,.461,.204);
			vec3 pale_wax=vec3(.88,.625,.302);
			vec3 amber=vec3(.56,.218,.047);
			if (batch_finish==1) {
				// Clay and mineral bands under the city, not molten walkable ground.
				float stratum=.5+.5*sin(v.y*4.6+macro*3.7+v.z*.17);
				float resin=pow(stratum,8.0)*smoothstep(.32,.74,macro)*(1.0-w.y);
				base=base*vec3(1.06,.92,.75)+vec3(.035,.018,.006)*macro;
				base=mix(base,amber*mix(.34,.71,speck),resin*.58);
				rough=mix(.91,.52,resin);
				relief=(value-.44)*.026+resin*.007;
				gloss=.25+resin*.11;
				// Only the live city's cave opening uses the orange sandstone tag.
				// Keep it warm in the arch shadow without relighting the city.
				if (tag > .14 && tag < .20) {
					vec3 ochre = vec3(.92,.45,.111);
					base = mix(base,ochre*mix(.52,.97,value),.58+resin*.16);
					lamp = base * vec3(.23,.176,.103) * (.63+macro*.36);
				}
			} else if (batch_finish==2) {
				// Cast honey copper and tiny hard candy-like highlights on finials.
				base=mix(base,custard,.23+macro*.28)*mix(.72,1.065,speck);
				rough=mix(.43,.25,macro);
				gloss=.53;
				relief=(value-.5)*.010;
				lamp=base*.045;
			} else if (tag<.12) {
				// Deep honey stays amber-brown; the narrow hanging drips show
				// golden transmitted rims and the sharp reflection on syrup.
				float drip=smoothstep(.075,.104,tag);
				float edge=pow(1.0-max(0.0,abs(dot(NORMAL,VIEW))),2.8);
				base=mix(amber,base,.20)*mix(.58,1.15,macro);
				base=mix(base,vec3(.85,.427,.055),drip*(.37+.50*edge));
				rough=.19+.20*speck-drip*.14;
				gloss=.61+drip*.26;
				relief=(speck-.5)*mix(.004,.0015,drip);
				lamp=vec3(.026,.010,.001)*macro+vec3(.075,.044,.006)*drip*edge;
			} else if (tag<.24) {
				// Raw comb is porous; freshly filled cells get a thin glossy
				// layer on the inner wall instead of lacquer on every face.
				float inside=1.0-smoothstep(.151,.178,tag);
				float glaze=inside*(.42+macro*.45)+rim_wet*.27;
				base=mix(mix(custard,pale_wax,macro),base,.32)*mix(.76,1.072,speck);
				base=mix(base,vec3(.69,.319,.040),inside*.37+rim_wet*.15);
				rough=mix(.67,.17,glaze);
				gloss=mix(.40,.85,glaze);
				relief=(speck-.47)*mix(.015,.007,inside)+rim_wet*.006;
			} else if (tag<.38) {
				// Ripples in the molded hive beads, warm underneath and waxier on top.
				vec2 hex=comb_tiles(panel*1.24);
				float edge=smoothstep(.401,.490,hex.x)*(1.0-smoothstep(.488,.578,hex.x));
				float glazed=smoothstep(.691,.941,band)*mix(.30,.85,macro);
				base=mix(custard,pale_wax,macro*.71)*mix(.83,1.09,speck);
				base=mix(base,base*vec3(.65,.48,.33),edge*.24);
				base=mix(base,amber*1.04,glazed*.25+rim_wet*.33);
				rough=.63-glazed*.22-rim_wet*.11;
				gloss=.41+glazed*.19;
				relief=(speck-.5)*.009-edge*.010+glazed*.010;
			} else if (tag<.53) {
				// The roofs read as dark jade under an amber glaze, not solid gold.
				vec2 tile=v.xz*1.19;
				float grout=smoothstep(.004,.045,min(abs(fract(tile.y)-.5),abs(fract(tile.x+(floor(tile.y)*.5))-.5)));
				float sheen=smoothstep(.41,.84,macro)*(1.0-abs(raw_n.y)*.20);
				base=mix(base*.78,vec3(.127,.094,.046)+base*.54,sheen*.72);
				base*=mix(.57,1.10,grout);
				rough=.49-sheen*.18;
				gloss=.49+sheen*.15;
				relief=.012*grout+(value-.45)*.013;
			} else if (tag<.69) {
				vec2 comb=comb_tiles(panel*2.10);
				float rim=smoothstep(.422,.489,comb.x)*(1.0-smoothstep(.49,.57,comb.x));
				base=mix(custard,pale_wax,macro*.76)*mix(.86,1.10,comb.y);
				base*=mix(1.0,.67,rim);
				base=mix(base,base*vec3(.67,.43,.28),rim_wet*.55);
				rough=.72-rim_wet*.29;
				gloss=.36+rim_wet*.22;
				relief=(value-.45)*.012-rim*.018;
			} else {
				// Leave the center of wooden lanes dry; changes read as rubbed timber.
				base*=vec3(1.08,.87,.72);
				rough=.85;
				relief=(value-.5)*.019;
			}
		}
		ALBEDO=base;
		ROUGHNESS=rough;
		SPECULAR=gloss;
		EMISSION=lamp;
		if(honey_finish) { NORMAL=bump_detail(NORMAL,VERTEX,relief); }
	}
}
