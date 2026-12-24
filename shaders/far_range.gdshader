shader_type spatial;
render_mode diffuse_burley;
// The ranges on the skyline (scripts/mountains.gd). Their triangles only give the outline; every gully, rib and ledge, and where the snow
// lies, is on a map laid over them from above (tools/land/sculpt_far.py: details()). The stone itself is the mountain's own, twice over: big, and
// bigger still, so that it never repeats in sight. Low down stand pines, and everything fades into the haze.
uniform vec3 rock : source_color = vec3(0.24, 0.25, 0.3);
uniform vec3 rock2 : source_color = vec3(0.45, 0.43, 0.44);
uniform vec3 snow : source_color = vec3(0.93, 0.95, 1.0);
uniform vec3 blue : source_color = vec3(0.66, 0.74, 0.90);          // (snow, where it only sees the sky)
uniform vec3 pine : source_color = vec3(0.10, 0.17, 0.15);
uniform vec3 haze : source_color = vec3(0.70, 0.74, 0.86);
uniform float snowline = 85.0;
uniform float base_y = -36.0;
uniform float haze_far = 900.0;
uniform vec4 lies = vec4(-1000.0, -1400.0, 2000.0, 2400.0);         // the map: from where, and how far (x, z)
uniform sampler2D carved : filter_linear_mipmap, repeat_disable;
uniform sampler2D rock_scan : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_relief : filter_linear_mipmap, repeat_enable;
varying highp vec3 wpos;
varying vec3 wnorm;

float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }

void fragment() {
	vec3 plain = normalize(wnorm); highp vec2 at = (wpos.xz - lies.xy) / lies.zw; vec4 map = texture(carved, at); vec3 n; n.xz = map.rg * 2.0 - 1.0; n.y = sqrt(max(1.0 - dot(n.xz, n.xz), 0.02)); n = normalize(n);
	float h = wpos.y - base_y, d = length(wpos - CAMERA_POSITION_WORLD), print = max(length(dFdx(wpos)), length(dFdy(wpos)));
	float some = vn(wpos.xz * 0.021 + wpos.y * 0.013), small = vn(wpos.xz * 0.11 + wpos.y * 0.09);
	// the stone, from two sides, at two sizes
	highp vec2 ux = vec2(wpos.z, -wpos.y + 0.22 * wpos.z), uz = vec2(wpos.x, -wpos.y - 0.22 * wpos.x); float side = smoothstep(0.30, 0.70, abs(plain.x) / (abs(plain.x) + abs(plain.z) + 0.001));
	vec3 big = mix(texture(rock_scan, uz * 0.0105 + 0.31).rgb, texture(rock_scan, ux * 0.0105).rgb, side), near = mix(texture(rock_scan, uz * 0.041).rgb, texture(rock_scan, ux * 0.041).rgb, side);
	float close = 1.0 - smoothstep(0.5, 2.2, print); vec3 grain = mix(vec3(dot(big, vec3(0.33))), big, 0.6) * mix(vec3(1.0), near * 3.1, 0.75 * close);
	float bed = wpos.y + 0.16 * wpos.x - 0.11 * wpos.z + 14.0 * some; float band = smoothstep(0.25, 0.75, vn(vec2(bed * 0.060, some * 2.0))) * 0.6 + 0.4 * vn(vec2(bed * 0.31, 4.0 + small));
	vec3 col = mix(rock * 0.62, rock2, clamp(0.02 + 0.62 * band + 0.55 * (some - 0.4), 0.0, 1.0)); col *= clamp(grain * 3.4, vec3(0.30), vec3(1.8)); col = mix(col, col * vec3(1.16, 1.02, 0.84), smoothstep(0.55, 0.85, vn(wpos.xz * 0.009 + 7.0)) * 0.6);
	// what lies on it: screes are paler; pines as single dark tufts, thinning out upwards and never on a wall
	float scree = smoothstep(0.60, 0.80, n.y) * (1.0 - map.b); col = mix(col, rock2 * (0.80 + 0.35 * small), scree * 0.45);
	float wood = smoothstep(0.50, 0.68, n.y + 0.12 * (some - 0.5)) * (1.0 - smoothstep(snowline * 0.42, snowline * 0.92, h + some * 34.0 - 8.0)); float tuft = vn(wpos.xz * 0.34) * 0.6 + 0.4 * vn(wpos.xz * 0.83); float trees = smoothstep(0.0, 0.16, wood * 1.15 - tuft * 0.75 - 0.12);
	col = mix(col, pine * mix(1.0, 0.45 + 1.1 * tuft, 1.0 - smoothstep(1.5, 5.0, print)), trees * 0.94);
	float ragged = map.b + (small - 0.5) * 0.34 * map.b * (1.0 - map.b) * 4.0 - 0.22 * (grain.g * 3.0 - 0.8) * close * (1.0 - map.b); float white = smoothstep(0.34, 0.62, ragged) * (1.0 - trees * 0.75);
	float open_ = map.a; col = mix(col, mix(blue, snow, clamp(open_ * 1.35 - 0.30, 0.0, 1.0)) * (0.965 + 0.07 * small), white);
	float turn = close * (1.0 - white) * (1.0 - trees);
	if (turn > 0.01) { vec2 a = mix(texture(rock_relief, uz * 0.041).rg, texture(rock_relief, ux * 0.041).rg, side) * 2.0 - 1.0; vec3 lean = mix(vec3(a.x, a.y, 0.0), vec3(0.0, a.y, a.x), side); lean -= n * dot(n, lean); n = normalize(n + lean * turn * 0.8); }
	col *= mix(0.42, 1.0, open_);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(col, haze, smoothstep(170.0, haze_far * 1.15, d) * 0.46);
	ROUGHNESS = mix(0.94, 0.72, white); SPECULAR = 0.2;
}
