shader_type spatial;
render_mode cull_back;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.);
uniform float phase : hint_range(0., 1.) = 0.0;
uniform bool grown = false;
uniform vec3 ground_origin;
varying vec3 rest;
varying vec3 stage_pos;

void vertex() {
	rest = VERTEX;
	stage_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - ground_origin;
}

float hash3(vec3 p) {
	p = fract(p * .3183099 + vec3(.13,.27,.51));
	p *= 17.;
	return fract(p.x*p.y*p.z*(p.x+p.y+p.z));
}

float noise3(vec3 p) {
	vec3 k = floor(p);
	vec3 s = fract(p);
	s = s*s*(3.-2.*s);
	return mix(
		mix(mix(hash3(k),hash3(k+vec3(1,0,0)),s.x),mix(hash3(k+vec3(0,1,0)),hash3(k+vec3(1,1,0)),s.x),s.y),
		mix(mix(hash3(k+vec3(0,0,1)),hash3(k+vec3(1,0,1)),s.x),mix(hash3(k+vec3(0,1,1)),hash3(k+vec3(1,1,1)),s.x),s.y),s.z);
}

void fragment() {
	vec3 base = texture(paint,UV).rgb * tint.rgb;
	float patch = noise3(rest * 14.0);
	float grain = hash3(floor(rest * 76.));
	float h = clamp(stage_pos.y / (grown ? 1.58 : .48),0.,1.);
	float front = .74*h + .19*patch + .07*grain;
	float wave = phase;
	float difference = 5.;
	if (grown) {
		float fill = mix(-.14,1.18,smoothstep(.385,.663,wave));
		difference=fill-front;
	} else {
		float peel = mix(-.16,1.12,smoothstep(.443,.618,wave));
		difference=front-peel;
	}
	if (difference<0.) discard;
	float edge = (1.-smoothstep(.0,.075,difference)) * (1.-smoothstep(.80,.94,wave));
	float cut = pow(1.-abs(2.*noise3(rest*18.+patch*.8)-1.),15.);
	float charge = smoothstep(.05,.32,wave)*(1.-smoothstep(.37,.50,wave));
	float chest = max(0.,1.-length((stage_pos-vec3(0.,.55,0.))*vec3(1.25,1.0,1.25)));
	float white_peak = smoothstep(.393,.492,wave)*(1.-smoothstep(.57,.78,wave));
	vec3 energy = mix(vec3(1.,.32,.05),vec3(1.,.99,.79),smoothstep(.25,.72,wave));
	ALBEDO = mix(base, vec3(1.,.97,.85),white_peak*.82);
	ROUGHNESS = .72;
	EMISSION = energy * (edge*2.25 + white_peak*1.44 + charge*(.16*chest + cut*(.34+.29*grain)));
}
