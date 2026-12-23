shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// Honey coming down the cliffs of Bee-lantis (scripts/world/bee_bowl.gd): thick, slow, in folds and lumps that travel down with it. UV: metres across, seconds
// since it left its spring. UV2: how far across (-1 to 1), how far down (0 to 1). NORMAL is out from the cliff.
#include "res://shaders/bee_sky.gdshaderinc"
uniform sampler2D billow : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fat = 1.0;                 // how wide it is, metres
#define MOST 3
uniform vec4 shoulders[MOST];            // whoever's standing under it (scripts/world/bee_honey.gd): the top of their head, and how broad they are
uniform int under = 0;
uniform vec2 front = vec2(0.0, 1.0);      // which way it faces: it opens on that side of them, from the chin down, so that you see who it is
varying vec3 at;
varying vec3 n;
varying vec3 across;
varying float own;

float folds(vec2 u) {                    // how thick it is there, 0 to 1 or so: long folds, and lumps in them
	float a = texture(billow, vec2(u.x * 0.055 + own, u.y * 0.020)).r, b = texture(billow, vec2(u.x * 0.17 - own, u.y * 0.055 + a * 0.12)).r, c = texture(billow, vec2(u.x * 0.42 + own * 3.0, u.y * 0.16)).r;
	return a * 0.55 + b * 0.45 + c * 0.16;
}

void vertex() {
	own = fract(sin(dot(MODEL_MATRIX[3].xz + vec2(fat), vec2(12.9, 78.2))) * 43758.5); float t = UV.y - TIME;
	float lump = sin(t * 2.1 + own * 40.0) * 0.6 + sin(t * 3.7 + UV2.x * 1.5 + own * 70.0) * 0.4; float edge = 1.0 - UV2.x * UV2.x * 0.6;
	VERTEX += NORMAL * lump * 0.045 * fat * smoothstep(0.02, 0.2, UV2.y) * edge + TANGENT * UV2.x * lump * 0.05 * fat * smoothstep(0.05, 0.3, UV2.y);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	for (int i = 0; i < min(under, MOST); i++) {                                                                       // it comes down on them, and goes round
		vec4 who = shoulders[i]; vec2 off = at.xz - who.xz + n.xz * 0.05; float far = length(off); float lap = 0.5 + 0.5 * sin(at.y * 7.0 + TIME * 5.0 + UV2.x * 4.0); float broad = who.w * (1.0 + 0.10 * lap) * sqrt(clamp((who.y + 0.10 - at.y) / 0.30, 0.0, 1.0));
		float push = max(broad - far, 0.0) * smoothstep(-1.7, -0.9, at.y - who.y); vec3 to = vec3(off / max(far, 0.01) * push, 0.0).xzy; at += to; VERTEX += inverse(mat3(MODEL_MATRIX)) * to; n = normalize(n + to * 1.6);
	} across = normalize(mat3(MODEL_MATRIX) * TANGENT);
}

void fragment() {
	for (int i = 0; i < min(under, MOST); i++) {
		vec4 who = shoulders[i]; vec2 off = at.xz - who.xz; float low = who.y - at.y, side = abs(dot(off, vec2(front.y, -front.x))), edge = 0.07 * sin(at.y * 5.0 + TIME * 3.1) + 0.04 * sin(at.y * 13.0 + TIME * 6.0);
		if (dot(off, front) > 0.0 && low > 0.16 && low < 2.2 && side < (who.w * 0.92 + edge) * smoothstep(0.16, 0.50, low)) discard;
	}
	vec2 u = vec2(UV.x, (UV.y - TIME) * 5.5); float h = folds(u); float e = 0.10; float hx = folds(u + vec2(e, 0.0)) - h, hy = folds(u + vec2(0.0, e * 3.0)) - h;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at); vec3 down = normalize(cross(n, across)); vec3 m = normalize(n - across * hx * 9.0 + down * hy * 3.0); if (dot(m, eye) < 0.0) m = normalize(m - 1.9 * dot(m, eye) * eye);
	float deep = clamp((1.0 - pow(abs(UV2.x), 3.0)) * smoothstep(0.25, 0.95, h) * 1.25, 0.0, 1.0);                       // (thin at the edges and between the folds: the light comes through)
	vec3 c = mix(vec3(1.0, 0.800, 0.340), vec3(0.930, 0.555, 0.110), smoothstep(0.0, 0.55, deep)); c = mix(c, vec3(0.640, 0.285, 0.045), smoothstep(0.50, 1.0, deep));
	float lit = dot(m, normalize(BEE_SUN + vec3(0.0, 0.35, 0.0))) * 0.5 + 0.5; c *= 0.74 + 0.42 * lit; c += vec3(0.24, 0.13, 0.02) * pow(max(dot(-eye, BEE_SUN), 0.0), 2.0) * (1.0 - deep);
	vec3 r = reflect(-eye, m); float skim = pow(1.0 - clamp(dot(m, eye), 0.0, 1.0), 4.0); c = mix(c, bee_air(vec3(r.x, abs(r.y), r.z)), 0.10 + 0.45 * skim);
	float shine = pow(max(dot(r, BEE_SUN), 0.0), 26.0) + 0.7 * smoothstep(0.80, 0.97, dot(m, normalize(eye + vec3(0.0, 0.75, 0.0)))) * smoothstep(0.35, 0.7, h); c = mix(c, vec3(1.0, 0.965, 0.800), clamp(shine, 0.0, 1.0) * 0.75);
	vec3 night = c * vec3(0.50, 0.38, 0.40) + mix(vec3(0.70, 0.43, 0.09), vec3(0.38, 0.175, 0.015), smoothstep(0.0, 0.9, deep)) * (0.55 + 0.45 * lit); c = mix(c, night, window_dusk);                 // (it glows by itself at night, most where it's thin)
	ALBEDO = paint(bee_haze(c, -eye, distance(at, CAMERA_POSITION_WORLD), 0.42));
}
