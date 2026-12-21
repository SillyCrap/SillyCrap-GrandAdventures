extends RefCounted
## Existing asset-bank surfaces, scoped to the freight deck, ropes and flags.
const WOOD_SHADER := preload("res://shaders/pirate_dock_timber.gdshader")
const TIMBER := preload("res://assets/textures/painted/timber.png")
const TIMBER_N := preload("res://assets/textures/painted/timber_n.png")
const WEAR := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const WEAR_N := preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const WOOL := preload("res://assets/shared/world_detail/wool_016_color.webp")
const WOOL_N := preload("res://assets/shared/world_detail/wool_016_normal.webp")
const WOOL_R := preload("res://assets/shared/world_detail/wool_016_roughness.webp")

static var _cache: Dictionary = {}


static func finish(kind: String, color: Color) -> Material:
	var key:=kind+color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m: Material
	match kind:
		"timber":
			var grain:=ShaderMaterial.new()
			grain.shader=WOOD_SHADER
			grain.set_shader_parameter("grain_color",TIMBER)
			grain.set_shader_parameter("grain_detail",TIMBER_N)
			grain.set_shader_parameter("shade",color.lightened(.56))
			m=grain
		"rope":
			var rope:=Mats.fiber_finish(true).duplicate() as StandardMaterial3D
			rope.uv1_triplanar=true
			rope.uv1_world_triplanar=true
			rope.uv1_scale=Vector3.ONE*1.7
			rope.normal_scale=.61
			m=rope
		"cloth":
			var cloth:=_triplanar(WOOL,WOOL_N,color.lightened(.17),5.2,false)
			cloth.roughness_texture=WOOL_R
			cloth.normal_scale=.81
			cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
			m=cloth
		"iron":
			var iron:=_triplanar(WEAR,WEAR_N,color.lightened(.43),1.4,true)
			iron.metallic=.47
			iron.roughness=.72
			iron.normal_scale=.59
			m=iron
		_:
			var old:=StandardMaterial3D.new()
			old.albedo_color=color
			old.roughness=.91
			m=old
	_cache[key]=m
	return m


static func _triplanar(color_map: Texture2D, detail: Texture2D, tint: Color, size: float, world: bool) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_texture=color_map
	m.albedo_color=tint
	m.normal_texture=detail
	m.normal_enabled=true
	m.roughness=.94
	m.uv1_triplanar=true
	m.uv1_world_triplanar=world
	m.uv1_scale=Vector3.ONE*size
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m
