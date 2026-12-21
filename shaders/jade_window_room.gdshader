shader_type spatial;
// An opaque window plane: fake room depth, no transparency sorting,
// scene capture, extra viewport, or per-player camera state.
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform float window_dusk;
uniform sampler2D painted_rooms : source_color, filter_linear_mipmap, repeat_disable;
uniform float activity_preview = -1.0; // negative = normal clock; test only.

varying flat vec2 pane_size;
varying flat vec3 room_seed;
varying highp vec3 pane_world;

void vertex() {
	pane_size = UV2;
	room_seed = COLOR.rgb;
	pane_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

float rect_mask(vec2 p, vec2 lo, vec2 hi) {
	vec2 v = max(lo-p,p-hi);
	return 1.0 - smoothstep(-.006,.006,max(v.x,v.y));
}

vec3 room_wall(vec2 pos, float face, float depth) {
	float y = floor(pos.y*11.0);
	float seam = smoothstep(.04,.08,fract(pos.y*11.0));
	float worn = .5+.5*sin(pos.x*17.0+sin(y*1.39));
	vec3 palette = mix(vec3(.12,.086,.051),vec3(.45,.29,.145),worn*.52+seam*.14);
	if (face<.5) {
		float beam = rect_mask(pos,vec2(.10,.72),vec2(.90,.79));
		return mix(palette*vec3(1.24,1.14,1.03),vec3(.12,.072,.045),beam) * (1.0-depth*.42);
	}
	return palette*(.78+.11*seam);
}

float glass_hash(highp vec2 p) {
	highp vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float glass_noise(highp vec2 p) {
	highp vec2 i = floor(p), f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(glass_hash(i),glass_hash(i+vec2(1.,0.)),f.x),
		mix(glass_hash(i+vec2(0.,1.)),glass_hash(i+vec2(1.)),f.x),f.y);
}

float soft_oval(vec2 p, vec2 c, vec2 radius) {
	return 1.0-smoothstep(.91,1.09,length((p-c)/radius));
}

float soft_arm(vec2 p, vec2 a, vec2 b, float r) {
	vec2 ab=b-a;
	float t=clamp(dot(p-a,ab)/max(.0001,dot(ab,ab)),0.,1.);
	return 1.-smoothstep(r-.005,r+.006,length(p-mix(a,b,t)));
}

void fragment() {
	vec3 wall_normal = normalize(NORMAL);
	vec3 v_up = normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	vec3 v_right = normalize(cross(v_up,wall_normal));
	float facing = abs(dot(wall_normal,VIEW));
	vec2 win = clamp(UV,vec2(.0005),vec2(.9995));
	vec3 eye = -normalize(VIEW);
	// The virtual room is wider than the actual aperture. At oblique
	// angles the same view-ray hits a side wall instead of sliding the art.
	vec3 start = vec3(.13+win*.74,0.0);
	float depth_m = mix(1.08,1.35,room_seed.y);
	vec3 dir = vec3(dot(eye,v_right)/max(pane_size.x/.74,.25),
		dot(eye,v_up)/max(pane_size.y/.74,.22),max(facing,.035)/depth_m);
	vec2 signed_dir = sign(dir.xy) * max(abs(dir.xy),vec2(.0001));
	signed_dir += vec2(1.-abs(sign(dir.x)),1.-abs(sign(dir.y)))*.0001;
	vec2 axis_hit = (step(vec2(0.),dir.xy)-start.xy)/signed_dir;
	float back_hit = 1./dir.z;
	float hit = min(back_hit,min(axis_hit.x,axis_hit.y));
	vec3 p = start+dir*hit;
	float version = clamp(floor(room_seed.y*4.+.5),0.,4.);
	vec2 art_uv = vec2(.20*version+.20*clamp(p.x,.008,.992),1.-clamp(p.y,.006,.994));
	vec3 back = texture(painted_rooms,art_uv).rgb;
	vec3 interior = back;
	if (back_hit>min(axis_hit.x,axis_hit.y)) {
		interior = axis_hit.x<axis_hit.y ? room_wall(p.zy,0.,p.z) : room_wall(p.xz,1.,p.z);
	}
	float dusk = smoothstep(.0,1.,window_dusk);
	// A foreground screen and counter sit nearer than the back-wall art.
	float counter_t = .34/dir.z;
	if (counter_t<hit) {
		vec2 f = start.xy+dir.xy*counter_t;
		float counter = rect_mask(f,vec2(.17,.0),vec2(.83,.24));
		float lip = rect_mask(f,vec2(.15,.225),vec2(.85,.257));
		float panels = .78+.2*smoothstep(.04,.13,fract(f.x*7.0));
		interior = mix(interior,vec3(.145,.073,.035)*panels,counter);
		interior = mix(interior,vec3(.37,.19,.078),lip);
	}
	float seed = room_seed.x;
	float time_local = activity_preview>=0. ? activity_preview+seed*4. : TIME+seed*26.;
	float cycle = mod(time_local,26.);
	float enter = smoothstep(4.,6.2,cycle);
	float leave = 1.-smoothstep(13.8,16.4,cycle);
	bool dock = version>1.5 && version<2.5;
	bool bear = version>2.5 && version<3.5;
	bool chick = version>3.5;
	float move_amount = enter*leave*(version<.5 || dock || bear || chick ? 1.0 : 0.0);
	float figure_t = .58/dir.z;
	float shadow = 0.0;
	if (figure_t<hit && move_amount>.001) {
		vec2 f = start.xy+dir.xy*figure_t;
		float working = smoothstep(7.2,8.1,cycle)*(1.-smoothstep(11.9,13.1,cycle));
		float across = dock || bear || chick ?
			mix(mix(.03,.52,smoothstep(4.,8.1,cycle)),.97,smoothstep(12.2,16.4,cycle)) :
			mix(.05,.95,smoothstep(4.,16.4,cycle));
		vec2 q = f-vec2(across,.38+.013*sin(time_local*3.7)*(1.-working));
		float head = soft_oval(q,vec2(.012,.239),vec2(.052,.055));
		float body = soft_oval(q,vec2(.0,.066),vec2(.078,.139));
		float ears = soft_oval(vec2(abs(q.x-.014),q.y),vec2(.030,.292),vec2(.019,.030));
		vec3 coat = vec3(.115,.077,.053);
		vec3 face = coat;
		float arm = 0.;
		float prop = 0.;
		vec3 prop_tint = vec3(.83,.64,.38);
		if (dock) {
			// Wu's curled horns, slate coat, and a hand at the chart.
			vec2 hp = vec2(abs(q.x-.011),q.y);
			ears = soft_oval(hp,vec2(.055,.267),vec2(.034,.042))
				*(1.-soft_oval(hp,vec2(.063,.267),vec2(.017,.024)));
			head=max(head,soft_oval(q,vec2(.052,.223),vec2(.041,.030)));
			vec2 hand = vec2(.082+.069*working,.017+.203*working);
			arm=soft_arm(q,vec2(.058,.14),hand,.022);
			prop=rect_mask(q-hand,vec2(-.027,-.039),vec2(.031,.039))*working;
			coat=vec3(.19,.29,.30);
			face=vec3(.50,.43,.31);
		} else if (bear) {
			// A bundled guest: round bear ears, scarf and a raised mug.
			head=soft_oval(q,vec2(.008,.229),vec2(.066,.065));
			ears=soft_oval(vec2(abs(q.x-.008),q.y),vec2(.048,.279),vec2(.026,.031));
			body=soft_oval(q,vec2(0.,.063),vec2(.102,.150));
			vec2 paw=vec2(.105-.036*working,.015+.151*working);
			arm=soft_arm(q,vec2(.074,.12),paw,.029);
			prop=soft_oval(q,paw+vec2(.018,.030),vec2(.023,.029));
			float scarf=rect_mask(q,vec2(-.075,.145),vec2(.077,.179));
			coat=mix(vec3(.235,.29,.27),vec3(.44,.123,.079),scarf);
			face=vec3(.31,.18,.114);
			prop_tint=vec3(.60,.65,.49);
		} else if (chick) {
			// Round little cadet, bright comb and a quick wing salute.
			head=soft_oval(q,vec2(.014,.175),vec2(.051,.049));
			ears=0.;
			body=soft_oval(q,vec2(-.011,.066),vec2(.076,.085));
			vec2 tip=vec2(.078+.018*working,.070+.112*working);
			arm=soft_arm(q,vec2(.023,.087),tip,.022);
			prop=soft_oval(q,vec2(.036,.223),vec2(.018,.031));
			coat=vec3(.69,.49,.23);
			face=vec3(.78,.61,.28);
			prop_tint=vec3(.61,.18,.13);
		}
		float clip_amount=move_amount*smoothstep(.239,.251,f.y);
		shadow = max(max(head,ears),max(body,arm))*clip_amount;
		interior=mix(interior,coat,max(body,arm)*clip_amount*.93);
		interior=mix(interior,face,max(head,ears)*clip_amount*.94);
		interior=mix(interior,prop_tint,prop*clip_amount*.88);
	}
	float lamp_wobble = .965+.020*sin(time_local*3.07)+.015*sin(time_local*5.13+seed*TAU);
	float lamp = 1.-smoothstep(.10,.92,length((p.xy-vec2(.54,.66))*vec2(.80,1.1)));
	float lamp_on = mix(.24,.98,dusk)*lamp_wobble*(1.-shadow*.31);
	vec3 day_lit = interior*vec3(.91,1.02,1.18)*(.69+.16*p.y);
	vec3 lamp_tint = version>2.5 ? vec3(1.23,.90,.61) :
		(version>1.5 ? vec3(1.05,.87,.69) : vec3(1.22,.79,.46));
	vec3 lamp_lit = interior*lamp_tint*(.57+.46*lamp)
		+ lamp_tint*vec3(.23,.145,.07)*lamp*lamp_on;
	vec3 lit = mix(day_lit,lamp_lit,.17+.75*dusk);
	// A visible shade sits nearer than the painting and swings gently.
	float shade_t = .55/dir.z;
	if (shade_t<hit) {
		vec2 f = start.xy+dir.xy*shade_t;
		vec2 shade_pos = vec2(.715+.012*sin(.87*time_local),.790);
		vec2 l = f-shade_pos;
		float housing = rect_mask(l,vec2(-.037,-.054),vec2(.037,.045));
		float cord = rect_mask(l,vec2(-.003,.038),vec2(.003,.14));
		float silk = rect_mask(l,vec2(-.030,-.044),vec2(.030,.034));
		vec3 silk_color = mix(vec3(.38,.23,.12),vec3(1.24,.73,.28)*lamp_wobble,dusk);
		lit=mix(lit,vec3(.11,.062,.039),max(housing,cord)*.93);
		lit=mix(lit,silk_color,silk*.94);
	}
	// Thin milky glass takes over only at shallow views, keeping the frame
	// crisp and the window readable without mirror-like screen reflections.
	float glancing = 1.-smoothstep(.08,.43,facing);
	float catchlight = exp(-pow((win.y-win.x*.46-.32)*23.,2.))*.035;
	lit = mix(lit,vec3(.21,.28,.32)*mix(1.0,.66,dusk),glancing*.71) + catchlight*(1.-dusk*.66);
	vec2 edge = min(win,1.-win);
	float seal = smoothstep(.013,.070,min(edge.x,edge.y));
	// Glass weather lives ON the pane, not on the moving room picture.
	// Lower towns get river grit; sustained high cold leaves snowy rims.
	float alpine = smoothstep(29.,153.,pane_world.y);
	float river = 1.-smoothstep(-19.,5.,pane_world.y);
	vec2 seed_uv = vec2(glass_hash(floor(pane_world.xz*.39)),seed);
	float blotch = glass_noise(win*vec2(8.,10.)+seed_uv*9.0);
	float grains = glass_noise(win*vec2(53.,40.)+seed_uv*14.0);
	float footprint = max(length(dFdx(win)),length(dFdy(win)));
	grains = mix(grains,.50,smoothstep(.008,.033,footprint));
	float grit = (1.-smoothstep(.018,.205,win.y-(blotch-.46)*.12))
		* (.38+.62*grains) * (.20+.26*river);
	lit = mix(lit,vec3(.225,.163,.107)*mix(1.0,.77,dusk),grit);
	float edge_distance = min(edge.x,edge.y);
	float cold_rim = 1.-smoothstep(.025,.154,edge_distance+(blotch-.52)*.126-win.y*.016);
	float flake = smoothstep(.47,.77,grains*.57+blotch*.43);
	float frost = alpine * cold_rim * (.36+.38*flake);
	lit = mix(lit,mix(vec3(.62,.74,.79),vec3(.38,.39,.35),dusk),frost);
	if (room_seed.z>.5) {
		float strand = glass_noise(vec2(win.x*14.,win.y*2.6)+seed_uv*11.);
		float drip = (1.-smoothstep(.018,.176,win.y-(strand-.40)*.16))
			* smoothstep(.41,.74,blotch*.70+strand*.30);
		float chip = smoothstep(.43,.72,grains*.76+strand*.24);
		float residue = min(.66,drip*(.63+.40*chip))*(1.-frost);
		vec3 honey = mix(vec3(.29,.106,.029),vec3(.63,.39,.102),chip);
		lit = mix(lit,honey*(.86+.32*lamp_on),residue);
	}
	ALBEDO = lit*mix(.56,1.0,seal);
}
