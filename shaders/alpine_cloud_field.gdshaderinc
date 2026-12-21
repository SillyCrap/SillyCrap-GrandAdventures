// Shared by the high sky and the ground's broad cloud shadow. A single
// world-space field means the puffs and the shade move in the same wind.
const float CLOUD_CEILING = 1120.0;
const float CLOUD_SCALE = 0.00205;

float alpine_noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	vec4 n=fract(sin(vec4(0.0,1.0,149.0,150.0)+dot(i,vec2(1.0,149.0)))*43758.5453);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}

vec2 alpine_cloud_coord(vec3 origin, vec3 ray, float tick) {
	float rise=max(1.0,CLOUD_CEILING-origin.y);
	float reach=rise/max(.105,ray.y);
	float phase=tick*.02617994;
	return (origin.xz+ray.xz*reach)*CLOUD_SCALE+
		vec2(sin(phase)*.76,sin(phase*.8)*.46);
}

float alpine_billows(vec2 p) {
	return alpine_noise(p)*.58+alpine_noise(p*2.13+vec2(8.0,4.0))*.30+
		alpine_noise(p*5.1-vec2(3.0,7.0))*.12;
}

float alpine_cloud_cutoff(float overcast) {
	return mix(.59,.42,overcast);
}
