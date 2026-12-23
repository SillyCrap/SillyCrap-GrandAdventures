shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Somebody in cloud (scripts/world/cloud_folk.gd): the lump in the middle of all the wisps. UV.x is how shut in a spot is.
#include "res://shaders/bee_cloud.gdshaderinc"
uniform float unit = 1.0;                // how many of its own metres go into one from its middle to its edge
uniform float apart = 0.0;               // 0 all there .. 1 blown to bits
varying vec3 at; varying vec3 own; varying vec3 n;

float lumps(vec3 p) { return sin(p.x * 5.1 + 1.3 * sin(p.y * 4.3)) * sin(p.y * 5.7 + 1.1 * sin(p.z * 3.9)) + 0.5 * sin(p.z * 9.1 + p.x * 7.3) * sin(p.y * 10.3 - p.z * 6.1); }

void vertex() {
	vec3 p = VERTEX * unit; own = p;
	VERTEX += NORMAL / unit * (0.012 * sin(p.x * 6.1 + p.y * 5.3 + TIME * 0.7) - 0.02 - 0.10 * apart);      // (a little inside of where the wisps stand)
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	if (apart > 0.002 && lumps(own) * 0.33 + 0.5 < apart * 2.4 - 0.12) discard;                                // (it goes in holes, and they grow)
	vec3 m = dot(n, n) > 1e-8 ? normalize(n) : vec3(0.0, 1.0, 0.0); vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	m = normalize(m + 0.10 * vec3(sin(at.y * 1.7 + at.z * 1.3), sin(at.x * 1.5 - at.z * 1.1), sin(at.x * 1.2 + at.y * 1.6)));
	float rim = pow(1.0 - clamp(dot(m, eye), 0.0, 1.0), 3.0); float fold = 1.0 - clamp(UV.x * 2.3, 0.0, 1.0);
	ALBEDO = paint(bee_haze(cloud_late(cloud_colour(m, eye, fold, 0.0, rim), m, eye, rim), -eye, distance(at, CAMERA_POSITION_WORLD), 0.55));
}
