shader_type spatial;
render_mode unshaded, shadows_disabled;

global uniform float window_dusk;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 local_point;
varying vec3 face;
varying vec3 stain;

void vertex() {
	local_point = VERTEX;
	face = NORMAL;
	stain = COLOR.rgb;
}

void fragment() {
	vec3 weights = pow(abs(normalize(face)),vec3(6.0));
	weights /= max(dot(weights,vec3(1.)),.001);
	vec3 grain = texture(timber,local_point.zy*.77).rgb*weights.x
		+ texture(timber,local_point.xz*.77).rgb*weights.y
		+ texture(timber,local_point.xy*.77).rgb*weights.z;
	float lantern = smoothstep(.10,.91,window_dusk);
	float light_face = .83+.12*face.x+.14*face.y;
	vec3 finish = stain*mix(vec3(.69),grain,.52)*light_face;
	ALBEDO = finish*mix(vec3(.82,.92,1.04),vec3(1.37,.94,.62),lantern)*
		mix(.69,1.02,lantern);
}
