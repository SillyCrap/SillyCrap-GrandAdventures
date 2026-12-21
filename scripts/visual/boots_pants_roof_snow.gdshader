shader_type spatial;
render_mode cull_disabled;

uniform float puff : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Hold the ridge and the feathered skirt down; swell the powder in between.
	float skirt = smoothstep(0.0, 0.21, UV.x) * (1.0 - smoothstep(0.70, 1.0, UV.x));
	float caps = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	float mounds = 0.48 + 0.52 * pow(0.5 + 0.5 * cos(UV.y * 43.98 - UV.x * 3.5), 2.0);
	VERTEX.y += skirt * caps * mounds * (0.13 + 0.60 * puff);
}

void fragment() {
	vec3 slope = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(slope, NORMAL) > 0.0 ? slope : -slope;
	float grain = fract(sin(dot(floor(UV * vec2(143.0, 281.0)), vec2(11.81, 91.7))) * 14373.1);
	ALBEDO = mix(vec3(0.66, 0.74, 0.81), vec3(0.91, 0.94, 0.96), 0.72 + 0.16 * grain);
	ROUGHNESS = 0.93;
}
