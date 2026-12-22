// One surface for a whole building (scripts/buildings): plaster, timber, lacquer, stone, tiles, brick, snow, lit paper.
// The mesh says what each bit is, so however many pieces a building has, it's one draw. Nothing's a picture laid over
// and over: courses, boards and tiles are worked out where they are, each a bit different, and the dirt, cracks,
// stains and chipped paint lie across them without lining up with anything.
//   COLOR.rgb  its paint          COLOR.a  this piece's own dice (0..1)
//   UV         metres along and across the piece (along the grain; up the slope for tiles)
//   UV2.x      what it is (see KIND in building_maker.gd) + 0.5 if it's out in the weather + 32 x its number, if it can come loose
//   UV2.y      how high up its storey it is: 0 the floor, 1 the eaves. Or, for what hangs: 10 + how much it gives
//   (loose snow: UV is where it hides once it's gone, in under the tiles: x metres down, then 4 x which way round, in
//   24ths, + 2 + how far that way. See away() in shape.gd)
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;   // clouds, grit, cracks, grain
uniform float snow : hint_range(0.0, 1.0) = 0.6;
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
uniform bool stirred = false;                               // anybody barging about near something that hangs?
uniform vec3 stirs[8];                                      // where (in the world)
uniform vec3 shoves[8];                                     // and which way it's swinging, metres
uniform vec4 bodies[8];                                     // who's pushing through: where, and how wide they are
global uniform vec3 wind;                                   // m/s (scripts/wind.gd)
uniform bool plain = false;                                 // phones, and far away: no relief

varying vec3 at;
varying vec3 own;
varying vec3 facing;
varying flat float kind;
varying flat float open;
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
		} else if (harm > 0.9 && !((kind == 8.0 || kind == 16.0) && high < 5.0)) {
			VERTEX = vec3(0.0);                                                    // gone (but not a pane: some of that's stuck in the frame)
		}
	}
#endif
	if (high > 5.0 && harm < 0.9) {                                                // it hangs: the wind has it, and so does anybody going by
		float give = high - 10.0; high = 0.5;
		mat3 turn = transpose(mat3(MODEL_MATRIX)); vec3 there = (MODEL_MATRIX * vec4(own, 1.0)).xyz;
		float blow = length(wind); float when = there.x * 0.37 + there.z * 0.53;
		vec3 off = wind * 0.022 * (0.55 + 0.45 * sin(TIME * 0.31 + when)) + normalize(wind + vec3(0.001)) * sin(TIME * (1.0 + 0.06 * blow) + when + there.y * 0.4) * (0.035 + 0.016 * blow);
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
	} else if (kind < 12.5) {                                                      // 12 cloth
		float weave = 0.94 + 0.12 * texture(weather, UV * 2.6).a;
		col = paint * weave * (0.80 + 0.32 * broad.r); col = mix(col, vec3(dot(col, vec3(0.33))), 0.18 * age); rough = 0.96;
	} else if (kind < 13.5) {                                                      // 13 glaze, iron, dark places
		col = paint * (0.82 + 0.32 * fine.r); rough = 0.36 + 0.3 * broad.r;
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

#ifdef HURT
	if (harm > 0.05 && (kind == 8.0 || kind == 16.0)) {                            // a pane that's been hit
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
		if (harm > 0.9) { light *= 0.10; col = mix(col, vec3(0.60, 0.72, 0.78), 0.65); }          // (there's no light behind it any more)
	}
#endif

	if (gem > 0.01) {                                                              // jadeite: cloudy green, polished, light gets a little way in
		float cloud = texture(weather, p * 0.37 + 0.2).r * 0.6 + fine.r * 0.4; vec3 stone = mix(vec3(0.020, 0.135, 0.070), vec3(0.23, 0.50, 0.33), smoothstep(0.30, 0.75, cloud));
		col = mix(col, stone * (0.9 + 0.2 * grit), gem); rough = mix(rough, 0.24 + 0.2 * fine.r, gem); light += stone * 0.16 * gem;
	}
	bool lit_ = kind == 8.0 || kind == 16.0 || kind == 7.0 || kind == 11.0;
	if (mossy > 0.02 && !lit_ && kind != 6.0 && kind != 12.0 && kind != 15.0) {                     // green with damp: in the joints, along the foot, and all over a roof
		float up = normalize(MODEL_NORMAL_MATRIX * n).y; bool roof_ = kind == 4.0 || kind > 16.5;
		float grown = smoothstep(0.50, 0.68, broad.r * 0.55 + fine.r * 0.28 + low * 0.30 + max(up, 0.0) * 0.14 + (roof_ ? 0.10 : 0.0) - (kind < 2.5 ? 0.10 : 0.0) + (mossy - 0.8) * 0.25) * open * mossy;
		col = mix(col, mix(vec3(0.055, 0.085, 0.022), vec3(0.135, 0.175, 0.045), fine.r) * (0.7 + 0.6 * grit), grown * 0.82); relief += grown * (0.012 + 0.012 * grit); rough = mix(rough, 0.97, grown); metal *= 1.0 - grown;
		float damp = max(low, smoothstep(0.52, 0.85, texture(weather, vec2(p.x * 0.42, p.y * 0.03) + 0.6).g) * wall * smoothstep(0.2, 0.9, high)) * open * mossy;
		col *= 1.0 - 0.38 * damp; rough = mix(rough, rough * 0.72, damp);
	}
	if (mud > 0.02 && !lit_) {                                                     // and splashed: solid at the bottom, then in spots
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
	col = max(col, vec3(0.0)); float grey = dot(col, vec3(0.30, 0.55, 0.15)); col = mix(col * mix(0.62, 1.0, smoothstep(0.0, 0.55, grey)), col, smoothstep(0.45, 0.75, grey));      // (deeper, all but the snow and the plaster: the mountain light washes paint out)
	if (OUTPUT_IS_SRGB) { col = pow(col, vec3(0.4545)); light = pow(max(light, vec3(0.0)), vec3(0.4545)) * 0.72; }      // (all of the above is in linear light; phones want it as it'll be shown)
	ALBEDO = col;
	ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.4;
	EMISSION = light;
	if (!plain && relief != 0.0) {                                                 // raise it: from the heights alone, nothing baked
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 lean = sign(det) * (dFdx(relief) * r1 + dFdy(relief) * r2);
		vec3 bent = normalize(abs(det) * NORMAL - lean * mid);
		NORMAL = normalize(mix(NORMAL, bent, 0.85));
	}
}
