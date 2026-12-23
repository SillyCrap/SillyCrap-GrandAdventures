shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The clouds round Bee-lantis (scripts/world/fun_clouds.gd): cream where the light gets to them, honey underneath and in the folds. They breathe a
// little, and the ones you stand on give under your feet. UV.x is how shut in a spot is (tools/land/sculpt_cloud.py).

#include "res://shaders/bee_cloud.gdshaderinc"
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
	float fold = 1.0 - UV.x; float rim = pow(1.0 - clamp(dot(m, eye), 0.0, 1.0), 3.0); vec3 c = cloud_colour(m, eye, fold, sunk, rim);                    // (the light comes through the thin edges)
	c = mix(c, cloud_deep(sunk) * vec3(0.93, 0.84, 0.80), min(under, 0.75) * smoothstep(0.0, 0.7, m.y));
	c = mix(c, vec3(1.0, 0.93, 0.62), glow * 0.55 * smoothstep(0.2, 1.0, m.y));
	c = cloud_late(c, m, eye, rim);
	ALBEDO = paint(bee_haze(c, -eye, distance(at, CAMERA_POSITION_WORLD), 0.55));
}
