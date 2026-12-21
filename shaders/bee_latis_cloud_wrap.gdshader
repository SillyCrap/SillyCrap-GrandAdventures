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

// A dense amber body with a pale curved shoulder and warm, thin
// wings. Opacity is used to reveal the ivory sky, never the outer world.
vec4 honey_deck(vec3 eye, vec3 d, float layer_y, float cut, float solar) {
	vec2 p = vapor_coords(eye, d, layer_y);
	vec2 warp = vec2(texture(billow,p*1.36+vec2(.19,.08)).r,
		texture(billow,p*1.19+vec2(.73,.41)).r)-.5;
	vec2 q = p + .069*warp;
	float body = texture(billow,q).r*.83
		+ texture(billow,q*3.08+vec2(.24,.73)).r*.17;
	float sunward = texture(billow,q+vec2(-.028,-.018)).r;
	float rounded = smoothstep(cut-.12,cut+.39,body);
	float light = clamp(.45+(body-sunward)*3.8+.10*solar,0.0,1.0);
	float rim = (1.0-smoothstep(cut+.01,cut+.22,body))*smoothstep(cut-.11,cut+.11,body);
	vec3 deep = vec3(.54,.23,.045);
	vec3 gold = vec3(.91,.54,.114);
	vec3 lit = vec3(1.0,.74,.25);
	vec3 cloud = mix(deep,gold,light);
	cloud = mix(cloud,lit,rounded*light*.69+rim*.36);
	cloud += vec3(.13,.067,.016)*rim*solar;
	return vec4(cloud,smoothstep(cut-.13,cut+.13,body));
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
	vec3 aerial = mix(vec3(.98,.953,.825), vec3(1.0,.984,.907), horizon);
	aerial += vec3(.013,.014,.019) * solar;
	if (d.y >= 0.0) {
		vec4 distant = honey_deck(local_eye,d,137.0,.575,solar);
		vec4 near = honey_deck(local_eye,d,89.0,.548,solar);
		float cloud_space = smoothstep(.035,.24,d.y);
		aerial = mix(aerial,mix(distant.rgb,vec3(1.0,.82,.42),.22),distant.a*cloud_space*.63);
		aerial = mix(aerial,near.rgb,near.a*cloud_space*.97);
	} else {
		vec4 lower = honey_deck(local_eye,d,-57.0,.40,solar);
		float floor_blend = smoothstep(.015,.32,-d.y);
		aerial = mix(aerial,mix(vec3(1.0,.77,.31),lower.rgb,.30+lower.a*.65),floor_blend);
	}
	ALBEDO = clamp(aerial,vec3(0.0),vec3(1.0));
}
