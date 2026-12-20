shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 shade : source_color = vec4(0.38, 0.42, 0.48, 1.0);
uniform vec4 light_tint : source_color = vec4(0.74, 0.78, 0.82, 1.0);
uniform float density = 1.6;
uniform float seed = 0.0;
uniform float rise = 1.0;
uniform bool column = true;
uniform vec4 trail[5];
uniform int trail_count = 0;
uniform vec3 trail_metric = vec3(1.0);
uniform vec2 drift = vec2(0.0);
uniform float drift_exponent = 2.0;
uniform bool checkpoint_steam = false;
uniform vec3 steam_extent = vec3(1.0);
uniform vec4 steam_puffs[5];
uniform float steam_weights[5];
uniform vec4 steam_shapes[5];
uniform float view_end = 24.0;
varying vec3 surface_local;
varying mat4 view_to_box;

void vertex() {
	surface_local = VERTEX;
	view_to_box = inverse(MODELVIEW_MATRIX);
}

// The unit proxy box carries a continuous 3D density field, never a facing
// image. Wind shifts the plume center without rotating it toward the camera.
float field(vec3 p, float time) {
	float height = clamp(p.y + 0.5, 0.0, 1.0);
	float lift_clock = height * 13.0 - time;
	vec3 q = p;
	float envelope;
	if (column) {
		vec2 wiggle = vec2(sin(lift_clock * 0.73), cos(lift_clock * 0.91 + 1.3)) * (0.022 + height * 0.057);
		q.xz -= wiggle * height + drift * pow(height, drift_exponent);
		float width = mix(0.077, 0.32, height);
		envelope = 1.0 - smoothstep(width * 0.14, width, length(q.xz));
		envelope *= smoothstep(0.0,.045,height) * (1.0 - smoothstep(.35,.99,height));
	} else {
		q *= trail_metric;
		q.x += sin(q.y * 18.0 + time) * 0.017;
		q.z += cos(q.y * 20.0 - time * 0.75) * 0.016;
		envelope = 0.0;
		for (int i = 0; i < 4; i++) {
			if (i >= trail_count - 1) { break; }
			vec3 a = trail[i].xyz;
			vec3 b = trail[i+1].xyz;
			vec3 line = b - a;
			float along = clamp(dot(q - a,line) / max(dot(line,line),0.00001),0.0,1.0);
			float progress = (float(i) + along) / 4.0;
			float radius = mix(0.038,0.135,progress);
			float r = length(q - mix(a,b,along));
			float weight = mix(trail[i].w,trail[i+1].w,along);
			envelope = max(envelope, (1.0 - smoothstep(radius * 0.15,radius,r)) * weight);
		}
		q *= 2.4;
		lift_clock = q.y * 16.0 - time;
	}
	float curl = sin(q.x * 17.0 + q.z * 8.0 + cos(lift_clock * 1.52));
	float lace = sin(q.z * 21.0 - q.x * 13.0 + lift_clock * 1.72);
	float fine = sin(dot(q, vec3(32.0, 22.0, -38.0)) - time * 0.74);
	float grain = smoothstep(-0.66, 0.63, curl * 0.55 + lace * 0.30 + fine * 0.15);
	return envelope * mix(0.31, 1.0, grain);
}

float steam_field(vec3 p, float clock) {
	vec3 q = p * steam_extent;
	// Soft round billows with rolling density, all depth-tested by the volume.
	float curls = sin(q.x * 29.0 + q.y * 21.0 - clock * 2.8)
		* cos(q.z * 26.0 - q.y * 18.0 + clock * 1.9);
	float density_here = 0.0;
	for (int i = 0; i < 5; i++) {
		float w = steam_weights[i];
		if (w < .009) { continue; }
		vec4 puff = steam_puffs[i];
		vec4 shape = steam_shapes[i];
		vec3 d = (q - puff.xyz) / max(.032,puff.w);
		float y = clamp(d.y,-1.0,1.0);
		float crown = smoothstep(-.25,.78,y);
		d.x -= shape.x * (.42 * y + .41 * crown) + shape.w * y;
		d.z -= .20 * shape.y * y;
		d.x /= mix(.68,1.21,crown) + .10 * shape.y;
		d.y *= .90 + .17 * shape.y;
		d.z *= 1.15 + .13 * shape.x;
		float contour = dot(d,d);
		// Roll the crown out on one side and cut a small trough below it.
		float fold = exp(-9.0 * (d.y + .12) * (d.y + .12));
		contour += fold * smoothstep(-.25,.96,d.x * (shape.x > 0.0 ? -1.0 : 1.0)) * .31;
		float edge = 1.0 - smoothstep(.085,1.04,contour + curls * .15);
		float pocket = edge * w;
		density_here = max(density_here,pocket) + .25 * min(density_here,pocket);
	}
	return density_here * (.78 + .22 * curls);
}

void fragment() {
	float range_fade = 1.0 - smoothstep(view_end * 0.7, view_end, length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz));
	if (range_fade <= 0.001) { discard; }
	float depth = texture(scene_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 view_hit = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 hit = (view_to_box * vec4(view_hit.xyz / max(view_hit.w, 0.0000001), 1.0)).xyz;
	bool ortho = PROJECTION_MATRIX[3][3] > 0.5;
	vec3 dir = ortho ? normalize((view_to_box * vec4(0.0, 0.0, -1.0, 0.0)).xyz)
		: normalize(surface_local - view_to_box[3].xyz);
	vec3 back = -dir;
	vec3 safe = mix(vec3(-1.0), vec3(1.0), step(vec3(0.0), back)) * max(abs(back), vec3(0.00001));
	vec3 exits = max((-vec3(0.5) - surface_local) / safe, (vec3(0.5) - surface_local) / safe);
	float far_t = min(min(exits.x, exits.y), exits.z);
	if (!ortho) { far_t = min(far_t, length(surface_local - view_to_box[3].xyz)); }
	float near_t = max(0.0, dot(surface_local - hit, dir));
	if (far_t - near_t <= 0.0001) { discard; }
	int steps = checkpoint_steam ? 14 : 8;
	float ds = (far_t - near_t) / float(steps);
	float time = TIME * rise + seed;
	float optical = 0.0;
	float highlights = 0.0;
	for (int i = 0; i < steps; i++) {
		vec3 p = surface_local - dir * (far_t - (float(i) + 0.5) * ds);
		float d = (checkpoint_steam ? steam_field(p,time) : field(p,time)) * ds;
		optical += d;
		highlights += d * smoothstep(-0.37, 0.37, p.y * 0.62 - p.x * 0.42 + p.z * 0.34);
	}
	ALBEDO = mix(shade.rgb, light_tint.rgb, highlights / max(optical, 0.0001));
	float optical_scale = column ? (checkpoint_steam ? length(dir * steam_extent) * 1.25 : 1.0) : length(dir * trail_metric) * 3.1;
	ALPHA = (1.0 - exp(-optical * density * optical_scale)) * range_fade * light_tint.a;
}
