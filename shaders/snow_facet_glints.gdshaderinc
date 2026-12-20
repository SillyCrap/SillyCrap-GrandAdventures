// Shared fresh-snow crystal pattern. Each tiny facet is anchored in
// world space, turning on only when the camera catches its angle.
float sf_hash(highp vec2 p) {
	highp vec3 f = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	f += dot(f, f.yzx + 19.19);
	return fract((f.x + f.y) * f.z);
}
vec2 snow_facet_glints(highp vec2 ground, vec3 eye_delta, float meters_per_pixel,
		float powder, float gain) {
	float visible = powder * gain * (1.0-smoothstep(.028,.066,meters_per_pixel));
	visible *= 1.0-smoothstep(7.0,13.0,length(eye_delta));
	if (visible > .003) {
		highp vec2 grid = ground * 3.2;
		highp vec2 cell = floor(grid);
		float seed = sf_hash(cell + vec2(7.1,16.3));
		if (seed > .38) {
			vec2 seed2 = vec2(sf_hash(cell+29.45),sf_hash(cell-58.27));
			vec2 local = fract(grid) - mix(vec2(.23),vec2(.77),seed2);
			vec2 axis = vec2(cos(seed*41.8),sin(seed*41.8));
			vec2 grain = vec2(dot(local,axis),dot(local,vec2(-axis.y,axis.x)));
			vec3 eye = normalize(eye_delta);
			// Different little crystal faces peak at different angles.
			float facing = dot(eye.xz,axis) + .26*eye.y;
			float response = 1.0 - smoothstep(.070,.34,abs(facing-(seed2.x-.5)*1.25));
			float armlength = mix(.115,.175,seed2.y);
			float pixel = min(.060,3.2*meters_per_pixel*.58);
			float core = 1.0 - smoothstep(.034,.076+pixel,length(grain*vec2(.89,1.21)));
			float arm_h = (1.0-smoothstep(.008,.025+pixel*.65,abs(grain.y)))
				* (1.0-smoothstep(.027,armlength+pixel,abs(grain.x)));
			float arm_v = (1.0-smoothstep(.008,.025+pixel*.65,abs(grain.x)))
				* (1.0-smoothstep(.025,armlength*.73+pixel,abs(grain.y)));
			float facet = max(core,max(arm_h,arm_v)*.78) * response * visible;
			float halo = (1.0-smoothstep(.071,.177+pixel,length(grain)))
				* response * visible;
			return vec2(facet,halo);
		}
	}
	return vec2(0.0);
}
