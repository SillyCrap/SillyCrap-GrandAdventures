shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_opaque;

#include "res://shaders/bee_latis_dome_gate.gdshaderinc"

uniform sampler2D billow : repeat_enable, filter_linear_mipmap;

void vertex() {
	// Just ahead of clear depth. A screen quad covers down/upward corners
	// even when the normal environment or a small camera far plane changes.
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	POSITION = vec4(VERTEX.xy, -0.99996, 1.0);
	#else
	POSITION = vec4(VERTEX.xy, 0.00002, 1.0);
	#endif
}

vec2 vapor_coords(vec3 eye, vec3 d, float layer_y) {
	// Rounded direction-space projection avoids vertical streaks as
	// the camera grazes the horizon; eye shift gives gentle parallax.
	float arc = acos(clamp(abs(d.y), 0.0, 1.0));
	vec2 heading = d.xz / max(length(d.xz), 0.0001);
	vec2 p = heading * (0.44 * arc) + eye.xz * .0011 + vec2(layer_y * .0037, layer_y * -.0014);
	return p + vec2(TIME * .00066, -TIME * .00023);
}

vec3 vapor_deck(vec3 eye, vec3 d, float layer_y, vec3 shadow, vec3 bright, float coverage, float thickness) {
	vec2 p = vapor_coords(eye, d, layer_y);
	// Advect both the broad body and the irregular outline; use a second
	// lookup toward the sun to model self-shadowing without light spill.
	vec2 distort = vec2(texture(billow, p * 1.31 + vec2(.21, .09)).r,
		texture(billow, p * 1.17 + vec2(.76, .46)).r) - 0.5;
	vec2 q = p + 0.094 * distort;
	float mass = texture(billow, q).r * 0.78 + texture(billow, q * 3.26 + vec2(.24,.73)).r * 0.22;
	float sun_mass = texture(billow, q + vec2(-0.023, -0.016)).r;
	float edge = smoothstep(coverage - 0.19, coverage + 0.22, mass);
	float flank = clamp(0.63 + (mass - sun_mass) * 3.5 - (mass - coverage) * 0.55, 0., 1.);
	return mix(shadow, bright, flank) * (0.72 + edge * 0.28 * thickness);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	if (!camera_inside_honey_city(eye)) {
		discard;
	}
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 view_ray=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,-0.94,1.0);
	#else
	vec4 view_ray=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,0.06,1.0);
	#endif
	vec3 d=normalize((INV_VIEW_MATRIX*vec4(normalize(view_ray.xyz),0.0)).xyz);
	vec3 local_eye = eye - city_origin;
	vec3 sun_dir = normalize(vec3(-0.62, 0.24, -0.73));
	float solar = pow(max(0.0, dot(d, sun_dir)), 14.0);
	float horizon = exp(-abs(d.y) * 10.0);
	vec3 aerial = mix(vec3(.77,.48,.17), vec3(.99,.79,.45), horizon);
	aerial += vec3(.12,.103,.053) * solar;
	if (d.y >= 0.0) {
		vec3 clouds = vapor_deck(local_eye, d, 89.0,
			vec3(.76,.53,.26), vec3(1.0,.93,.74), .54, .64);
		float body = texture(billow, vapor_coords(local_eye, d, 89.0)).r;
		float mask = smoothstep(.31,.61,body);
		aerial = mix(aerial, clouds + vec3(.14,.106,.052)*solar, mask * smoothstep(.02,.17,d.y));
	} else {
		vec3 sea = vapor_deck(local_eye, d, -57.0,
			vec3(.73,.47,.2), vec3(1.0,.89,.66), .46, .7);
		aerial = mix(aerial, sea + vec3(.13,.105,.057)*solar, smoothstep(.012,.20,-d.y));
	}
	ALBEDO = aerial;
}
