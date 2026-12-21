// First scan replacement: the natural frostbite approach only, never the
// authored monastery pavement. Existing marks decide tread and packed snow.
uniform sampler2D frost_tread_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frost_tread_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frost_tread_roughness : filter_linear_mipmap, repeat_enable;
uniform float frost_tread_gain : hint_range(0.0,1.0) = 0.0;

const vec2 FROST_EAST_BEGIN = vec2(-36.0,-753.0);
const vec2 FROST_EAST_END = vec2(-69.0,-759.55);

float frost_approach_weight(vec2 at, float elevation) {
	vec2 line=FROST_EAST_END-FROST_EAST_BEGIN;
	float along=dot(at-FROST_EAST_BEGIN,line)/dot(line,line);
	float cross=length(at-(FROST_EAST_BEGIN+line*clamp(along,0.0,1.0)));
	float feather=smoothstep(0.0,0.18,along)*(1.0-smoothstep(.84,1.0,along));
	return frost_tread_gain*feather*(1.0-smoothstep(2.9,4.35,cross))*
		smoothstep(141.0,143.0,elevation)*(1.0-smoothstep(149.0,151.0,elevation));
}
