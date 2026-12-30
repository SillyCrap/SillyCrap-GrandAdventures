// One surface for a whole building (scripts/buildings): plaster, timber, lacquer, stone, tiles, brick, snow, lit paper.
// The mesh says what each bit is, so however many pieces a building has, it's one draw. Nothing's a picture laid over
// and over: courses, boards and tiles are worked out where they are, each a bit different, and the dirt, cracks,
// stains and chipped paint lie across them without lining up with anything.
//   COLOR.rgb  its paint          COLOR.a  this piece's own dice (0..1)
//   UV         metres along and across the piece (along the grain; up the slope for tiles)
//   UV2.x      what it is (see KIND in building_maker.gd) + 0.5 if it's out in the weather + 32 x its number, if it can come loose
//   UV2.y      how high up its storey it is: 0 the floor, 1 the eaves. Or, for what hangs: 10 + how much it gives; for what's
//              soft: 20 + how far it sinks (0 where it's held .. 1 on top)
//   (loose snow: UV is where it hides once it's gone, in under the tiles: x metres down, then 4 x which way round, in
//   24ths, + 2 + how far that way. See away() in shape.gd)
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;   // clouds, grit, cracks, grain
uniform float snow : hint_range(0.0, 1.0) = 0.6;
uniform float daylight = 1.0;                                                          // how much of the sky there is over it: 0 deep in a cave
uniform float age : hint_range(0.0, 1.0) = 0.6;             // how knocked about it is
uniform float mud : hint_range(0.0, 1.0) = 0.0;              // splashed up the walls
uniform float mossy : hint_range(0.0, 1.0) = 0.0;             // how damp it is
uniform float jade = 0.0;                                   // 1: there's jadeite in the stone
uniform float ash = 0.0;                                    // 1: that's not snow
uniform float glow = 1.25;                                  // the lit windows
#ifdef HURT                                                  // (only what's been knocked about pays for this: building_hurt.gdshader)
uniform vec4 state[128];                                    // each loose thing: 0 whole .. 1 gone (glass cracks on the way, snow sinks; below 0 it's piled up deeper)
uniform vec4 dents[12];                                     // where somebody's trodden in the snow: x, y, z, how deep (0..1)
uniform vec4 blows[12];                                     // where a pane was hit: x, y, z, the pane's number
varying flat float number;
#endif
#ifdef STRANDS                                               // (ivy.gdshader)
uniform vec4 knots[KNOTS];                            // how far each strand's been pushed (metres), at a quarter, half, three quarters and all the way down
#endif
uniform bool stirred = false;                               // anybody barging about near something that hangs?
uniform vec3 stirs[8];                                      // where (in the world)
uniform vec3 shoves[8];                                     // and which way it's swinging, metres
uniform vec4 bodies[8];                                     // who's pushing through: where, and how wide they are
#ifdef GLASS                                                 // (you can see through it: building_glass.gdshader)
global uniform float window_dusk;                           // 0 day .. 1 lamps lit
#endif
global uniform vec3 wind;                                   // m/s (scripts/wind.gd)
uniform bool plain = false;                                 // phones, and far away: no relief

varying vec3 at;
varying vec3 own;
varying vec3 facing;
varying flat float kind;
varying flat float open;
varying flat float potted;                 // (13: it isn't paint, it's a pot: thrown, and glazed)
varying flat float dice;
varying float high;
varying flat float harm;
varying float sunk;

float h1(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

void vertex() {
	own = VERTEX;
	vec3 spot = MODEL_MATRIX[3].xyz;
	at = VERTEX + fract(vec3(spot.x * 0.137 + spot.z * 0.071, 0.0, spot.z * 0.113)) * 41.0;   // (two of the same don't share their stains)
	facing = NORMAL;
	float code = floor(UV2.x + 0.01); kind = mod(code, 32.0);
	open = fract(UV2.x + 0.01) > 0.3 ? 1.0 : 0.0;
	potted = step(0.1, mod(fract(UV2.x + 0.01), 0.5));
	high = UV2.y;
	dice = COLOR.a;
	harm = 0.0; sunk = 0.0;
#ifdef HURT
	number = floor(code / 32.0 + 0.001);
	if (code > 31.5) {
		int id = int(code / 32.0 + 0.001);
		harm = state[id >> 2][id & 3];
		if (kind == 7.0) {
			float press = harm; float round_ = floor(UV.y * 0.25) * 0.2617994;
			for (int i = 0; i < 12; i++) {
				if (dents[i].w > 0.0) {
					float far = length(own - dents[i].xyz);
					press = max(press, dents[i].w * (1.0 - smoothstep(0.22, 0.85, far)));
				}
			}
			float across = mod(UV.y, 4.0) - 2.0;
			sunk = max(press, 0.0); VERTEX += vec3(sin(round_) * across, -UV.x, cos(round_) * across) * press;
		} else if (harm > 0.9 && !((kind == 8.0 || kind == 16.0 || kind == 27.0) && high < 5.0)) {
			VERTEX = vec3(0.0);                                                    // gone (but not a pane: some of that's stuck in the frame)
		}
	}
#endif
	if (high > 15.0) {                                                              // it's soft: it sinks under whoever's on it, swells up round them, and wobbles
		float give = high - 20.0; high = 0.35;
		if (stirred && give > 0.001) {
			vec3 there = (MODEL_MATRIX * vec4(own, 1.0)).xyz; float down = 0.0; vec2 slope = vec2(0.0);
			for (int i = 0; i < 8; i++) {
				float wide = bodies[i].w * 1.15 + 0.06; float feet = bodies[i].y - bodies[i].w * 1.389; float far = length(there.xz - bodies[i].xz) / wide; float on = 1.0 - smoothstep(0.05, 0.22, feet - there.y);
				if (bodies[i].w > 0.01) { slope -= on * 0.338 * exp(-far * far * 1.3) * (there.xz - bodies[i].xz) / (wide * wide); down += on * step(there.y, bodies[i].y) * (0.13 * exp(-far * far * 1.3) - 0.030 * exp(-(far - 1.9) * (far - 1.9) * 3.0)); }
				vec2 gap = there.xz - stirs[i].xz; float near = exp(-dot(gap, gap) * 1.1) * (1.0 - smoothstep(0.9, 1.8, abs(there.y - stirs[i].y))); down -= shoves[i].y * near * 0.42; slope += shoves[i].y * near * 0.92 * gap;
			}
			VERTEX.y -= clamp(down, -0.16, 0.26) * give; NORMAL = normalize(NORMAL + transpose(mat3(MODEL_MATRIX)) * vec3(slope.x, 0.0, slope.y) * give * 1.6 * max(NORMAL.y, 0.0));
		}
	}
#ifdef STRANDS
	else if (high > 5.0) {                                                         // ivy: 0 where a strand leaves the rock .. 1 its end (scripts/props/ivy_life.gd says where it's been pushed)
		float down = high - 10.0; high = 0.5; int id = int(code / 32.0 + 0.001) - 1; float mine = float(id) * 2.399;
		vec3 there = (MODEL_MATRIX * vec4(own, 1.0)).xyz; float blow = length(wind); vec3 off = vec3(0.0);
		if (id >= 0 && id < STRANDS) {
			float t = clamp(down, 0.0, 1.12) * 4.0; int k = min(int(t), 3); float f = t - float(k); int first = id * 4;
			vec3 b = k > 0 ? knots[first + k - 1].xyz : vec3(0.0); vec3 c = knots[first + k].xyz; vec3 a = k > 1 ? knots[first + k - 2].xyz : (k == 1 ? vec3(0.0) : -c); vec3 d = k < 3 ? knots[first + k + 1].xyz : 2.0 * c - b;
			off = 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);      // (a smooth line through where its four joints are)
			vec3 heading = wind / max(blow, 0.1); float gust = 0.5 + 0.35 * sin(TIME * 1.25 - there.z * 0.62 - there.x * 0.5) + 0.15 * sin(TIME * 2.9 - there.z * 1.7 + mine);      // (a gust goes along it, strand after strand)
			vec3 sway = heading * (min(blow, 9.0) * 0.105 * gust + 0.05) + vec3(-heading.z, 0.0, heading.x) * sin(TIME * (0.95 + 0.25 * sin(mine)) + mine) * (0.06 + 0.022 * blow);
			sway += (heading * sin(TIME * 2.6 + mine * 1.7 - down * 4.2) + vec3(-heading.z, 0.0, heading.x) * cos(TIME * 2.1 + mine - down * 3.6)) * (0.016 + 0.008 * blow);          // (and a wriggle runs down each)
			sway *= pow(clamp(down, 0.0, 1.2), 1.35); sway.y -= dot(sway, sway) * 0.16; off += sway;
		}
		if (kind == 11.0) { float mad = dice * 61.0; float quick = 3.4 + 2.6 * dice; off += (vec3(sin(mad), 0.0, cos(mad)) * sin(TIME * quick + mad) + vec3(0.0, 0.7, 0.0) * sin(TIME * quick * 1.31 + mad * 1.7)) * (0.008 + 0.0065 * min(blow, 9.0)) * (0.68 + 0.32 * sin(TIME * 1.25 - there.z * 0.62 - there.x * 0.5)); }      // every leaf flutters by itself
		VERTEX += transpose(mat3(MODEL_MATRIX)) * off;
	}
#endif
	else if (high > 5.0 && harm < 0.9) {                                                // it hangs: the wind has it, and so does anybody going by
		float give = high - 10.0; high = 0.5;
		mat3 turn = transpose(mat3(MODEL_MATRIX)); vec3 there = (MODEL_MATRIX * vec4(own, 1.0)).xyz;
		vec3 air = wind * mix(0.30, 1.0, open) * mix(0.25, 1.0, daylight);                                    // (indoors it's only a draught)
		float blow = length(air); float when = there.x * 0.37 + there.z * 0.53;
		vec3 off = air * 0.022 * (0.55 + 0.45 * sin(TIME * 0.31 + when)) + normalize(air + vec3(0.001)) * sin(TIME * (1.0 + 0.06 * blow) + when + there.y * 0.4) * (0.035 + 0.016 * blow);
		if (kind == 12.0) { off += vec3(0.35, 0.0, 0.94) * sin(TIME * (3.2 + 0.25 * blow) + own.x * 2.3 + own.z * 2.3 + own.y * 3.0 + when) * (0.018 + 0.008 * blow); }
		if (stirred) {
			for (int i = 0; i < 8; i++) {
				vec3 gap = there - stirs[i]; gap.y *= 0.6;
				off += shoves[i] * exp(-dot(gap, gap) * 0.55);
				vec3 past = there - bodies[i].xyz; float far = length(past.xz);              // leaves (and lanterns) are pushed aside
				off.xz += past.xz / max(far, 0.05) * bodies[i].w * 2.2 * (1.0 - smoothstep(bodies[i].w * 0.4, bodies[i].w * 1.5, far)) * (1.0 - smoothstep(0.7, 1.3, abs(past.y) / (bodies[i].w * 2.0 + 0.01)));
			}
		}
		off *= give;
		if ((kind == 8.0 || kind == 6.0) && give > 0.05) { off.y -= dot(normalize(NORMAL.xz + vec2(0.0001)), off.xz) / give * (kind == 8.0 ? 0.20 : 0.09) * length(NORMAL.xz); }     // (a lantern or a bell tips as it swings)
		off.y -= dot(off, off) * 0.35;
		VERTEX += turn * off;
	}
}

// Courses of blocks: how far (metres) to the nearest joint, and that block's own dice. Rows and lengths wander.
vec2 courses(vec2 p, float tall, float lengthy, float ragged, out float row) {
	float y = p.y / tall + (texture(weather, p * vec2(0.13, 0.05)).r - 0.5) * ragged;
	row = floor(y);
	float mine = lengthy * mix(0.72, 1.4, h1(row + 3.7));
	float x = p.x / mine + h1(row * 1.7) * 9.0 + (texture(weather, vec2(p.x * 0.11, row * 0.37)).r - 0.5) * ragged * 1.6;
	float col = floor(x); float fx = x - col; float fy = y - row;
	float id = h2(vec2(col, row));
	if (id > 0.72 && ragged > 0.0) {                               // now and then two short ones in place of a long
		float cut = 0.32 + 0.36 * fract(id * 17.0);
		if (fx < cut) { fx = fx / cut * 0.999; mine *= cut; id = fract(id * 7.31); }
		else { fx = (fx - cut) / (1.0 - cut); mine *= 1.0 - cut; id = fract(id * 3.17); }
	}
	return vec2(min(min(fx, 1.0 - fx) * mine, min(fy, 1.0 - fy) * tall), id);
}

// Stones as they come: how far (metres) to the nearest gap, and that stone's own dice.
vec2 stones(vec2 p, vec2 size) {
	vec2 q = p / size; vec2 cell = floor(q); float one = 9.0; float two = 9.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y)); float dice_ = h2(c + 3.1);
			vec2 d = (c + vec2(0.5) + (vec2(dice_, fract(dice_ * 7.77)) - 0.5) * 0.80 - q) * size; float far = max(length(d), max(abs(d.x), abs(d.y)) * 1.12) - size.y * 0.22 * fract(dice_ * 3.3);
			if (far < one) { two = one; one = far; id = fract(dice_ * 5.71); } else if (far < two) { two = far; }
		}
	}
	return vec2((two - one) * 0.5, id);
}

void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	vec3 n = normalize(facing);
	vec3 a = abs(n);
	vec2 p = a.y > max(a.x, a.z) ? at.xz : (a.x > a.z ? at.zy : at.xy);            // the flat of it, in metres
	float px = max(length(dFdx(own)), length(dFdy(own)));                          // metres to a pixel
	float close = 1.0 - smoothstep(0.012, 0.05, px);
	float mid = 1.0 - smoothstep(0.05, 0.22, px);

	vec4 broad = texture(weather, p * 0.115 + vec2(at.y * 0.03, 0.0));             // stains, metres across
	vec4 fine = texture(weather, p * 0.61 + 0.37);
	float grit = mix(0.5, texture(weather, p * 1.9).g, close);
	vec3 col = paint;
	float relief = 0.0;                                                            // metres in or out
	float rough = 0.86; float metal = 0.0; vec3 light = vec3(0.0);
	float wall = 1.0 - smoothstep(0.35, 0.75, a.y);                                // upright?
	float low = (1.0 - smoothstep(0.0, 0.24, high + (broad.r - 0.5) * 0.22)) * wall;  // splashed from the ground
	float drips = 0.0; float gem = 0.0;

#ifdef GLASS                                                                   // old window glass: not flat, not clean, and frost grows in from the edges of every pane
	float see;
	{
		bool round_ = UV.x > 2.0; vec2 uv = round_ ? UV - 4.0 : UV; vec2 each = abs(abs(uv) * 2.0 - 1.0); float rim = round_ ? length(uv) : max(each.x, each.y) * 0.62 + 0.38 * min(length(each), 1.3) - 0.10 * uv.y;
		float ice = texture(weather, p * 0.83 + dice).r; vec2 bent = p + (ice - 0.5) * 0.22; float fern = 1.0 - abs(texture(weather, bent * 3.1 + dice * 3.0).r - 0.5) * 5.0; fern = max(fern, 1.0 - abs(texture(weather, bent.yx * 7.3 + 0.3).r - 0.5) * 6.0) * 0.6 + 0.4 * clamp(fern, 0.0, 1.0); fern = clamp(fern, 0.0, 1.0);
		float frost = smoothstep(0.70, 1.16, rim + (ice - 0.5) * 0.70 + (fern - 0.5) * 0.34); frost *= 0.55 + 0.45 * fern;
		float across = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0); vec2 slide = p + VIEW.xy * 0.55; float sheen = smoothstep(0.54, 0.62, texture(weather, vec2(dot(slide, vec2(0.33, 0.16)) + dice, 0.31)).r) * (0.6 + 0.4 * fine.r); float smear = smoothstep(0.45, 0.80, fine.r);
		col = mix(vec3(0.30, 0.38, 0.40), vec3(0.74, 0.83, 0.93), max(frost, sheen * 0.7)); see = clamp(0.08 + 0.10 * smear + 0.55 * across + 0.20 * sheen, 0.0, 1.0); rough = mix(0.05, 0.62, frost); relief = broad.r * 0.05 + ice * 0.012;
		if (open > 0.5) {                                                          // from outside: whoever's in has the fire going
			float warm = mix(0.52, 0.66, window_dusk) * (0.80 + 0.30 * broad.r - 0.22 * uv.y); light = mix(vec3(1.0, 0.47, 0.13), vec3(1.0, 0.60, 0.24), clamp(warm, 0.0, 1.0)) * warm; see = max(see, mix(0.52, 0.46, window_dusk)); see = mix(see, 0.88, frost); light += vec3(0.20, 0.24, 0.30) * frost * (1.0 - window_dusk);
		} else {                                                                   // from in here: the daylight in the frost
			light = vec3(0.50, 0.62, 0.80) * (frost * 0.62 + sheen * 0.10) * (1.0 - 0.92 * window_dusk); see = mix(see, 0.84, frost);
		}
	}
#else
	if (kind < 1.5) {                                                              // 0 lacquer, 1 bare timber
		vec2 uv = UV + dice * vec2(23.0, 7.0);
		float grain = texture(weather, uv * vec2(0.33, 0.62)).a;
		float hairs = texture(weather, uv * vec2(0.9, 2.3)).a;
		float line = smoothstep(0.0, 0.055, abs(grain - 0.47));                     // figure in the wood
		float split = smoothstep(0.0, 0.10, abs(texture(weather, uv * vec2(0.21, 1.1) + 0.5).a - 0.5) + (1.0 - fine.r) * 0.16);
		vec3 bare = (kind > 0.5 ? paint : vec3(0.23, 0.135, 0.075)) * (0.86 + 0.50 * grain + 0.20 * (hairs - 0.5) * mid);
		bare *= mix(1.0, 0.62 + 0.38 * line, 0.75 * mid) * mix(1.0, 0.35 + 0.65 * split, age * mid);
		float grey = smoothstep(0.42, 0.85, broad.r + (dice - 0.5) * 0.4) * age;      // sun and rain bleach it
		bare = mix(bare, vec3(dot(bare, vec3(0.33))) * vec3(1.12, 1.06, 0.98), grey * 0.55);
		bare *= 0.84 + 0.32 * dice;
		if (kind > 0.5) {
			col = bare; relief = (grain * 0.004 + line * 0.0016 + split * 0.003);
		} else {
			float chip = smoothstep(0.68, 0.74, fine.r * 0.62 + grain * 0.30 + (1.0 - fine.b) * 0.25 + low * 0.24 + (age - 0.6) * 0.3);
			vec3 coat = paint * (0.80 + 0.30 * broad.r + 0.10 * (grain - 0.5) + 0.08 * (grit - 0.5));
			coat = mix(coat, coat * vec3(1.15, 0.86, 0.80) + 0.012, smoothstep(0.55, 0.9, broad.r) * 0.5);    // faded
			col = mix(coat, bare * 1.15, chip * mid);
			relief = (1.0 - chip) * 0.0016 + grain * 0.0007;
			rough = mix(0.44 + 0.2 * broad.r, 0.88, chip);
		}
		col *= 1.0 - 0.18 * low;
	} else if (kind > 27.5 && kind < 28.5) {                                       // 28 a lily pad (UV: where on it, -1..1)
		float out_ = length(UV); float way = atan(UV.x, UV.y) / 6.2831853; float room = clamp(out_ * 0.42 / max(px, 0.0005) * 0.012, 0.0, 1.0);         // (the veins run together in the middle, and far off)
		float vein = abs(fract(way * 15.0 + 0.03 * sin(out_ * 9.0 + dice * 6.0)) - 0.5) * 2.0; float ridge = smoothstep(1.0 - 0.10 / (0.3 + out_ * 2.0), 1.0, vein) * smoothstep(0.10, 0.28, out_) * room;
		float fork = abs(fract(way * 30.0 + 0.5 * smoothstep(0.55, 1.0, out_) + 0.25) - 0.5) * 2.0; float twig = smoothstep(0.93, 1.0, fork) * smoothstep(0.55, 0.75, out_) * room * close;
		col = paint * (0.64 + 0.34 * fine.r + 0.34 * broad.r) * (0.78 + 0.44 * dice) * (0.96 + 0.08 * grit); col *= 1.0 - 0.22 * (1.0 - abs(vein * 2.0 - 1.0)) * room; col = mix(col, paint * vec3(1.55, 1.40, 1.05), 0.60 * ridge + 0.22 * twig); col = mix(col, paint * vec3(1.35, 1.25, 0.85), (1.0 - smoothstep(0.02, 0.15, out_)) * 0.8);
		col = mix(col, vec3(0.19, 0.060, 0.030) * (0.7 + 0.6 * fine.r), smoothstep(0.88 - 0.12 * fine.r, 1.0, out_) * 0.70);
		float bite = smoothstep(0.66, 0.80, fine.b * 0.45 + broad.r * 0.60); col = mix(col, vec3(0.23, 0.15, 0.045), bite * 0.40 * age);
		relief = ridge * 0.008 + twig * 0.003 + fine.r * 0.004; rough = 0.34 + 0.3 * broad.r;
	} else if (kind > 28.5 && kind < 29.5 && open < 0.5) {                         // 29 from the inside: the same clay with nothing on it. Smoothed by hand, in sweeps, with chopped straw in it, and smoked golden by now
		vec2 sweep = p * 1.15 + vec2(broad.r, fine.g) * 0.25; vec2 c = floor(sweep); vec2 f = fract(sweep) - 0.5; float d = h2(c + 5.0); vec2 hub = f - (vec2(fract(d * 7.1), fract(d * 17.3)) - 0.5) * 0.8 + vec2(0.0, 0.9); float arc_ = length(hub); float comb = texture(weather, vec2(arc_ * 0.55 + d, atan(hub.x, hub.y) * 0.05)).a;
		vec3 clay = mix(paint, vec3(0.52, 0.37, 0.20), 0.62); col = clay * (0.80 + 0.20 * comb + 0.16 * fine.r) * (0.90 + 0.18 * broad.r) * (0.95 + 0.10 * grit);
		vec2 g = p * 26.0; vec2 gc = floor(g); float sd = h2(gc + 9.0); float sa = sd * 21.0; vec2 sv = fract(g) - 0.5; vec2 sr = vec2(cos(sa) * sv.x + sin(sa) * sv.y, cos(sa) * sv.y - sin(sa) * sv.x); float fleck = step(0.80, fract(sd * 5.7)) * (1.0 - smoothstep(0.03, 0.06, abs(sr.y))) * (1.0 - smoothstep(0.26, 0.40, abs(sr.x))) * close;
		col = mix(col, vec3(0.66, 0.50, 0.24), fleck * 0.75); float crack = texture(weather, p * 0.27 + vec2(0.13, 0.61)).b; col *= mix(1.0, 0.72 + 0.28 * crack, 0.5 * mid); col *= mix(1.0, 0.72, smoothstep(1.3, 2.7, own.y));      // (blacker towards the roof, from the smoke)
		relief = comb * 0.006 + fine.r * 0.006 + crack * 0.002 + fleck * 0.001; rough = 0.94;
	} else if (kind > 28.5 && kind < 29.5) {                                       // 29 clay daubed to look like a toad: round spots with a pale edge, a paler belly, and warts
		vec2 bent = p + (vec2(texture(weather, p * 0.83).r, texture(weather, p.yx * 0.83 + 0.4).r) - 0.5) * 0.26; float near_ = 9.0;
		for (int k = 0; k < 2; k++) {
			float every = k == 0 ? 0.92 : 0.43; vec2 g = bent / every + float(k) * 7.3; vec2 c0 = floor(g);
			for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) { vec2 c = c0 + vec2(float(x), float(y)); float d_ = h2(c + 1.7); vec2 mid_ = c + vec2(0.5) + 0.42 * (vec2(fract(d_ * 13.1), fract(d_ * 29.7)) - 0.5); near_ = min(near_, (length((g - mid_) * vec2(0.86, 1.0)) - (d_ > 0.42 ? 0.17 + 0.20 * fract(d_ * 5.3) : -1.0)) * every); } }
		}
		float soft_ = max(0.022, px * 1.2); float spot = 1.0 - smoothstep(-soft_, soft_, near_); float ring_ = smoothstep(0.0, soft_ * 1.6, near_) * (1.0 - smoothstep(0.05, 0.11, near_));
		vec2 q = p * 6.4; vec2 cell = floor(q); float die = h2(cell + 3.3); vec2 mid_ = fract(q) - 0.5 - 0.44 * (vec2(h2(cell), h2(cell + 7.7)) - 0.5); float wart = (1.0 - smoothstep(0.02, 0.10 + 0.16 * fract(die * 9.0), length(mid_))) * step(0.48, die) * mid;
		col = paint * (0.80 + 0.26 * fine.r + 0.22 * broad.r) * (0.95 + 0.10 * grit); col = mix(col, paint * vec3(0.46, 0.50, 0.40) * (0.85 + 0.3 * fine.r), spot * 0.78); col = mix(col, paint * vec3(1.30, 1.24, 1.0), ring_ * 0.40);
		col = mix(col, paint * vec3(1.40, 1.32, 1.10), (1.0 - smoothstep(0.05, 0.50, high + (broad.r - 0.5) * 0.3)) * wall * 0.50); col *= 1.0 + 0.20 * wart;
		float crack = texture(weather, p * 0.27 + vec2(0.13, 0.61)).b; col *= mix(1.0, 0.70 + 0.30 * crack, 0.55 * age * mid);
		relief = wart * 0.014 + fine.r * 0.009 + crack * 0.003; rough = 0.58 + 0.25 * broad.r;
	} else if (kind > 29.5 && kind < 30.5) {                                       // 30 a tongue (UV: how far across, in metres, and along)
		vec2 q = UV * 26.0; vec2 cell = floor(q); vec2 mid_ = fract(q) - 0.5 - 0.5 * (vec2(h2(cell), h2(cell + 5.1)) - 0.5); float bud_ = (1.0 - smoothstep(0.10, 0.34, length(mid_))) * close; float groove = exp(-UV.x * UV.x * 420.0);
		col = paint * (0.82 + 0.22 * fine.r + 0.20 * broad.r); col = mix(col, paint * vec3(0.62, 0.42, 0.48), groove * 0.65); col = mix(col, paint * vec3(1.25, 1.18, 1.16), smoothstep(0.28, 0.62, abs(UV.x)) * 0.35); col *= 1.0 + 0.22 * bud_;
		relief = bud_ * 0.004 - groove * 0.010 + fine.r * 0.004; rough = 0.24 + 0.22 * fine.r;
	} else if (kind > 30.5) {                                                      // 31 what's in a jar: gold where there's little of it to look through, amber through the middle, with air in it. (UV: up it and round it, metres; its paint is the gold)
		float face = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0); vec3 thick = paint * paint * vec3(0.95, 0.75, 0.4) * (0.75 + 0.5 * dice); vec3 thin = mix(paint, vec3(1.0, 0.66, 0.18), 0.35);
		col = mix(thick, thin, pow(1.0 - face, 1.4) * 0.85); float lees = smoothstep(0.55, 0.0, broad.r + UV.x * 9.0 - 0.25) * step(0.72, dice); col = mix(col, vec3(0.80, 0.62, 0.32), lees * 0.55);
		float air = 0.0; float ring = 0.0; for (int i = 0; i < 2; i++) { float f = i == 0 ? 62.0 : 118.0; vec2 q = UV * f + dice * 31.0; vec2 c = floor(q); float d = h2(c + float(i) * 17.0); float some = step(0.80, d); vec2 off = (vec2(fract(d * 7.7), fract(d * 13.3)) - 0.5) * 0.4; float far = length(q - c - 0.5 - off) / (0.10 + 0.22 * fract(d * 31.0)); air = max(air, some * smoothstep(1.0, 0.55, far)); ring = max(ring, some * smoothstep(0.45, 0.85, far) * smoothstep(1.15, 0.9, far)); }
		air *= close; ring *= close; col = mix(col, thin * 1.25, air * 0.7) * (1.0 - 0.45 * ring); vec3 way = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; float lens = pow(clamp(dot(way, normalize(vec3(-0.55, 0.0, -0.83))) * 0.5 + 0.5, 0.0, 1.0), 5.0);      // (the light from the window comes out on the far side of it)
		light = col * 0.20 + thin * lens * 0.42 + vec3(1.0, 0.85, 0.55) * air * 0.05; rough = 0.22;
	} else if (kind < 2.5) {                                                       // 2 lime plaster over brick
		float trowel = fine.r * 0.6 + texture(weather, p * vec2(0.9, 1.4) + 0.2).r * 0.4;
		col = paint * (0.92 + 0.20 * trowel) * (0.97 + 0.07 * grit);
		col = mix(col, col * vec3(0.90, 0.84, 0.72), smoothstep(0.45, 0.8, broad.r) * 0.75 * age);          // yellowed
		float crack = texture(weather, p * 0.27 + vec2(0.13, 0.61)).b;
		float where_ = smoothstep(0.35, 0.6, texture(weather, p * 0.07 + 0.31).r + age * 0.15);
		col *= mix(1.0, 0.55 + 0.45 * crack, where_ * mid * (0.35 + age * 0.65));
		drips = texture(weather, vec2(p.x * 0.55, p.y * 0.035)).g * smoothstep(0.35, 0.95, high) * age * wall;  // run down from the eaves
		col *= 1.0 - 0.20 * smoothstep(0.45, 0.9, drips);
		float gone = smoothstep(0.735, 0.755, broad.r * 0.40 + fine.r * 0.30 + (1.0 - high) * 0.26 + (age - 0.6) * 0.30);
		float r; vec2 b = courses(p, 0.085, 0.27, 0.0, r);
		vec3 brick = mix(vec3(0.27, 0.115, 0.07), vec3(0.36, 0.19, 0.12), b.y) * (0.75 + 0.5 * grit);
		brick = mix(vec3(0.36, 0.32, 0.27), brick, smoothstep(0.004, 0.011, b.x));
		float lip = smoothstep(0.705, 0.735, broad.r * 0.40 + fine.r * 0.30 + (1.0 - high) * 0.26 + (age - 0.6) * 0.30) * (1.0 - gone);
		col = mix(col * (1.0 - 0.18 * lip), brick, gone * wall * mid);
		relief = (1.0 - gone) * 0.014 + trowel * 0.004 + crack * 0.003 * where_ + gone * smoothstep(0.003, 0.014, b.x) * 0.006;
		col = mix(col, col * vec3(0.72, 0.64, 0.54), low * 0.8 * age);                                         // splashed, not filthy
		rough = 0.93;
	} else if (kind < 3.5) {                                                       // 3 walling stone, in courses
		float r; vec2 b = courses(p, 0.31, 0.62, 0.5, r);
		float joint = smoothstep(0.006, 0.026 + 0.012 * fine.r, b.x + (grit - 0.5) * 0.010);
		vec3 stone = mix(mix(vec3(0.86, 0.93, 1.06), vec3(1.10, 1.0, 0.84), fract(b.y * 5.3)), vec3(1.0), 0.35) * paint * mix(0.62, 1.28, b.y);
		stone *= 0.76 + 0.34 * fine.r + 0.20 * (grit - 0.5);
		stone *= 0.55 + 0.45 * texture(weather, p * 0.33 + b.y * 3.0).b;                                       // each block's own cracks
		stone *= 0.88 + 0.20 * smoothstep(0.02, 0.07, b.x);
		col = mix(paint * vec3(0.34, 0.33, 0.30), stone, joint);
		float moss = smoothstep(0.56, 0.74, broad.r * 0.55 + (1.0 - joint) * 0.26 + fine.r * 0.22 + low * 0.1) * open;
		col = mix(col, vec3(0.085, 0.115, 0.045) * (0.7 + 0.6 * grit), moss * 0.42 * age);
		relief = joint * 0.022 + smoothstep(0.02, 0.10, b.x) * 0.010 + fine.r * 0.010 + b.y * 0.008; gem = jade * joint * step(0.84, fract(b.y * 11.3));
	} else if (kind < 4.5) {                                                       // 4 roof tiles
		float column = UV.x; float course = UV.y / 0.23 + 0.5 * step(0.5, fract(floor(column) * 0.5)) * 0.0;
		float lane = fract(column); float across = abs(lane - 0.5) * 2.0;             // 0 on the round tile, 1 in the gutter
		float lap = fract(course); vec2 tile = vec2(floor(column), floor(course));
		float mine = h2(tile + 5.0); float old = h2(tile * 1.7 + 40.0);
		col = paint * mix(0.70, 1.26, mine) * (0.84 + 0.30 * fine.r) * (0.93 + 0.14 * grit);
		col = mix(col, col * vec3(0.62, 0.60, 0.62), step(0.93, old));                                         // a newer one, a scorched one
		col = mix(col, col * vec3(1.32, 1.20, 1.04), step(old, 0.05));
		float butt = smoothstep(0.0, 0.10, lap);                                                             // the edge of the tile above
		col *= mix(1.0, 0.42 + 0.58 * butt, mid) * mix(1.0, 0.55, pow(across, 3.0));
		col *= 1.0 + 0.16 * smoothstep(0.75, 1.0, lap) * mid;
		float moss = smoothstep(0.58, 0.78, broad.r * 0.6 + across * 0.16 + fine.r * 0.28);
		col = mix(col, vec3(0.105, 0.125, 0.055) * (0.6 + 0.7 * grit), moss * 0.36 * age);
		col *= 1.0 - 0.18 * smoothstep(0.5, 0.9, texture(weather, vec2(column * 0.09, UV.y * 0.03)).g) * age;   // streaks
		relief = (1.0 - lap) * 0.020 + (1.0 - across * across) * 0.012 + mine * 0.005;
		rough = 0.62 + 0.2 * broad.r;
	} else if (kind < 5.5) {                                                       // 5 grey brick
		float r; vec2 b = courses(p, 0.082, 0.27, 0.0, r);
		float joint = smoothstep(0.003, 0.010, b.x + (grit - 0.5) * 0.004);
		vec3 brick = paint * mix(0.70, 1.25, b.y) * (0.80 + 0.32 * fine.r) * (0.9 + 0.2 * grit);
		col = mix(paint * 1.35, brick, mix(1.0, joint, mid));
		col *= 1.0 - 0.45 * low; col *= 0.6 + 0.4 * fine.b;
		relief = joint * 0.007 + b.y * 0.003;
	} else if (kind < 6.5) {                                                       // 6 gilding
		col = paint * (0.70 + 0.55 * fine.r) * mix(1.0, 0.45, smoothstep(0.6, 0.85, broad.r) * age);
		rough = 0.34 + 0.25 * fine.r; metal = 0.35; relief = grit * 0.001;
	} else if (kind < 7.5) {                                                       // 7 lying snow
		float hollow = texture(weather, p * 0.31).r; float ripple = texture(weather, p * vec2(0.75, 0.42)).r;
		col = mix(vec3(0.60, 0.71, 0.87), vec3(0.90, 0.93, 0.97), 0.28 + 0.52 * hollow + 0.35 * ripple);
		if (ash > 0.5) { col = mix(vec3(0.070, 0.066, 0.063), vec3(0.215, 0.203, 0.192), 0.15 + 0.5 * hollow + 0.4 * ripple); }
		col *= 0.965 + 0.06 * grit;
		relief = hollow * 0.030 + ripple * 0.016 + grit * 0.0016;
		rough = 0.9 - 0.18 * step(0.93, grit) * close;
		float torn = smoothstep(0.03, 0.4, sunk) * (1.0 - smoothstep(0.75, 1.0, sunk));       // the broken edge: blue in the cracks, crumbly
		col = mix(col, vec3(0.50, 0.63, 0.82) * (0.7 + 0.5 * fine.r), torn * 0.55); relief += torn * (grit * 0.02 + fine.r * 0.03);
	} else if (kind < 8.5) {                                                       // 8 paper with a light behind it
		float even = 0.62 + 0.55 * texture(weather, p * 0.21 + dice).r;
		float fibre = 0.93 + 0.14 * texture(weather, p * vec2(1.7, 0.9)).a;
		col = paint * vec3(0.55, 0.42, 0.26) * fibre; light = pow(paint, vec3(1.35)) * vec3(0.92, 0.50, 0.17) * even * fibre * glow; rough = 0.95;
	} else if (kind < 9.5) {                                                       // 9 ice
		col = paint * (0.85 + 0.3 * fine.r); rough = 0.12; light = paint * 0.06;
	} else if (kind < 10.5) {                                                      // 10 one dressed slab: steps, kerbs, plinths
		vec2 q = p + dice * vec2(13.0, 29.0);
		float cloud = texture(weather, q * 0.23).r; float crack = texture(weather, q * 0.31).b;
		col = paint * mix(0.80, 1.16, dice) * (0.74 + 0.40 * cloud + 0.16 * (grit - 0.5));
		col *= mix(1.0, 0.40 + 0.60 * crack, 0.85 * mid);
		col = mix(col, vec3(0.085, 0.11, 0.045), smoothstep(0.62, 0.84, cloud * 0.5 + fine.r * 0.45) * 0.30 * age * open);
		col *= 1.0 - 0.22 * low;
		relief = cloud * 0.010 + crack * 0.004 + grit * 0.0012;
	} else if (kind < 11.5) {                                                      // 11 leaves
		col = paint * mix(0.62, 1.35, dice) * (0.8 + 0.4 * fine.r); rough = 0.7; light = col * 0.10;
	} else if (kind < 12.5 && UV.x > 100.0) {                                      // 12 again, but a reed mat (UV from 200 up): flat reeds, over two and under two, and no two the same yellow
		vec2 t = (UV - 200.0) / 0.0135; vec2 cell = floor(t); vec2 f = fract(t) - 0.5; float side = step(1.5, mod(cell.x + cell.y, 4.0)); float reed = side > 0.5 ? h1(cell.y + 3.0) : h1(cell.x + 77.0); float along = side > 0.5 ? t.x : t.y; float over = side > 0.5 ? f.y : f.x; float near = 1.0 - smoothstep(0.0028, 0.0085, px);
		float round_ = 1.0 - 3.4 * over * over; float turn = mod(cell.x + cell.y, 2.0) + (side > 0.5 ? f.x : f.y) + 0.5; float dip = smoothstep(0.0, 0.45, turn) * smoothstep(2.0, 1.55, turn); float vein = texture(weather, vec2(along * 0.012, reed * 7.0)).a;
		vec3 tone = mix(paint * vec3(0.72, 0.66, 0.50), paint * vec3(1.18, 1.10, 0.90), reed); tone = mix(tone, vec3(0.24, 0.22, 0.09), step(0.86, fract(reed * 7.3)) * 0.55);
		vec2 big = (UV - 200.0) / vec2(0.108, 0.108); float check = mod(floor(big.x) + floor(big.y), 2.0);
		col = mix(paint * 0.74, tone * (0.42 + 0.62 * round_ * dip) * (0.86 + 0.28 * vein), near) * (0.90 + 0.14 * check) * (0.88 + 0.22 * broad.r); relief = (round_ * 0.5 + dip) * 0.0016 * near; rough = 0.82;
	} else if (kind < 12.5) {                                                      // 12 woven cloth: over, under, over; and it creases
		float near = 1.0 - smoothstep(0.0018, 0.0050, px); vec2 t = UV * 105.0; vec2 f = fract(t) - 0.5; float over = mod(floor(t.x) + floor(t.y), 2.0);
		float thread = 1.0 - 3.2 * (over > 0.5 ? f.y * f.y : f.x * f.x); float slub = h1(over > 0.5 ? floor(t.y) : floor(t.x) + 61.0); float crease = texture(weather, UV * 0.47 + dice * 5.0).r; float worn = smoothstep(0.50, 0.80, broad.g * 0.6 + fine.r * 0.45);
		col = paint * mix(1.0, (0.60 + 0.52 * thread) * (0.86 + 0.28 * slub), near) * (0.68 + 0.34 * smoothstep(0.25, 0.70, crease) + 0.18 * broad.r) * (0.93 + 0.14 * texture(weather, UV * vec2(0.35, 5.0) + dice).a);
		col = mix(col, vec3(dot(col, vec3(0.33))) * 1.35 + 0.012, (0.10 + 0.32 * worn) * age); relief = crease * 0.020 + fine.r * 0.007 + thread * 0.0010 * near; rough = 0.97;
	} else if (kind < 13.5) {                                                      // 13 glaze, iron, dark places
		col = paint * (0.82 + 0.32 * fine.r); rough = 0.36 + 0.3 * broad.r;
		if (potted > 0.5) {                                                        // stoneware: the potter's fingers in it, glaze that's run and pooled, iron spots, and a bare foot
			float near = 1.0 - smoothstep(0.004, 0.018, px); float wob = at.y + 0.010 * broad.r; float ring = 0.5 + 0.5 * sin(wob * 150.0 + 7.0 * broad.r + 5.0 * fine.r); float step_ = smoothstep(0.10, 0.95, ring); float run_ = texture(weather, vec2(UV.x * 1.9 + dice, UV.y * 0.22)).a; float cloud = texture(weather, p * 0.9 + dice).r;
			float pool = clamp(0.16 * (1.0 - step_) * near + 0.90 * smoothstep(0.35, 0.72, run_ * 0.6 + cloud * 0.4), 0.0, 1.0); vec3 thin = mix(paint, vec3(0.36, 0.19, 0.085), 0.55) * 1.25; vec3 thick_ = paint * vec3(0.50, 0.40, 0.34); col = mix(thin, thick_, pool) * (0.84 + 0.30 * fine.r);
			vec2 g = p * 95.0; vec2 c = floor(g); float d = h2(c); float spot_ = step(0.86, d) * smoothstep(0.30 + 0.12 * fract(d * 9.0), 0.12, length(fract(g) - 0.5 - 0.3 * (vec2(fract(d * 31.0), fract(d * 57.0)) - 0.5))); col = mix(col, vec3(0.045, 0.022, 0.012), spot_ * 0.75 * near);
			float craze = texture(weather, p * 1.7 + 0.4).b; col *= mix(1.0, 0.80 + 0.20 * craze, 0.6 * near); float bare = smoothstep(0.50, 0.56, 0.5 + (0.055 - own.y + 0.03 * run_) * 6.0); vec3 clay = vec3(0.29, 0.165, 0.095) * (0.75 + 0.5 * fine.r); col = mix(col, clay, bare);
			relief = 0.0013 * step_ * near + 0.0016 * run_ + 0.0008 * spot_ * near; rough = mix(mix(0.40, 0.20, pool) + 0.16 * cloud, 0.92, bare);
		}
	} else if (kind > 25.5) {                                                      // 26 hay: stalk over stalk, every which way
		float near = 1.0 - smoothstep(0.004, 0.012, px); float top = 0.0; vec3 c = paint * 0.4;
		for (int i = 0; i < 5; i++) {
			float turn = float(i) * 1.37 + dice * 6.0 + (broad.r - 0.5) * 2.2; vec2 q = vec2(cos(turn) * UV.x + sin(turn) * UV.y, cos(turn) * UV.y - sin(turn) * UV.x); q.y += 0.05 * sin(q.x * 4.0 + float(i) * 2.0);
			float lane = floor(q.y * 74.0); float one = h1(lane + float(i) * 37.0); float bit = floor(q.x * (1.7 + 2.0 * one) + one * 9.0); float id = h1(bit * 3.1 + lane + float(i) * 11.0); float f = abs(fract(q.y * 74.0) - 0.5) * 2.0;
			float up = step(0.42, id) * (0.30 + 0.70 * fract(id * 9.7)) * (1.0 - 0.55 * f * f); if (up > top) { top = up; c = mix(paint * 0.62, mix(paint * 1.25, vec3(0.62, 0.50, 0.27), 0.45), fract(id * 23.0)); c = mix(c, vec3(0.20, 0.17, 0.05), step(0.90, fract(id * 41.0)) * 0.6); }
		}
		vec3 far_ = paint * (0.55 + 0.55 * texture(weather, UV * vec2(1.1, 4.0)).a); col = mix(far_, c * (0.16 + 0.95 * top), max(near, 0.35)) * (0.78 + 0.36 * broad.r); relief = top * 0.012 * near + fine.r * 0.02; rough = 0.95;
	} else if (kind > 24.5) {                                                      // 25 strands: rope, straw, fur, cane
		float strand = texture(weather, UV * vec2(0.55, 5.5) + dice * 3.0).a; col = paint * (0.62 + 0.60 * strand) * (0.84 + 0.30 * broad.r) * (0.74 + 0.52 * dice); col = mix(col, vec3(dot(col, vec3(0.33))), 0.18 * age); relief = strand * 0.004; rough = 0.96;
	} else if (kind > 23.5) {                                                      // 24 patchwork: whatever was left over, padded, and stitched by hand (or hoof)
		vec2 t = UV / 0.23 + (vec2(broad.r, fine.r) - 0.5) * 0.10; vec2 cell = floor(t); vec2 f = fract(t); float id = h2(cell + floor(dice * 40.0)); float which = fract(id * 13.7); float pick = fract(id * 5.3);
		vec3 scrap = pick < 0.30 ? paint : pick < 0.46 ? vec3(0.42, 0.085, 0.065) : pick < 0.60 ? vec3(0.60, 0.47, 0.30) : pick < 0.74 ? vec3(0.055, 0.14, 0.25) : pick < 0.86 ? vec3(0.10, 0.19, 0.085) : vec3(0.58, 0.33, 0.07);
		vec3 with = pick < 0.46 || pick > 0.60 ? vec3(0.62, 0.52, 0.38) : vec3(0.36, 0.09, 0.07); vec2 g = f * 5.0; float mark = which < 0.28 ? 0.0 : which < 0.48 ? step(0.5, fract(g.x)) : which < 0.68 ? 0.5 * (step(0.5, fract(g.x)) + step(0.5, fract(g.y))) : which < 0.86 ? 1.0 - smoothstep(0.20, 0.30, length(fract(g) - 0.5)) : step(0.6, fract((g.x + g.y) * 0.7));
		float soft_ = 1.0 - smoothstep(0.012, 0.040, px); mark = mix(0.35 * step(0.28, which), mark, soft_); vec2 e = min(f, 1.0 - f); float edge = min(e.x, e.y); float along = e.x < e.y ? f.y : f.x; float seam = smoothstep(0.0, 0.035, edge);
		col = mix(scrap, with, mark * 0.72) * (0.74 + 0.36 * fine.r) * (0.90 + 0.16 * texture(weather, UV * 2.6).a); col *= 0.45 + 0.55 * seam; col = mix(col, vec3(0.62, 0.55, 0.42), (1.0 - smoothstep(0.010, 0.022, abs(edge - 0.075))) * step(0.42, fract(along * 7.0)) * 0.75 * soft_);
		col = mix(col, vec3(dot(col, vec3(0.33))) * 1.15, 0.20 * age); relief = 0.022 * sqrt(clamp(edge * 2.2, 0.0, 1.0)) + fine.r * 0.008; rough = 0.97;
	} else if (kind > 20.5 && kind < 21.5) {                                       // 21 thick wool, knitted: rows of stitches like little ears of wheat
		vec2 t = UV / vec2(0.034, 0.027); float side = abs(fract(t.x) - 0.5) * 2.0; t.y += side * 0.95; float v = fract(t.y); float near = 1.0 - smoothstep(0.0050, 0.0150, px);
		float loop_ = sqrt(max(0.0, 1.0 - pow(abs(side - 0.5) * 2.0, 2.0))) * (0.55 + 0.45 * sin(v * 3.1416)); float fuzz = texture(weather, UV * 3.1).a;
		col = paint * mix(0.86, 0.42 + 0.72 * loop_, near) * (0.88 + 0.22 * fuzz) * (0.78 + 0.34 * broad.r); col = mix(col, vec3(dot(col, vec3(0.33))) * 1.2, 0.14 * age); relief = loop_ * 0.0065 * near + fine.r * 0.008; rough = 1.0;
	} else if (kind > 21.5) {                                                      // 22 a block of rock (UV: how far from its edges, how open to the sky), 23 rock cut flat
		float flat_ = kind < 22.5 ? clamp(UV.x, 0.0, 1.0) : 1.0; float sky = kind < 22.5 ? clamp(UV.y, 0.0, 1.0) : 1.0; float edge = (1.0 - flat_) * (kind < 22.5 ? 1.0 : 0.0);
		vec4 slow = texture(weather, p * 0.043 + dice * 7.0); float crack = texture(weather, p * 0.115 + dice * 3.0).b; float pit = texture(weather, p * 0.83).r;
		col = paint * mix(vec3(0.90, 0.95, 1.04), vec3(1.10, 1.00, 0.84), smoothstep(0.30, 0.70, slow.r)) * mix(0.84, 1.12, dice) * (0.80 + 0.24 * broad.r + 0.18 * fine.r + 0.10 * (grit - 0.5));
		col = mix(col, paint * vec3(0.92, 0.66, 0.40), smoothstep(0.60, 0.82, slow.g * 0.6 + fine.r * 0.4) * 0.22);                    // rust, out of the joints
		float wept = smoothstep(0.50, 0.85, texture(weather, vec2(p.x * 0.11 + dice, p.y * 0.034)).g) * wall; col *= 1.0 - 0.16 * wept * age;   // where the water runs down
		col *= mix(1.0, 0.50 + 0.50 * crack, 0.75) * (1.0 - 0.10 * smoothstep(0.55, 0.75, pit) * mid);
		col *= 1.0 + 0.30 * smoothstep(0.30, 0.95, edge) * (0.5 + 0.8 * fine.r);                                                        // edges, worn pale
		col *= mix(vec3(0.20, 0.17, 0.15), vec3(1.0), sky);
		col = mix(col, vec3(0.115, 0.125, 0.060) * (0.7 + 0.7 * grit), smoothstep(0.60, 0.78, broad.r * 0.45 + fine.r * 0.40 + 0.18 * (1.0 - sky)) * 0.45 * age * open);     // lichen
		relief = broad.r * 0.030 + fine.r * 0.012 + crack * 0.006; rough = 0.93;
		if (kind > 22.5) {                                                         // the marks of the chisel
			float bite = abs(fract((p.x * 0.8 + p.y) * 5.5 + (texture(weather, p * 0.21).r - 0.5) * 1.6) - 0.5); col *= 0.96 + 0.08 * bite; relief += bite * 0.004;
		}
		if (jade > 0.5) {
			float vein = abs(texture(weather, p * vec2(0.050, 0.075) + 0.17 + dice).r - 0.5 + (broad.r - 0.5) * 0.12); float wide = 0.010 + 0.085 * smoothstep(0.45, 0.70, texture(weather, p * 0.021 + 0.6 + dice).r);
			gem = max(1.0 - smoothstep(wide * 0.75, wide, vein), step(0.88, fract(dice * 9.7)) * step(kind, 22.5)) * (0.35 + 0.65 * sky);
		}
	} else if (kind > 19.5) {                                                      // 20 sheets of iron, rusting
		float ridge = abs(fract(UV.x * 2.0) - 0.5) * 2.0; float lap = fract(UV.y / 1.1); float sheet_ = h2(vec2(floor(UV.x * 0.5), floor(UV.y / 1.1)));
		float rust = smoothstep(0.35, 0.75, broad.r * 0.6 + fine.r * 0.35 + (1.0 - lap) * 0.12 + (sheet_ - 0.5) * 0.3);
		col = mix(vec3(0.115, 0.118, 0.125), paint * (0.7 + 0.7 * grit), rust) * mix(0.8, 1.2, sheet_) * (0.72 + 0.35 * ridge); col *= 0.5 + 0.5 * smoothstep(0.0, 0.05, lap);
		relief = ridge * 0.022 + (1.0 - lap) * 0.006; rough = mix(0.45, 0.92, rust); metal = 0.35 * (1.0 - rust);
	} else if (kind > 18.5) {                                                      // 19 rubble: field stones, any shape
		vec2 b = stones(p + (vec2(broad.r, fine.r) - 0.5) * 0.06, vec2(0.46, 0.31)); float joint = smoothstep(0.004, 0.020 + 0.012 * fine.r, b.x + (grit - 0.5) * 0.008);
		vec3 stone = mix(vec3(0.88, 0.94, 1.05), vec3(1.10, 1.0, 0.84), fract(b.y * 5.3)) * paint * mix(0.56, 1.26, b.y) * (0.72 + 0.36 * fine.r + 0.22 * (grit - 0.5));
		stone *= 0.55 + 0.45 * texture(weather, p * 0.41 + b.y * 3.0).b;
		col = mix(paint * vec3(0.20, 0.19, 0.175), stone * (0.72 + 0.28 * smoothstep(0.01, 0.07, b.x)), joint);
		relief = joint * 0.026 + smoothstep(0.0, 0.10, b.x) * 0.034 + fine.r * 0.012; rough = 0.95; gem = jade * joint * step(0.74, fract(b.y * 11.3));
	} else if (kind > 17.5) {                                                      // 18 slates, whatever width they split
		float row; vec2 b = courses(vec2(UV.x * 0.36, UV.y), 0.26, 0.34, 0.12, row); float lap = fract(UV.y / 0.26);
		col = paint * mix(0.62, 1.22, b.y) * mix(vec3(0.92, 0.98, 1.08), vec3(1.10, 1.0, 0.92), fract(b.y * 7.1)) * (0.80 + 0.36 * fine.r) * (0.94 + 0.12 * grit);
		col *= mix(1.0, 0.35 + 0.65 * smoothstep(0.004, 0.022, b.x), mid); relief = b.y * 0.010 + smoothstep(0.0, 0.02, b.x) * 0.012 + (1.0 - lap) * 0.012; rough = 0.66 + 0.2 * broad.r;
		col = mix(col, vec3(0.19, 0.20, 0.12) * (0.6 + 0.8 * grit), smoothstep(0.62, 0.80, broad.r * 0.55 + fine.r * 0.40) * 0.45 * age);          // lichen
	} else if (kind > 16.5) {                                                      // 17 thatch
		vec2 uv = vec2(UV.x * 0.36, UV.y); float straws = texture(weather, vec2(uv.y * 0.22, uv.x * 3.1)).a; float fine_ = texture(weather, vec2(uv.y * 0.55, uv.x * 9.0) + 0.3).a;
		float row = uv.y / 0.55 + (texture(weather, uv * vec2(0.4, 0.1)).r - 0.5) * 0.35; float lap = fract(row);
		col = paint * (0.52 + 0.55 * straws + 0.42 * (fine_ - 0.5) * mid) * mix(0.82, 1.14, h1(floor(row))) * (0.58 + 0.42 * smoothstep(0.0, 0.16, lap));
		col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(1.02, 1.0, 0.94), 0.25 + 0.4 * broad.r); relief = straws * 0.022 + fine_ * 0.008 + (1.0 - lap) * 0.030; rough = 0.98;
	} else if (kind > 15.5) {                                                      // 16 a pane with nobody in behind it
		col = paint * (0.55 + 0.35 * broad.r) * (0.93 + 0.14 * texture(weather, p * vec2(1.7, 0.9)).a); rough = 0.35;
	} else if (kind > 14.5) {                                                      // 15 packed snow: trodden flat, a bit icy
		float tread = texture(weather, p * vec2(0.9, 1.3) + 0.4).r; float scuff = texture(weather, p * 0.42).r;
		col = paint * mix(vec3(0.56, 0.65, 0.78), vec3(0.83, 0.88, 0.94), 0.25 + 0.45 * scuff + 0.40 * tread) * (0.97 + 0.05 * grit);
		relief = tread * 0.020 + scuff * 0.018 + grit * 0.001; rough = mix(0.45, 0.85, tread);
	} else {                                                                       // 14 earth, banked against the wall
		col = paint * (0.55 + 0.75 * fine.r) * (0.8 + 0.4 * grit); relief = fine.r * 0.03 + grit * 0.008; rough = 0.98;
	}
#endif

#ifdef HURT
	if (harm > 0.05 && (kind == 8.0 || kind == 16.0 || kind == 27.0)) {                            // a pane that's been hit
		vec2 uv = UV.x > 2.0 ? UV - 4.0 : UV; float rim = UV.x > 2.0 ? length(uv) : max(abs(uv.x), abs(uv.y));
		float line = 0.0; float edge = 9.0; bool gone = false; bool kept = harm > 0.9;
		for (int i = 0; i < 12; i++) {
			if (abs(blows[i].w - number) > 0.5) { continue; }
			vec3 b = blows[i].xyz - own; vec2 v = -(a.y > max(a.x, a.z) ? b.xz : (a.x > a.z ? b.zy : b.xy));
			// straight cracks out from the blow, thirteen of them at odd angles, and between each two a chord here and there: that's how glass goes
			float seed = fract(number * 0.618 + float(i) * 0.37); float turn_ = 6.2831853 / 13.0; float s = floor(atan(v.y, v.x) / turn_ + 6.5); vec2 share = vec2(-1.0); float at0 = 0.0; float at1 = 0.0;
			for (int k = -1; k <= 1; k++) {                                        // which two is it between?
				float n0 = mod(s + float(k), 13.0); float n1 = mod(n0 + 1.0, 13.0);
				float a0 = (n0 - 6.5 + h1(n0 * 7.3 + seed * 91.0) * 0.76) * turn_; float a1 = (n1 - 6.5 + h1(n1 * 7.3 + seed * 91.0) * 0.76) * turn_;
				vec2 u = vec2(cos(a0), sin(a0)); vec2 w = vec2(cos(a1), sin(a1)); float d = u.x * w.y - u.y * w.x; vec2 q = vec2(v.x * w.y - v.y * w.x, u.x * v.y - u.y * v.x) / d;
				if (q.x >= 0.0 && q.y >= 0.0) { share = q; at0 = n0; at1 = n1; }
			}
			float r = length(v); float near = min(share.x, share.y) * 0.47; float ring = 0.0; float out_ = harm > 0.6 ? 9.0 : 0.40 + 0.75 * h1((share.x > share.y ? at0 : at1) * 3.1 + seed * 40.0);   // (the first crack doesn't get all the way)
			float side_ = near;
			for (int k = 0; k < 5; k++) {
				float R = 0.045 * pow(2.15, float(k)); float r0 = R * (0.72 + 0.6 * h2(vec2(at0, float(k)) + seed * 17.0)); float r1 = R * (0.72 + 0.6 * h2(vec2(at1, float(k)) + seed * 17.0));
				float beyond = share.x / r0 + share.y / r1;
				if (beyond > 1.0) { ring = float(k) + 1.0; }
				if (h2(vec2(at0 + 3.0, float(k)) + seed * 5.0) < (harm > 0.6 ? 0.9 : 0.62)) { side_ = min(side_, abs(1.0 - 1.0 / max(beyond, 0.01)) * r); }
			}
			float mine = h2(vec2(at0, ring) + seed * 29.0); float thin = max(0.0012, px * 0.55);
			line = max(line, (1.0 - smoothstep(thin * 0.6, thin * 1.7, side_)) * step(r, out_) * mix(0.35, 1.0, clamp(0.004 / px, 0.0, 1.0)));
			edge = min(edge, near);
			if (ring < (harm > 0.6 ? 2.0 : 0.5) || (harm > 0.6 && ring < 4.0 && mine < 0.30)) { gone = true; }          // bits already out of it
			if (ring < 3.0 || mine > 0.58 || rim < 0.45) { kept = false; }              // and what's still stuck in the frame when the rest has gone
		}
		if (harm > 0.9 ? !kept : gone) { discard; }
		bool lit = kind == 8.0 && harm < 0.9; rough = 0.22;                         // (white on a dark one, dark on a lit one)
		col = mix(col, lit ? vec3(0.24, 0.13, 0.05) : vec3(0.92, 0.96, 1.0), line * 0.85); light = mix(light, lit ? vec3(0.04, 0.02, 0.0) : vec3(0.46, 0.50, 0.54), line * 0.8);
#ifdef GLASS
		see = max(see, line * 0.9); if (harm > 0.9) { see = max(see, 0.35); }
#endif
		if (harm > 0.9) { light *= 0.10; col = mix(col, vec3(0.60, 0.72, 0.78), 0.65); }          // (there's no light behind it any more)
	}
#endif

	if (gem > 0.01) {                                                              // jadeite: cloudy green, polished, light gets a little way in
		float cloud = texture(weather, p * 0.37 + 0.2).r * 0.6 + fine.r * 0.4; vec3 stone = mix(vec3(0.020, 0.135, 0.070), vec3(0.23, 0.50, 0.33), smoothstep(0.30, 0.75, cloud));
		col = mix(col, stone * (0.9 + 0.2 * grit), gem); rough = mix(rough, 0.24 + 0.2 * fine.r, gem); light += stone * 0.16 * gem;
	}
#ifndef GLASS
	bool lit_ = kind == 8.0 || kind == 16.0 || kind == 7.0 || kind == 11.0 || kind == 31.0;
	if (mossy > 0.02 && !lit_ && kind != 6.0 && kind != 12.0 && kind != 15.0 && kind != 21.0 && kind < 23.5) {                     // green with damp: in the joints, along the foot, and all over a roof
		float up = normalize(MODEL_NORMAL_MATRIX * n).y; bool roof_ = kind == 4.0 || kind > 16.5;
		float grown = smoothstep(0.50, 0.68, broad.r * 0.55 + fine.r * 0.28 + low * 0.30 + max(up, 0.0) * 0.14 + (roof_ ? 0.10 : 0.0) - (kind < 2.5 ? 0.10 : 0.0) + (mossy - 0.8) * 0.25) * open * mossy;
		col = mix(col, mix(vec3(0.055, 0.085, 0.022), vec3(0.135, 0.175, 0.045), fine.r) * (0.7 + 0.6 * grit), grown * 0.82); relief += grown * (0.012 + 0.012 * grit); rough = mix(rough, 0.97, grown); metal *= 1.0 - grown;
		float damp = max(low, smoothstep(0.52, 0.85, texture(weather, vec2(p.x * 0.42, p.y * 0.03) + 0.6).g) * wall * smoothstep(0.2, 0.9, high)) * open * mossy;
		col *= 1.0 - 0.38 * damp; rough = mix(rough, rough * 0.72, damp);
	}
	if (mud > 0.02 && !lit_ && kind < 29.5) {                                                     // and splashed: solid at the bottom, then in spots
		float top = mud * (0.22 + 0.80 * broad.r + 0.30 * fine.r); float splash = (1.0 - smoothstep(top * 0.55, top, own.y)) * open;
		float spots = smoothstep(0.60, 0.70, fine.g * 0.5 + grit * 0.5 + 0.18 * (1.0 - own.y / (mud * 1.7))) * (1.0 - smoothstep(mud * 0.7, mud * 1.7, own.y)) * open;
		float coat = clamp(max(splash, spots * 0.85), 0.0, 1.0); col = mix(col, mix(vec3(0.052, 0.034, 0.019), vec3(0.125, 0.088, 0.052), fine.r * 0.7 + broad.r * 0.3), coat * 0.92);
		rough = mix(rough, 0.55 + 0.4 * broad.r, coat); relief = mix(relief, fine.r * 0.014, coat); metal *= 1.0 - coat;
	}

	// shade under the eaves and at the foot of things, which no light in the game is fine enough to give
	if ((kind < 13.5 || kind > 18.5) && kind != 8.0 && kind != 7.0) {
		col *= mix(1.0, 0.74, smoothstep(0.82, 1.02, high) * wall);
	}
	// a dusting on whatever faces up out in the open, thinning at the edges
	if (snow > 0.02 && kind != 7.0 && kind != 8.0 && kind != 15.0 && kind != 16.0) {
		float up = normalize(MODEL_NORMAL_MATRIX * n).y;
		float lie = smoothstep(0.52, 0.80, up + ((fine.r - 0.5) * 0.45 + (broad.r - 0.5) * 0.35) * (kind > 21.5 ? 1.7 : 1.0)) * smoothstep(0.0, 0.45, snow) * open;
		float blown = wall * open * smoothstep(0.62, 0.92, (1.0 - smoothstep(0.0, 0.12, high)) * 0.7 + fine.r * 0.5) * snow;   // blown against the foot
		float dust = max(lie * (kind == 11.0 ? 0.75 : 0.92), blown * 0.8);
		vec3 white = mix(vec3(0.66, 0.76, 0.90), vec3(0.90, 0.93, 0.97), 0.35 + 0.65 * fine.r); if (ash > 0.5) { white = mix(vec3(0.075, 0.070, 0.066), vec3(0.20, 0.188, 0.178), fine.r); dust *= 0.86; }
		col = mix(col, white, dust); rough = mix(rough, 0.92, dust); metal *= 1.0 - dust; relief = mix(relief, fine.r * 0.012, dust);
	}
#endif
	col = max(col, vec3(0.0)); float grey = dot(col, vec3(0.30, 0.55, 0.15)); col = mix(col * mix(0.62, 1.0, smoothstep(0.0, 0.55, grey)), col, smoothstep(0.45, 0.75, grey));      // (deeper, all but the snow and the plaster: the mountain light washes paint out)
	if (OUTPUT_IS_SRGB) { col = pow(col, vec3(0.4545)); light = pow(max(light, vec3(0.0)), vec3(0.4545)) * 0.72; }      // (all of the above is in linear light; phones want it as it'll be shown)
	ALBEDO = col;
	ROUGHNESS = rough; METALLIC = metal; SPECULAR = mix(0.10, 0.4, open);
	EMISSION = light;
#ifdef GLASS
	ALPHA = see;
#else
	AO = mix(0.40, 1.0, open) * mix(0.22, 1.0, daylight);                                                      // (not much of the sky gets in here: what's indoors is lit by its lamps and its windows)
#endif
	if (!plain && relief != 0.0) {                                                 // raise it: from the heights alone, nothing baked
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 lean = sign(det) * (dFdx(relief) * r1 + dFdy(relief) * r2);
		vec3 bent = normalize(abs(det) * NORMAL - lean * mid);
		NORMAL = normalize(mix(NORMAL, bent, 0.85));
	}
}
