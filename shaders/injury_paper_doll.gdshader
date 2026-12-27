shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
uniform sampler2D art : source_color, filter_linear;
uniform vec2 top_left_px = vec2(0.0);
uniform vec2 axis_x = vec2(1.0, 0.0);
uniform vec2 axis_y = vec2(0.0, 1.0);
uniform vec2 art_size_px = vec2(1.0);
uniform float pixel_world = 0.0014;
uniform float alpha_fade = 1.0;
uniform float layer = 0.0;

void vertex() {
	// Use the exact world anchor's view-space position, but face each
	// camera independently. Split-screen cameras need no CPU-owned camera
	// selection and the paper-joint offsets stay in the same 2D plane.
	vec4 origin = MODELVIEW_MATRIX[3];
	MODELVIEW_MATRIX = mat4(vec4(1.0,0.0,0.0,0.0),vec4(0.0,1.0,0.0,0.0),vec4(0.0,0.0,1.0,0.0),origin);
	vec2 px = top_left_px + axis_x * UV.x * art_size_px.x + axis_y * UV.y * art_size_px.y;
	VERTEX = vec3(px.x * pixel_world, -px.y * pixel_world, layer * 0.0005);
}

void fragment() {
	vec4 sample_color = texture(art, UV);
	ALBEDO = sample_color.rgb;
	ALPHA = sample_color.a * alpha_fade;
}
