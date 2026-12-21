extends RefCounted
## Finishes on existing Glacier meshes; no material changes outside the tarn.
const WOOD := preload("res://shaders/pirate_dock_timber.gdshader")
const GRAIN := preload("res://assets/textures/painted/timber.png")
const GRAIN_N := preload("res://assets/textures/painted/timber_n.png")
const SLATE := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const SLATE_N := preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
static var _wood: Dictionary = {}
static var _slate: StandardMaterial3D


static func timber(size: Vector3, stained := false) -> ShaderMaterial:
	var dims := size.snapped(Vector3.ONE*.001)
	var key := Vector4(dims.x,dims.y,dims.z,float(stained))
	if _wood.has(key):
		return _wood[key]
	var finish := ShaderMaterial.new()
	finish.shader=WOOD
	finish.set_shader_parameter("grain_color",GRAIN)
	finish.set_shader_parameter("grain_detail",GRAIN_N)
	finish.set_shader_parameter("box_dimensions",dims)
	finish.set_shader_parameter("alpine_wear",.72)
	finish.set_shader_parameter("relief",1.10)
	finish.set_shader_parameter("shade",Color(.82,.76,.69) if stained else Color(.96,.91,.81))
	_wood[key]=finish
	return finish


static func shore_stone() -> StandardMaterial3D:
	if not _slate:
		_slate=StandardMaterial3D.new()
		_slate.albedo_texture=SLATE
		_slate.albedo_color=Color(.71,.76,.81)
		_slate.normal_texture=SLATE_N
		_slate.normal_enabled=true
		_slate.normal_scale=.95
		_slate.roughness=.65
		_slate.uv1_triplanar=true
		_slate.uv1_world_triplanar=true
		_slate.uv1_scale=Vector3.ONE*.76
		_slate.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _slate
