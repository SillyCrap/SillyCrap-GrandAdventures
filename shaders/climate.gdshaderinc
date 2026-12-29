// How cold it is at a spot in the lower world, 0 (always green) to 1 (always snow): the same sum as scripts/land/climate.gd, which gives the numbers (tell()).
// climate 0: this material doesn't ask. Used by land.gdshader (the ground) and land_rock.gdshader (whatever stone lies on it).
uniform float climate = 0.0;
uniform vec2 cold_band = vec2(-26.0, -7.0);
uniform vec4 warm_valley = vec4(0.0, -58.0, -100.0, 0.0);
uniform vec2 warm_valley_z = vec2(-260.0, -200.0);
uniform vec4 warm_sun = vec4(0.0, 28.0, 56.0, 0.0);
uniform vec2 warm_sun_z = vec2(-170.0, -110.0);
uniform vec3 warm_south = vec3(0.0, 70.0, 130.0);
float ramp(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }      // (smoothstep, but it may run downwards too)
float chill(vec3 p) {
	float warm = max(warm_valley.x * ramp(warm_valley.y, warm_valley.z, p.x) * ramp(warm_valley_z.x, warm_valley_z.y, p.z), max(warm_sun.x * ramp(warm_sun.y, warm_sun.z, p.x) * ramp(warm_sun_z.x, warm_sun_z.y, p.z), warm_south.x * ramp(warm_south.y, warm_south.z, p.z)));
	return ramp(cold_band.x, cold_band.y, p.y - warm);
}
