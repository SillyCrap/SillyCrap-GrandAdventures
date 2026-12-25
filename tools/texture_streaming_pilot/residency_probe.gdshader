shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://streaming_feedback.gdshaderinc"
uniform sampler2D streamed_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	// Actual same sample coordinate is used for texture filtering and feedback.
	vec2 sample_uv = UV * vec2(1.3, 1.9);
	STREAMING_LOD = sampled_uv_streaming_lod(sample_uv);
	ALBEDO = texture(streamed_color, sample_uv).rgb;
	// A diagnostic strip (excluded from image parity ROI) encodes native resident
	// mip width as four black/white bits: log2(textureSize(...).x), low bit first.
	if (UV.y < 0.075) {
		int loaded_power = int(round(log2(float(textureSize(streamed_color, 0).x))));
		int bit_index = clamp(int(floor(UV.x * 4.0)), 0, 3);
		float bit_value = float((loaded_power >> bit_index) & 1);
		ALBEDO = vec3(bit_value);
	}
}
