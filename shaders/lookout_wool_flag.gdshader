shader_type spatial;
render_mode cull_disabled;
global uniform vec3 wind;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 cloth_tint : source_color = vec3(.64,.23,.16);

void vertex() {
	float drop=UV.y;
	float sway=sin(TIME*1.8-4.8*drop+UV.x*1.25+MODEL_MATRIX[3].x*.21);
	vec3 gust=transpose(mat3(MODEL_MATRIX))*wind;
	VERTEX.z+=(.075*sway + clamp(gust.z*.055,-.22,.22))*drop*drop;
	VERTEX.x+=clamp(gust.x*.04,-.14,.14)*drop;
}

void fragment() {
	float edge=min(min(UV.x,1.0-UV.x),1.0-UV.y);
	float hem=1.0-smoothstep(.032,.054,edge);
	vec3 fiber=texture(weave,UV*vec2(1.4,2.1)).rgb;
	ALBEDO=mix(cloth_tint,vec3(.67,.47,.22),hem*.73)*(.67+.44*dot(fiber,vec3(.28,.54,.18)));
	ROUGHNESS=.93;
	SPECULAR=.18;
}
