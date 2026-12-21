shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;

#include "res://shaders/bee_latis_dome_gate.gdshaderinc"
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 surface_local;
varying mat4 view_to_box;
void vertex() {
	surface_local = VERTEX;
	view_to_box = inverse(MODELVIEW_MATRIX);
}

float lobe(vec3 p, vec3 center, vec3 extent) {
	vec3 d = (p - center) / extent;
	return 1.0 - smoothstep(0.03, 1.0, dot(d,d));
}

float honey_field(vec3 p, float t) {
	vec3 q = p + vec3(.024 * sin(p.z * 13.0 + t), .025 * sin(p.x * 15.5 - t), .022 * cos(p.y * 10.0 - t));
	float a = lobe(q,vec3(-.22,.02,-.06),vec3(.22,.31,.25));
	float b = lobe(q,vec3(-.08,.08,-.17),vec3(.24,.35,.21));
	float c = lobe(q,vec3(.13,.13,-.02),vec3(.28,.33,.25));
	float d = lobe(q,vec3(.24,-.02,.16),vec3(.20,.24,.22));
	float e = lobe(q,vec3(.01,-.11,.18),vec3(.25,.24,.25));
	float f = lobe(q,vec3(-.24,-.13,.18),vec3(.17,.23,.17));
	float g = lobe(q,vec3(.33,.04,-.19),vec3(.11,.22,.14));
	float puffs = max(max(max(a,b),max(c,d)),max(max(e,f),g));
	float seams = .77 + .23 * sin(q.x * 26.0 - q.z * 19.0 + 3.2 * sin(q.y * 20.0 - t)) *
		cos(q.z * 24.0 + q.y * 7.0 + t);
	return max(0.0, puffs * seams - .035);
}

void fragment() {
	if (!camera_inside_honey_city(CAMERA_POSITION_WORLD)) { discard; }
	float depth = texture(scene_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 scene_hit = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 hit = (view_to_box * vec4(scene_hit.xyz / max(scene_hit.w, .0000001), 1.0)).xyz;
	vec3 dir = normalize(surface_local - view_to_box[3].xyz);
	vec3 back = -dir;
	vec3 safe = mix(vec3(-1.0), vec3(1.0), step(vec3(0.0), back)) * max(abs(back), vec3(.00001));
	vec3 exits = max((vec3(-.5) - surface_local) / safe, (vec3(.5) - surface_local) / safe);
	float far_t = min(min(exits.x, exits.y), min(exits.z, length(surface_local-view_to_box[3].xyz)));
	float near_t = max(0.0, dot(surface_local-hit,dir));
	float travel = far_t-near_t;
	if (travel <= .0001) { discard; }
	float ds = travel / 12.0;
	float optical = 0.0;
	float crowns = 0.0;
	for (int i=0; i<12; ++i) {
		vec3 p = surface_local - dir*(far_t-(float(i)+.5)*ds);
		float d = honey_field(p,TIME*.37)*ds;
		optical += d;
		crowns += d*smoothstep(-.33,.32,p.y - .27*p.x - .28*p.z);
	}
	float gleam = crowns/max(optical,.0001);
	vec3 amber = vec3(0.91, 0.48, 0.15);
	vec3 gold = vec3(1.0, 0.78, 0.41);
	vec3 lit = vec3(1.0, 0.956, 0.767);
	ALBEDO = mix(amber,gold,smoothstep(.05,.63,gleam));
	ALBEDO = mix(ALBEDO,lit,gleam*gleam*.89);
	ALPHA = 1.0 - exp(-optical*12.6);
	if (ALPHA < .01) { discard; }
}
