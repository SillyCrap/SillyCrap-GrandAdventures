extends RefCounted
## Jade River joinery and short mine-hall approaches. Reuse the stone bank
## and one small seam-free timber tile; no extra meshes or duplicate scans.
const STONE := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const STONE_NORMAL := preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const MORTAR := preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
const MORTAR_NORMAL := preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp")
const MORTAR_ROUGH := preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp")
static var _finishes: Dictionary = {}
static var _timber: Array[ImageTexture] = []


static func _timber_maps() -> Array[ImageTexture]:
	if not _timber.is_empty():
		return _timber
	const DIM := 128
	var color:=Image.create(DIM,DIM,false,Image.FORMAT_RGB8)
	var height:=Image.create(DIM,DIM,false,Image.FORMAT_RGBA8)
	for y in DIM:
		var v:=TAU*float(y)/DIM
		for x in DIM:
			var u:=TAU*float(x)/DIM
			# Long bent fibres with fine splits, never a plank/stone grid.
			var sweep:=u+.08*sin(2.*v+.8*sin(u))+.055*sin(4.*v-u)
			var band:=.52*sin(6.*sweep+.27*sin(v))+.32*sin(13.*sweep+sin(v*2.))+.16*sin(37.*sweep)
			var check:=pow(.5+.5*sin(17.*sweep+.3*cos(3.*v)),13.)*(.27+.40*sin(v+u)*sin(v+u))
			var tint:=.87+.070*band-.08*check
			var grain:=.5+band*.077-check*.070
			color.set_pixel(x,y,Color(tint,tint*.98,tint*.94))
			height.set_pixel(x,y,Color(grain,grain,grain,1.0))
	height.bump_map_to_normal_map(2.2)
	color.generate_mipmaps()
	height.generate_mipmaps()
	_timber.assign([ImageTexture.create_from_image(color),ImageTexture.create_from_image(height)])
	return _timber


static func get_finish(kind: String) -> StandardMaterial3D:
	if _finishes.has(kind):
		return _finishes[kind]
	var m := StandardMaterial3D.new()
	m.resource_name = "Jade finish: "+kind
	m.normal_enabled = true
	m.uv1_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = .87
	match kind:
		"cap", "mortar", "rail":
			m.albedo_texture = MORTAR if kind=="mortar" else STONE
			m.normal_texture = MORTAR_NORMAL if kind=="mortar" else STONE_NORMAL
			m.albedo_color = {"cap":Color("#697779"),"mortar":Color("#bcb39c"),"rail":Color("#a09487")}[kind]
			m.uv1_scale = Vector3.ONE*(2.2 if kind=="cap" else 3.1)
			m.normal_scale = .94 if kind=="cap" else (.70 if kind=="mortar" else .61)
			if kind=="mortar":
				m.roughness = .96
				m.roughness_texture = MORTAR_ROUGH
			elif kind=="rail":
				m.metallic = .69
				m.roughness = .55
		_:
			var maps := _timber_maps()
			m.albedo_texture = maps[0]
			m.normal_texture = maps[1]
			m.albedo_color = {"lintel":Color("#806056"),"pillar":Color("#a05d50"),
				"rubbed":Color("#c29975"),"plaque":Color("#416253"),"sleepers":Color("#c6b3a0")}[kind]
			m.uv1_scale = Vector3(.29,2.60,2.60) if kind in ["lintel","rubbed","plaque"] else Vector3(2.20,.32,2.20)
			if kind=="sleepers":
				m.uv1_scale = Vector3.ONE*.94
			m.normal_scale = .83 if kind!="plaque" else .45
	if kind in ["sleepers","rail"]:
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.uv1_world_triplanar = true
	_finishes[kind] = m
	return m
