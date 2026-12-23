shader_type spatial;
// The turtle's old quilt (tools/land/sculpt_court.py cuts it, tools/land/cloth.py drops it on him): any number of patches, each out of something else, sewn together by bees.
// UV: metres along the cloth, from its middle. UV2.x: metres to its hem. [patches] says for every square of a 0.2 m grid which patch that's in: where in it, how big it is, its dye, what it's made of.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/cloth.gdshaderinc"
uniform sampler2D patches : filter_nearest, repeat_disable;
uniform float square = 0.2;
uniform float middle_ = 48.0;
const vec3 DYE[11] = vec3[11](vec3(0.5), vec3(0.42, 0.055, 0.040), vec3(0.055, 0.115, 0.24), vec3(0.58, 0.30, 0.055), vec3(0.62, 0.52, 0.34), vec3(0.115, 0.165, 0.055), vec3(0.20, 0.060, 0.115), vec3(0.62, 0.22, 0.050), vec3(0.085, 0.22, 0.235), vec3(0.50, 0.19, 0.155), vec3(0.24, 0.135, 0.065));
varying highp vec3 at;
uniform vec4 dents[12];                   // where somebody's standing (scripts/world/quilt_life.gd): x, z, how deep, y
uniform vec4 waves[12];                   // where somebody's landed: x, z, how long ago, how hard
varying float pressed;
void vertex() {
	float down = 0.0; vec2 slope = vec2(0.0); pressed = 0.0;
	for (int i = 0; i < 12; i++) {
		vec2 off = VERTEX.xz - dents[i].xy; float d = dot(off, off);
		if (dents[i].z > 0.001 && d < 1.7) { float a = exp(-d / 0.110) * dents[i].z, b = exp(-(sqrt(d) - 0.55) * (sqrt(d) - 0.55) / 0.028) * dents[i].z; down += 0.115 * a - 0.028 * b; slope += 0.115 * a * off * 2.0 / 0.110 * 0.8; pressed = max(pressed, a); }
		if (waves[i].z < 1.6) { vec2 far_ = VERTEX.xz - waves[i].xy; float r = length(far_); float front = r - waves[i].z * 4.2; float h = waves[i].w * exp(-waves[i].z * 2.6) * exp(-front * front / 0.10) * 0.10; down -= h; slope += h * front / 0.05 * far_ / max(r, 0.05); }
	}
	float free_ = smoothstep(0.0, 0.25, UV2.x); down = clamp(down, -0.14, 0.125) * mix(0.35, 1.0, free_); VERTEX -= NORMAL * down; NORMAL = normalize(NORMAL + vec3(-slope.x, 0.0, -slope.y) * free_ * 0.8);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	highp vec3 r1 = dFdx(VERTEX), r2 = dFdy(VERTEX); vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	highp vec2 p = UV + 0.010 * (vec2(cn(UV * 3.1), cn(UV * 3.1 + 40.0)) - 0.5); float px = max(length(dFdx(UV)), length(dFdy(UV))) * 0.75 + 1e-5;
	highp vec2 g = p / square + middle_; ivec2 sq = clamp(ivec2(floor(g)), ivec2(0), ivec2(int(middle_) * 2 - 1)); ivec4 own = ivec4(texelFetch(patches, sq, 0) * 255.0 + 0.5);
	vec2 in_ = (fract(g) + vec2(float(own.r % 16), float(own.r / 16))) * square; vec2 size = vec2(float(own.g % 16), float(own.g / 16)) * square; float dice = float(own.a / 16) / 16.0; vec2 away = min(in_, size - in_); float edge = min(away.x, away.y); bool flat_ = away.y < away.x;
	float creased = pressed * (1.0 - pressed) * 4.0;
	vec3 a = DYE[own.b], b = DYE[1 + (own.b * 3 + own.a / 16) % 10]; if (abs(dot(a - b, vec3(0.4))) < 0.055) { b = dot(a, vec3(0.33)) > 0.2 ? vec3(0.10, 0.045, 0.035) : vec3(0.62, 0.50, 0.30); }
	float up, sheen; highp vec2 q = dice > 0.5 ? in_ : in_.yx * vec2(1.0, -1.0); vec3 col = cloth_print(own.a % 16, q + dice * 3.0, a, b, dice, px, up, sheen);
	float fold = cf(p * 1.6 + 3.0), old = cf(p * 0.42 + 11.0), grime = cf(p * 2.3 + 57.0);
	col *= 0.86 + 0.28 * dice; float pale = dot(col, vec3(0.30, 0.55, 0.15)); col = mix(col, vec3(pale) * vec3(1.25, 1.12, 0.92) + 0.012, 0.22 + 0.30 * smoothstep(0.42, 0.72, old));          // washed, and slept on for years
	// sewn: it puffs up between the seams, puckers along them, and there's a row of big stitches in from the edge
	float along = flat_ ? in_.x : in_.y; float near = 1.0 - smoothstep(0.0035, 0.011, px); float pucker = sin(along * 150.0 + 6.0 * cn(p * 9.0)) * exp(-edge / 0.030) * 0.0030; float puff = 0.026 * (1.0 - exp(-edge / 0.055)); float seam = 1.0 - smoothstep(0.0, 0.010 + px, edge);
	float relief = up + puff + pucker + 0.022 * fold + creased * 0.012 * sin(cn(p * 7.0) * 22.0); float stitch_ = 0.0; float d = edge - 0.024 - 0.002 * sin(along * 60.0);
	{ float s = mod(along + dice, 0.052) / 0.052; float run = smoothstep(0.02, 0.09, s) * smoothstep(0.66, 0.59, s); stitch_ = line_(d, 0.0046, px) * run * near; relief += stitch_ * 0.0034 - (line_(d, 0.0075, px) - stitch_) * 0.0012 * near; }
	bool lines = own.a % 16 != 8 && dice > 0.35; if (lines) { vec2 k = vec2(in_.x + in_.y, in_.x - in_.y) / 0.20; vec2 w = abs(fract(k) - 0.5); float t = (0.5 - max(w.x, w.y)) * 0.20 * 0.7; relief += 0.008 * (1.0 - exp(-t / 0.022)) * smoothstep(0.02, 0.05, edge); col *= 1.0 - 0.22 * exp(-t / 0.007) * near; }
	col = mix(col, vec3(0.66, 0.55, 0.36) * (0.75 + 0.3 * dice), stitch_ * 0.92); col *= mix(1.0, 0.36, seam); col *= 0.80 + 0.30 * smoothstep(0.0, 0.10, edge);
	col *= 0.70 + 0.42 * smoothstep(0.25, 0.70, fold); col = mix(col, vec3(0.075, 0.050, 0.026), 0.60 * smoothstep(0.55, 0.80, grime) * smoothstep(0.40, 0.65, old));
	// honey, spilt on it and never got out
	float spill = smoothstep(0.660, 0.700, cf(p * 0.85 + 91.0)); float ring = spill * (1.0 - smoothstep(0.700, 0.745, cf(p * 0.85 + 91.0))); col = mix(col, col * vec3(0.62, 0.36, 0.12) + vec3(0.030, 0.011, 0.0), spill * 0.85); col *= 1.0 - 0.35 * ring;
	col *= 1.0 - 0.30 * pressed;
	float hem = 1.0 - smoothstep(0.02, 0.12, UV2.x); col *= 1.0 - 0.45 * hem; if (!FRONT_FACING) { col = vec3(0.16, 0.115, 0.065) * (0.7 + 0.6 * fold); relief = 0.02 * fold; spill = 0.0; }
	vec3 s1 = cross(r2, n), s2 = cross(n, r1); float det = dot(r1, s1); vec3 lean = sign(det) * (dFdx(relief) * s1 + dFdy(relief) * s2); vec3 m = normalize(abs(det) * n - lean); NORMAL = normalize(mix(n, m, 0.92));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0); col += col * sheen * 1.3 * pow(1.0 - facing, 2.5); ROUGHNESS = mix(mix(0.95, 0.62, sheen), 0.28, spill * 0.85); SPECULAR = mix(0.22, 0.5, spill);
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : max(col, vec3(0.0));
}
