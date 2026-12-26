// Matches scripts/wind.gd. Global wind is the sheltered baseline; restore
// outdoor exposure locally, independently of which camera is viewing a plant.
float dock_wind_weight(vec3 at, vec3 center, float inner, float outer) {
	return 1.0 - smoothstep(inner, outer, distance(at, center));
}
float local_wind_exposure(vec3 at, float seconds) {
	float sheltered = 0.28;
	if (at.z > -220.0) {
		sheltered = mix(sheltered,0.20,dock_wind_weight(at,vec3(0.0,1.0,3.0),16.0,43.0));
		sheltered = mix(sheltered,0.14,dock_wind_weight(at,vec3(-124.0,-32.0,-69.0),20.0,54.0));
		sheltered = mix(sheltered,0.10,dock_wind_weight(at,vec3(-175.0,-30.0,-120.0),28.0,57.0));
	}
	float open = smoothstep(145.0, 190.0, at.y) * (1.0 - smoothstep(-920.0, -790.0, at.z));
	if (at.z > -220.0) {
		open = max(open, dock_wind_weight(at, vec3(52.0,32.0,-98.0),20.0,48.0));
		open = max(open, dock_wind_weight(at, vec3(297.0,37.31,-108.4),25.0,58.0));
		open = max(open, dock_wind_weight(at, vec3(311.0,41.0,-45.0),20.0,52.0));
	} else if (at.z > -710.0) {
		open = max(open, dock_wind_weight(at, vec3(-204.0,84.0,-500.0),16.0,46.0));
	} else {
		open = max(open, dock_wind_weight(at, vec3(-217.0,172.43,-882.0),19.0,47.0));
		open = max(open, dock_wind_weight(at, vec3(-203.0,225.0,-861.75),20.0,50.0));
		open = max(open, dock_wind_weight(at, vec3(-157.0,225.0,-911.45),20.0,50.0));
		open = max(open, dock_wind_weight(at, vec3(65.0,205.0,-972.0),25.0,55.0));
	}
	float ceiling = mix(sheltered,1.0,open);
	float phase = at.x*0.021+at.z*0.017+at.y*0.009;
	float pulse = 0.64*sin(seconds*0.23+phase)+0.36*sin(seconds*0.49-phase*0.83);
	float activity = smoothstep(-0.58,0.65,pulse);
	float floor_wind = 0.18*smoothstep(0.28,1.0,ceiling);
	return mix(floor_wind,ceiling,activity);
}
