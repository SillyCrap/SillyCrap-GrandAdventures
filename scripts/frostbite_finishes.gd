extends RefCounted
## Local monastery finishes. Shared snow falloff and geometry are untouched.
const FOOTING := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const FOOTING_NORMAL := preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const ROCK := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
# This linear map packs XY relief and roughness; Mats reads only RG.
const ROCK_RELIEF := preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const COURT := preload("res://shaders/frostbite_court.gdshader")
const GRIT := preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
const COBBLE := preload("res://assets/textures/painted/cobbles.png")
const COBBLE_NORMAL := preload("res://assets/textures/painted/cobbles_n.png")
static var _finishes: Dictionary = {}


static func stone(kind: String) -> ShaderMaterial:
	if _finishes.has(kind):
		return _finishes[kind]
	var face := kind == "hall"
	var tread := kind == "tread"
	var tint := Color("#d1d6d3") if face else (Color("#c2c2b8") if tread else Color("#a0adae"))
	var m := Mats.snowy(ROCK if face else FOOTING, .49 if face else (.91 if tread else .71),
		.15 if face else (.34 if tread else .27), tint, false, .94, .72).duplicate() as ShaderMaterial
	m.set_shader_parameter("detail_normal",ROCK_RELIEF if face else FOOTING_NORMAL)
	m.set_shader_parameter("has_normal_map",true)
	m.set_shader_parameter("masonry_surface",not face)
	m.set_shader_parameter("worn_footing",not face)
	m.set_shader_parameter("parallax",0.)
	_finishes[kind]=m
	return m


static func court() -> ShaderMaterial:
	if _finishes.has("court"):
		return _finishes["court"]
	var m := ShaderMaterial.new()
	m.shader=COURT
	m.set_shader_parameter("stone_tex",COBBLE)
	m.set_shader_parameter("relief_map",COBBLE_NORMAL)
	m.set_shader_parameter("mineral",ROCK)
	m.set_shader_parameter("grit",GRIT)
	_finishes["court"]=m
	return m


static func tile(tiles: String) -> ShaderMaterial:
	var baked := Mats.painted("tiles")
	if not baked:
		return Mats.roof(tiles)
	var tone: Color = {"gold":Color("#bd9b57"),"red":Color("#a1796b")}.get(tiles,Color("#737c87"))
	return Mats.snowy(baked,.77,.55,tone,true,.74,.92)
