shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 source_tint : source_color = vec4(1.0,.61,.16,1.);
uniform float halo_strength : hint_range(0.,1.) = .20;
varying vec2 uv_;
void vertex() {
	// Source-local, camera-facing quad. Actual depth testing remains enabled,
	// so it is hidden by intervening opaque rock/geometry.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	uv_ = UV;
}
void fragment() {
	vec2 q = uv_*2.0-1.0;
	float r=dot(q,q);
	float falloff=pow(max(0.,1.-r),3.5);
	ALBEDO=source_tint.rgb;
	ALPHA=falloff*halo_strength;
}
