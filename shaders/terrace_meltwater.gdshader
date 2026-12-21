shader_type spatial;
render_mode cull_disabled;

void fragment() {
	float ripple = 0.5 + 0.5*sin(UV.y*113.0 - TIME*5.6 + 1.4*sin(UV.x*8.2));
	float lanes = 0.5 + 0.5*cos(UV.x*21.0 + 1.7*sin(UV.y*20.0));
	float edge = smoothstep(0.0, 0.18, min(UV.x, 1.0-UV.x));
	ALBEDO = mix(vec3(0.123,0.15,0.123),vec3(0.20,0.34,0.36),edge*0.78+0.15*ripple);
	ROUGHNESS = 0.28 + 0.20*lanes;
	SPECULAR = 0.62;
	NORMAL_MAP = vec3(0.5+0.09*(lanes-.5),0.5+0.10*(ripple-.5),1.0);
	NORMAL_MAP_DEPTH = 0.45;
}
