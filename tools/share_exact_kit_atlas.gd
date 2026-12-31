@tool
extends "res://tools/share_kit_atlas.gd"
## Strictly enrolled exact duplicate albedos. Reuse existing import traversal,
## never modify original GLB/images, and never infer identity from file names.
const DIR="res://assets/models/kit/"
const PAGODA="_Meshy_AI_Snowbound_Pagoda_Builder_Set_20261216_texture.jpg"
const PATH_TILE="_Meshy_AI_Winter_Stone_Path_Tileset_20261216_texture.jpg"
const SHARES={
	"base_stone":["base_stone"+PAGODA,"platform_wood"+PAGODA],
	"wall_stone":["wall_stone"+PAGODA,"platform_wood"+PAGODA],
	"gate_red":["gate_red"+PAGODA,"platform_wood"+PAGODA],
	"wall_moon":["wall_moon"+PAGODA,"platform_wood"+PAGODA],
	"wall_red":["wall_red"+PAGODA,"platform_wood"+PAGODA],
	"dock_gate":["dock_gate_k_docks.jpg","bell_post_k_docks.jpg"],
	"cliff_balcony":["cliff_balcony_k_cliff_gorge.jpg","cliff_stairs_k_cliff_gorge.jpg"],
	"cliff_gate":["cliff_gate_k_cliff_gorge.jpg","cliff_stairs_k_cliff_gorge.jpg"],
	"cliff_house":["cliff_house_k_cliff_gorge.jpg","cliff_stairs_k_cliff_gorge.jpg"],
	"stone_steps":["stone_steps_k_sunny_side_town.jpg","pavilion_k_sunny_side_town.jpg"],
	"cave_rope_bridge":["cave_rope_bridge_k_bee_cave.jpg","cave_mushrooms_k_bee_cave.jpg"],
	"bridge_wood":["bridge_wood"+PATH_TILE,"bridge_stone"+PATH_TILE],
	"stairs_stone":["stairs_stone"+PATH_TILE,"bridge_stone"+PATH_TILE],
	"stairs_stone2":["stairs_stone2"+PATH_TILE,"bridge_stone"+PATH_TILE],
}

func _share_if_identical(mat:BaseMaterial3D)->void:
	var model:=get_source_file().get_file().get_basename()
	if not SHARES.has(model):return
	var source:String=DIR+SHARES[model][0];var destination:String=DIR+SHARES[model][1]
	if mat.albedo_texture==null or mat.albedo_texture.resource_path!=source:return
	var original_hash:=FileAccess.get_sha256(source)
	if original_hash.is_empty() or original_hash!=FileAccess.get_sha256(destination) or not import_identical(source,destination):return
	var canonical:=ResourceLoader.load(destination,"Texture2D") as Texture2D
	if canonical==null:return
	var native:=canonical.get_image();var image:=mat.albedo_texture.get_image()
	# Future repainted art or changed compression/alpha/normal semantics
	# retains its own imported image. Only the albedo ref is changed.
	if image!=null and native!=null and image.get_size()==native.get_size() and image.get_format()==native.get_format() and image.has_mipmaps()==native.has_mipmaps() and image.get_data()==native.get_data():
		mat.albedo_texture=canonical

static func import_identical(a:String,b:String)->bool:
	var left:=ConfigFile.new();var right:=ConfigFile.new()
	if left.load(a+".import")!=OK or right.load(b+".import")!=OK:return false
	for file in [left,right]:
		if file.get_value("remap","importer","")!="texture" or file.get_value("remap","type","")!="CompressedTexture2D" or not file.has_section("params"):return false
	var keys:=left.get_section_keys("params");var expected:=right.get_section_keys("params");keys.sort();expected.sort()
	if keys!=expected:return false
	for key in keys:
		if left.get_value("params",key)!=right.get_value("params",key):return false
	return true