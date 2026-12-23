// Camera-local for split-screen. Follow the arrival span and the cross
// square instead of treating the surrounding empty air as part of town.
uniform vec3 city_origin;
uniform vec3 city_forward = vec3(0.0, 0.0, -1.0);

bool camera_inside_honey_city(vec3 eye) {
	vec3 offset = eye - city_origin;
	float inward = dot(offset, city_forward);
	float side = abs(dot(offset, cross(city_forward, vec3(0.0, 1.0, 0.0))));
	bool span = inward > 3.0 && inward < 58.0 && side < 12.8;
	bool cross_square = inward > 31.5 && inward < 56.0 && side < 34.5;
	bool clouds = inward > 3.0 && inward < 118.0 && side < 70.0;      // (the way over them: scripts/world/fun_clouds.gd)
	bool stair = inward > -50.0 && inward <= 3.0 && side < 6.0 && offset.y > -30.0 && offset.y < 7.5;      // (up out of the mountain)
	return stair || ((span || cross_square || clouds) && offset.y > -38.0 && offset.y < 34.0);
}
