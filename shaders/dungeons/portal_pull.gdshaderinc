// The way everything goes that a hidden gate drags in (scripts/dungeons/portal_pull.gd): slowly at first, faster and faster, round and into the dark.
// One instance: MODEL_MATRIX's axes are the gate's (z out of it), its origin is where this one comes loose. Everything's in the world's metres.
uniform vec3 mouth;                       // the middle of the hole
uniform float flash = 0.0;                // lightning, just now
uniform float surge = 0.0;                // somebody's just gone through: 1 pushes it all back out
uniform vec2 far_fade = vec2(34.0, 42.0);
const vec3 JADE = vec3(0.30, 0.98, 0.70);
const vec3 VIOLET = vec3(0.66, 0.24, 1.0);

vec3 pulled(vec3 from, mat3 gate, float s, float turns) {
	vec3 rel = (from - mouth) * gate;     // (gate is turned, not stretched)
	float r = length(rel.xy); float a = atan(rel.y, rel.x);
	float left = 1.0 - min(s, 1.0);           // (s < 0: before it came loose, further out)
	float side = rel.z < 0.0 ? -1.0 : 1.0;
	r *= pow(left, 1.30); a += turns * s * s * s;
	float z = rel.z * pow(left, 0.72) - side * 0.35 * smoothstep(0.9, 1.0, s);
	return mouth + gate * vec3(cos(a) * r, sin(a) * r, z);
}
