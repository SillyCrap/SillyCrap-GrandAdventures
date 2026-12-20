shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

void vertex() {
	// Keep the little star legible from any player camera without disabling depth.
	float size = length(MODEL_MATRIX[0].xyz);
	VERTEX = (MODELVIEW_MATRIX * vec4(0.0,0.0,0.0,1.0)).xyz + vec3(VERTEX.xy * size,0.0);
}

void fragment() {
	vec2 q = abs((UV - vec2(.5)) * 2.0);
	float d = max(q.x,q.y) + 3.85 * min(q.x,q.y);
	float glow = (1.0 - smoothstep(.07,.95,length(q))) * .21;
	float star = 1.0 - smoothstep(.69,.99,d);
	float white = 1.0 - smoothstep(.05,.70,d);
	ALBEDO = mix(vec3(.99,.56,.12),vec3(1.0,1.0,.89),white);
	ALPHA = max(glow,star);
}
