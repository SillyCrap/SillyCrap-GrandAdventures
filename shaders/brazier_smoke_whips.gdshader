shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 downwind = vec2(0.0);
uniform float phase_seed = 0.0;
varying float life;
varying float fold;

vec3 ribbon_at(float t, float age, float lane) {
	float speed = length(downwind);
	vec2 axis = speed > .001 ? downwind / speed : vec2(1.0, 0.0);
	vec2 side = vec2(-axis.y, axis.x);
	float gust = smoothstep(.012, .18, speed);
	float wave = t * 9.4 - age * 10.5 + lane * 2.0;
	float sweep = mix(.64, 1.0, smoothstep(.0, .56, age));
	float bend = pow(t, 1.62);
	vec2 stream = axis * (gust * (1.32 - lane * .22) * sweep * bend);
	stream += side * bend * gust * (sin(wave) * .20 + mix(.12,-.19,lane));
	float rise = (1.19 - lane * .30 - gust * .53) * t;
	rise += sin(wave + .65) * t * gust * .16;
	return vec3(stream.x, .07 + rise + lane * t * .05, stream.y);
}

void vertex() {
	float t = UV.x;
	float lane = UV2.x;
	life = fract(TIME * .46 + phase_seed + lane * .49);
	vec3 center = ribbon_at(t, life, lane);
	vec3 tangent = normalize(ribbon_at(min(t + .008, 1.0), life, lane) - ribbon_at(max(t - .008, 0.0), life, lane));
	vec3 view_axis = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[2].xyz, 0.0)).xyz;
	vec3 width_dir = cross(tangent, view_axis);
	if (length(width_dir) < .01) {
		width_dir = cross(tangent, abs(tangent.y) < .9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0));
	}
	width_dir = normalize(width_dir);
	vec3 edge_axis = normalize(cross(tangent, width_dir));
	fold = sin(t * 8.7 - life * 9.6 + lane * 1.8);
	float twist = fold * t * .96;
	width_dir = width_dir * cos(twist) + edge_axis * sin(twist);
	float width = (.080 - lane * .016) * pow(max(.001, sin(PI * t)), .62);
	VERTEX = center + width_dir * UV.y * width;
}

void fragment() {
	float duration = smoothstep(.015, .16, life) * (1.0 - smoothstep(.61, .97, life));
	float across = abs(UV.y);
	float soft_edge = 1.0 - smoothstep(.28, 1.0, across);
	float tip = smoothstep(0.0, .13, UV.x) * (1.0 - smoothstep(.72, 1.0, UV.x));
	float satin = .52 + fold * .27 - UV.y * .12;
	ALBEDO = mix(vec3(.78, .41, .12), vec3(1.0, .82, .50), satin);
	float gust = mix(.20, 1.0, smoothstep(.018, .096, length(downwind)));
	ALPHA = duration * soft_edge * tip * .61 * gust;
}
