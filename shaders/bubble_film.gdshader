shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform bool envelope = false;
varying vec3 unit;
varying float seed;
void vertex() {
	unit = normalize(VERTEX);
	seed = dot(MODEL_MATRIX[3].xyz,vec3(.15,.38,.07));
}
void fragment() {
	vec3 n = normalize(unit);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW,0.)).xyz);
	float angle = abs(dot(eye,n));
	vec3 r = reflect(-eye,n);
	float t = TIME*.53 + seed;
	// Gravity drains a soap film down the sphere. Curved bands of unequal
	// optical thickness give separate red, green and blue interference.
	float curl = sin(3.7*n.x+2.4*n.z+1.7*sin(n.y*5.+t)+t*.7);
	float wave = n.y + .083*curl + .044*sin(n.z*7.+n.x*4.-t*1.6+.7*curl);
	float thickness = 6.1 + 3.35*(1.-wave) + .7*sin(6.7*wave+t);
	float phase = thickness*sqrt(.435+.565*angle*angle);
	vec3 film = .5+.5*cos(vec3(1.0,1.22,1.52)*phase*2.5);
	film = mix(film,vec3(1.),.11);
	float rim = pow(1.-angle,2.1);
	float line = 1.-smoothstep(.014,.053,abs(angle-.21));
	vec3 sun = normalize(vec3(-.52,.68,.51));
	float dot_sun = max(0.,dot(r,sun));
	float sky = smoothstep(-.38,.69,r.y);
	float light = pow(dot_sun,32.)*.46+pow(dot_sun,150.)*2.3;
	float window = smoothstep(.973,.992,dot(r,normalize(vec3(.57,.76,-.25))));
	float stripe = smoothstep(.923,.984,dot(r,normalize(vec3(-.58,-.66,-.48))));
	float band = pow(max(0.,1.-abs(r.y+.19+.083*curl)),23.);
	float arc = smoothstep(.76,.94,abs(r.x))*pow(max(0.,1.-abs(angle-.57)),16.);
	float glint = light + window*.92 + stripe*.48 + band*.30 + arc*.56;
	if (envelope) {
		float stream = sin(12.*wave+1.35*sin(3.*wave-t)+t*.38);
		float bow = smoothstep(.81,1.,stream);
		float edge = smoothstep(.974,.999,stream);
		float blaze = smoothstep(.966,.993,dot(n,normalize(vec3(-.47,.69,-.49))));
		ALBEDO = film*1.14 + vec3(.54,.72,1.)*(edge*.64+blaze*.72+rim);
		ALPHA = clamp(.065+.105*bow+.12*edge+.33*rim+.36*blaze,0.,.78);
	} else {
		ALBEDO = film*(.79+.45*sky+.88*rim)+vec3(.34,.66,1.)*.13+vec3(1.,.97,.96)*(glint+.28*line);
		ALPHA = clamp(.046+.087*sky+.81*rim+.21*line+glint*.9,.07,.99);
	}
}
