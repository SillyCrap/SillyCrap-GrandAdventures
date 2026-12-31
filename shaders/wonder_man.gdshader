shader_type spatial;
// One of the men on the board: ivory or black wood, handled for a hundred years, cracked, and burnt by whatever it was that came past.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform vec3 base = vec3(0.72, 0.66, 0.54);
uniform float burnt = 0.5;                                      // how much of it
uniform float which = 0.0;
uniform float ember = 0.0;                                      // the black ones are still hot, down in the cracks; more so when they've got their eye on somebody
varying vec3 at; varying vec3 out_;

float one(vec2 q) { return texture(dust, q).r; }
// (how far to the nearest crack, whatever way the wood faces)
float crack_(vec2 q, float at_) { const float e = 0.004; float a = one(q); vec2 g = vec2(one(q + vec2(e, 0.0)) - a, one(q + vec2(0.0, e)) - a) / e; return abs(a - at_) / max(length(g), 0.6); }

void vertex() { at = VERTEX; out_ = NORMAL; }

float round_(vec3 p, vec3 w) { return texture(dust, p.zy).r * w.x + texture(dust, p.xz).r * w.y + texture(dust, p.xy).r * w.z; }

void fragment() {
	vec3 w = pow(abs(out_), vec3(4.0)); w /= w.x + w.y + w.z; vec3 p = at * 0.085 + which * 0.37;
	float a = round_(p, w), b = round_(p * 4.1 + 0.2, w), turn = atan(at.x, at.z), ring = texture(dust, vec2(turn * 0.32 + which, at.y * 0.9)).r;
	vec3 q = p * vec3(2.6, 1.1, 2.6); q += 0.03 * (b - 0.5); float d = w.x * crack_(q.zy, 0.5) + w.y * crack_(q.xz, 0.5) + w.z * crack_(q.xy, 0.5), px = length(fwidth(q)) * 0.6, crack = (1.0 - smoothstep(0.0022, 0.0055 + px, d)) * smoothstep(0.40, 0.56, a), up = clamp(out_.y, 0.0, 1.0);
	vec3 c = base * (0.80 + 0.26 * ring + 0.20 * (a - 0.5)); c = mix(c, base * vec3(0.42, 0.34, 0.26), crack * 0.8); c *= 0.78 + 0.30 * b;
	float soot = smoothstep(0.62 - 0.42 * burnt, 0.86 - 0.42 * burnt, round_(p * 0.55 + 0.6, w) + 0.08 * (b - 0.5) + 0.07 * sin(at.y * 1.4 + which * 5.0)); vec3 char_ = mix(vec3(0.034, 0.028, 0.026), vec3(0.20, 0.185, 0.18) * (0.6 + 0.7 * b), step(0.001, ember) * 0.8) + c * 0.10; c = mix(c, char_, soot * mix(0.94, 0.55, step(0.001, ember)));
	c = mix(c, vec3(0.34, 0.31, 0.27), smoothstep(0.55, 0.95, up) * 0.22 * (0.5 + b));                 // dust, on whatever's level
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = clamp(0.34 + 0.26 * b + 0.42 * soot + 0.25 * up, 0.0, 1.0); SPECULAR = 0.5; RIM = 0.45 * (1.0 - 0.7 * soot); RIM_TINT = 0.4;
	float glow = ember * ((1.0 - smoothstep(0.0, 0.010 + px, d)) * smoothstep(0.42, 0.60, a) * 1.3 + 0.16 * exp(-d * 55.0) * smoothstep(0.40, 0.60, a)) * (0.70 + 0.30 * sin(TIME * 1.3 + at.y * 1.7 + which * 9.0)); vec3 g = vec3(1.0, 0.34, 0.07) * glow; EMISSION = OUTPUT_IS_SRGB ? g : pow(g, vec3(1.8)) * 1.6;
}
