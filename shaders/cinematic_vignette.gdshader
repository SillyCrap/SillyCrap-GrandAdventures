shader_type canvas_item;
render_mode unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.42;
uniform float warmth : hint_range(0.0, 1.0) = 0.15;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float vignette = smoothstep(0.35, 1.25, length(uv * vec2(1.0, 1.15)));
	vec3 tint = mix(vec3(0.0), vec3(0.08, 0.03, 0.01), warmth);
	COLOR = vec4(tint, vignette * strength);
}
