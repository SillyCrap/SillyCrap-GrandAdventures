extends Node3D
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
render_mode cull_disabled,blend_mix,depth_draw_never;
uniform bool pool = false;
varying vec3 world_pos;
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	vec2 p=world_pos.xz;
	float radial=length((UV-.5)*vec2(1.,1.25));
	float ring=sin(radial*74.-TIME*3.9+.55*sin(p.y*5.));
	float r1=sin(dot(p,vec2(4.1,3.7))+TIME*1.8);
	float r2=sin(dot(p,vec2(2.3,-5.9))+TIME*1.3);
	float rush=sin(UV.y*11.-TIME*4.3+cos(p.y*8.)*.85);
	float fleck=cos(dot(p,vec2(9.4,11.1))-TIME*(pool?1.3:2.8));
	vec2 slope=vec2(r1*.085+r2*.027,r2*.082+r1*.033);
	slope+=pool?vec2(ring*.024,ring*.021):vec2(rush*.032,rush*.020);
	vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	NORMAL=normalize((VIEW_MATRIX*vec4(slope.x,1.,slope.y,0.)).xyz);
	float grazing=1.-clamp(dot(up,VIEW),0.,1.);
	float shine=pow(clamp(fleck*.45+r1*.35+r2*.24,0.,1.),4.);
	float churn=pool?(1.-smoothstep(.04,.19,radial))*smoothstep(.43,.96,ring*.69+fleck*.31):0.;
	float edge=pool?1.-smoothstep(.28,.45,radial):smoothstep(0.,.12,min(UV.x,1.-UV.x));
	vec3 blue=mix(vec3(.065,.34,.43),vec3(.25,.56,.68),grazing*.73+shine*.18);
	ALBEDO=mix(blue,vec3(.87,.96,.99),churn*.56);
	ROUGHNESS=.26+churn*.36;
	SPECULAR=.50;
	EMISSION=vec3(.20,.35,.40)*shine*.27;
	ALPHA=edge*clamp(.27+grazing*.51+shine*.24+churn*.41,.27,.88);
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
