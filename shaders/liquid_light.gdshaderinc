#ifndef LIQUID_LIGHT_INCLUDED
#define LIQUID_LIGHT_INCLUDED
// How light goes about in water and honey: what's behind it seen through it, bent and coloured by how much of it there is to see through;
// what's in front of it mirrored on top. Both renderers: colours in here are linear light, out() puts them the way the renderer wants them.
// #define SOLID before including this if you can't see through it: merely having the screen to hand makes a shader wait till last, with the see-through things,
// and then it's painted over the water in front of it (and a phone has to copy its picture for it).
#ifndef SOLID
uniform sampler2D seen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform highp sampler2D far_tex : hint_depth_texture, filter_nearest, repeat_disable;
#endif

vec3 lin(vec3 c) { return OUTPUT_IS_SRGB ? pow(max(c, vec3(0.0)), vec3(2.2)) : c; }
vec3 out_(vec3 c) { return OUTPUT_IS_SRGB ? pow(max(c, vec3(0.0)), vec3(0.4545)) : c; }
float bright(vec3 c) { return dot(c, vec3(0.21, 0.72, 0.07)); }

#ifndef SOLID
// what the camera sees there, as a place (view space)
highp vec3 spot(highp vec2 uv, highp mat4 inv) {
	highp float d = textureLod(far_tex, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	highp vec4 v = inv * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
#else
	highp vec4 v = inv * vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	return v.xyz / v.w;
}
highp vec2 onto(highp vec3 p, highp mat4 proj) { highp vec4 o = proj * vec4(p, 1.0); return o.xy / o.w * 0.5 + 0.5; }

// The far side, seen through the surface at [from] that faces [n]: rgb what's there, a how far the light came through it (m). [blur]: how cloudy, a doubling a time.
vec4 through(highp vec3 from, vec3 n, highp vec2 uv, float bend, float blur, highp mat4 inv, out highp vec3 where) {
	where = spot(uv, inv); float straight = max(length(where - from), 0.0); highp vec2 to = uv + n.xy * vec2(1.0, -1.0) * bend * clamp(straight, 0.0, 1.0) / max(-from.z, 0.4);
	to = clamp(to, vec2(0.002), vec2(0.998)); highp vec3 there = spot(to, inv); if (there.z < from.z + 0.01) { where = there; return vec4(lin(textureLod(seen_tex, to, blur).rgb), length(there - from)); }      // (not something standing in front of it)
	return vec4(lin(textureLod(seen_tex, uv, blur).rgb), straight);
}

// What it mirrors: a ray from [from] along [way] till it gets behind something on the screen. a: 0 if it never does (then it's the sky).
vec4 mirrored(highp vec3 from, vec3 way, highp mat4 proj, highp mat4 inv, float dither) {
	if (way.z > 0.5) return vec4(0.0);
	highp float go = 0.10 + 0.022 * -from.z, along = go * (0.55 + 0.45 * dither), was = 0.0; highp vec2 last = vec2(-1.0);
	for (int i = 0; i < 26; i++) {
		highp vec3 p = from + way * along; if (p.z > -0.05) break; highp vec2 uv = onto(p, proj); uv.x = uv.x < 0.0 ? -uv.x : uv.x > 1.0 ? 2.0 - uv.x : uv.x;      // (past the side of the screen: more of the same, the other way round)
		if (uv.y < 0.0 || uv.y > 1.0) { uv = clamp(uv, vec2(0.005), vec2(0.995)); return spot(uv, inv).z < -900.0 ? vec4(0.0) : vec4(lin(textureLod(seen_tex, uv, 2.0).rgb), 0.85 * smoothstep(0.5, 0.1, way.z)); }
		highp float under = spot(uv, inv).z - p.z;
		if (under > 0.0 && under < (along - was) * 2.0 + 0.3) {
			highp float a = was, b = along; for (int k = 0; k < 5; k++) { highp float m = (a + b) * 0.5; highp vec3 q = from + way * m; highp vec2 w = onto(q, proj); w.x = w.x < 0.0 ? -w.x : w.x > 1.0 ? 2.0 - w.x : w.x; if (spot(w, inv).z > q.z) b = m; else a = m; }
			highp vec3 q = from + way * b; uv = onto(q, proj); uv.x = uv.x < 0.0 ? -uv.x : uv.x > 1.0 ? 2.0 - uv.x : uv.x; float off = spot(uv, inv).z - q.z;
			if (off < 0.25 + 0.03 * -q.z + (along - was) * 0.3) { return vec4(lin(textureLod(seen_tex, uv, 0.0).rgb), smoothstep(0.5, 0.1, way.z)); } last = uv; }
		else if (under > 0.0) last = uv; else last.x = -1.0;
		was = along; go *= 1.22; along += go;
	}
	return last.x < 0.0 || spot(last, inv).z < -900.0 ? vec4(0.0) : vec4(lin(textureLod(seen_tex, last, 1.0).rgb), 0.9 * smoothstep(0.5, 0.1, way.z));      // (behind something when the ray ran out)
}
#endif
// A rounded edge can seem to face away while you still see it. Then it would mirror the sky like glass paper: turn it to the eye a little.
vec3 facing(vec3 n, vec3 look, float least) { float d = dot(n, look); return d < least ? normalize(n + look * (least - d) * 1.4) : n; }
float dithered(highp vec2 px) { return fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))); }
#endif
