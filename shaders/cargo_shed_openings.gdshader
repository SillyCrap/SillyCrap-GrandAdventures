shader_type spatial;
render_mode cull_disabled;

// The imported shed is a single textured mesh. Cut only surveyed pane
// rectangles on its four sloping wall surfaces; keep roof, rails and rock.
uniform sampler2D original_color : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cut_rects[18];
uniform ivec4 cuts_per_side = ivec4(3,4,7,4);
uniform vec4 face_plane = vec4(.267,.412,.189,.302);
uniform vec4 face_slope = vec4(.267,.245,.267,.286);
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 p=local_position;
	if (p.y>.422 && p.y<.58) {
		vec4 across=vec4(p.x,-p.z,-p.x,p.z);
		vec4 depth=vec4(p.z,p.x,-p.z,-p.x);
		int idx=0;
		for (int side=0; side<4; side++) {
			int count=cuts_per_side[side];
			float offset=depth[side]+across[side]*face_slope[side]-face_plane[side];
			if (abs(offset)<.022) {
				for (int j=0; j<count; j++) {
					vec4 cut=cut_rects[idx+j];
					if (across[side]>cut.x && across[side]<cut.z && p.y>cut.y && p.y<cut.w) {
						discard;
					}
				}
			}
			idx+=count;
		}
	}
	ALBEDO=texture(original_color,UV).rgb;
	ROUGHNESS=.5;
}
