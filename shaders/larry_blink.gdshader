shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;

uniform sampler2D coat : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 coat_tint : source_color = vec4(1.0);
uniform float closure : hint_range(0.0,1.0) = 0.0;
uniform vec3 lid_color : source_color = vec3(0.57,0.40,0.73);

void fragment() {
	vec2 eye = UV2;
	float radius = length(vec2(eye.x, eye.y * 0.83));
	float edge = 1.0 - smoothstep(0.91,1.10,radius);
	float sweep = mix(1.24,-1.27,closure) + 0.22*eye.x*eye.x;
	float cover = edge * smoothstep(-0.035,0.045,eye.y - sweep);
	if (cover < 0.01) {
		discard;
	}
	vec3 painted = texture(coat, UV).rgb * coat_tint.rgb;
	float fold = (eye.y-sweep-0.055)*12.0; float crease = exp(-fold*fold);       // (pow of something below zero isn't a number on some graphics cards)
	float rim = (eye.y+0.42-0.24*eye.x*eye.x)*15.0; float terminal = exp(-rim*rim) * smoothstep(.77,1.0,closure);
	vec3 tone = lid_color * (0.88 + 0.14 * clamp(eye.y+0.45,0.0,1.0));
	tone *= 1.0 - 0.36*max(crease,terminal*.69);
	ALBEDO = mix(painted, tone, cover);
	ROUGHNESS = 0.84;
}
