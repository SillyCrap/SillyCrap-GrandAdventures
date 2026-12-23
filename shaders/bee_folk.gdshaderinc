// The little bees of Bee-lantis (scripts/world/bee_folk.gd): how they move. Shared by their bodies and their wings.
// UV.x: which part it is (see PARTS there), UV.y: how far along it. UV2.x: what it belongs to that only some of them carry (0: everybody has it), UV2.y: how far out on a wing.
#define LANES 40
global uniform float window_dusk;
uniform bool traffic = false;            // the ones in the air fly by themselves: along [from_] to [to_] and back (w: how high over, how fast)
uniform vec4 from_[LANES];
uniform vec4 to_[LANES];
varying float part; varying float along_; varying float dice; varying float shut; varying vec3 mine;

vec3 lane_at(int k, float t, float d) {
	vec3 a = from_[k].xyz; vec3 b = to_[k].xyz; float back = step(0.5, fract(t)); float u = fract(t * 2.0); float go = mix(u, smoothstep(0.0, 1.0, u), 0.7); if (back > 0.5) go = 1.0 - go;
	vec3 side = normalize(cross(b - a, vec3(0.0, 1.0, 0.0)) + vec3(0.0001)); float open = sin(go * 3.14159);
	vec3 p = mix(a, b, go); p.y += from_[k].w * pow(open, 0.8) + (back > 0.5 ? 0.9 : 0.0) * open; p += side * (back > 0.5 ? -0.8 : 0.8) * open;
	return p + (vec3(sin(t * 190.0 + d * 40.0), sin(t * 260.0 + d * 70.0), cos(t * 170.0 + d * 55.0)) * 0.22 + (vec3(d, fract(d * 7.3), fract(d * 13.7)) - 0.5) * 1.1) * (0.35 + 0.65 * open);
}

// (varyings can only be written in vertex() itself: this goes at the top of it)
#define NOTE part = floor(UV.x + 0.5); along_ = UV.y; mine = VERTEX; dice = traffic ? INSTANCE_CUSTOM.z : INSTANCE_CUSTOM.y; shut = traffic ? 0.0 : INSTANCE_CUSTOM.w;

void move(inout vec3 v, inout vec3 n, vec2 uv, vec2 uv2, vec4 c) {
	float part_ = floor(uv.x + 0.5); float has = floor((traffic ? c.w : c.x) * 16.0 + 0.5); float d = traffic ? c.z : c.y; float tool = floor(uv2.x + 0.5);
	if (tool > 0.5 && abs(tool - has) > 0.5) { v = vec3(0.0); return; }
	float hard = traffic ? 1.0 : c.z;
	if (part_ == 5.0) { v.y += (sin(TIME * 95.0 + d * 60.0) * 0.62 + 0.12) * uv2.y * hard - 0.30 * uv2.y * (1.0 - hard); v.z += 0.25 * uv2.y * (1.0 - hard); }
	else { v.y += 0.10 * sin(TIME * 5.5 + d * 30.0) * max(v.z - 0.08, 0.0) * hard; if (part_ == 6.0 && v.y < -0.15) v.z += 0.05 * sin(TIME * 7.0 + d * 20.0 + v.x * 9.0) * (-0.15 - v.y) * 4.0 * hard; }
	if (!traffic) return;
	int k = int(c.x * float(LANES)); float t = TIME * to_[k].w + c.y; vec3 at = lane_at(k, t, d); vec3 way = lane_at(k, t + 0.0012, d) - at; way = normalize(way + vec3(0.00001, 0.0, 0.0)); way.y *= 0.45; way = normalize(way);
	vec3 side = normalize(cross(way, vec3(0.0, 1.0, 0.0))); vec3 up = cross(side, way); float big = 0.36 + 0.10 * d; vec3 p = at + (side * v.x + up * v.y - way * v.z) * big; n = normalize(side * n.x + up * n.y - way * n.z); v = p;
}
