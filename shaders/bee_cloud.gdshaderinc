// What the clouds over Bee-lantis are painted with: the sea and the ones to stand on (bee_latis_honey_cloud_sea), and the folk among them (bee_cloud_folk, bee_cloud_wisp).
// Cream where the light gets to them, honey underneath and in the folds. Colours the way they come out on the screen: paint() last.
#include "res://shaders/bee_sky.gdshaderinc"
vec3 cloud_deep(float sunk) { return mix(vec3(0.80, 0.58, 0.41), vec3(0.78, 0.51, 0.27), sunk); }

// [m] which way it faces; [eye] towards whoever's looking; [fold] 1: out in the open, 0: right down in a crease; [sunk] how honeyed; [rim] how much of an edge it is.
vec3 cloud_colour(vec3 m, vec3 eye, float fold, float sunk, float rim) {
	float lit = dot(m, normalize(BEE_SUN + vec3(0.0, 0.42, 0.0))) * 0.5 + 0.5; float day = smoothstep(0.10, 0.98, lit * 0.74 + fold * 0.34 - 0.06);
	vec3 honey = mix(vec3(0.945, 0.785, 0.555), vec3(0.93, 0.70, 0.40), sunk);
	vec3 cream = mix(vec3(0.965, 0.920, 0.825), vec3(0.960, 0.865, 0.665), sunk);
	vec3 c = mix(cloud_deep(sunk), honey, smoothstep(0.0, 0.58, day)); c = mix(c, cream, smoothstep(0.38, 1.0, day));
	c = mix(c, vec3(0.93, 0.68, 0.58), 0.34 * smoothstep(0.35, -0.7, m.y) * fold);                                                                 // (rosy underneath)
	return mix(c, vec3(1.0, 0.95, 0.80), rim * (0.25 + 0.5 * lit) * fold);                                                                          // (the light comes through the thin edges)
}

// The sun behind it, and the night.
vec3 cloud_late(vec3 c, vec3 m, vec3 eye, float rim) {
	float through = pow(max(dot(-eye, BEE_SUN), 0.0), 3.0); c = mix(c, vec3(1.0, 0.94, 0.74), through * (0.10 + 0.55 * rim));                         // (and round the edges of what stands before the sun)
	return mix(c, c * vec3(0.40, 0.37, 0.55) + vec3(0.10, 0.045, 0.0) * smoothstep(0.3, -0.6, m.y), window_dusk);
}
