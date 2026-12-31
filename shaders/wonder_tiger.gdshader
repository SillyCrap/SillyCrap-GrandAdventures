shader_type spatial;
// The stone tiger's face (tools/land/sculpt_tiger_mask.py). COLOR: how much light gets in, broken there, a stripe; UV, UV2: painted black, white, red; a tooth. It was all painted once.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform vec3 stone = vec3(0.46, 0.455, 0.445);
uniform vec3 paint = vec3(0.80, 0.40, 0.13);
uniform float warm = 0.0;                                       // how glad it is to be back (0 .. 1): the breaks glow
varying vec3 at; varying vec3 out_;

void vertex() { at = VERTEX; out_ = NORMAL; }

float all_(vec3 p, vec3 w) { return texture(dust, p.zy).r * w.x + texture(dust, p.xz).r * w.y + texture(dust, p.xy).r * w.z; }

void fragment() {
	vec3 w = pow(abs(out_), vec3(4.0)); w /= w.x + w.y + w.z; float a = all_(at * 0.11, w), b = all_(at * 0.43 + 0.3, w), c1 = all_(at * 1.7 + 0.6, w), open_ = COLOR.r, broken = smoothstep(0.35, 0.65, COLOR.g), stripe = smoothstep(0.35, 0.75, COLOR.b), black = smoothstep(0.35, 0.75, UV.x), white = smoothstep(0.35, 0.75, UV.y), red = smoothstep(0.35, 0.75, UV2.x), tooth = smoothstep(0.4, 0.7, UV2.y);
	vec3 c = stone * (0.70 + 0.42 * a + 0.30 * (c1 - 0.5)); c = mix(c, vec3(0.33, 0.36, 0.30), smoothstep(0.50, 0.72, b) * 0.35);
	vec3 ink = mix(paint, vec3(0.86, 0.80, 0.66), white); ink = mix(ink, vec3(0.60, 0.085, 0.06), red); ink = mix(ink, vec3(0.055, 0.048, 0.055), max(black, stripe));
	float kept = smoothstep(0.455, 0.485, a * 0.62 + b * 0.30 + c1 * 0.08 + 0.10 * (1.0 - open_) + 0.05 * stripe); float edge = kept * (1.0 - smoothstep(0.485, 0.52, a * 0.62 + b * 0.30 + c1 * 0.08 + 0.10 * (1.0 - open_) + 0.05 * stripe));
	c = mix(c, ink * (0.74 + 0.36 * b + 0.16 * (c1 - 0.5)) * (1.0 + 0.25 * edge), kept * (1.0 - tooth)); c = mix(c, vec3(0.82, 0.75, 0.58) * (0.72 + 0.4 * b), tooth); c = mix(c, c * vec3(0.60, 0.42, 0.26), tooth * smoothstep(0.62, 0.25, open_));
	c = mix(c, vec3(0.56, 0.555, 0.56) * (0.62 + 0.75 * c1), broken); c *= mix(0.30, 1.05, smoothstep(0.0, 0.85, open_));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = clamp(0.86 - 0.22 * tooth - 0.28 * kept + 0.1 * (c1 - 0.5), 0.0, 1.0); SPECULAR = 0.30; RIM = 0.30; RIM_TINT = 0.5;
	vec3 g = vec3(1.0, 0.56, 0.14) * broken * warm * (0.35 + 0.65 * smoothstep(0.35, 0.65, c1)) * (0.8 + 0.2 * sin(TIME * 2.1 + at.y)); EMISSION = OUTPUT_IS_SRGB ? g : pow(g, vec3(1.8)) * 1.5;
}
