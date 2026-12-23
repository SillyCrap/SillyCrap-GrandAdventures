shader_type spatial;
// Comb: six-sided cells with a real inside to them. You see down the wax walls to what's in there: honey with the light in it, nothing, or a lid of wax over it.
// UV: metres along it. UV2: how much of it there is here (0 at its ragged edge, 1 where it's thick), how much sky it sees.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform float across = 0.66;            // a cell, from flat to flat (m)
uniform float glow = 1.0;
global uniform highp float liquid_now;
float h1(highp vec2 p) { highp vec3 f = fract(vec3(p.xyx) * 0.1031); f += dot(f, f.yzx + 33.33); return fract((f.x + f.y) * f.z); }
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
const vec2 R = vec2(1.0, 1.7320508); const vec2 K0 = vec2(1.0, 0.0), K1 = vec2(0.5, 0.8660254), K2 = vec2(-0.5, 0.8660254);
float hexed(highp vec2 p, out vec2 q, out highp vec2 id) { highp vec2 a = mod(p, R) - R * 0.5, b = mod(p - R * 0.5, R) - R * 0.5; q = dot(a, a) < dot(b, b) ? a : b; id = floor((p - q) * 4.0 + 0.5); vec2 z = abs(q); return max(dot(z, K1), z.x); }
void fragment() {
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL); highp vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); highp vec2 ux = dFdx(UV), uy = dFdy(UV); vec3 c1 = cross(py, n), c2 = cross(n, px); vec3 t = c1 * ux.x + c2 * uy.x, b = c1 * ux.y + c2 * uy.y; float turned = sign(dot(px, c1)); t = normalize(t * turned + 1e-9); b = normalize(b * turned + 1e-9);
	highp vec2 p = (UV + 0.05 * vec2(vn(UV * 1.7), vn(UV * 1.7 + 9.0)) + 0.55 * vec2(vn(UV * 0.45 + 30.0), vn(UV * 0.45 + 60.0))) / across; vec2 q; highp vec2 id; float edge = hexed(p, q, id); float px_ = length(max(abs(ux), abs(uy))) / across; float seen = 1.0 - smoothstep(0.10, 0.45, px_);
	float kind = h1(id * 0.37 + 3.0), own = h1(id * 0.61 + 17.0), some = vn(UV * 0.55 + 4.0), much = UV2.x, sky = UV2.y; if (much < 0.02 + 0.16 * own * step(px_, 0.4)) discard; float wall = 0.052 + 0.020 * own;
	float lid = step(kind + 0.45 * (some - 0.5), 0.12); float full = (1.0 - lid) * step(0.36, kind + 0.3 * (some - 0.5)); float deep = (lid > 0.5 ? 0.02 : full > 0.5 ? mix(0.10, 0.62, own * own) : 1.05) * smoothstep(0.05, 0.45, much) + 0.03;
	vec3 look = -VIEW, d = vec3(dot(look, t), dot(look, b), min(dot(look, n), -0.10)); vec3 wax = mix(vec3(0.60, 0.27, 0.038), vec3(0.40, 0.135, 0.014), some) * (0.82 + 0.30 * vn(UV * 7.0)); vec3 col, own_light; vec3 to = n; float rough = 0.55, shiny = 0.45;
	float in_ = 0.5 - wall; float rim = smoothstep(in_ - 0.012, in_ + 0.012, edge);
	// down into it
	float side = 1e3; vec2 hit = vec2(0.0); vec2 k = K0; float e = dot(d.xy, k); float s = (in_ * sign(e) - dot(q, k)) / (abs(e) < 1e-4 ? 1e-4 : e); if (s < side) { side = s; hit = -k * sign(e); } k = K1; e = dot(d.xy, k); s = (in_ * sign(e) - dot(q, k)) / (abs(e) < 1e-4 ? 1e-4 : e); if (s < side) { side = s; hit = -k * sign(e); } k = K2; e = dot(d.xy, k); s = (in_ * sign(e) - dot(q, k)) / (abs(e) < 1e-4 ? 1e-4 : e); if (s < side) { side = s; hit = -k * sign(e); }
	side = max(side, 0.0); float floor_ = deep / -d.z; float down = min(side, floor_) * -d.z; vec2 at = q + d.xy * min(side, floor_); float dark = exp(-down * 2.6);
	if (side < floor_) { col = wax * mix(0.30, 1.0, dark); to = normalize(t * hit.x + b * hit.y + n * 0.35); own_light = vec3(1.0, 0.36, 0.045) * 0.30 * (full > 0.5 ? smoothstep(deep, 0.0, down) * 0.2 + 0.8 * smoothstep(deep - 0.35, deep, down) : 0.25 * (1.0 - dark)); }
	else if (lid > 0.5) { float dome = 1.0 - smoothstep(0.0, in_, edge); vec2 g = q * 1.5 + 0.35 * (vec2(vn(p * 5.0), vn(p * 5.0 + 7.0)) - 0.5); to = normalize(n + (t * g.x + b * g.y) * 0.9); col = mix(wax, vec3(0.62, 0.35, 0.10), 0.45) * (0.75 + 0.35 * dome); own_light = vec3(1.0, 0.42, 0.07) * 0.06; }
	else if (full > 0.5) { float round_ = max(dot(abs(at), K1), abs(at.x)) / in_; to = normalize(n - (t * at.x + b * at.y) * 1.1 * smoothstep(0.55, 1.0, round_)); float swirl = vn(at * 4.0 + id + vec2(0.0, -mod(liquid_now, 3600.0) * 0.05)); col = mix(vec3(0.62, 0.22, 0.015), vec3(0.34, 0.075, 0.004), smoothstep(0.1, 0.9, round_ * 0.4 + swirl * 0.6)); own_light = vec3(1.0, 0.33, 0.028) * (0.42 + 0.62 * swirl) * (0.45 + 0.9 * own) * mix(1.0, 0.55, smoothstep(0.1, 0.6, deep)); rough = 0.10; shiny = 0.6; }
	else { col = vec3(0.10, 0.035, 0.008); own_light = vec3(0.5, 0.13, 0.01) * 0.10 * own; }
	vec2 out_way = abs(q.x) > dot(abs(q), K1) ? K0 * sign(q.x) : K1 * sign(q); float lip = (edge - (0.5 - wall * 0.5)) / wall; vec3 crest = normalize(n + (t * out_way.x + b * out_way.y) * lip * 1.5 * 1.0);
	col = mix(col, wax * 1.18, rim); own_light = mix(own_light, vec3(1.0, 0.40, 0.06) * 0.045, rim); to = normalize(mix(to, crest, rim)); rough = mix(rough, 0.42, rim);
	// far off you don't see cells any more, only what they come to
	vec3 far_col = mix(vec3(0.30, 0.10, 0.010), vec3(0.46, 0.19, 0.025), some); col = mix(far_col, col, seen); own_light = mix(vec3(1.0, 0.36, 0.04) * 0.14, own_light, seen); to = normalize(mix(n, to, seen)); rough = mix(0.6, rough, seen);
	float bald = 1.0 - smoothstep(0.04, 0.22, much); vec3 smear = mix(vec3(0.34, 0.14, 0.022), vec3(0.50, 0.24, 0.05), vn(UV * 3.0)); col = mix(col, smear, bald); own_light *= 1.0 - bald; to = normalize(mix(to, n, bald));
	col *= mix(0.45, 1.0, sky); own_light *= glow;
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(0.4545)) : col; EMISSION = OUTPUT_IS_SRGB ? pow(max(own_light, vec3(0.0)), vec3(0.4545)) * 0.75 : own_light; ROUGHNESS = rough; SPECULAR = shiny; NORMAL = to; BACKLIGHT = OUTPUT_IS_SRGB ? vec3(0.45, 0.22, 0.05) : vec3(0.22, 0.07, 0.008); AO = mix(0.35, 1.0, sky); AO_LIGHT_AFFECT = 0.25;
}
