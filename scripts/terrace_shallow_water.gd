extends Node3D
const OPTICS := preload("res://scripts/surface_optics.gd")
## Re-shades only the horizontal East Terrace water. Reuses the wet bed draw.
var surfaces: Array[MeshInstance3D] = []
var originals: Array[Material] = []
var finishes: Array[ShaderMaterial] = []
var bed: MeshInstance3D
var original_bed: Material
var finish_bed: ShaderMaterial

func install(terraces: Terraces, wet_bed: MeshInstance3D) -> void:
	name = "TerraceShallowWaterFinish"
	bed = wet_bed
	original_bed = bed.material_override
	finish_bed = _material(BED)
	finish_bed.set_shader_parameter("wetted_rock",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
	finish_bed.set_shader_parameter("packed_relief",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
	finish_bed.set_shader_parameter("grit",preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
	var pool_mat := _material(SURFACE)
	pool_mat.set_shader_parameter("pool", true)
	var flow_mat := pool_mat.duplicate() as ShaderMaterial
	flow_mat.set_shader_parameter("pool", false)
	var refraction := int(SaveGame.get_setting("fluid_refraction")) == 1
	OPTICS.track_river(pool_mat, refraction)
	OPTICS.track_river(flow_mat, refraction)
	for fall in terraces.falls:
		var pool := fall.get_node_or_null("CascadeCatchpool") as MeshInstance3D
		if pool: _add(pool, pool_mat)
	for child in terraces.get_children():
		# Spillways are direct children and use the same source material as the
		# curtains, which are nested in their falls (never touched here).
		var sheet := child as MeshInstance3D
		if sheet and sheet.material_override == terraces._fall_material():
			_add(sheet, flow_mat)

func _add(sheet: MeshInstance3D, finish: ShaderMaterial) -> void:
	surfaces.append(sheet)
	originals.append(sheet.material_override)
	finishes.append(finish)

func active(on: bool) -> void:
	for i in surfaces.size():
		surfaces[i].material_override = finishes[i] if on else originals[i]
	bed.material_override = finish_bed if on else original_bed

static func _material(code: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = code
	material.shader = shader
	return material

const SURFACE := """
shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never,diffuse_burley;
uniform bool pool = false;
// OPTICS_UNIFORM
varying vec3 world_pos;
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+1.),f.x),f.y);
}
void fragment() {
	vec2 p=world_pos.xz;
	vec2 from_impact=(UV-.5)*vec2(4.35,4.85);
	float radius=length(from_impact);
	float side=pool ? radius/1.76 : abs(UV.x*2.-1.);
	float calm=smoothstep(.28,.96,side);
	float shelf=smoothstep(.47,.96,side);
	float detail=1.-smoothstep(.12,.38,max(length(dFdx(p)),length(dFdy(p))));
	float broken=field(p*vec2(2.7,3.4)-vec2(TIME*.72,TIME*.16));
	float edge=1.-smoothstep(.73,1.015,side+(broken-.5)*.105);
	// Longitudinal UV grows toward the lip. Keep a slower current on both margins.
	float phase=UV.y*22.-TIME*6.6;
	float bank_phase=UV.y*11.-TIME*2.4;
	float across=UV.x*12.+sin(UV.y*3.-TIME*.53)*.59;
	float core=field(vec2(across,phase*.39));
	float eddy=field(vec2(across*1.36,bank_phase*.74));
	float riffle=sin(phase+core*2.4+sin(across*.53)*.82);
	float cross_wave=sin(dot(p,vec2(4.9,6.3))+TIME*2.08);
	float bank_wave=sin(bank_phase+eddy*2.32);
	vec2 chop=mix(vec2(riffle*.078+cross_wave*.014,cross_wave*.047),
		vec2(bank_wave*.029,cross_wave*.024),calm);
	float ring=sin(radius*22.-TIME*7.4+(broken-.5)*1.2);
	float ring_weight=smoothstep(.09,.31,radius)*(1.-smoothstep(1.01,1.55,radius));
	if (pool) {
		chop=vec2(cross_wave*.029,sin(dot(p,vec2(-5.1,2.3))+TIME*1.87)*.031);
		chop+=from_impact/max(radius,.11)*ring*ring_weight*.074;
	}
	vec3 wave_view=normalize((VIEW_MATRIX*vec4(chop.x*detail,1.,chop.y*detail,0.)).xyz);
	float grazing=1.-clamp(dot(wave_view,VIEW),0.,1.);
	float reflection=.02+.98*pow(grazing,5.);
	float crest=smoothstep(.72,.89,core*.72+.28*riffle);
	float bank_foam=smoothstep(.69,.86,eddy)*smoothstep(.65,.83,side)*(1.-smoothstep(.86,.99,side));
	float impact=(1.-smoothstep(.12,.58,radius))*smoothstep(.50,.83,.62*broken+.38*ring);
	float drift=ring_weight*smoothstep(.63,.90,.61*ring+.39*broken)*.18;
	float foam=(pool ? impact*.62+drift : crest*.30*(1.-.78*calm)+bank_foam*.24)*edge*detail;
	vec3 color=mix(vec3(.024,.174,.217),vec3(.099,.349,.357),shelf*.78);
	color*=.96+.09*broken;
	color=mix(color,vec3(.35,.55,.65),reflection*.65*(1.-foam));
	ALBEDO=mix(color,vec3(.78,.89,.91),foam);
	EMISSION=vec3(.53,.72,.80)*foam*.042;
	ROUGHNESS=mix(.209+calm*.048,.61,foam);
	SPECULAR=mix(.48,.23,foam);
	ALPHA=mix(mix(.59,.30,shelf)+reflection*.11,.94,foam)*edge;
	// SurfaceOptics expects a smooth geometric normal for the refraction offset.
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	// OPTICS_LAYER
	NORMAL=wave_view;
}
"""

const BED := """
shader_type spatial;
uniform sampler2D wetted_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D packed_relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
float h(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	vec2 p=world_pos.xz;
	vec2 q=p*vec2(6.,5.);
	float pixel=max(length(dFdx(q)),length(dFdy(q)));
	float detail=1.-smoothstep(.26,.90,pixel);
	vec2 cell=floor(q);
	float best=3.; float tint=.5; float size=.2;
	if (detail>.01) {
		for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++) {
			vec2 g=cell+vec2(float(i),float(j));
			vec2 d=g+.12+vec2(h(g),h(g+19.8))*.76-q;
			float k=h(g+6.5);
			float radius=mix(.10,.45,k);
			float metric=length(d*vec2(1.,mix(.84,1.38,k)))-radius;
			if(metric<best) {best=metric; tint=h(g+11.2); size=radius;}
		}
	}
	float rock=(1.-smoothstep(-.035,.045+pixel*.28,best))*detail;
	float body=clamp(-best/max(size,.17),0.,1.);
	float silt=.5+.23*sin(dot(p,vec2(2.9,1.7)))+.20*cos(dot(p,vec2(-1.6,3.8)));
	vec3 earth=mix(vec3(.126,.19,.19),vec3(.23,.28,.255),silt);
	vec3 stones=mix(vec3(.20,.30,.31),vec3(.56,.54,.43),tint)*(.78+body*.31);
	vec2 w=p*vec2(6.2,7.2)+vec2(TIME*.63,-TIME*.22);
	float bands=sin(w.x+.72*sin(w.y*.91))+sin(w.y+.63*cos(w.x*1.17)+TIME*.19)*.68;
	float caustic=pow(max(1.-abs(bands)*3.2,0.),2.5)*detail;
	vec2 uv = vec2(.83*p.x+.557*p.y,.83*p.y-.557*p.x)*vec2(.91,.76);
	vec3 strata=texture(wetted_rock,uv).rgb;
	vec3 gravel=texture(grit,p*1.42+vec2(.35,.09)).rgb;
	vec3 photo_bed=mix(strata*vec3(1.02,1.04,.96),gravel*vec3(.91,.98,.95),clamp(.18+silt*.33,0.,.58));
	ALBEDO=mix(photo_bed,mix(earth,stones,rock),.32);
	vec3 relief=texture(packed_relief,uv).rgb;
	vec2 tilt=(relief.rg*2.0-1.0)*detail*.51;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(.83*tilt.x+.557*tilt.y,0.,.557*tilt.x-.83*tilt.y,0.)).xyz);
	EMISSION=vec3(.33,.54,.51)*caustic*.34;
	ROUGHNESS=mix(.82,clamp(relief.b,.64,.92),detail*.73);
	SPECULAR=.16;
}
"""
