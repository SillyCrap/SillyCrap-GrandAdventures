// Camera-local for split-screen: a tunnel or exterior view never reveals the
// dome because another camera crossed the city threshold.
uniform vec3 city_origin;
uniform vec3 city_forward = vec3(0.0, 0.0, -1.0);

bool camera_inside_honey_city(vec3 eye) {
	vec3 offset = eye - city_origin;
	float inward = dot(offset, city_forward);
	float lateral = dot(offset, cross(city_forward, vec3(0.0, 1.0, 0.0)));
	return inward > 3.0 && inward < 82.0 && abs(lateral) < 40.0 &&
		offset.y > -14.0 && offset.y < 29.0;
}
