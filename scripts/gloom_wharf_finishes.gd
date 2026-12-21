extends RefCounted
const BOARD:=preload("res://shaders/watch_terrace_planks.gdshader")
const GRAIN:=preload("res://assets/textures/painted/timber.png")
const GRAIN_N:=preload("res://assets/textures/painted/timber_n.png")
const BASALT:=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const BASALT_N:=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const PITTING:=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const PITTING_N:=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")


static func deck_board(charred := false) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=BOARD
	m.set_shader_parameter("grain_color",GRAIN)
	m.set_shader_parameter("grain_detail",GRAIN_N)
	m.set_shader_parameter("stain",Color("#827268") if charred else Color("#bb9e8c"))
	m.set_shader_parameter("relief",1.23 if charred else 1.16)
	return m


static func fittings(kind: String) -> StandardMaterial3D:
	if kind=="rope":
		var rope:=Mats.fiber_finish(true).duplicate() as StandardMaterial3D
		rope.uv1_triplanar=true
		rope.uv1_scale=Vector3.ONE*2.4
		rope.normal_scale=.79
		rope.albedo_color=Color("#c8a384")
		return rope
	var iron:=kind=="iron"
	var m:=StandardMaterial3D.new()
	m.albedo_texture=PITTING if iron else BASALT
	m.albedo_color=Color("#736360") if iron else Color("#777477")
	m.normal_texture=PITTING_N if iron else BASALT_N
	m.normal_enabled=true
	m.normal_scale=.66 if iron else 1.17
	m.roughness=.68 if iron else .94
	m.metallic=.62 if iron else .02
	m.uv1_triplanar=true
	m.uv1_world_triplanar=not iron
	m.uv1_scale=Vector3.ONE*(1.45 if iron else .77)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m
