// What's been put in it lately: a foot, a drop, a goat. Each is (x, z, when, how hard). scripts/liquid/liquid.gd keeps the list.
uniform highp vec4 wet_rings[24];
uniform int wet_count = 0;
uniform highp vec4 wet_where = vec4(0.0);                      // where they all are: least x, z, most x, z
#ifndef HONEY_LIGHT_INCLUDED
global uniform highp float liquid_now;
#endif

// Water: rings that run outwards and die away. Height, and which way it slopes.
vec3 ripples(highp vec2 p) {
	vec3 o = vec3(0.0); if (wet_count == 0 || any(lessThan(p, wet_where.xy - 6.0)) || any(greaterThan(p, wet_where.zw + 6.0))) return o;
	for (int i = 0; i < wet_count; i++) {
		highp vec2 d = p - wet_rings[i].xy; float a = mod(liquid_now - wet_rings[i].z, 3600.0); if (a > 4.0) continue; float r = length(d); float front = 0.12 + 1.35 * a; if (abs(r - front) > 1.6) continue;
		float w = 0.16 + 0.22 * a, q = (r - front) / w, k = 6.283 / (0.17 + 0.09 * a); float e = 0.62 * exp(-q * q - a * 1.15) / (1.0 + front * 0.7) * wet_rings[i].w; o.x += e * cos((r - front) * k); o.yz -= e * k * sin((r - front) * k) * d / max(r, 0.02);
	}
	return o;
}
// Honey: a dent with a fat rim, that takes its time to close.
vec3 dents(highp vec2 p) {
	vec3 o = vec3(0.0); if (wet_count == 0 || any(lessThan(p, wet_where.xy - 3.0)) || any(greaterThan(p, wet_where.zw + 3.0))) return o;
	for (int i = 0; i < wet_count; i++) {
		highp vec2 d = p - wet_rings[i].xy; float a = mod(liquid_now - wet_rings[i].z, 3600.0); if (a > 7.0) continue; float r = length(d); float s = wet_rings[i].w; float R = (0.16 + 1.3 * s) * (1.0 + 0.10 * a); if (r > R * 3.0) continue;
		float f = smoothstep(0.0, 0.10, a) * exp(-a * 0.55) * (1.0 - smoothstep(5.0, 7.0, a)) * s; float u = exp(-r * r / (R * R)), v = (r - R * 1.45) / (R * 0.5), rim = 0.42 * exp(-v * v); o.x += f * (rim - u); o.yz += f * (2.0 * r / (R * R) * u - rim * 2.0 * v / (R * 0.5)) * d / max(r, 0.02);
	}
	return o;
}
