extends RefCounted
## Shared quarry / glacial relief. World-space masks avoid tile seams; the
## finest octave fades when it occupies less than roughly three pixels.
const COMMON := """
uniform bool handheld_relief = false;
float strata_hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float strata_cell(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(strata_hash(i),strata_hash(i+vec2(1,0)),f.x),
		mix(strata_hash(i+vec2(0,1)),strata_hash(i+1.0),f.x),f.y);
}
// Returns virtual rock height, mineral variation, and recessed seam.
vec3 strata_field(vec3 p,float metre_per_pixel,float scale){
	vec2 q=vec2(p.x+.37*p.z,p.y+.13*p.x+.18*p.z)/scale;
	float basin=strata_cell(q*vec2(.34,.46));
	float lateral=strata_cell(q*vec2(.58,.20)+vec2(7.4,-2.8));
	float beds_shift=strata_cell(q*vec2(.51,.27)+vec2(1.2,5.9));
	float bed=q.y*.85 + lateral*1.41 + beds_shift*.83 + .30*sin(q.x*.71+lateral*2.35);
	float active=1.0-smoothstep(.18,.47,metre_per_pixel/scale);
	float f=fract(bed);
	float lip=smoothstep(.09,.26,f)*(1.0-smoothstep(.63,.94,f));
	float seam=(1.0-smoothstep(.06,.28,min(f,1.0-f))) * smoothstep(.24,.72,basin+.16*lateral);
	float chip=strata_cell(q*vec2(1.34,2.84)+vec2(lateral*1.3,basin*1.25));
	float flake=smoothstep(.51,.81,chip);
	float relief=.115*lip*(.25+.75*lateral)-.073*seam+.096*flake;
	float pigment=basin*.48+lateral*.30+chip*.22;
	float microscopic=1.0-smoothstep(.021,.103,metre_per_pixel);
	if (!handheld_relief && microscopic > .002){
		float splint=strata_cell(q*vec2(6.12,10.41)+vec2(chip*2.9,3.7));
		// Leave the height field independent of its own screen derivatives.
		pigment+= .09*microscopic*(splint-.52);
	}
	return vec3(relief*scale,pigment,seam*active);
}
vec3 strata_bump(vec3 view_p,vec3 n,float height_value,float strength){
	vec3 dpdx=dFdx(view_p);
	vec3 dpdy=dFdy(view_p);
	vec3 R1=cross(dpdy,n);
	vec3 R2=cross(n,dpdx);
	float d=dot(dpdx,R1);
	vec3 g=sign(d)*(R1*dFdx(height_value)+R2*dFdy(height_value)) / max(abs(d),.0000003);
	float soft_limit=max(1.0,length(g)*.61);
	return normalize(n-strength*g/soft_limit);
}
"""
