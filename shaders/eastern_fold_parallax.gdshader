shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back, depth_prepass_alpha;
uniform sampler2D ridge_image : source_color, filter_linear_mipmap, repeat_disable;
uniform float photo_residency = 0.0;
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
	float gate=(1.0-smoothstep(35.0,57.0,length(eye.xz)))*
		smoothstep(-15.0,-7.0,eye.y)*(1.0-smoothstep(10.0,24.0,eye.y));
	if (gate<.004 || photo_residency<.004) { discard; }
	vec4 picture=texture(ridge_image,UV);
	float opacity=picture.a*gate*photo_residency;
	if (opacity<.009) { discard; }
	// Same atmosphere and distance law as the backdrop terrain, with
	// gentler haze to preserve window frames, terrace edges and colors.
	float depth=1.0-exp(-distance(world_at,CAMERA_POSITION_WORLD)*.00182);
	float wash=clamp(depth*weather_strength*.88,0.0,.85);
	vec3 air=mix(vec3(.295,.425,.57),weather_tint,.27);
	vec3 tint=mix(vec3(.84,.90,.98),vec3(.55,.39,.46),sun_dusk);
	vec3 subject=picture.rgb*tint;
	float base=smoothstep(.805,.994,UV.y);
	ALBEDO=mix(subject,air,min(wash+base*.13,.89));
	// Grades the baked rock foot into the live hillside rather than leaving
	// a hard bottom silhouette where the two surfaces meet.
	ALPHA=opacity*(1.0-base*.60);
}
