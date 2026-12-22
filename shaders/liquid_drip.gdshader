shader_type spatial;
// Something dripping: it fills at the lip, sags, draws out on a thread, lets go, falls and lands. Honey takes its time over it.
// UV: x round it, y down it. UV2.x: 0 the thread that stays up, 1 the drop that falls. INSTANCE_CUSTOM: dice, how far down it lands, how fat, seconds a turn.
render_mode blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/honey_light.gdshaderinc"
uniform float thick = 1.0;                                  // 1 honey, 0 water
varying float fat;
varying float big_;
varying vec3 lay;
void vertex() {
	float dice = INSTANCE_CUSTOM.x, fall = INSTANCE_CUSTOM.y, size = INSTANCE_CUSTOM.z, turn = INSTANCE_CUSTOM.w; float p = fract(liquid_now / turn + dice); float let_go = mix(0.62, 0.80, thick); float grown = clamp(p / let_go, 0.0, 1.0); float reach = min(mix(0.05, 0.42, thick), fall * 0.7) * pow(grown, mix(1.5, 3.4, thick)) + size * 0.8 * smoothstep(0.0, 0.3, grown); float since = max(p - let_go, 0.0) * turn; float a = UV.x * 6.2832, t = UV.y; vec3 out_ = vec3(cos(a), 0.0, sin(a)); float r, y; vec3 n = out_;
	if (UV2.x < 0.5) { float back = smoothstep(0.0, mix(0.12, 0.7, thick), since); float len = reach * (1.0 - back * 0.94); y = -len * t; float neck = mix(1.0, 0.16, smoothstep(0.0, 0.5, grown)); r = size * (mix(1.0, neck, smoothstep(0.0, 0.35, t)) + 0.5 * back * smoothstep(0.6, 1.0, t)) * smoothstep(0.0, 0.25, grown + back) * (1.0 - smoothstep(0.85, 1.0, t) * step(0.001, since)); n.y = -0.2; }
	else { float drop = reach + 4.9 * since * since; float land = step(fall, drop); float hit = max(since - sqrt(max(fall - reach, 0.0) / 4.9), 0.0) * land; float big = size * mix(0.35, 1.0, smoothstep(0.05, 0.8, grown)); float v = t * 3.1416; float speed = min(since * 1.6, 0.7) * (1.0 - land); r = big * sin(v) * (1.0 - 0.30 * speed); y = -min(drop, fall) + big * cos(v) * (1.0 + speed) + big * 0.9 * pow(1.0 - t, 3.0) * (1.0 - land); n = normalize(vec3(out_.x * sin(v), cos(v), out_.z * sin(v)));
		if (land > 0.5) { float flat_ = smoothstep(0.0, mix(0.08, 0.5, thick), hit); r = big * sin(v) * mix(1.0, 2.6, flat_); y = -fall + big * (cos(v) + 1.0) * mix(1.0, 0.16, flat_) * (1.0 - smoothstep(0.4, 1.0, hit / max(turn * (1.0 - let_go), 0.1))); } r *= smoothstep(0.02, 0.12, p); }
	VERTEX = out_ * r + vec3(0.0, y, 0.0); NORMAL = n; fat = r / max(size, 0.001); big_ = r; lay = n;
}
void fragment() {
	vec3 n = normalize(NORMAL), a, l; vec4 m; float face = clamp(dot(n, VIEW), 0.0, 1.0);
	if (thick > 0.5) { honey(VERTEX, n, VIEW, SCREEN_UV, 0.03 + 3.5 * big_ * face, false, 0.0, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l, m); BACKLIGHT = out_(vec3(0.30, 0.085, 0.004)); }
	else { highp vec3 there; vec3 b = through(VERTEX, n, SCREEN_UV, 0.5, 0.0, INV_PROJECTION_MATRIX, there).rgb * mix(vec3(1.25), vec3(0.78, 0.86, 0.88), face); l = OUTPUT_IS_SRGB ? out_(b) : b; a = vec3(0.02); m = vec4(0.0); }
	ALBEDO = a; EMISSION = l; RADIANCE = m; NORMAL = n; ROUGHNESS = 0.06; SPECULAR = 0.5;
}
