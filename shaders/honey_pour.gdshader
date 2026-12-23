shader_type spatial;
// Honey poured from a height: a rope that thins as it falls, curls over when it lands and sinks into a mound. UV: x round it, y down it (0 the lip, 1 the end; for the mound 0 the middle, 1 its foot).
render_mode blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/honey_light.gdshaderinc"
uniform float fall = 2.0;
uniform float size = 0.09;
uniform float heap = 0.0;                                   // 1 for the mound it lands on
uniform float ends = 100.0;                                 // it only gets down to here (somebody's head: honey_rope.gd) ..
uniform float tail = 100.0;                                 // .. and from here on it's the rest of it, still falling
uniform vec2 lean = vec2(0.0);                              // how far its end is out of the straight
varying float down;
varying float fat;
float thin(float y) { return size / sqrt(1.0 + y * 2.4); }
vec3 rope(float a, float t, float now) {
	float y = (1.0 - pow(1.0 - t, 1.8)) * fall, stop = y <= ends ? min(ends, fall) : fall, left = stop - y, r = thin(y), last = thin(stop); float curl = smoothstep(0.30, 0.0, left) * last * 2.0, w = now * 4.2 + left * 9.0; r *= 1.0 + 0.06 * sin(y * 7.0 - now * 5.0);
	vec3 mid = vec3(cos(w) * curl + 0.010 * sin(now * 1.7 + y * 2.0) * t, -y, sin(w) * curl + 0.010 * cos(now * 1.3 + y * 2.3) * t); mid.y += (last * 1.5) * smoothstep(0.12, 0.0, left); mid.xz += lean * pow(clamp(y / min(ends, fall), 0.0, 1.0), 1.6); if (y > ends) r *= smoothstep(-0.02, 0.35, y - tail); return mid + vec3(cos(a), 0.0, sin(a)) * max(r, 0.003) * mix(0.75, 1.0, smoothstep(0.0, 0.1, t));
}
vec3 mound(float a, float t, float now) {
	float last = thin(fall), wide = last * 13.0; float r = t * wide; float high = last * 3.4 * exp(-pow(t * 2.6, 2.0) * 1.3) + last * 0.55 * exp(-t * t * 5.0) - 0.012 * smoothstep(0.75, 1.0, t);
	float turns = r / (last * 1.75) - a / 6.2832 + now * 0.67; float coil = abs(fract(turns) * 2.0 - 1.0); high += last * 0.95 * sqrt(max(1.0 - coil * coil, 0.0)) * exp(-pow(r / (last * 3.1), 2.0)); return vec3(cos(a) * r, -fall + high, sin(a) * r);
}
void vertex() {
	down = heap > 0.5 ? -1.0 : (1.0 - pow(1.0 - UV.y, 1.8)) * fall;
	float a = UV.x * 6.2832, t = UV.y, now = mod(liquid_now, 628.318); const float e = 0.012;
	if (heap < 0.5) { vec3 p = rope(a, t, now); vec3 n = cross(rope(a + 0.05, t, now) - rope(a - 0.05, t, now), rope(a, min(t + e, 1.0), now) - rope(a, max(t - e, 0.0), now)); VERTEX = p; NORMAL = dot(n, n) > 1e-14 ? -normalize(n) : vec3(cos(a), 0.0, sin(a)); fat = thin((1.0 - pow(1.0 - t, 1.8)) * fall); if (dot(NORMAL, vec3(cos(a), 0.0, sin(a))) < 0.0) NORMAL = -NORMAL; }
	else { t = t * t * 0.5 + t * 0.5; vec3 n = cross(mound(a + 0.05, max(t, 0.02), now) - mound(a - 0.05, max(t, 0.02), now), mound(a, t + e, now) - mound(a, max(t - e, 0.0), now)); VERTEX = mound(a, t, now); NORMAL = normalize(n.y < 0.0 ? -n : n); if (t < 0.01) NORMAL = vec3(0.0, 1.0, 0.0); fat = 0.0; }
}
void fragment() {
	if (down > ends && down < tail) discard;
	vec3 n = normalize(NORMAL); vec3 a, l; vec4 m; honey(VERTEX, n, VIEW, SCREEN_UV, heap > 0.5 ? 0.0 : 0.03 + 3.2 * fat * clamp(dot(n, VIEW), 0.0, 1.0), heap > 0.5, heap > 0.5 ? 0.0 : -mod(liquid_now, 628.318) * 0.7, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l, m);
	ALBEDO = a; EMISSION = l; RADIANCE = m; NORMAL = n; ROUGHNESS = 0.06; SPECULAR = 0.5; BACKLIGHT = out_(vec3(0.30, 0.085, 0.004));
}
