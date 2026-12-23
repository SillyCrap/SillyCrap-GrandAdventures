shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Jars and bottles (scripts/buildings/goods.gd): blown glass. You look straight through the middle of it; at the sides, where you look
// along the glass, it's thick and green, and there's always a window (or a lamp, after dark) bent round it somewhere.
// COLOR: its tint (white is clear). UV: metres up it and round it. UV2.x: 32 x its number, if it can be knocked off (building.gdshaderinc).
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
uniform bool hurt = false;
uniform vec4 state[128];
global uniform float window_dusk;                           // 0 day .. 1 lamps lit
varying flat float dice;

void vertex() {
	float code = floor(UV2.x + 0.01); dice = COLOR.a;
	if (hurt && code > 31.5) { int id = int(code / 32.0 + 0.001); if (state[id >> 2][id & 3] > 0.9) { VERTEX = vec3(0.0); } }
}

// A window with a bar down the middle, bent into a streak: [r] is where the glass is looking (world), [round_] which way the window is.
float window(vec3 r, float round_, float wide, float low, float top) {
	float a = abs(mod(atan(r.x, r.z) - round_ + PI, TAU) - PI); float up = r.y;
	return smoothstep(wide, wide * 0.72, a) * smoothstep(wide * 0.05, wide * 0.13, a) * smoothstep(low, low + 0.12, up) * smoothstep(top, top - 0.15, up);
}

void fragment() {
	vec3 tint = pow(COLOR.rgb, vec3(2.2)); float deep = clamp((max(tint.r, max(tint.g, tint.b)) - min(tint.r, min(tint.g, tint.b))) * 2.2, 0.0, 1.0);
	vec4 w = texture(weather, UV * vec2(1.7, 2.3) + dice * 7.0); vec3 n = normalize(NORMAL + (vec3(w.r, w.g, 0.5) - 0.5) * 0.10);                  // (never quite even)
	float face = clamp(abs(dot(n, VIEW)), 0.0, 1.0); float edge = pow(1.0 - face, 2.4); float back = FRONT_FACING ? 1.0 : 0.35;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float shine = window(r, 0.65, 0.34, -0.75, 0.62) * 0.85 + window(r, 3.5, 0.17, -0.80, 0.75) * 0.40 + smoothstep(0.965, 0.99, dot(r, normalize(vec3(0.3, 0.93, 0.2)))) * 0.9;
	vec3 bright = mix(vec3(0.80, 0.92, 1.05), vec3(1.0, 0.60, 0.26) * 0.75, window_dusk);
	float thick = clamp(edge * 0.85 + 0.05, 0.0, 1.0); vec3 stuff = mix(vec3(0.30, 0.46, 0.40), tint * 0.55, max(deep, 0.15));                         // window glass is green on its edge
	float cover = mix(thick * 0.72, 0.42 + 0.50 * edge, deep) * back; vec3 glow = tint * deep * 0.20 * (0.4 + 0.6 * face);                              // (coloured glass lights up from behind)
	vec3 light = glow + bright * shine * back * 0.55; vec3 col = stuff * cover;
	float over = clamp(max(cover, max(light.r, max(light.g, light.b)) * 0.95), 0.02, 1.0); col /= over; light /= over;      // (what shines covers what's behind it)
	if (OUTPUT_IS_SRGB) { col = pow(max(col, vec3(0.0)), vec3(0.4545)); light = pow(max(light, vec3(0.0)), vec3(0.4545)) * 0.8 * step(0.01, light.g); }
	ALBEDO = col; EMISSION = light; ALPHA = over;
	ROUGHNESS = 0.06; SPECULAR = 0.16 * back; METALLIC = 0.0;
}
