shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// The wallpaper behind Wonderland's red door (scripts/world/wonder_red.gd). Stripes, and an old-fashioned pattern over them, with an eye in every leaf of it.
// They're shut wherever you're looking. They're open round the edges of what you see, and they've got you. UV: in lengths of the pattern. COLOR.a: how dirty.
uniform vec4 ground = vec4(0.235, 0.050, 0.060, 1.0);
uniform vec4 stripe = vec4(0.180, 0.034, 0.052, 1.0);
uniform vec4 gilt = vec4(0.560, 0.400, 0.170, 1.0);
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform float awake = 1.0;                                             // 0: it's only wallpaper
varying vec3 world_at;
varying vec3 world_n;

void vertex() { world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }

float dice(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 u = UV, aa = fwidth(UV) + 1e-5; float soft = max(aa.x, aa.y) * 1.2 + 0.004, far = clamp(max(aa.x, aa.y) * 9.0, 0.0, 1.0);
	float s = abs(fract(u.x * 2.0) - 0.5) * 2.0; vec3 c = mix(ground.rgb, stripe.rgb, smoothstep(0.5 - soft * 4.0, 0.5 + soft * 4.0, s)); float pin = 1.0 - smoothstep(0.02, 0.02 + soft * 4.0, abs(s - 0.5) - 0.012);
	// the pattern: pointed ovals, every other row half a one along
	vec2 q = u; float col = floor(q.x); q.y += 0.5 * mod(col, 2.0); vec2 cell = floor(q), p = (fract(q) - 0.5) * vec2(1.0, 1.0);
	float edge = 0.250 * (1.0 + cos(6.28318 * p.y)); float vine = 1.0 - smoothstep(0.010, 0.010 + soft, abs(abs(p.x) - edge) * 0.72 - 0.004);
	float a = atan(p.x, p.y), r = length(p * vec2(1.25, 0.92)); float leaf = 0.250 + 0.062 * cos(a * 6.0) + 0.020 * cos(a * 18.0); float rim = abs(r - leaf); float leaves = max(1.0 - smoothstep(0.008, 0.008 + soft, rim - 0.006), (1.0 - smoothstep(0.0, soft + 0.004, abs(sin(a * 3.0)) * r - 0.006)) * step(0.150, r) * step(r, leaf));
	vec2 t = vec2(abs(p.x), p.y - 0.385 * sign(p.y)); float bud = 1.0 - smoothstep(0.0, soft, length(t * vec2(1.6, 1.0)) - 0.040);
	float d1 = dice(cell), d2 = dice(cell + 17.0); float line = max(max(vine, leaves), bud);
	// the eye
	vec2 e = p / vec2(0.150, 0.105); float mid = length(SCREEN_UV - 0.5) * 2.0; float open = awake * smoothstep(0.42 + 0.25 * d1, 0.75 + 0.25 * d1, mid) * step(0.30, d2) * (1.0 - far);
	open *= 1.0 - step(0.965, fract(TIME * (0.11 + 0.08 * d1) + d2)) ;
	float lid = max(1.0 - e.x * e.x, 0.0), up = 0.86 * lid * open, down = 0.60 * lid; float es = soft / 0.105;
	float in_eye = smoothstep(-es, es, min(up - e.y, e.y + down)) * step(abs(e.x), 1.0);
	float lash = 1.0 - smoothstep(0.055, 0.055 + es, min(abs(e.y - mix(-down, up, 0.5 + 0.5 * open)), abs(e.y + down)) - 0.02); lash *= step(abs(e.x), 1.02);
	vec3 T = dFdx(world_at) * dFdy(UV).y - dFdy(world_at) * dFdx(UV).y, B = dFdy(world_at) * dFdx(UV).x - dFdx(world_at) * dFdy(UV).x; float det = dFdx(UV).x * dFdy(UV).y - dFdy(UV).x * dFdx(UV).y; T = normalize(T * sign(det) + 1e-9); B = normalize(B * sign(det) + 1e-9);
	vec3 way = normalize(CAMERA_POSITION_WORLD - world_at); vec2 look = vec2(dot(way, T), dot(way, B)); vec2 g = (e - look * vec2(0.62, 0.30)) * vec2(1.42, 1.0);
	float iris = 1.0 - smoothstep(0.50, 0.50 + es, length(g)), pupil = 1.0 - smoothstep(0.24, 0.24 + es, length(g)), glint = 1.0 - smoothstep(0.08, 0.08 + es, length(g - vec2(-0.16, 0.18)));
	vec3 white = mix(vec3(0.72, 0.66, 0.50), vec3(0.42, 0.12, 0.10), smoothstep(0.35, 1.0, abs(e.x))); vec3 eye = mix(white, mix(vec3(0.60, 0.42, 0.08), vec3(0.20, 0.10, 0.02), smoothstep(0.30, 0.50, length(g))), iris); eye = mix(eye, vec3(0.015), pupil); eye = mix(eye, vec3(0.9), glint * 0.8);
	line *= 1.0 - smoothstep(1.25, 1.05, length(e)); line = max(line, lash * (1.0 - in_eye * 0.6));
	float metal = line * (1.0 - far * 0.6); c = mix(c, gilt.rgb * (0.75 + 0.35 * d1), metal * 0.80); c = mix(c, gilt.rgb * 0.6, pin * 0.35); c = mix(c, eye, in_eye);
	// a hundred years of damp and gravy
	vec4 n1 = texture(dust, u * 0.21), n2 = texture(dust, u * vec2(1.3, 0.31) + 0.37); float damp = smoothstep(0.44, 0.72, n1.r + 0.25 * COLOR.a) , run = smoothstep(0.50, 0.75, n2.r) * (0.35 + 0.65 * COLOR.a); c *= 1.0 - 0.52 * damp * COLOR.a - 0.30 * run; c = mix(c, vec3(0.055, 0.052, 0.030), 0.55 * smoothstep(0.55, 0.95, COLOR.a + 0.7 * (n1.r - 0.5))); float worn = smoothstep(0.60, 0.80, texture(dust, u * 0.9 + 0.11).r); c = mix(c, vec3(0.30, 0.24, 0.17), worn * 0.30 * (1.0 - in_eye));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c, vec3(0.0)), vec3(2.2)); ROUGHNESS = mix(mix(0.86, 0.42, metal), 0.18, in_eye); METALLIC = 0.0; SPECULAR = mix(0.25, 0.6, max(metal, in_eye)); EMISSION = (OUTPUT_IS_SRGB ? eye : pow(eye, vec3(2.2))) * in_eye * 0.22;
}
