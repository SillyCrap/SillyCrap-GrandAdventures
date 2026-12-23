shader_type spatial;
// Beeswax that's run down over itself for a hundred years: the light gets a little way into it, thin edges glow, and where nobody's sat it's gone pale and dull.
// COLOR: r how thin it is there, g how open (0 in the cracks), b lying flat.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/cloth.gdshaderinc"
uniform float glow = 1.0;
varying highp vec3 at;
varying vec3 way;
void vertex() { at = VERTEX; way = NORMAL; }
float tri(highp vec3 p, vec3 w) { return cf(p.zy) * w.x + cf(p.xz) * w.y + cf(p.xy) * w.z; }
void fragment() {
	highp vec3 r1 = dFdx(VERTEX), r2 = dFdy(VERTEX); vec3 n = normalize(NORMAL); vec3 w = pow(abs(normalize(way)), vec3(4.0)); w /= w.x + w.y + w.z; float px = length(fwidth(at)); float thin = COLOR.r, open_ = COLOR.g, flat_ = COLOR.b;
	float broad = tri(at * 1.4 + 4.0, w), fine = tri(at * 7.0, w), run = cf(vec2(atan(at.x, at.z) * 9.0, at.y * 0.8)); float near = 1.0 - smoothstep(0.004, 0.014, px); float grain = tri(at * 42.0, w) * near;
	vec3 deep_ = vec3(0.24, 0.075, 0.008), mid_ = vec3(0.52, 0.245, 0.040), pale = vec3(0.70, 0.52, 0.26); vec3 col = mix(deep_, mid_, smoothstep(0.15, 0.75, open_ * 0.75 + broad * 0.45)); col = mix(col, vec3(0.62, 0.30, 0.045), thin * 0.55); col *= 0.80 + 0.40 * run;
	float bloom = smoothstep(0.46, 0.72, broad * 0.65 + fine * 0.35 + 0.10 * open_) * smoothstep(0.35, 0.8, open_); col = mix(col, pale * (0.78 + 0.35 * fine), bloom * 0.50); float dust = flat_ * smoothstep(0.35, 0.65, fine) * open_; col = mix(col, vec3(0.20, 0.135, 0.070), dust * 0.40 * smoothstep(0.55, 0.05, at.y));
	col *= mix(0.34, 1.0, smoothstep(0.05, 0.55, open_)); float relief = fine * 0.010 + grain * 0.0022 + run * 0.006 * (1.0 - flat_);
	vec3 s1 = cross(r2, n), s2 = cross(n, r1); float det = dot(r1, s1); vec3 lean = sign(det) * (dFdx(relief) * s1 + dFdy(relief) * s2); NORMAL = normalize(abs(det) * n - lean * 0.9);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0); ROUGHNESS = mix(0.40, 0.80, max(bloom * 0.8, dust)); SPECULAR = 0.46; vec3 own = vec3(1.0, 0.36, 0.045) * (0.020 + 0.085 * thin * open_ + 0.030 * pow(1.0 - facing, 2.0)) * glow; BACKLIGHT = vec3(0.55, 0.22, 0.04) * (0.25 + 0.75 * thin);
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : max(col, vec3(0.0)); EMISSION = OUTPUT_IS_SRGB ? pow(own, vec3(1.0 / 2.2)) * 0.35 : own;
}
