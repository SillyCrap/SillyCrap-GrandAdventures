shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Black smoke, a whole sky of it, from the inside (scripts/world/wonder_smoke.gd): what's all round, the way in, and what you'd fall into. It's lit from the moon's side, and it never stops turning over.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform vec3 moon = vec3(0.0, 40.0, 0.0);
uniform vec4 hole = vec4(0.0, -999.0, 0.0, 0.0);               // (where the way in comes through: and how wide)
uniform float heave = 0.0;                                      // how high its waves are, where it's lying down
uniform float warm = 0.0;                                       // 0: nobody's home. 1: somebody is
varying vec3 at;
varying vec3 side;

float all_(vec3 p) { return texture(dust, p.zy).r * side.x + texture(dust, p.xz).r * side.y + texture(dust, p.xy).r * side.z; }
float smoke(vec3 p) { vec3 slow = vec3(TIME * 0.0045, -TIME * 0.0070, TIME * 0.0036); float a = all_(p * 0.013 + slow); return a * 0.60 + all_(p * 0.034 + vec3(a, -a, a) * 0.22 - slow * 1.7) * 0.40; }

void vertex() {
	at = VERTEX; side = pow(abs(NORMAL), vec3(3.0)); side /= side.x + side.y + side.z;
	if (heave > 0.0) { float h = sin(at.x * 0.31 + TIME * 0.23) * sin(at.z * 0.27 - TIME * 0.19) + 0.5 * sin(at.x * 0.72 - at.z * 0.55 + TIME * 0.31); VERTEX.y += heave * h; }
}

void fragment() {
	if (heave == 0.0 && !FRONT_FACING || distance(at, hole.xyz) < hole.w) discard;        // (there's no outside to it: whoever's watching you from a step behind may well be standing there)
	vec3 to = normalize(moon - at); float n = smoke(at), n2 = smoke(at + to * 3.2), thick = smoothstep(0.34, 0.66, n), rim = clamp((n - n2) * 5.5 + 0.12, 0.0, 1.0), near = exp(-distance(at, moon) * 0.045);
	vec3 c = mix(vec3(0.016, 0.013, 0.026), vec3(0.072, 0.058, 0.118), thick); c += vec3(0.30, 0.27, 0.50) * rim * (0.16 + 1.05 * near) * (0.4 + 0.6 * thick); c += vec3(0.22, 0.20, 0.36) * near * near * 0.45;
	c = mix(c, c * vec3(1.45, 1.05, 0.85) + vec3(0.050, 0.022, 0.006) * thick, warm);
	if (heave > 0.0) c *= 0.72;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
