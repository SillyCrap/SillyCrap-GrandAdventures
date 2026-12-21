extends RefCounted
## Local finishes for the two public-chasm rooms, not global material swaps.
const MINERAL := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const MINERAL_RELIEF := preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const WOOL := preload("res://assets/shared/world_detail/wool_016_color.webp")
const WOOL_NORMAL := preload("res://assets/shared/world_detail/wool_016_normal.webp")
const WOOL_ROUGH := preload("res://assets/shared/world_detail/wool_016_roughness.webp")
static var _finishes: Dictionary[String, Material] = {}


static func _fabric(tint: Color, scale: Vector3) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=tint
	m.albedo_texture=WOOL
	m.normal_enabled=true
	m.normal_texture=WOOL_NORMAL
	m.normal_scale=.74
	m.roughness=.89
	m.roughness_texture=WOOL_ROUGH
	m.uv1_triplanar=true
	m.uv1_scale=scale
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


static func _lime(tint: Color) -> ShaderMaterial:
	var m:=Mats.snowy(MINERAL,1.28,0.,tint,false,.96,.58).duplicate() as ShaderMaterial
	m.set_shader_parameter("parallax",0.0)
	m.set_shader_parameter("detail_normal",MINERAL_RELIEF)
	m.set_shader_parameter("has_normal_map",true)
	m.set_shader_parameter("market_finish",1)
	m.set_shader_parameter("market_grain",MINERAL)
	return m


static func get_finish(kind: String) -> Material:
	if _finishes.has(kind):
		return _finishes[kind]
	var m: Material
	match kind:
		"planks":
			m=Mats.snowy(Mats.painted("timber"),.80,0.,Color("#e3b185"),false,.91,.98)
		"joinery":
			m=Mats.snowy(Mats.painted("timber"),1.35,.08,Color("#9e785a"),false,.91,.96)
		"tile":
			m=Mats.snowy(Mats.painted("tiles"),.64,.47,Color("#8ca5a5"),true,.78,1.04)
		"lime":
			m=_lime(Color("#ffebca"))
		"tower_lime":
			m=_lime(Color("#ecc297"))
		"russet_wool":
			m=_fabric(Color("#ca845c"),Vector3.ONE*5.7)
		"teal_wool":
			m=_fabric(Color("#71a5a7"),Vector3.ONE*5.7)
		"rope":
			m=_fabric(Color("#ba9c69"),Vector3(9.4,3.8,9.4))
		"footing":
			m=Mats.town_footing()
		"powder":
			var powder:=Mats.world_powder_shell().duplicate() as StandardMaterial3D
			powder.normal_scale=.55
			m=powder
		"paper":
			var warm:=Mats.lantern_paper().duplicate() as StandardMaterial3D
			warm.albedo_color=Color("#e6ba70")
			warm.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
			warm.emission=Color("#e7b060")
			warm.emission_energy_multiplier=.31
			m=warm
		_:
			return null
	_finishes[kind]=m
	return m
