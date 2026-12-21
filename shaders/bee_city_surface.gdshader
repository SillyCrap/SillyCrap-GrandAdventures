shader_type spatial;
render_mode cull_disabled;

uniform sampler2D detail_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float meters_to_uv = 0.43;
uniform float texture_strength : hint_range(0.0,1.0) = .57;
uniform float surface_roughness = .88;
uniform bool flowing_honey = false;
varying vec3 local_point;
varying vec3 local_normal;

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	if (flowing_honey) {
		float channel = sin(local_point.x * 26.0 + sin(local_point.y * .92) * .75);
		float pulse = pow(max(0.0,sin(local_point.y * 3.2 + TIME * 2.8 + channel)),6.0);
		float thread = .56 + .31 * smoothstep(-.38,.68,channel) + .16 * pulse;
		ALBEDO = mix(vec3(.31,.105,.018),COLOR.rgb * vec3(.83,.49,.16),thread);
		ROUGHNESS = .31;
		SPECULAR = .61;
		EMISSION = vec3(.18,.074,.009) * (.56 + pulse * .49);
	} else {
		vec3 p=local_point*meters_to_uv;
		vec3 w=pow(abs(normalize(local_normal)),vec3(4.0));
		w/=max(.001,w.x+w.y+w.z);
		vec3 grain = texture(detail_map,p.zy).rgb*w.x
			+texture(detail_map,p.xz).rgb*w.y
			+texture(detail_map,p.xy).rgb*w.z;
		float value=dot(grain,vec3(.22,.68,.10));
		float grit=clamp(.50+value*1.12,.52,1.18);
		ALBEDO=COLOR.rgb*mix(1.0,grit,texture_strength);
		ROUGHNESS=clamp(surface_roughness + (.4-value)*.19,.45,1.0);
		SPECULAR=.24;
	}
}
