shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

void vertex() {
	// Keep the hot droplet legible from any player camera without disabling depth.
	float size = length(MODEL_MATRIX[0].xyz);
	VERTEX = (MODELVIEW_MATRIX * vec4(0.0,0.0,0.0,1.0)).xyz + vec3(VERTEX.xy * size,0.0);
}

void fragment() {
	vec2 p = (UV - vec2(.5)) * 2.0;
	float body = length(vec2(p.x * mix(1.95,1.25,smoothstep(-.36,.52,p.y)), (p.y-.14) * .85));
	float glow = (1.0 - smoothstep(.13,.97,length(p * vec2(1.0,.88)))) * .29;
	float molten = 1.0 - smoothstep(.40,.69,body);
	float core = 1.0 - smoothstep(.05,.60,length((p-vec2(-.08,.24))*vec2(1.8,1.25)));
	ALBEDO = mix(vec3(1.0,.42,.045),vec3(1.0,1.0,.81),core);
	ALPHA = max(glow,molten);
}
