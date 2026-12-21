shader_type spatial;

// UV.x crosses the width of one real plank; UV.y is metres along its grain.
// UV2.x is a stable per-board seed, not a repeated texture-grid seam.
uniform sampler2D grain_color : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_detail : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec4 stain : source_color = vec4(1.0);
uniform float relief : hint_range(0.,1.8) = 1.14;

void fragment() {
	float id=UV2.x;
	float side=clamp(UV.x,0.,1.);
	float run=fract(UV.y*.28+id);
	float lengthwise=1.0-abs(2.0*run-1.0);
	vec2 texel=vec2(.143+floor(id*5.0)*.127+side*.097,.402+lengthwise*.297);
	// Derivatives use the unwrapped chart, so the mirrored splice and the
	// start of a new plank don't force a low mip onto the entire board.
	float sign_y=run<.5 ? 1. : -1.;
	vec2 dx=dFdx(UV)*vec2(.097,.16632*sign_y);
	vec2 dy=dFdy(UV)*vec2(.097,.16632*sign_y);
	vec3 wood=textureGrad(grain_color,texel,dx,dy).rgb;
	float dry_edge=smoothstep(.70,.99,abs(side*2.0-1.0));
	float end_wear=smoothstep(.62,.94,wood.r)*dry_edge;
	float tone=1.03+.28*id;
	vec3 faded=wood*stain.rgb*tone;
	float ash=dot(faded,vec3(.29,.59,.12));
	ALBEDO=mix(faded,vec3(ash)*vec3(1.03,.99,.94),.22+.32*dry_edge);
	ALBEDO=mix(ALBEDO,ALBEDO*1.17,end_wear*.53);
	float visible_detail=1.0-smoothstep(.095,.27,max(length(dFdx(UV)),length(dFdy(UV))));
	vec3 n=textureGrad(grain_detail,texel,dx,dy).rgb;
	n.y=.5+(n.y-.5)*sign_y;
	NORMAL_MAP=n;
	NORMAL_MAP_DEPTH=relief*visible_detail;
	ROUGHNESS=mix(.76,.96,dry_edge);
	SPECULAR=.27;
}
