shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform float window_dusk;
varying highp vec3 position_world;
varying flat float honey_mask;

void vertex() {
	position_world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	honey_mask=COLOR.r;
}

void fragment() {
	vec2 rim = min(UV,1.-UV);
	float angle = pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
	float crystal = fract(sin(dot(floor(UV*vec2(41.,31.)),vec2(21.73,15.52)))*2794.6);
	crystal = mix(crystal,.5,smoothstep(.005,.032,max(length(dFdx(UV)),length(dFdy(UV)))));
	float bottom = (1.-smoothstep(.015,.21,UV.y+(crystal-.5)*.09))*.23;
	float frost = smoothstep(32.,150.,position_world.y)*(1.-smoothstep(.02,.15,
		min(rim.x,rim.y)+(crystal-.5)*.058))*.56;
	ALBEDO = mix(vec3(.62,.73,.82),vec3(.31,.34,.40),window_dusk*.84);
	float drip=honey_mask*(1.-smoothstep(.015,.14,UV.y+
		(crystal-.5)*.077+.044*sin(UV.x*19.8)))*smoothstep(.25,.87,UV.x);
	ALBEDO=mix(ALBEDO,vec3(.48,.25,.071),drip*.77);
	ALPHA = clamp(.036+angle*.30+bottom+frost+drip*.27,.0,.76);
}
