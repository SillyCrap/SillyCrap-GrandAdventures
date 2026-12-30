shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled;
// Lightning, from one place to another. The mesh is a strip: x 0..1 along it, y -1..1 across. MODEL_MATRIX: x axis = all the way from where it starts to where it hits, origin = where it starts.
// Custom: its own number, how often it goes (0..1 of the time), how thick, how crooked. A bolt with how often = 2 is lit while "hit" says so (scripts/dungeons/portal_pull.gd).
uniform float hit = 0.0;
uniform float rate = 3.4;
uniform vec3 halo : source_color = vec3(0.50, 0.10, 1.0);
uniform vec3 halo_jade : source_color = vec3(0.02, 0.72, 0.42);
varying float lit;
varying float kind;

float rnd(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float knot(float x, float many, float seed) { float k = floor(x * many); return mix(rnd(vec2(k, seed)), rnd(vec2(k + 1.0, seed)), fract(x * many)) - 0.5; }

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float beat = TIME * rate * (0.8 + 0.5 * own.x) + own.x * 17.0;
	float turn = floor(beat); float into = fract(beat);
	bool big = own.y > 1.5;
	lit = big ? hit : step(rnd(vec2(turn, own.x * 91.0)), own.y) * (1.0 - smoothstep(0.18, 0.55, into));
	lit *= 0.72 + 0.28 * sin(TIME * 95.0 + own.x * 60.0);
	kind = fract(own.x * 5.7);
	float seed = own.x * 53.0 + turn + floor(TIME * 16.0) * 0.37;
	float x = VERTEX.x; vec3 a = MODEL_MATRIX[3].xyz; vec3 way = MODEL_MATRIX[0].xyz; float far = length(way);
	vec3 along = way / max(far, 0.001);
	vec3 p1 = normalize(cross(along, abs(along.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))); vec3 p2 = cross(along, p1);
	float tie = min(x, 1.0 - x) * 4.0; tie = clamp(tie, 0.0, 1.0); float crook = own.w * far * tie;
	vec2 off = vec2(knot(x, 4.0, seed) * 0.55 + knot(x, 9.0, seed + 3.0) * 0.32 + knot(x, 20.0, seed + 7.0) * 0.16, knot(x, 4.0, seed + 11.0) * 0.55 + knot(x, 9.0, seed + 13.0) * 0.32 + knot(x, 20.0, seed + 17.0) * 0.16);
	vec3 at = a + way * x + (p1 * off.x + p2 * off.y) * crook;
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz; vec3 dir = (VIEW_MATRIX * vec4(along, 0.0)).xyz;
	vec3 across = normalize(cross(dir, normalize(v)) + vec3(0.0001, 0.0, 0.0));
	VERTEX = v + across * VERTEX.y * own.z * (0.55 + 0.45 * (1.0 - x)) * step(0.01, lit);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	float core = (1.0 - smoothstep(0.08, 0.26, d)); float air = pow(1.0 - d, 1.35);
	vec3 round_ = mix(halo, halo_jade, step(0.52, kind));
	vec3 c = mix(round_, vec3(0.94, 1.0, 0.98), core);
	ALPHA = clamp(max(core, air * 0.86), 0.0, 1.0) * clamp(lit * 1.5, 0.0, 1.0);
	if (ALPHA < 0.01) { discard; }
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)) * mix(1.6, 5.0, core);
}
