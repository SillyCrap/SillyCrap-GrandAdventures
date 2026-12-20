shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/checkpoint_smoke_flow.gdshaderinc"

uniform vec2 downwind = vec2(0.0);
uniform float phase_seed = 0.0;
uniform float rise = .78;
uniform float plume_height = 1.36;
varying float fold;
varying float slip;

vec3 ribbon_at(float t, float clock, float lane) {
	float h = mix(lane * .164, .92 - lane * .145, t);
	vec2 spine = checkpoint_smoke_spine(h, downwind, clock);
	float roll = sin(h * 12.4 - clock * 3.8 + .8);
	float a = h * 4.6 - clock * 1.9;
	// The second slip curls around the core, within the wispy edge of the volume.
	spine += vec2(cos(a), sin(a)) * h * mix(-.061,.127,lane) * (.8 + .2 * roll);
	return vec3(spine.x, plume_height * h, spine.y);
}

void vertex() {
	float t = UV.x;
	float lane = UV2.x;
	float clock = TIME * rise + phase_seed;
	vec3 center = ribbon_at(t, clock, lane);
	vec3 tangent = normalize(ribbon_at(min(t + .008, 1.0), clock, lane) - ribbon_at(max(t - .008, 0.0), clock, lane));
	vec3 view_axis = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[2].xyz, 0.0)).xyz;
	vec3 width_dir = cross(tangent, view_axis);
	if (length(width_dir) < .01) {
		width_dir = cross(tangent, abs(tangent.y) < .9 ? vec3(0.0,1.0,0.0) : vec3(1.0,0.0,0.0));
	}
	width_dir = normalize(width_dir);
	vec3 edge_axis = normalize(cross(tangent, width_dir));
	float height_progress = center.y / plume_height;
	slip = lane;
	fold = sin(height_progress * 12.4 - clock * 3.8 + lane * 2.2);
	float twist = fold * .88;
	width_dir = width_dir * cos(twist) + edge_axis * sin(twist);
	float pinch = .65 + .35 * smoothstep(-.85,.60,fold);
	float width = (.092 - lane * .034) * pinch * pow(max(.001, sin(PI * t)), .67) * mix(.49, 1.45, t);
	VERTEX = center + width_dir * UV.y * width;
}

void fragment() {
	float across = abs(UV.y);
	// A bright edge and a translucent center give the fold a drawn silhouette.
	float rim = smoothstep(.30,.67,across) * (1.0 - smoothstep(.68,1.0,across));
	float body = 1.0 - smoothstep(.58,1.0,across);
	float taper = smoothstep(0.0,mix(.055,.15,slip),UV.x) * (1.0 - smoothstep(.61,1.0,UV.x));
	float lobe = mix(.44, 1.0, smoothstep(-.68,.62, fold));
	float accent = clamp(.28 + .18 * fold + rim * .53 - UV.y * .10, 0.0, 1.0);
	ALBEDO = mix(vec3(.59,.29,.095), vec3(1.0,.88,.61), accent);
	ALPHA = taper * lobe * (mix(.50,.34,slip) * body + .34 * rim);
}
