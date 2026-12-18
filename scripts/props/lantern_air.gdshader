shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform vec4 amber_pools[3];
uniform vec3 drift = vec3(0.0);
uniform float snow_weight = 0.0;
varying float opacity;
varying float cold_air;
varying float flash;

void vertex() {
	int slot = int(round(INSTANCE_CUSTOM.x * 2.0));
	vec4 pool = amber_pools[slot];
	float key = INSTANCE_CUSTOM.y;
	float fall = mix(0.5, 0.86, INSTANCE_CUSTOM.z);
	float turns = TIME * mix(0.26, fall, snow_weight) + key * 13.4;
	float span = fract(turns);
	float rise = mix(span, 1.0 - span, snow_weight);
	float swing = sin(turns * 13.0 + key * TAU);
	vec2 cross = vec2(cos(key * 31.3 + span * 2.8), sin(key * 31.3 + span * 2.8));
	vec3 offset = vec3(cross.x * 0.83, mix(-1.32, 1.18, rise), cross.y * 0.83);
	offset.xz += drift.xz * (span - 0.22) * 0.21;
	offset.xz *= 0.48 + INSTANCE_CUSTOM.z * 0.89;
	vec3 p = pool.xyz + offset;
	float in_light = 1.0 - smoothstep(0.42, 1.95, length(offset * vec3(0.9, 0.65, 0.9)));
	float age = smoothstep(0.0, 0.15, span) * (1.0 - smoothstep(0.78, 1.0, span));
	float close_fade = smoothstep(0.26, 1.05, distance(p, CAMERA_POSITION_WORLD));
	vec3 view_position = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float distance_fade = 1.0 - smoothstep(11.0, 22.0, length(view_position));
	opacity = pool.w * in_light * age * close_fade * distance_fade * (0.71 + swing * 0.16);
	cold_air = snow_weight;
	flash = swing;
	float size = mix(0.021, 0.064, snow_weight) * (0.64 + INSTANCE_CUSTOM.z * 0.82);
	VERTEX = view_position + vec3(VERTEX.xy * size, 0.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q * vec2(0.99, 1.11));
	float core = 1.0 - smoothstep(0.16, 0.69, d);
	float fringe = 1.0 - smoothstep(0.3, 0.98, d);
	ALBEDO = mix(vec3(1.0, 0.53, 0.19), vec3(1.0, 0.74, 0.42), cold_air) * (1.13 + flash * 0.07);
	ALPHA = (core * 0.82 + fringe * 0.16) * opacity;
}
