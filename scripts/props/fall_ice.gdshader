shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float shard = 0.0;

float grain(vec2 p) {
	vec2 a = fract(p * vec2(0.1031, 0.13787));
	a += dot(a, a.yx + 19.19);
	return fract((a.x + a.y) * a.x);
}

float field(vec2 p) {
	vec2 b = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(b), grain(b+vec2(1.0,0.0)),u.x),
		mix(grain(b+vec2(0.0,1.0)),grain(b+vec2(1.0,1.0)),u.x),u.y);
}

void fragment() {
	vec2 u = UV;
	float width = min(u.x, 1.0-u.x);
	float flow = u.x * 20.0 + 0.83 * field(vec2(u.x*9.0,u.y*3.0));
	float white_rib = smoothstep(0.75,0.99,0.5+0.5*sin(flow*6.283));
	float cloud = field(vec2(u.x*27.0,u.y*5.8)) * 0.66 + field(u*vec2(68.0,19.0)) * 0.34;
	float flutes = field(vec2(u.x*74.0 + u.y*0.6,u.y*6.2));
	float frost = 1.0 - smoothstep(0.03,0.20,width + (cloud-0.55)*0.15);
	frost = max(frost, smoothstep(0.80,0.99,u.y-cloud*0.15+0.07) * 0.92);
	frost = max(frost, (1.0-smoothstep(0.09,0.30,u.y+(cloud-0.5)*0.19)) * 0.91);
	frost = max(frost, smoothstep(0.59,0.90,cloud) * 0.69 + white_rib * 0.14);
	frost = clamp(frost + (1.0-COLOR.a)*0.18, 0.0, 1.0);
	float glancing = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),2.2);
	vec3 deep = mix(vec3(0.078,0.20,0.29),vec3(0.20,0.42,0.51), flutes * 0.62 + cloud * 0.38);
	vec3 white = mix(vec3(0.37,0.65,0.75),vec3(0.83,0.94,0.97),cloud);
	// Tiny cloudy inclusions become softer farther away rather than sparkling
	// like dirt on the camera. These are shading only, not extra particles.
	vec2 cell = u * vec2(63.0, 31.0);
	float pick = grain(floor(cell));
	vec2 bubble_uv = fract(cell) - vec2(0.48 + (pick - 0.5) * 0.27, 0.5);
	float specks = (1.0 - smoothstep(0.08, 0.27, length(bubble_uv * vec2(0.85, 1.5))));
	specks *= step(0.89, pick) * (1.0 - smoothstep(0.17, 0.58, max(fwidth(cell.x), fwidth(cell.y))));
	vec3 tint = mix(deep,white,smoothstep(0.05,0.92,frost));
	tint = mix(tint, vec3(0.60,0.79,0.88), specks * 0.37 * (1.0-frost*0.7));
	tint = mix(tint, vec3(0.73,0.89,0.97), glancing * 0.33 * (1.0 - frost * 0.61));
	ALBEDO = mix(tint, tint * vec3(1.14,1.08,1.02) + vec3(0.05,0.07,0.09),shard * 0.55);
	ROUGHNESS = mix(0.19,0.83,frost);
	SPECULAR = mix(0.67,0.26,frost);
	EMISSION = tint * (0.075 + glancing * 0.032);
}
