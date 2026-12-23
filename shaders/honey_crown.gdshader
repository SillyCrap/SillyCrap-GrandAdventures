shader_type spatial;
// What honey does when somebody lands in it: a fat sheet comes up all round them, pulls out into fingers with lumps on the ends, hangs there
// as if it was thinking about it, topples outward and folds back in. (scripts/liquid/honey_splash.gd)
// The sheet: UV round it, and over it (0 outside at the foot, .5 the rim, 1 inside). The fingers: UV2.x which one (1..), UV round it, and along it.
render_mode blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/honey_light.gdshaderinc"
instance uniform float began = 0.0;
instance uniform float hard = 0.6;
instance uniform float dice = 0.3;
varying float fat;

float many() { return 6.0 + floor(dice * 2.99); }
float bent(float a) { return 0.16 * sin(a * 2.0 + dice * 20.0) + 0.09 * sin(a * 3.0 + dice * 37.0); }
float own_(float nth) { return 0.62 + 0.38 * sin(mod(nth, many()) * 2.4 + dice * 50.0); }
float up_(float k) { return k < 0.30 ? 1.0 - pow(1.0 - k / 0.30, 2.4) : k < 0.42 ? 1.0 : 1.0 - pow((k - 0.42) / 0.58, 1.8); }
float ease(float k) { return smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.82, 1.0, k)); }

vec3 wall(float a, float s, float k, float size, out float body) {
	float h = s < 0.5 ? s * 2.0 : 2.0 - s * 2.0, aa = many() * (a + bent(a)), f = pow(0.5 + 0.5 * cos(aa), 1.3) * own_(floor(aa / 6.28318 + 0.5)), over = max(k - 0.36, 0.0);
	float tall = size * 1.40 * up_(k) * (0.33 + 0.04 * sin(a * 4.0 + dice * 9.0) + 0.27 * f);
	float r = size * (0.55 + 0.62 * smoothstep(0.0, 0.8, k)) + tall * (0.20 + 0.42 * k) * h * h + over * over * size * 2.0 * h * h;
	float bead = smoothstep(0.62, 0.92, h), cap = sqrt(max(1.0 - pow(max(h - 0.82, 0.0) / 0.18, 2.0), 0.0)); body = size * (0.20 * exp(-h * 4.5) + 0.045 + 0.035 * bead + 0.03 * f) * ease(k);
	r += (s < 0.5 ? 1.0 : -1.0) * body * cap; return vec3(cos(a) * r, tall * sin(h * 1.5708) + body * bead * cap - 0.02 - size * 0.22 * smoothstep(0.66, 1.0, k), sin(a) * r);
}
vec3 bone(float a, float q, float k, float size, float own) {                                     // (the middle of a finger, [q] of the way along it)
	float over = max(k - 0.34, 0.0), long_ = size * 1.40 * up_(k) * (0.30 + own * (0.24 + 0.84 * smoothstep(0.05, 0.50, k)));
	float r = size * (0.55 + 0.62 * smoothstep(0.0, 0.8, k)) + long_ * (0.16 + 0.44 * k) * q * q + over * over * size * 3.2 * q * q; float side = 0.10 * size * sin(a * 7.0) * q * q * smoothstep(0.1, 0.6, k);
	return vec3(cos(a) * r - sin(a) * side, long_ * sin(q * 1.5708) - over * over * size * 1.1 * q * q * q - 0.02 - size * 0.22 * smoothstep(0.66, 1.0, k), sin(a) * r + cos(a) * side);
}
vec3 finger(float nth, float turn, float along, float k, float size, out float body) {
	float a = 6.28318 * nth / many(); float a0 = a; for (int i = 0; i < 3; i++) a = a0 - bent(a); float own = own_(nth), q = mix(0.16, 1.0, 1.0 - pow(1.0 - along, 1.7));      // (more of it where the lump is)
	vec3 at = bone(a, q, k, size, own), way = normalize(bone(a, q + 0.02, k, size, own) - bone(a, q - 0.02, k, size, own) + vec3(0.0, 1e-5, 0.0)), side = vec3(-sin(a), 0.0, cos(a)), front = normalize(cross(way, side));
	float off = (q - 0.90) / 0.085, lump = exp(-off * off), neck = mix(0.052, 0.024, smoothstep(0.10, 0.75, k)); body = size * (0.13 * exp(-(q - 0.16) * 8.0) + neck * (1.0 - 0.35 * q) + 0.062 * lump * smoothstep(0.08, 0.45, k)) * (0.55 + 0.45 * own) * ease(k) * sqrt(max(1.0 - pow(max(q - 0.90, 0.0) / 0.10, 2.0), 0.0));
	return at + (side * cos(turn) * (1.0 + 1.6 * exp(-(q - 0.16) * 9.0)) + front * sin(turn)) * body;
}
void vertex() {
	float size = 0.06 + 0.72 * hard, k = clamp(mod(liquid_now - began + 3600.0, 3600.0) / (0.62 + 0.68 * hard), 0.0, 1.0), a = UV.x * 6.28318, s = UV.y, no, body; vec3 round_, over;
	if (UV2.x < 0.5) { VERTEX = wall(a, s, k, size, body); round_ = wall(a + 0.03, s, k, size, no) - wall(a - 0.03, s, k, size, no); over = wall(a, min(s + 0.012, 1.0), k, size, no) - wall(a, max(s - 0.012, 0.0), k, size, no); }
	else if (UV2.x > many() + 0.5) { VERTEX = vec3(0.0, -60.0, 0.0); round_ = vec3(1.0, 0.0, 0.0); over = vec3(0.0, 0.0, 1.0); body = 0.01; }
	else { VERTEX = finger(UV2.x, a, s, k, size, body); round_ = finger(UV2.x, a + 0.1, s, k, size, no) - finger(UV2.x, a - 0.1, s, k, size, no); over = finger(UV2.x, a, min(s + 0.012, 0.999), k, size, no) - finger(UV2.x, a, max(s - 0.012, 0.0), k, size, no); round_ = -round_; if (s > 0.985) { round_ = vec3(1.0, 0.0, 0.0); over = vec3(0.0, 0.0, -1.0); } }
	vec3 n = cross(round_, over); NORMAL = length(n) > 1e-10 ? normalize(n) : vec3(0.0, 1.0, 0.0); fat = max(body, 0.0);
}
void fragment() { vec3 n = normalize(NORMAL), a, l; vec4 m; honey(VERTEX, n, VIEW, SCREEN_UV, 0.16 + 3.6 * fat * clamp(dot(n, VIEW), 0.25, 1.0), false, 0.0, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l, m); ALBEDO = a; EMISSION = l; RADIANCE = m; NORMAL = n; ROUGHNESS = 0.06; SPECULAR = 0.5; BACKLIGHT = out_(vec3(0.30, 0.085, 0.004)); }
