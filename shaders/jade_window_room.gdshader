shader_type spatial;
// An opaque window plane: fake room depth, no transparency sorting,
// scene capture, extra viewport, or per-player camera state.
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform float window_dusk;
uniform sampler2D painted_rooms : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D room_occupants : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 connected_spans = vec3(5.66, 5.28, 5.72);
uniform float activity_preview = -1.0; // negative = normal clock; test only.

varying flat vec2 pane_size;
varying flat vec3 room_seed;
varying flat float room_center;
varying highp vec3 pane_world;

void vertex() {
	pane_size = UV2;
	room_seed = COLOR.rgb;
	room_center = COLOR.a;
	pane_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

float rect_mask(vec2 p, vec2 lo, vec2 hi) {
	vec2 v = max(lo-p,p-hi);
	return 1.0 - smoothstep(-.006,.006,max(v.x,v.y));
}

vec2 room_tile(vec2 uv,float index) {
	vec2 cell=vec2(mod(index,3.),floor(index/3.));
	return (cell+clamp(uv,vec2(.008),vec2(.992)))/vec2(3.,2.);
}
vec2 actor_tile(vec2 uv,float index) {
	vec2 cell=vec2(mod(index,2.),floor(index*.5));
	return (cell+clamp(uv,vec2(.012),vec2(.988)))*.5;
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

void fragment() {
	vec3 wall_normal = normalize(NORMAL);
	vec3 v_up = normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	vec3 v_right = normalize(cross(v_up,wall_normal));
	float facing = abs(dot(wall_normal,VIEW));
	vec2 win = clamp(UV,vec2(.0005),vec2(.9995));
	vec3 eye = -normalize(VIEW);
	// The virtual room is wider than the actual aperture. At oblique
	// angles the same view-ray hits a side wall instead of sliding the art.
	float version = clamp(floor(room_seed.y*4.+.5),0.,4.);
	bool connected = room_center<.999 && version>=2.;
	float span = connected ? (version<2.5 ? connected_spans.x :
		(version<3.5 ? connected_spans.y : connected_spans.z)) : pane_size.x/.74;
	float ray_x = connected ? room_center+(win.x-.5)*pane_size.x/span : .13+win.x*.74;
	vec3 start = vec3(clamp(ray_x,.0005,.9995),.13+win.y*.74,0.);
	float depth_m = mix(1.08,1.35,room_seed.y);
	vec3 dir = vec3(dot(eye,v_right)/max(span,.25),
		dot(eye,v_up)/max(pane_size.y/.74,.22),max(facing,.035)/depth_m);
	vec2 signed_dir = sign(dir.xy) * max(abs(dir.xy),vec2(.0001));
	signed_dir += vec2(1.-abs(sign(dir.x)),1.-abs(sign(dir.y)))*.0001;
	vec2 axis_hit = (step(vec2(0.),dir.xy)-start.xy)/signed_dir;
	float back_hit = 1./dir.z;
	float hit = min(back_hit,min(axis_hit.x,axis_hit.y));
	vec3 p = start+dir*hit;
	// Baked production furniture supplies the back wall; the last
	// atlas tile is the real timber finish shared by the floor and reveals.
	bool side_hit = back_hit>min(axis_hit.x,axis_hit.y);
	vec2 art_uv=room_tile(vec2(p.x,1.-p.y),version);
	if (side_hit) {
		vec2 board_pos=axis_hit.x<axis_hit.y ? vec2(p.z,1.-p.y) : vec2(p.x,p.z);
		art_uv=room_tile(board_pos,5.);
	}
	float pixel=max(length(dFdx(win)),length(dFdy(win)));
	float material_lod=clamp(log2(max(1.0,pixel*370.)),0.,5.);
	vec3 interior=textureLod(painted_rooms,art_uv,material_lod).rgb;
	if (side_hit) {
		interior*=mix(.57,.80,p.z);
	}
	float dusk = smoothstep(.0,1.,window_dusk);
	// Near ledge can hide part of an occupant. Make this a textured
	// piece of the room rather than drawing opaque geometric characters.
	float counter_t=.34/dir.z;
	float ledge=0.;
	if (counter_t<hit) {
		vec2 f=start.xy+dir.xy*counter_t;
		ledge=rect_mask(f,vec2(.13,0.),vec2(.87,.207));
		vec3 oak=textureLod(painted_rooms,room_tile(vec2(f.x,.63-f.y*.36),5.),material_lod).rgb;
		interior=mix(interior,oak*.72,ledge);
	}
	float seed=room_seed.x;
	float time_local=activity_preview>=0. ? activity_preview+seed*4. : TIME+seed*26.;
	float cycle=mod(time_local,26.);
	float enter=smoothstep(4.,6.2,cycle);
	float leave=1.-smoothstep(13.8,16.4,cycle);
	float move_amount=enter*leave*step(.5,abs(version-1.));
	float figure_t=.57/dir.z;
	float shadow=0.;
	if (figure_t<hit && move_amount>.001) {
		vec2 f=start.xy+dir.xy*figure_t;
		float working=smoothstep(7.2,8.1,cycle)*(1.-smoothstep(11.9,13.1,cycle));
		float stride=mix(.04,.54,smoothstep(4.,8.1,cycle));
		stride=mix(stride,.96,smoothstep(12.2,16.4,cycle));
		vec2 q=(f-vec2(stride,.155+.012*sin(time_local*3.7)*(1.-working)))/
			(version>3.5 ? vec2(.32,.40) : vec2(.43,.54));
		vec2 sprite=vec2(q.x+.5,1.-q.y);
		float border=rect_mask(sprite,vec2(.012),vec2(.988));
		float actor_index=max(0.,version-1.);
		vec4 actor=textureLod(room_occupants,actor_tile(sprite,actor_index),material_lod);
		float alpha=actor.a*border*move_amount*(1.-ledge);
		shadow=alpha;
		// Same window light as the real staged furniture, so a lit room
		// brings out fur and cloth rather than a sticker glowing on glass.
		interior=mix(interior,actor.rgb*(.78+.16*f.y),alpha*.94);
	}
	float lamp_wobble = .965+.020*sin(time_local*3.07)+.015*sin(time_local*5.13+seed*TAU);
	float lamp = 1.-smoothstep(.10,.92,length((p.xy-vec2(.54,.66))*vec2(.80,1.1)));
	float lamp_on = mix(.24,.98,dusk)*lamp_wobble*(1.-shadow*.31);
	vec3 day_lit = interior*vec3(.91,1.02,1.18)*(.69+.16*p.y);
	vec3 lamp_tint = version>2.5 ? vec3(1.23,.90,.61) :
		(version>1.5 ? vec3(1.05,.87,.69) : vec3(1.22,.79,.46));
	vec3 lamp_lit = interior*lamp_tint*(.57+.46*lamp)
		+ lamp_tint*vec3(.13,.086,.052)*lamp*lamp_on;
	vec3 lit = mix(day_lit,lamp_lit,.17+.75*dusk);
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
