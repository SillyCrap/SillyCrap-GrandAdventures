// How cold it is at a spot in the lower world, 0 (always green) to 1 (always snow): the same sum as scripts/land/climate.gd, which gives the numbers (tell()).
// climate 0: this material doesn't ask. Used by land.gdshader (the ground) and land_rock.gdshader (whatever stone lies on it).
uniform float climate = 0.0;
uniform vec2 cold_band = vec2(-26.0, -7.0);
uniform vec4 warm_valley = vec4(0.0, -58.0, -100.0, 0.0);
uniform vec2 warm_valley_z = vec2(-260.0, -200.0);
uniform vec4 warm_sun = vec4(0.0, 28.0, 56.0, 0.0);
uniform vec2 warm_sun_z = vec2(-170.0, -110.0);
uniform vec3 warm_south = vec3(0.0, 70.0, 130.0);
uniform vec3 hot_water[8];            // (climate.gd, HOT)
uniform float hot_thaws = 9.0;
float ramp(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }      // (smoothstep, but it may run downwards too)
float chill(vec3 p) {
	float warm = max(warm_valley.x * ramp(warm_valley.y, warm_valley.z, p.x) * ramp(warm_valley_z.x, warm_valley_z.y, p.z), max(warm_sun.x * ramp(warm_sun.y, warm_sun.z, p.x) * ramp(warm_sun_z.x, warm_sun_z.y, p.z), warm_south.x * ramp(warm_south.y, warm_south.z, p.z)));
	float cold_ = ramp(cold_band.x, cold_band.y, p.y - warm);
	if (p.x > -150.0 && p.x < -70.0 && p.z > -496.0 && p.z < -374.0) {      // (by the hot water in the monks' forest)
		float best = 1000.0;
		for (int i = 0; i < 7; i++) { vec2 a = hot_water[i].xy, d = hot_water[i + 1].xy - a; float t = clamp(dot(p.xz - a, d) / max(dot(d, d), 0.001), 0.0, 1.0); best = min(best, distance(p.xz, a + d * t) - mix(hot_water[i].z, hot_water[i + 1].z, t)); }
		cold_ *= ramp(0.0, hot_thaws, best + 1.6 * sin(p.x * 0.31 + p.z * 0.17) + 1.1 * sin(p.z * 0.43 - p.x * 0.23));
	}
	return cold_;
}
