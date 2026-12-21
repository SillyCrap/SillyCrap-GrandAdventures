shader_type sky;
// Existing masked photographs from the project's West Alpine and Glacier
// Overlook horizons. Compose in angular space so the title camera can
// sweep without revealing a box edge. One shader, two texture lookups.
uniform sampler2D far_photo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D near_photo : source_color, filter_linear_mipmap, repeat_disable;

float skyline_noise(vec2 p) {
	return fract(sin(dot(p,vec2(41.38,72.17)))*43758.5453);
}
float mist_noise(vec2 p) {
	vec2 c=floor(p);
	vec2 a=fract(p);
	a=a*a*(3.0-2.0*a);
	return mix(mix(skyline_noise(c),skyline_noise(c+vec2(1.0,0.0)),a.x),
	           mix(skyline_noise(c+vec2(0.0,1.0)),skyline_noise(c+vec2(1.0,1.0)),a.x),a.y);
}

vec4 ridge(sampler2D photo, vec2 uv, vec3 tint, vec3 haze, float opacity) {
	vec4 tex=texture(photo,clamp(uv,vec2(.002),vec2(.998)));
	float border=smoothstep(.0,.105,uv.x)*(1.0-smoothstep(.895,1.0,uv.x))*
		smoothstep(.0,.011,uv.y)*(1.0-smoothstep(.76,.996,uv.y));
	float luma=dot(tex.rgb,vec3(.2126,.7152,.0722));
	vec3 grade=mix(vec3(luma),tex.rgb,.63)*tint;
	grade=mix(grade,haze,.14+smoothstep(.59,.99,uv.y)*.62);
	return vec4(grade,tex.a*border*opacity);
}

void sky() {
	float azimuth=atan(EYEDIR.x,-EYEDIR.z);
	float alt=EYEDIR.y;
	vec3 light_dir=normalize(vec3(.55,.138,-.96));
	float toward=max(0.,dot(EYEDIR,light_dir));
	float warm=pow(toward,8.);
	float sun_disk=smoothstep(.99983,.99994,toward);
	vec3 dusk=mix(vec3(.41,.48,.61),vec3(.95,.59,.40),warm*.73);
	vec3 deep=vec3(.084,.158,.28);
	vec3 color=mix(dusk,deep,smoothstep(.03,.72,alt));
	color+=vec3(.18,.092,.05)*pow(toward,14.);
	float filaments=mist_noise(vec2(azimuth*7.,alt*36.))*.66+
		mist_noise(vec2(azimuth*17.,alt*58.))*.34;
	float vapor=smoothstep(.43,.77,filaments)*smoothstep(.07,.15,alt)*
		(1.0-smoothstep(.31,.52,alt))*.39;
	color=mix(color,mix(vec3(.47,.54,.65),vec3(.84,.62,.53),warm*.75),vapor);
	vec3 air=mix(vec3(.32,.40,.53),vec3(.65,.48,.46),warm*.51);
	// Deborah sits higher and lighter; the nearer Titlis crags remain crisp.
	vec4 far=ridge(far_photo,vec2((azimuth-.36)/2.16+.50,(.284-alt)/.64),
		vec3(.92,.98,1.08),air,.84);
	color=mix(color,far.rgb,far.a);
	vec4 near=ridge(near_photo,vec2((azimuth-.19)/2.31+.51,(.187-alt)/.61),
		vec3(.78,.91,1.08),air,.98);
	color=mix(color,near.rgb,near.a);
	float sky_open=1.0-smoothstep(.015,.40,max(far.a,near.a));
	color+=sun_disk*sky_open*vec3(.9,.76,.50);
	float valley=(1.0-smoothstep(-.27,-.04,alt+.017*(filaments-.5)))*
		(.36+filaments*.28);
	color=mix(color,air,valley);
	// Thin, broken cloud banks sit between the distant photos and summit.
	float bank=mist_noise(vec2(azimuth*13.5 + .37,alt*69.0))*.68
		+ mist_noise(vec2(azimuth*36.2-.29,alt*122.0))*.32;
	float lane = exp(-pow((alt+.127+.013*sin(azimuth*7.0))/.041,2.));
	float wisps = smoothstep(.43,.76,bank)*lane*.62;
	color=mix(color,mix(air,vec3(.71,.77,.87),.44),wisps);

	COLOR=color;
}
