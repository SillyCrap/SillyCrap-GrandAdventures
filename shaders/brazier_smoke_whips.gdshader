shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 downwind = vec2(0.0);
uniform float phase_seed = 0.0;
varying float life;

vec3 curl_at(float t, float age, float lane) {
	vec2 axis = length(downwind) > .019 ? normalize(downwind) : vec2(1.0, 0.0);
	vec2 side = vec2(-axis.y, axis.x);
	float angle = t * 5.15 - 1.63;
	float r = (.096 + lane * .021) * (.89 + age * .49);
	float sign_lane = mix(1., -1., lane);
	float lift = .14 + age * .53;
	vec2 curl = downwind * pow(lift / 1.36, 1.28);
	curl += axis * (.028 + t * .19 + (sin(angle) - sin(-1.63)) * r);
	curl += side * ((.023 + .046 * (1.0 - cos(t * PI))) * sign_lane);
	curl += downwind * t * (.39 + age * .28);
	return vec3(curl.x, lift + t * .245 + (cos(angle) - cos(-1.63)) * r, curl.y);
}

void vertex() {
	float t = UV.x;
	float lane = UV2.x;
	life = fract(TIME * .41 + phase_seed + lane * .52);
	vec3 center = curl_at(t, life, lane);
	vec3 tangent = normalize(curl_at(t + .008, life, lane) - curl_at(t - .008, life, lane));
	mat4 to_local = inverse(MODEL_MATRIX);
	vec3 view_axis = (to_local * vec4(INV_VIEW_MATRIX[2].xyz, 0.0)).xyz;
	vec3 width_dir = cross(tangent, view_axis);
	if (length(width_dir) < .01) {
		width_dir = cross(tangent, abs(tangent.y) < .9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0));
	}
	float width = (.021 - lane * .004) * pow(max(.001, sin(PI * t)), .68);
	VERTEX = center + normalize(width_dir) * UV.y * width;
}

void fragment() {
	float duration = smoothstep(.045, .17, life) * (1.0 - smoothstep(.50, .87, life));
	float stroke = 1.0 - smoothstep(.23, 1.0, abs(UV.y));
	float tips = smoothstep(0.0, .12, UV.x) * (1.0 - smoothstep(.60, 1.0, UV.x));
	ALBEDO = mix(vec3(.92, .57, .19), vec3(1.0, .84, .53), stroke * .78);
	float gust = mix(.25, 1.0, smoothstep(.015, .065, length(downwind)));
	ALPHA = duration * stroke * tips * .56 * gust;
}
