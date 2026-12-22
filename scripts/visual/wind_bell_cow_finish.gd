extends RefCounted
## Wind-Bell villagers share Carl's real skin and walking rig, but not his
## champion costume. Re-ink the inspected atlas without changing the unique
## playable Carl's materials, geometry, rig, name badge or award ribbon.
const COATS := [
	Color("#51413b"), Color("#a4754e"), Color("#6e7370"), Color("#995747"),
	Color("#5e504a"), Color("#c0976a"), Color("#7d624e"), Color("#65575b"),
	Color("#9c6b51"), Color("#474c50")
]
const CLOTHS := [
	Color("#3d766b"), Color("#994e35"), Color("#60686c"), Color("#547449"),
	Color("#aa823d"), Color("#64628b"), Color("#9a604b"), Color("#476e86"),
	Color("#674d72"), Color("#b08b48")
]
const PAINT := """
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;
uniform sampler2D source_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D source_relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D source_matte : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 coat_srgb = vec3(0.35,0.25,0.20);
uniform vec3 cloth_srgb = vec3(0.30,0.52,0.46);
uniform float relief_strength = 0.3;
uniform float base_roughness = 1.0;
uniform float base_specular = 0.5;
uniform int matte_channel = 0;
uniform bool has_relief = false;
uniform bool has_matte = false;
float region(vec2 p, vec2 lo, vec2 hi) {
	vec2 enter = smoothstep(lo-vec2(1.5), lo+vec2(1.5), p);
	vec2 leave = 1.0-smoothstep(hi-vec2(1.5), hi+vec2(1.5),p);
	return enter.x*enter.y*leave.x*leave.y;
}
vec3 to_srgb(vec3 c, bool output_srgb) {
	return output_srgb?c:pow(max(c,vec3(0.0001)),vec3(0.4545));
}
void fragment() {
	vec3 s=to_srgb(texture(source_paint,UV).rgb,OUTPUT_IS_SRGB);
	vec2 p=UV*vec2(1024.0);
	// "CARL" black letters on the gold tag: replace only this ink island
	// with the same tag's own unlettered strip (original hand-painted shading).
	float tag=region(p,vec2(939.0,768.0),vec2(958.0,809.0));
	vec3 clean_tag=to_srgb(texture(source_paint,vec2(938.5/1024.0,UV.y)).rgb,OUTPUT_IS_SRGB);
	s=mix(s,clean_tag,tag);
	// "1st PLACE" lettering on Carl's blue medallion. Re-ink its clean
	// field to the resident's local trade color without retaining the award.
	float medal=1.0-smoothstep(.90,1.0,length((p-vec2(973.,743.))/vec2(22.5,24.)));
	float prize=region(p,vec2(957.0,725.0),vec2(994.0,759.0))*medal;
	float gold_letters=smoothstep(0.08,0.30,s.r-s.b) + smoothstep(0.42,0.66,min(s.r,s.g));
	float dark_ink=1.0-smoothstep(0.13,0.26,s.b);
	vec3 clean_prize=vec3(0.097,0.245,0.51);
	s=mix(s,clean_prize,prize*clamp(gold_letters+dark_ink,0.0,1.0));
	// The brown cattle spots and blue fabric are painted in UVs. Preserve
	// cream fur, eyes, black hooves, horn tips, green plants and pink skin.
	float brown=smoothstep(0.07,0.16,s.r-s.g)*smoothstep(0.035,0.092,s.g-s.b)
		*smoothstep(0.13,0.25,s.r)*(1.0-smoothstep(0.49,0.67,s.g));
	float value=dot(s,vec3(0.31,0.48,0.21));
	vec3 coat=coat_srgb*clamp(value/0.34,0.40,1.78);
	float blue=smoothstep(0.065,0.16,s.b-s.r)*smoothstep(0.04,0.12,s.b-s.g)
		*smoothstep(0.19,0.31,s.b);
	vec3 cloth=cloth_srgb*clamp(value/0.31,0.47,1.8);
	s=mix(s,coat,brown*0.94);
	s=mix(s,cloth,blue*0.96);
	s=clamp(s,vec3(0.0),vec3(1.0));
	ALBEDO=OUTPUT_IS_SRGB?s:pow(s,vec3(2.2));
	ROUGHNESS=base_roughness;
	if(has_relief){NORMAL_MAP=texture(source_relief,UV).rgb;NORMAL_MAP_DEPTH=relief_strength;}
	if(has_matte){
		vec4 r=texture(source_matte,UV);
		ROUGHNESS*=matte_channel==1?r.g:(matte_channel==2?r.b:(matte_channel==3?r.a:r.r));
	}
	METALLIC=0.0;
	SPECULAR=base_specular;
	RIM=0.35;
	RIM_TINT=0.6;
}
"""
static var _shader: Shader
static var _finishes: Dictionary={}

static func apply(model: Node3D, look_: int) -> int:
	var look:=posmod(look_,COATS.size())
	if _shader==null:
		_shader=Shader.new()
		_shader.code=PAINT
	var fitted:=0
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null:continue
		for surface in mesh.mesh.get_surface_count():
			var source:=mesh.get_active_material(surface) as BaseMaterial3D
			if source==null or source.albedo_texture==null:continue
			var key:="%s:%d"%[source.albedo_texture.resource_path,look]
			if not _finishes.has(key):
				var paint:=ShaderMaterial.new()
				paint.resource_name="WindBellCowLook%02d"%look
				paint.shader=_shader
				paint.next_pass=source.next_pass
				paint.set_shader_parameter("source_paint",source.albedo_texture)
				paint.set_shader_parameter("coat_srgb",Vector3(COATS[look].r,COATS[look].g,COATS[look].b))
				paint.set_shader_parameter("cloth_srgb",Vector3(CLOTHS[look].r,CLOTHS[look].g,CLOTHS[look].b))
				paint.set_shader_parameter("base_roughness",source.roughness)
				paint.set_shader_parameter("base_specular",source.metallic_specular)
				if source.normal_enabled and source.normal_texture!=null:
					paint.set_shader_parameter("has_relief",true)
					paint.set_shader_parameter("source_relief",source.normal_texture)
					paint.set_shader_parameter("relief_strength",source.normal_scale)
				if source.roughness_texture!=null:
					paint.set_shader_parameter("has_matte",true)
					paint.set_shader_parameter("source_matte",source.roughness_texture)
					paint.set_shader_parameter("matte_channel",int(source.roughness_texture_channel))
				_finishes[key]=paint
			mesh.set_surface_override_material(surface,_finishes[key])
			fitted+=1
	model.set_meta("windbell_cow_look",look)
	return fitted

# These job accessories sit on the torso, not on the moving legs/face.
# They are removable visuals attached to Carl's actual chest bone. No new
# body shape, collision or changes to the playable model are introduced.
const FABRIC := preload("res://assets/shared/world_detail/wool_016_color.webp")
const FABRIC_RELIEF := preload("res://assets/shared/world_detail/wool_016_normal.webp")
const FABRIC_ROUGH := preload("res://assets/shared/world_detail/wool_016_roughness.webp")
static var _gear_finishes: Dictionary = {}

static func _gear_finish(tint: Color) -> StandardMaterial3D:
	var key:=tint.to_html()
	if not _gear_finishes.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_texture=FABRIC
		m.albedo_color=tint
		m.normal_enabled=true
		m.normal_texture=FABRIC_RELIEF
		m.normal_scale=.56
		m.roughness_texture=FABRIC_ROUGH
		m.roughness=.92
		m.uv1_triplanar=true
		m.uv1_scale=Vector3.ONE*7.0
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_gear_finishes[key]=m
	return _gear_finishes[key]

static func _soft_pouch(parent: Node3D, at: Vector3, color: Material, size: Vector3) -> void:
	var bag:=MeshInstance3D.new()
	var mesh:=SphereMesh.new();mesh.radius=.10;mesh.height=.20
	mesh.radial_segments=20;mesh.rings=12
	bag.mesh=mesh
	bag.material_override=color
	bag.position=at
	bag.scale=size/.20
	parent.add_child(bag)
	# A narrow wrapped binding on the top reads as a sewn, tied satchel.
	var tie:=MeshInstance3D.new()
	var cord:=TorusMesh.new();cord.inner_radius=.080;cord.outer_radius=.095
	cord.rings=16;cord.ring_segments=8
	tie.mesh=cord
	tie.material_override=_gear_finish(Color("#685141"))
	tie.position=at+Vector3.UP*size.y*.29
	tie.scale=Vector3(size.x/.20,.55,size.z/.20)
	parent.add_child(tie)

static func _roll(parent: Node3D, at: Vector3, color: Material, length: float, radius: float) -> void:
	var roll:=MeshInstance3D.new()
	var cylinder:=CylinderMesh.new();cylinder.top_radius=radius;cylinder.bottom_radius=radius
	cylinder.height=length;cylinder.radial_segments=20;cylinder.rings=2
	roll.mesh=cylinder;roll.material_override=color
	roll.rotation.z=PI*.5;roll.position=at
	parent.add_child(roll)

static func attach_job_wear(model: Node3D, job: String, look: int) -> void:
	var found:=model.find_children("*","Skeleton3D",true,false)
	if found.is_empty():return
	var skeleton:=found[0] as Skeleton3D
	var bone:=skeleton.find_bone("chest")
	if bone<0:return
	var attach:=BoneAttachment3D.new()
	attach.name="WindBellJobWear"
	attach.bone_name="chest"
	skeleton.add_child(attach)
	var pivot:=Node3D.new()
	attach.add_child(pivot)
	# Convert this surveyed model-space torso position to the bone's rest
	# frame. The attachment follows the production walk/crouch animation.
	var body_anchor:=Transform3D(Basis.IDENTITY,Vector3(0.,.53,-.22))
	pivot.transform=skeleton.get_bone_global_rest(bone).affine_inverse()*skeleton.global_transform.affine_inverse()*model.global_transform*body_anchor
	var strap_color:=_gear_finish(Color("#aa865e"))
	var cloth_color:=_gear_finish(CLOTHS[posmod(look,CLOTHS.size())].lightened(.24))
	var strap:=MeshInstance3D.new()
	var band:=TorusMesh.new();band.inner_radius=.199;band.outer_radius=.227
	band.rings=24;band.ring_segments=8
	strap.mesh=band;strap.material_override=strap_color
	strap.rotation.x=PI*.5;strap.scale=Vector3(1.08,1.4,.80)
	pivot.add_child(strap)
	if job.contains("trader") or job.contains("porter"):
		_soft_pouch(pivot,Vector3(.258,-.025,-.025),cloth_color,Vector3(.14,.21,.25))
		_soft_pouch(pivot,Vector3(-.258,-.025,-.025),cloth_color,Vector3(.14,.21,.25))
	elif job.contains("farmer") or job.contains("gardener"):
		_soft_pouch(pivot,Vector3(-.25,-.018,-.030),cloth_color,Vector3(.13,.17,.21))
		# Rolled field blanket and two woven ties.
		_roll(pivot,Vector3(0,.215,-.050),cloth_color,.29,.065)
		for x in [-.078,.078]:
			_roll(pivot,Vector3(x,.215,-.050),strap_color,.024,.069)
	else:
		_soft_pouch(pivot,Vector3(.25,-.030,-.010),strap_color,Vector3(.13,.17,.20))
		# A small strapped work-roll on the side, not a weapon/animation prop.
		_roll(pivot,Vector3(0,.207,.02),cloth_color,.22,.045)
	model.set_meta("windbell_job_wear",job)
