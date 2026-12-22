// First scan replacement: the natural frostbite approach only, never the
// authored monastery pavement. Existing marks decide tread and packed snow.
uniform sampler2D frost_tread_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frost_tread_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frost_tread_roughness : filter_linear_mipmap, repeat_enable;
uniform float frost_tread_gain : hint_range(0.0,1.0) = 0.0;

const vec2 FROST_EAST_BEGIN = vec2(-36.0,-753.0);
const vec2 FROST_EAST_END = vec2(-69.0,-759.55);

float frost_pilgrim_segment(vec2 p,vec2 a,vec2 b) {
	vec2 line=b-a;
	return length(p-a-line*clamp(dot(p-a,line)/dot(line,line),0.0,1.0));
}
float frost_pilgrim_weight(vec2 p,float elevation) {
	if(p.x< -139.0 || p.x> -80.0 || p.y< -787.0 || p.y> -748.0) return 0.0;
	float d=frost_pilgrim_segment(p,vec2(-134.,-750.),vec2(-128.,-759.));
	d=min(d,frost_pilgrim_segment(p,vec2(-128.,-759.),vec2(-122.,-772.)));
	d=min(d,frost_pilgrim_segment(p,vec2(-122.,-772.),vec2(-113.,-782.)));
	d=min(d,frost_pilgrim_segment(p,vec2(-113.,-782.),vec2(-105.,-780.)));
	d=min(d,frost_pilgrim_segment(p,vec2(-105.,-780.),vec2(-99.,-769.)));
	d=min(d,frost_pilgrim_segment(p,vec2(-99.,-769.),vec2(-93.,-765.)));
	d=min(d,frost_pilgrim_segment(p,vec2(-93.,-765.),vec2(-88.,-765.)));
	return (1.-smoothstep(2.5,4.1,d))*smoothstep(154.,157.,elevation)*(1.-smoothstep(-756.,-751.,p.y))*(1.-smoothstep(-92.,-87.,p.x));
}
float frost_approach_weight(vec2 at, float elevation) {
	vec2 line=FROST_EAST_END-FROST_EAST_BEGIN;
	float along=dot(at-FROST_EAST_BEGIN,line)/dot(line,line);
	float cross=length(at-(FROST_EAST_BEGIN+line*clamp(along,0.0,1.0)));
	float feather=smoothstep(0.0,0.18,along)*(1.0-smoothstep(.84,1.0,along));
	float old=feather*(1.0-smoothstep(2.9,4.35,cross))*
		smoothstep(141.0,143.0,elevation)*(1.0-smoothstep(149.0,151.0,elevation));
	return frost_tread_gain*max(old,frost_pilgrim_weight(at,elevation));
}
