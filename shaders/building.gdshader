shader_type spatial;
render_mode diffuse_burley;
// One surface for a whole building (scripts/buildings): plaster, timber, lacquer, stone, tiles, brick, snow, lit paper.
// The mesh says what each bit is, so however many pieces a building has, it's one draw. Nothing's a picture laid over
// and over: courses, boards and tiles are worked out where they are, each a bit different, and the dirt, cracks,
// stains and chipped paint lie across them without lining up with anything.
//   COLOR.rgb  its paint          COLOR.a  this piece's own dice (0..1)
//   UV         metres along and across the piece (along the grain; up the slope for tiles)
//   UV2.x      what it is (see KIND in building_maker.gd) + 0.5 if it's out in the weather
//   UV2.y      how high up its storey it is: 0 the floor, 1 the eaves
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;   // clouds, grit, cracks, grain
uniform float snow : hint_range(0.0, 1.0) = 0.6;
uniform float age : hint_range(0.0, 1.0) = 0.6;             // how knocked about it is
uniform float glow = 1.25;                                  // the lit windows
uniform float sway = 0.0;                                   // for what's strung up between places: UV2.y says how much each bit gives
uniform bool plain = false;                                 // phones, and far away: no relief

varying vec3 at;
varying vec3 own;
varying vec3 facing;
varying flat float kind;
varying flat float open;
varying flat float dice;
varying float high;

float h1(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

void vertex() {
	own = VERTEX;
	vec3 spot = MODEL_MATRIX[3].xyz;
	at = VERTEX + fract(vec3(spot.x * 0.137 + spot.z * 0.071, 0.0, spot.z * 0.113)) * 41.0;   // (two of the same don't share their stains)
	facing = NORMAL;
	kind = floor(UV2.x + 0.01);
	open = fract(UV2.x + 0.01) > 0.3 ? 1.0 : 0.0;
	high = UV2.y;
	dice = COLOR.a;
	if (sway > 0.0) {
		float when = spot.x * 0.37 + spot.z * 0.53; float gust = 0.62 + 0.38 * sin(TIME * 0.31 + when);
		VERTEX.z += high * gust * (sin(TIME * 1.25 + when + own.x * 0.35) * 0.20 + 0.12) * sway;
		if (kind == 12.0) { VERTEX.z += high * sin(TIME * 4.1 + own.x * 2.3 + own.y * 3.0 + when) * 0.055 * sway; }
		high = 0.5;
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
	float drips = 0.0;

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
		relief = joint * 0.022 + smoothstep(0.02, 0.10, b.x) * 0.010 + fine.r * 0.010 + b.y * 0.008;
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
		col *= 0.965 + 0.06 * grit;
		relief = hollow * 0.030 + ripple * 0.016 + grit * 0.0016;
		rough = 0.9 - 0.18 * step(0.93, grit) * close;
	} else if (kind < 8.5) {                                                       // 8 paper with a light behind it
		float even = 0.62 + 0.55 * texture(weather, p * 0.21 + dice).r;
		float fibre = 0.93 + 0.14 * texture(weather, p * vec2(1.7, 0.9)).a;
		col = paint * 0.72 * fibre; light = paint * vec3(1.0, 0.80, 0.52) * even * fibre * glow; rough = 0.95;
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
	} else if (kind > 14.5) {                                                      // 15 packed snow: trodden flat, a bit icy
		float tread = texture(weather, p * vec2(0.9, 1.3) + 0.4).r; float scuff = texture(weather, p * 0.42).r;
		col = paint * mix(vec3(0.56, 0.65, 0.78), vec3(0.83, 0.88, 0.94), 0.25 + 0.45 * scuff + 0.40 * tread) * (0.97 + 0.05 * grit);
		relief = tread * 0.020 + scuff * 0.018 + grit * 0.001; rough = mix(0.45, 0.85, tread);
	} else {                                                                       // 14 earth, banked against the wall
		col = paint * (0.55 + 0.75 * fine.r) * (0.8 + 0.4 * grit); relief = fine.r * 0.03 + grit * 0.008; rough = 0.98;
	}

	// shade under the eaves and at the foot of things, which no light in the game is fine enough to give
	if (kind < 13.5 && kind != 8.0 && kind != 7.0) {
		col *= mix(1.0, 0.74, smoothstep(0.82, 1.02, high) * wall);
	}
	// a dusting on whatever faces up out in the open, thinning at the edges
	if (snow > 0.02 && kind != 7.0 && kind != 8.0 && kind < 14.5) {
		float up = normalize(MODEL_NORMAL_MATRIX * n).y;
		float lie = smoothstep(0.52, 0.80, up + (fine.r - 0.5) * 0.45 + (broad.r - 0.5) * 0.35) * smoothstep(0.0, 0.45, snow) * open;
		float blown = wall * open * smoothstep(0.62, 0.92, (1.0 - smoothstep(0.0, 0.12, high)) * 0.7 + fine.r * 0.5) * snow;   // blown against the foot
		float dust = max(lie * (kind == 11.0 ? 0.75 : 0.92), blown * 0.8);
		vec3 white = mix(vec3(0.66, 0.76, 0.90), vec3(0.90, 0.93, 0.97), 0.35 + 0.65 * fine.r);
		col = mix(col, white, dust); rough = mix(rough, 0.92, dust); metal *= 1.0 - dust; relief = mix(relief, fine.r * 0.012, dust);
	}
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
