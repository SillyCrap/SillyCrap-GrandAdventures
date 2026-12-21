shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

varying vec3 puff;
varying vec3 bank_at;

void vertex() {
	puff = VERTEX;
	// Uneven shoulders break the sphere silhouette. Only swell outward;
	// the continuous cloud floor still hides the lower world.
	float swell = .032+.027*sin(VERTEX.x*8.5+VERTEX.y*6.0)*cos(VERTEX.z*7.7-VERTEX.y*3.9);
	VERTEX += NORMAL*swell;
	bank_at = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 sun = normalize(vec3(-.58,.72,-.31));
	float turns = sin(bank_at.x*.28 + bank_at.z*.18 + sin(bank_at.z*.44-TIME*.09)*1.2 + TIME*.057);
	float folded = sin(puff.y*8.7+puff.x*4.0+puff.z*3.5+turns*.71);
	float roll = smoothstep(-.51,.89,dot(n,sun)+turns*.09+folded*.12);
	float edge = pow(1.0-max(0.,dot(normalize(VIEW),NORMAL)),2.6);
	float glaze = pow(max(0.0,dot(n,normalize(vec3(-.34,.82,-.46)))),8.0);
	vec3 amber = mix(vec3(.50,.21,.044),vec3(.96,.57,.12),roll);
	amber = mix(amber,vec3(1.0,.76,.28),glaze*.73+edge*roll*.13);
	ALBEDO = amber;
}
