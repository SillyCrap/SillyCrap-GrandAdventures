shader_type spatial;
// A tall waterfall (scripts/land/long_fall.gd): clear and green where it goes over the edge, then white, and coming apart into clumps that
// chase each other down with gaps between them. The pattern's laid out in seconds of falling, so it draws out by itself as it picks up speed.
// UV: metres across, seconds it's been falling. UV2: how far down it is (0..1), and -1 to 1 across. COLOR.r: which sheet (0 the front one), g: how much water there is (a big one holds together).
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
uniform sampler2D foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float thick = 1.0;
uniform float daylight = 1.0;                              // (less in a cave: scripts/medusa_hollow.gd)
varying float lump;
vec2 clumps(highp vec2 p, float sheet) {      // big ones, and what's in them
	highp float now = mod(TIME, 100.0); highp float q = p.y - now;
	float a = textureLod(foam_tex, vec2(p.x * 0.07 + sheet * 0.37, q * 0.21), 0.0).r, b = textureLod(foam_tex, vec2(p.x * 0.17 + sheet * 0.61 + 0.2, q * 0.53), 0.0).g; return vec2(a, b); }
void vertex() { vec2 c = clumps(UV, COLOR.r); lump = c.x * 0.65 + c.y * 0.35; VERTEX += NORMAL * (lump - 0.5) * (0.15 + 1.5 * UV2.x) * smoothstep(1.0, 0.75, abs(UV2.y)); }
void fragment() {
	highp float now = mod(TIME, 100.0); highp float q = UV.y - now; float down = UV2.x, side = abs(UV2.y), sheet = COLOR.r;
	float a = texture(foam_tex, vec2(UV.x * 0.07 + sheet * 0.37, q * 0.21)).r, b = texture(foam_tex, vec2(UV.x * 0.17 + sheet * 0.61 + 0.2, q * 0.53)).g, c = texture(foam_tex, vec2(UV.x * 0.55 + sheet * 0.13, q * 1.21)).r, d = texture(foam_tex, vec2(UV.x * 1.30, q * 2.30 + 0.4)).b;
	float body = a * 0.42 + b * 0.30 + c * 0.20 + d * 0.08;
	// it frays from the edges in, and comes apart further down; the back sheets are there to fill the gaps with something paler
	float need = 0.06 + 0.24 * smoothstep(0.05, 0.9, down) + 0.62 * smoothstep(0.50 + 0.25 * b, 1.0, side) - 0.17 * sheet;
	float there = smoothstep(need - 0.10, need + 0.22, body + 0.12 + 0.34 * COLOR.g * (1.0 - 0.8 * smoothstep(0.55, 1.0, side)));
	float white = smoothstep(0.10, 0.50, UV.y + 0.25 * (body - 0.5));      // (a metre and a bit, however high it is)
	vec3 glassy = vec3(0.25, 0.46, 0.48), froth = mix(vec3(0.50, 0.62, 0.68), vec3(0.97, 0.985, 1.0), smoothstep(0.22, 0.72, body + 0.18 * (c - 0.5))); vec3 tint = mix(glassy, froth, white) * (1.0 - 0.12 * sheet) * mix(0.42, 1.0, daylight);
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2)); BACKLIGHT = vec3(0.35, 0.40, 0.42) * white * daylight;
	ALPHA = clamp(there * mix(0.80, 0.96, white) * thick * smoothstep(1.0, 0.86, down + 0.10 * b), 0.0, 1.0); ROUGHNESS = mix(0.12, 0.85, white); SPECULAR = mix(0.4, 0.12, white);
	AO = daylight; AO_LIGHT_AFFECT = 0.0; NORMAL = normalize(NORMAL + (body - 0.5) * 0.5 * vec3(dFdx(body), dFdy(body), 0.0) * 8.0);
}
