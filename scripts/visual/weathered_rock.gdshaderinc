// World-space geological relief (metres). No tiled atlas, screen copy or
// displacement of walkable surfaces. Frozen and volcanic finishes keep
// their own palettes; the weathering only modifies value and lighting.
float wr_hash(highp vec2 p) {
	highp vec3 f = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	f += dot(f,f.yzx + 31.32);
	return fract((f.x+f.y)*f.z);
}
float wr_noise(highp vec2 p) {
	highp vec2 i = floor(p);
	highp vec2 u = fract(p);
	u = u*u*(3.0-2.0*u);
	return mix(mix(wr_hash(i),wr_hash(i+vec2(1,0)),u.x),
		mix(wr_hash(i+vec2(0,1)),wr_hash(i+vec2(1,1)),u.x),u.y);
}
highp vec3 wr_warp(highp vec3 p) {
	// Warp the painted stone itself before projecting it. Large folds
	// never line up with the source image's repeating edges.
	highp vec2 q = p.xz*.113+vec2(p.y*.048,-p.y*.061);
	float a = wr_noise(q+vec2(2.7,7.2))-.5;
	float b = wr_noise(q*1.39+vec2(13.9,-5.8))-.5;
	return p + vec3(a*4.9,(a-b)*2.3,b*4.6);
}
// Two independent heights and their tonal variation. Keep pixel footprint
// out of this function: differentiating a derivative would make 2x2 quads
// visible on a grazing cliff. Filter each resulting layer at the caller.
vec4 wr_relief(highp vec3 p, bool full) {
	highp vec2 across = vec2(p.x*.83+p.z*.57,p.y+p.x*.22-p.z*.16);
	highp vec2 second = vec2(-p.x*.57+p.z*.83,p.y-p.x*.11-p.z*.27);
	float land = wr_noise(across*vec2(.084,.113))*.68
		+wr_noise(second*vec2(.15,.094)+vec2(6.9,-3.1))*.32;
	float height = 0.0;
	float value = mix(.91,1.12,land);
	float chip_height = 0.0;
	float chip_value = 0.0;
	{
		float tilted = across.y*.48 + land*3.15
			+ 2.15*wr_noise(vec2(across.x*.115,second.x*.127))
			+ .76*wr_noise(vec2(across.x*.39,second.y*.205)+vec2(7.6,-2.4));
		float band = floor(tilted);
		float phase = fract(tilted);
		float width = mix(.18,.44,wr_hash(vec2(band,2.35)));
		float shelf = smoothstep(.035,width,phase)*(1.0-smoothstep(.73,.995,phase));
		float breaks = wr_noise(vec2(across.x*.59+second.x*.31,band*1.61+4.1));
		float lip = wr_hash(vec2(band,9.74));
		float worn = smoothstep(.31,.78,breaks) * smoothstep(.08,.67,lip);
		float cavity = (1.0-smoothstep(.019,.118,phase))*worn;
		height = (.04+.16*lip)*shelf*worn;
		value *= 1.0 + (shelf-.35)*.195*worn-cavity*.18;
		if (full) {
			// Change chip orientation with the local fold. Cut faces read
			// independently of the stratum, rather than visible stripes.
			highp vec2 elbow = vec2(second.x+across.y*(land-.5)*1.4,second.y);
			float ch = wr_noise(elbow*vec2(1.58,.83)+vec2(land*4.6,band*.33));
			float split = wr_noise(across*vec2(.92,2.02)+vec2(-2.4,5.3));
			float flake = smoothstep(.22,.79,ch) * smoothstep(.14,.74,split);
			chip_height = (flake-.42)*.145;
			chip_value = (flake-.38)*.235;
		}
	}
	return vec4(height,value,chip_height,chip_value);
}
// Finite differences in the rock's own tangent plane give smooth lighting
// at grazing angles, where screen-space derivative bumps expose 2x2 quads.
vec3 wr_gradient(highp vec3 p, vec3 n, vec4 sample_at,
		float span, float medium, float close) {
	vec3 ref = abs(n.y) < .89 ? vec3(0,1,0) : vec3(1,0,0);
	vec3 t = normalize(cross(ref,n));
	vec3 b = cross(n,t);
	vec4 th = wr_relief(p+t*span,true);
	vec4 bh = wr_relief(p+b*span,true);
	vec2 tw = vec2(medium,close);
	vec3 g = (t*dot(th.xz-sample_at.xz,tw)+b*dot(bh.xz-sample_at.xz,tw))/span;
	return g / max(1.0,length(g)*.59);
}
