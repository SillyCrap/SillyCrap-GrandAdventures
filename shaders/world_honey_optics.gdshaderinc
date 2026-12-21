#ifndef WORLD_HONEY_OPTICS_INCLUDED
#define WORLD_HONEY_OPTICS_INCLUDED

// Shared with the Bee-lantis look: caramel where syrup is deep, amber
// where it thins, with no spray foam or blue/watery reflections.
// The material caller supplies optical depth from its actual mesh and
// contact profile, so this doesn't change terrain or fluid physics.
vec3 honey_body(float depth, float warm_edge) {
	float d = clamp(depth, 0.0, 1.65);
	vec3 light = vec3(.85,.51,.142) * exp2(-d*vec3(1.22,2.36,3.85));
	return light + vec3(.18,.094,.023)*clamp(warm_edge,0.0,1.0);
}
vec3 honey_filter(float depth) {
	return exp2(-clamp(depth,.08,1.65)*vec3(.36,1.17,2.94));
}
float honey_transmission(float depth, float rim) {
	return mix(.70,.095,smoothstep(.07,1.3,depth))*(1.0-.64*clamp(rim,0.0,1.0));
}
float honey_crescent(vec2 delta, float time) {
	float r = length(delta);
	float angle = atan(delta.y,delta.x);
	float pulse = fract(time*.22);
	float front = .24+1.68*pulse+.061*sin(angle*3.0+pulse*6.0)+.025*cos(angle*7.0);
	float slit = 1.0-smoothstep(.012,.073,abs(r-front));
	float broken = smoothstep(.13,.65,cos(angle*2.0+time*.54)+.24*sin(angle*5.0));
	return slit * broken * smoothstep(.0,.15,pulse)*(1.0-smoothstep(.49,1.0,pulse));
}
float honey_fold(vec2 p, float t) {
	float drag = sin(p.x*3.8 + sin(p.y*.91-t*.19)*.58);
	return .5+.5*sin(p.y*1.83-t*.68+drag*.62+sin(p.x*1.66+t*.22)*.37);
}
vec3 honey_cream_light(float amount) {
	return vec3(1.0,.90,.67)*amount;
}
#endif
