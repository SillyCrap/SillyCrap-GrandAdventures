shader_type spatial;
// The chess hall's board (scripts/world/wonder_chess.gd): old stone squares, worn at the edges, clawed, and burnt here and there. UV is in squares.
// On the floor there's his gold in some of them: glow[] says how much, square by square. When it's over it goes through the whole room, floor, walls and ceiling, from where he'll be.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cloud : repeat_disable, filter_linear_mipmap;
uniform vec3 pale = vec3(0.68, 0.63, 0.52);
uniform vec3 ink = vec3(0.135, 0.125, 0.150);
uniform vec3 gold = vec3(1.0, 0.68, 0.22);
uniform float glow[64];
uniform bool floor_ = false;
uniform float side = 0.0;                                       // (which wall: they're not all burnt in the same places)
uniform float wave = -1.0;                                      // how far it's got, in metres
uniform vec3 from = vec3(0.0);
varying vec3 at;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

// How far it is to the nearest vein, in squares: the same width wherever it runs.
float vein_(vec2 p, float at_) { const float e = 0.004; float a = texture(dust, p).r; vec2 g = vec2(texture(dust, p + vec2(e, 0.0)).r - a, texture(dust, p + vec2(0.0, e)).r - a) / e; return abs(a - at_) / max(length(g), 0.6); }

void vertex() { at = VERTEX; }

void fragment() {
	vec2 cell = floor(UV), q = fract(UV); float h = hash(cell + side * 17.0), odd = mod(cell.x + cell.y, 2.0);
	vec2 p = (h > 0.5 ? UV.yx : UV) * 0.31 + h * 5.3; float a = texture(dust, p).r, b = texture(dust, p * 3.7 + 0.31).r, fine = texture(dust, UV * 5.3).r;
	float px = fwidth(UV.x) + fwidth(UV.y), v1 = vein_(p + 0.02 * (b - 0.5), 0.52), v2 = vein_(p * 2.3 + 0.4 + 0.03 * (fine - 0.5), 0.47); float thin = 0.0008 + 0.0019 * b;
	float vein = max((1.0 - smoothstep(thin, thin * 2.2 + px * 0.4, v1)), 0.6 * (1.0 - smoothstep(thin, thin * 2.0 + px * 0.8, v2)) * smoothstep(0.45, 0.65, a)); float cloudy = exp(-v1 * 42.0);
	vec3 c = odd > 0.5 ? pale * (0.80 + 0.30 * a) * (0.92 + 0.14 * h) : ink * (0.75 + 0.7 * a) * (0.9 + 0.5 * h); c = mix(c, odd > 0.5 ? vec3(0.42, 0.33, 0.24) : vec3(0.40, 0.36, 0.33), vein * 0.62 + cloudy * 0.12);
	float e = min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y)), chip = 0.022 * smoothstep(0.52, 0.80, texture(dust, UV * 1.9).r) + 0.010 * fine;
	float joint = 1.0 - smoothstep(0.004 + chip, 0.010 + chip + px, e), worn = 1.0 - smoothstep(0.0, 0.085, e - chip); c *= 1.0 - 0.28 * worn; c = mix(c, vec3(0.018, 0.015, 0.018), joint);
	float torn = 0.0;                                           // three claws, in one square out of seven
	if (h > 0.86) { vec2 r = q - 0.5; float t = (h - 0.86) * 45.0; r = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * r; for (int k = -1; k < 2; k++) { float x = r.x - float(k) * 0.13 - 0.22 * r.y * r.y; torn = max(torn, (1.0 - smoothstep(0.010, 0.012 + px, abs(x) + 0.03 * smoothstep(0.1, 0.4, abs(r.y)))) * (1.0 - smoothstep(0.30, 0.38, abs(r.y + float(k) * 0.05)))); } }
	c = mix(c, odd > 0.5 ? vec3(0.17, 0.12, 0.09) : vec3(0.30, 0.27, 0.25), torn);
	float hot = texture(dust, UV * 0.107 + side * 0.37 + 0.13).r + 0.10 * (b - 0.5) + 0.03 * (fine - 0.5), burnt = smoothstep(0.59, 0.74, hot); c = mix(c, c * vec3(0.72, 0.52, 0.36), smoothstep(0.52, 0.63, hot)); c = mix(c, c * 0.16 + vec3(0.012, 0.008, 0.006), burnt * 0.94);
	float grime = texture(dust, UV * 0.043 + 0.7).r; c *= 0.74 + 0.46 * grime;
	// the gold
	float on = 0.0; vec4 s = texture(cloud, h > 0.5 ? vec2(1.0 - q.x, q.y) : q); if (floor_) { ivec2 i = ivec2(cell); if (i.x >= 0 && i.y >= 0 && i.x < 8 && i.y < 8) on = glow[i.y * 8 + i.x]; }
	if (wave >= 0.0) { float d = distance(at, from), late = wave - d + 1.6 * (h - 0.5); on = max(on, smoothstep(0.0, 2.5, late) * (0.42 + 0.75 * exp(-max(late, 0.0) * 0.16)) * (floor_ || h > 0.42 ? 1.0 : 0.0)); }
	float line = smoothstep(0.80, 0.885, s.r), halo = s.r * s.r * s.r, run = 0.72 + 0.28 * sin(s.g * 12.566 - TIME * 1.7 + h * 6.0); vec3 g = (gold * line * 1.9 + gold * vec3(1.0, 0.55, 0.30) * halo * 0.42) * on * run;
	c = mix(c, c * 0.55, line * 0.5 * float(floor_)); c += gold * line * 0.05 * float(floor_) * (1.0 - burnt);                    // (you can just make out where it would be)
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); ROUGHNESS = clamp(0.30 + 0.38 * b + 0.30 * worn + 0.35 * burnt + 0.4 * torn, 0.0, 1.0); SPECULAR = 0.42; EMISSION = OUTPUT_IS_SRGB ? g * 0.85 : pow(g, vec3(1.6)) * 1.5;
}
