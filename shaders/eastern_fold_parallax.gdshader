shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back, depth_draw_opaque;
uniform sampler2D ridge_image : source_color, filter_linear_mipmap, repeat_disable;
uniform float photo_residency = 0.0;
uniform bool city_replacement = false;
uniform vec3 weather_tint : source_color = vec3(.59,.68,.80);
uniform float weather_strength = .82;
uniform float sun_dusk = 0.0;
uniform vec3 gate_center = vec3(204.0,119.0,-624.0);
varying vec3 world_at;

void vertex() {
	world_at = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec3 eye=CAMERA_POSITION_WORLD-gate_center;
	bool exterior_view = length(eye.xz)<54.5 && eye.y>-14.0 && eye.y<21.0;
	if (!exterior_view || photo_residency<.52) { discard; }
	vec4 picture=texture(ridge_image,UV);
	if (picture.a<.30) { discard; }
	// Same atmosphere and distance law as the backdrop terrain, with
	// gentler haze to preserve window frames, terrace edges and colors.
	float depth=1.0-exp(-distance(world_at,CAMERA_POSITION_WORLD)*.00182);
	float wash=clamp(depth*weather_strength*.88,0.0,.85);
	vec3 day_air=mix(vec3(.295,.425,.57),weather_tint,.27);
	vec3 dusk_air=mix(vec3(.29,.243,.36),weather_tint,.36);
	vec3 air=mix(day_air,dusk_air,sun_dusk);
	vec3 tint=mix(vec3(.84,.90,.98),vec3(.55,.39,.46),sun_dusk);
	vec3 subject=picture.rgb*tint;
	float base=smoothstep(.855,.994,UV.y);
	ALBEDO=mix(subject,air,min(wash+base*.10,.89));
	// Haze is only a color grade. Keep buildings opaque and let actual
	// cloud surfaces occlude them rather than dissolving the silhouettes.
	ALPHA=picture.a;
	ALPHA_SCISSOR_THRESHOLD=city_replacement ? .34 : .30;
}
