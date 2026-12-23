shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The clouds round Bee-lantis (scripts/world/fun_clouds.gd): cream where the light gets to them, honey underneath and in the folds. They breathe a
// little, and the ones you stand on give under your feet. UV.x is how shut in a spot is (tools/land/sculpt_cloud.py).

#include "res://shaders/bee_sky.gdshaderinc"
#define FEET 5
uniform vec4 feet[FEET];                 // (only the ones to stand on) where, in the cloud's own metres before it's stretched; w: how deep
uniform vec3 stretch = vec3(1.0);        // how big it is, for the same
uniform float breath = 0.02;
uniform float sunk = 0.0;                // how honeyed all of it is: 1 for the deep ones
uniform float brush = 0.16;              // how rough the paint's put on: less on the huge ones
uniform float glow = 0.0;                // it's just been landed on
varying vec3 at;
varying vec3 n;
varying float under;                     // somebody's standing right there

void vertex() {
	vec3 own = MODEL_MATRIX[3].xyz; float dice = fract(sin(dot(own.xz, vec2(12.9, 78.2))) * 43758.5);
	vec3 p = VERTEX;
	p += NORMAL * breath * (sin(p.x * 4.1 + p.y * 3.3 + TIME * 0.55 + dice * 6.3) + 0.6 * sin(p.z * 5.7 - p.y * 2.9 - TIME * 0.41 + dice * 11.0));
	under = 0.0; for (int i = 0; i < FEET; i++) if (feet[i].w > 0.0005) {
		vec3 d = (p - feet[i].xyz) * stretch; float far = dot(d.xz, d.xz) * 2.6; under += feet[i].w * 4.2 * exp(-far * 1.3) * smoothstep(-0.5, 0.0, p.y);
		p.y -= (feet[i].w * exp(-far) - feet[i].w * 0.32 * exp(-(far - 2.6) * (far - 2.6) * 0.5)) * smoothstep(-0.5, 0.0, p.y) / stretch.y;     // (down where the foot is, up round it)
	}
	VERTEX = p;
	at = (MODEL_MATRIX * vec4(p, 1.0)).xyz; n = mat3(MODEL_MATRIX) * (NORMAL / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)));
}

void fragment() {
	vec3 m = dot(n, n) > 1e-8 ? normalize(n) : vec3(0.0, 1.0, 0.0); vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	m = normalize(m + brush * vec3(sin(at.y * 3.1 + at.z * 2.3), sin(at.x * 2.7 - at.z * 1.9), sin(at.x * 2.1 + at.y * 2.9)));                      // (the brush)
	float lit = dot(m, normalize(BEE_SUN + vec3(0.0, 0.42, 0.0))) * 0.5 + 0.5; float fold = 1.0 - UV.x; float day = smoothstep(0.10, 0.98, lit * 0.74 + fold * 0.34 - 0.06);
	vec3 deep = mix(vec3(0.80, 0.58, 0.41), vec3(0.78, 0.51, 0.27), sunk);
	vec3 honey = mix(vec3(0.945, 0.785, 0.555), vec3(0.93, 0.70, 0.40), sunk);
	vec3 cream = mix(vec3(0.965, 0.920, 0.825), vec3(0.960, 0.865, 0.665), sunk);
	vec3 c = mix(deep, honey, smoothstep(0.0, 0.58, day)); c = mix(c, cream, smoothstep(0.38, 1.0, day));
	c = mix(c, vec3(0.93, 0.68, 0.58), 0.34 * smoothstep(0.35, -0.7, m.y) * fold);                                                                 // (rosy underneath)
	float rim = pow(1.0 - clamp(dot(m, eye), 0.0, 1.0), 3.0); c = mix(c, vec3(1.0, 0.95, 0.80), rim * (0.25 + 0.5 * lit) * fold);                    // (the light comes through the thin edges)
	c = mix(c, deep * vec3(0.93, 0.84, 0.80), min(under, 0.75) * smoothstep(0.0, 0.7, m.y));
	c = mix(c, vec3(1.0, 0.93, 0.62), glow * 0.55 * smoothstep(0.2, 1.0, m.y));
	float through = pow(max(dot(-eye, BEE_SUN), 0.0), 3.0); c = mix(c, vec3(1.0, 0.94, 0.74), through * (0.10 + 0.55 * rim));                             // (and round the edges of what stands before the sun)
	c = mix(c, c * vec3(0.40, 0.37, 0.55) + vec3(0.10, 0.045, 0.0) * smoothstep(0.3, -0.6, m.y), window_dusk);
	ALBEDO = paint(bee_haze(c, -eye, distance(at, CAMERA_POSITION_WORLD), 0.55));
}
