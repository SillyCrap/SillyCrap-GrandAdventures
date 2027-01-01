shader_type spatial;
// Everything that grows. It leans with the wind, moves out of the way of whoever comes through, shakes when it's hit, and holds snow.
// COLOR: tint, and what it is (alpha: 0 bark, 0.34 a cane of bamboo (UV.y counts its joints), 0.5 a plain blade, 1 cut out of the sheet of leaves). UV2: how far it can bend (0 at the
// root), how much it flutters. INSTANCE_CUSTOM: dice, snow on it, how dry it is, how stiff.
render_mode world_vertex_coords, cull_disabled, diffuse_burley;
uniform sampler2D leaves : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float leaf_rows = 0.8;         // (the usual sheet's five rows of four)
uniform vec2 leaf_shift = vec2(0.0); // the same spray in other leaves: how many squares further on the sheet (old_trees.gd)
uniform sampler2D bark : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_lie : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 movers[8];              // whoever's about: where, and how wide (0: nobody)
uniform vec3 stirs[8];               // knocks: where
uniform vec3 shoves[8];              // and which way it's swinging now
uniform bool stirred = false;
uniform sampler2DArray tread_pages : filter_linear, repeat_disable;
uniform sampler2D tread_where : filter_nearest, repeat_enable;
uniform bool trodden = false;
// Static, house-sized trees have much longer arms than the ordinary flexible plants.
uniform float branch_motion_radius = 0.0; // zero keeps ordinary vegetation response exactly
uniform vec4 usual = vec4(0.0);      // instead of INSTANCE_CUSTOM, for one that isn't in a multimesh of ours (phones make that up if it isn't given)
global uniform vec3 wind;
#include "res://shaders/wind_exposure.gdshaderinc"
global uniform bool asset_physics_enabled;
global uniform float tread_now;
varying vec4 own;
varying highp vec3 at;
varying vec3 out_;
varying float foot;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	highp vec3 root = MODEL_MATRIX[3].xyz; own = usual.w > 0.0 ? usual : INSTANCE_CUSTOM; float high = max(VERTEX.y - root.y, 0.0); float stiff = own.w; float bend = UV2.x, loose = UV2.y;
	if (loose > 1.5) { float deep = smoothstep(COLOR.r, COLOR.r + 0.20, own.y); if (deep < 0.02) VERTEX = root; else VERTEX.y += (loose - 2.0) * (0.25 + 0.75 * deep) * length(MODEL_MATRIX[1].xyz); loose = 0.35; }      // (snow lying on a bough. COLOR.r: how little snow the tree can have on it before this heap's gone; the top ones go first)
	if (asset_physics_enabled) {
	vec2 local_wind = wind.xz * (local_wind_exposure(root, TIME) / 0.28);
	float blow = length(local_wind); vec2 way = blow > 0.01 ? local_wind / blow : vec2(1.0, 0.0);
	// Gusts cross the land as waves: neighbours lean one after another.
	float wave = vn(root.xz * 0.09 - way * TIME * (0.6 + blow * 0.16)); float push = blow * (0.35 + 1.3 * wave * wave); float sway = sin(TIME * (1.1 + 1.6 * (1.0 - stiff)) + root.x * 0.7 + root.z * 0.5 + own.x * 6.0);
	float lean = bend * high * (push * 0.045 + sway * 0.012 * (0.4 + push * 0.25)) * mix(1.0, 0.24, stiff); vec3 go = vec3(way.x, 0.0, way.y) * lean;
	if (stiff > 0.6) { highp vec3 arm = VERTEX - root; float far = length(arm.xz); float moving_arm = branch_motion_radius > 0.0 ? far / sqrt(1.0 + far * far / (branch_motion_radius * branch_motion_radius)) : far; float turn = atan(arm.x, arm.z); go.y += moving_arm * moving_arm * 0.012 * (0.35 + push) * sin(TIME * 1.7 + own.x * 6.0 + arm.y * 1.3 + turn * 2.0) * smoothstep(0.35, 1.2, far); go += vec3(way.x, 0.0, way.y) * moving_arm * 0.010 * push * sin(TIME * 2.3 + arm.y * 0.9 + turn * 3.0); }      // (each bough rides up and down by itself)
	go += (vec3(sin(TIME * 5.3 + VERTEX.x * 3.0 + VERTEX.y * 2.0), cos(TIME * 6.1 + VERTEX.z * 3.4), sin(TIME * 4.7 + VERTEX.y * 3.1 + 2.0)) * (0.006 + 0.007 * push)) * loose;
	if (stirred) {
		for (int i = 0; i < 8; i++) {
			if (movers[i].w > 0.0) { highp vec3 d = VERTEX - movers[i].xyz; float gone = length(vec3(d.x, d.y * 0.55, d.z)); float r = movers[i].w * 1.7; if (gone < r) { vec2 o = length(d.xz) > 0.02 ? normalize(d.xz) : vec2(1.0, 0.0); float k = 1.0 - gone / r; go += vec3(o.x, -0.55, o.y) * k * k * r * bend * mix(1.15, 0.30, stiff); } }
			float s = dot(shoves[i], shoves[i]); if (s > 0.0001) { highp float d = length((stirs[i] - root).xz); float near = 1.0 - smoothstep(0.7, 2.6, d); go += shoves[i] * near * bend * (0.25 + 0.10 * high) * (0.7 + 0.3 * sin(high * 1.4 + TIME * 9.0)); go += shoves[i].yxz * near * loose * 0.12 * sin(TIME * 21.0 + VERTEX.x * 5.0 + VERTEX.z * 4.0); }
		}
	}
	if (trodden && stiff < 0.5) {                                                                      // flattened a while, and then up again
		highp vec2 g = root.xz / 16.0; vec4 p = texelFetch(tread_where, ivec2(mod(floor(g), 64.0)), 0); if (p.r > 0.0) { vec4 t = textureLod(tread_pages, vec3((fract(g) * 254.0 + 1.0) / 256.0, floor(p.r * 255.0 + 0.5) - 1.0), 0.0); float age = mod(tread_now - t.g * 255.0, 256.0); float flat_ = t.r * (1.0 - smoothstep(2.0, 14.0 + 8.0 * own.x, age)); vec2 to = t.ba * 2.0 - 1.0; go += vec3(to.x * 0.8, -0.80, to.y * 0.8) * high * flat_ * bend; } }
	VERTEX += go;
	}
	VERTEX.y = max(VERTEX.y, root.y - 0.4 + min(high, 0.4)); foot = high; at = VERTEX; out_ = NORMAL / max(length(NORMAL), 0.0001);
}
void fragment() {
	vec3 col; float a = 1.0; float up = out_.y; float small = vn(at.xz * 4.0 + at.y * 3.0); bool cane = COLOR.a > 0.25 && COLOR.a < 0.42; float joint = 0.0;
	if (UV2.y > 1.5) { float bit = vn(at.xz * 13.0 + at.y * 7.0) * 0.6 + vn(at.zx * 31.0 + 5.0) * 0.4; a = COLOR.g * 1.9 + bit * 0.9 + 1.15 * (vn(at.xz * 2.7 + 9.0) - 0.5) - 0.16; col = vec3(0.70, 0.745, 0.81) * (0.86 + 0.16 * small + 0.08 * bit) * mix(0.80, 1.0, clamp(up, 0.0, 1.0)); if (!FRONT_FACING) col *= vec3(0.42, 0.47, 0.56); }
	else if (COLOR.a > 0.75) { vec4 t = texture(leaves, (UV + leaf_shift * 0.25) * vec2(1.0, leaf_rows)); float mip = max(length(dFdx(UV)), length(dFdy(UV))) * 2048.0;      // (five rows of four)
		 a = t.a * (1.0 + clamp(log2(max(mip, 1.0)), 0.0, 5.0) * 0.32); col = t.rgb * COLOR.rgb; col *= 0.80 + 0.40 * clamp(up * 0.5 + 0.5, 0.0, 1.0); col = mix(col, vec3(dot(col, vec3(0.35, 0.5, 0.15))) * vec3(1.35, 1.10, 0.72), own.z * (own.w > 0.6 ? 0.12 : 0.7)); }      // (the cold dries grass and leaves; a pine's green all winter)
	else if (cane) { float k = fract(UV.y); float far = 1.0 - smoothstep(0.10, 0.32, fwidth(UV.y)); joint = (1.0 - smoothstep(0.016, 0.040, min(k, 1.0 - k))) * far; col = mix(COLOR.rgb, vec3(0.58, 0.50, 0.25), 0.55 * own.z) * (0.76 + 0.40 * vn(vec2(UV.x * 15.0 + own.x * 40.0, at.y * 0.8)));
		 col = mix(col, vec3(0.70, 0.74, 0.60), 0.42 * smoothstep(0.78, 0.96, k) * far) * (1.0 - 0.55 * joint); joint *= k > 0.5 ? 1.0 : -1.0; }      // (a dark line round it, and the bloom that's always just under one)
	else if (COLOR.a > 0.25) { float big = vn(at.xz * 0.05 + 4.0); col = COLOR.rgb * (0.82 + 0.36 * own.x); col = mix(col, vec3(dot(col, vec3(0.35, 0.5, 0.15))) * vec3(1.45, 1.20, 0.74), clamp(own.z * 0.8 + 0.5 * smoothstep(0.5, 0.85, big) * UV2.x, 0.0, 0.9)); }
	else { col = texture(bark, UV).rgb * COLOR.rgb; }
	col *= 0.86 + 0.28 * own.x;
	bool whole = COLOR.a > 0.75 && UV.y > 1.0;      // (a photograph of a whole tree: it has its own light and dark, and the snow lies on what's light)
	float edge = COLOR.a > 0.75 && !whole ? abs(fract(UV.x * 4.0) - 0.5) * 2.0 : 0.0; float tipward = COLOR.a > 0.75 && !whole ? 1.0 - fract(UV.y * 4.0) : 0.0;      // (it lies along the bough; the needles at the sides and the tip stay clear)
	float bare = COLOR.a > 0.42 ? 0.0 : (1.0 - smoothstep(0.30, 0.85, up)) * (0.40 - 0.26 * smoothstep(0.62, 0.98, dot(out_.xz, vec2(-0.8, -0.6))));      // (a trunk only has it where it's blown on)
	bool bough = COLOR.a > 0.75 && own.w > 0.6;                                                              // (a tree's own heaps do the lying about: on its needles it only frosts what's on top, and they show through)
	float snow = smoothstep(bough ? 0.55 : 0.42, bough ? 1.15 : 0.66, -bare - 0.62 * edge * edge - 0.22 * tipward + 0.16 + own.y * 0.62 + 0.42 * (up - 0.45) + 0.55 * (small - 0.5) + (COLOR.a > 0.75 ? 0.35 * (dot(col, vec3(0.33)) * 2.6 - 0.5) : COLOR.a < 0.42 ? 1.1 * (vn(at.xz * 13.0 + at.y * 9.0) * 0.6 + vn(at.zx * 37.0 - at.y * 21.0) * 0.4 - 0.62) : 0.0)) * step(0.02, own.y); if (UV2.y > 1.5) snow = 0.0; if (COLOR.a > 0.42 && COLOR.a < 0.75) snow *= smoothstep(0.4, 1.0, UV2.x) * 0.8;
	if (bough) { float close_ = 1.0 - smoothstep(0.006, 0.03, max(length(dFdx(at)), length(dFdy(at)))); float grain = vn(at.xz * 17.0 + at.y * 11.0) * 0.55 + vn(at.zx * 41.0 - at.y * 23.0) * 0.45 + 0.9 * (dot(col, vec3(0.33)) - 0.16); float lot = vn(at.xz * 1.6 + at.y * 2.1) * 0.55 + vn(at.zx * 4.3 - at.y * 3.6) * 0.45 + 0.30 * (up - 0.5); snow *= mix(0.05 + 0.80 * smoothstep(0.56, 0.72, lot), smoothstep(0.52, 0.66, grain + 0.22 * (snow - 0.5)) * 0.88, close_); }      // (from further off: green trees with snow on them here and there, not trees with a little snow in every needle, for that's beige)
	// (caught in the needles, a pinch here and a pinch there, and never like a sheet over them)
	if (whole) { float lot = vn(UV * vec2(150.0, 190.0) + own.x * 40.0) * 0.6 + vn(UV * vec2(410.0, 470.0)) * 0.4; snow = 0.9 * smoothstep(0.50, 0.62, own.y * 0.55 - 0.16 + 1.5 * (dot(col, vec3(0.33)) - 0.20) + 1.25 * (lot - 0.5) + 0.12 * up) * smoothstep(0.0, 0.05, col.g - col.r) * step(0.02, own.y); }
	if (COLOR.a > 0.75 && UV2.y < 1.5) col = mix(col, dot(col, vec3(0.33)) * vec3(0.84, 1.07, 0.92), 0.50 * clamp(own.y * 1.4, 0.0, 1.0) * smoothstep(-0.01, 0.03, col.g - col.r));      // (green in the cold is a cool green: with snow and sun on it a yellow one goes beige)
	if (COLOR.a < 0.42) col *= mix(0.45, 1.0, smoothstep(-0.05, 0.60, foot + 0.35 * (vn(at.xz * 7.0 + at.y * 5.0) - 0.5)));      // (darker where it goes in)
	col = mix(col, vec3(0.655, 0.70, 0.76) * (0.88 + 0.18 * small), snow);
	ALPHA = a; ALPHA_SCISSOR_THRESHOLD = 0.45; vec3 lie = out_; if (UV2.y > 1.5) { const float e = 0.09; float h = vn(at.xz * 3.1 + at.y); lie = normalize(out_ + vec3(h - vn(at.xz * 3.1 + vec2(e * 3.1, 0.0) + at.y), 0.0, h - vn(at.xz * 3.1 + vec2(0.0, e * 3.1) + at.y)) * 1.6); }      // (soft lumps)
	if (COLOR.a < 0.25) { vec3 b = texture(bark_lie, UV).xyz * 2.0 - 1.0; vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), out_) + vec3(0.0001, 0.0, 0.0)); lie = normalize(out_ * b.z + (t * b.x + cross(out_, t) * b.y) * 1.1 * (1.0 - snow)); } if (cane) lie = normalize(out_ + vec3(0.0, -0.8 * joint * (1.0 - snow), 0.0)); vec3 n = normalize((VIEW_MATRIX * vec4(lie, 0.0)).xyz); NORMAL = n; ROUGHNESS = mix(cane ? 0.42 : 0.85, 0.75, snow); SPECULAR = cane ? 0.35 : 0.2; vec3 c = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2)); ALBEDO = c; if (COLOR.a > 0.42) BACKLIGHT = c * (0.35 - 0.20 * clamp(own.y, 0.0, 1.0)) * (1.0 - snow);
}
