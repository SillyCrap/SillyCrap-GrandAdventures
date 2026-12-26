shader_type spatial;
render_mode cull_disabled, diffuse_lambert, shadows_disabled;
global uniform vec3 wind;
#include "res://shaders/wind_exposure.gdshaderinc"
global uniform bool asset_physics_enabled;
varying float tip;
varying float frost;
varying float blade_tint;

void vertex() {
	// Anchors are at UV.y = 0. This keeps roots planted while the upper blades
	// sweep downwind; patch positions stagger gusts without CPU updates.
	tip = UV.y;
	if (asset_physics_enabled) {
	vec3 at = MODEL_MATRIX[3].xyz;
	float phase = at.x*.91 + at.z*.48;
	float gust = .72 + .28 * sin(TIME*2.1-phase*.67);
	float leaf = sin(TIME*3.4+phase+UV.x*2.4)*.037;
	vec3 bend = wind * (local_wind_exposure(at, TIME) / 0.28) * (.025 + gust*.023) + vec3(leaf,0.,leaf*.53);
	bend *= min(1.,.33/max(.001,length(bend)));
	vec3 here = transpose(mat3(MODEL_MATRIX))*bend;
	VERTEX += here*tip*tip;
	}
	frost = INSTANCE_CUSTOM.x;
	blade_tint = UV2.x;
}

void fragment() {
	vec3 grass = mix(vec3(.169,.198,.090),vec3(.380,.298,.135),blade_tint);
	vec3 dry = grass * mix(.72,1.33,smoothstep(.03,.92,tip));
	float snow = frost*smoothstep(.59,.98,tip)*(.55+.45*smoothstep(.06,.71,UV.x));
	ALBEDO = mix(dry,vec3(.56,.64,.61),snow*.81);
	ROUGHNESS = .93;
	SPECULAR = .11;
}
