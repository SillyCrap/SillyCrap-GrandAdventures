shader_type spatial;
render_mode cull_disabled;

// Preserve the source material everywhere except the surveyed inset bays.
uniform sampler2D original_color : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 apertures[12];
uniform vec4 profiles[12]; // exterior face, depth at bay center, slope, half thickness
uniform int aperture_count = 0;
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 p = local_position;
	if (p.y > .15 && p.y < .63) {
		vec4 across = vec4(p.x, -p.z, -p.x, p.z);
		vec4 depth = vec4(p.z, p.x, -p.z, -p.x);
		for (int i = 0; i < aperture_count; i++) {
			vec4 r = apertures[i];
			vec4 f = profiles[i];
			int side = int(f.x);
			float x = across[side];
			if (x > r.x && x < r.z && p.y > r.y && p.y < r.w &&
				abs(depth[side] + (x - (r.x + r.z)*.5)*f.z - f.y) < f.w) {
				discard;
			}
		}
	}
	ALBEDO = texture(original_color, UV).rgb;
	ROUGHNESS = .5;
}
