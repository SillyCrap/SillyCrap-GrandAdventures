extends RefCounted
class_name GameGraphics
## Local-device options only. Neither play data nor another machine's renderer
## is affected, and each active split-screen viewport keeps its own camera.

const HOST_GROUP := &"stiffles_graphics_host"
const OPTIONS := {
	"render_scale": [50, 65, 75, 85, 100],
	"material_quality": [0, 1, 2],
	"texture_detail": [0, 1, 2],
	"shadow_quality": [0, 1, 2],
	"reflections": [0, 1],
}

# Track only material lifetimes. High textures are referenced solely by the
# live shader parameters, so switching back to Standard frees them.
static var _detail_materials: Array[WeakRef] = []


static func register_texture_detail(material: ShaderMaterial, parameter: StringName, standard: Texture2D, higher_paths: PackedStringArray, quality: int) -> void:
	material.set_meta(&"texture_detail_base", standard)
	material.set_meta(&"texture_detail_parameter", parameter)
	material.set_meta(&"texture_detail_higher", higher_paths)
	_prune_texture_detail()
	_detail_materials.append(weakref(material))
	_update_texture_detail(material, quality, {})


static func _prune_texture_detail() -> void:
	for i in range(_detail_materials.size() - 1, -1, -1):
		if _detail_materials[i].get_ref() == null:
			_detail_materials.remove_at(i)


static func apply_texture_detail(quality: int) -> void:
	_prune_texture_detail()
	var loaded := {}
	for entry in _detail_materials:
		var material := entry.get_ref() as ShaderMaterial
		if material:
			_update_texture_detail(material, quality, loaded)


static func _update_texture_detail(material: ShaderMaterial, quality: int, loaded: Dictionary) -> void:
	var chosen := material.get_meta(&"texture_detail_base") as Texture2D
	if quality > 0:
		var paths: PackedStringArray = material.get_meta(&"texture_detail_higher")
		# Walk toward Standard if an asset lacks an Ultra or High variant.
		for tier in range(mini(quality, paths.size()) - 1, -1, -1):
			var path := paths[tier]
			if not loaded.has(path):
				loaded[path] = ResourceLoader.load(path, "Texture2D") as Texture2D if ResourceLoader.exists(path, "Texture2D") else null
			var detail := loaded[path] as Texture2D
			if detail:
				chosen = detail
				break
	material.set_shader_parameter(material.get_meta(&"texture_detail_parameter"), chosen)


static func default_value(key: String) -> int:
	match key:
		"render_scale": return 85 if OS.has_feature("android") else 100
		"shadow_quality": return 1 if OS.has_feature("android") else 2
		_: return 0

static func clean_value(key: String, value) -> int:
	if (value is int or value is float) and int(value) in OPTIONS.get(key, []):
		return int(value)
	return default_value(key)

static func supports_screen_reflections() -> bool:
	return RenderingServer.get_current_rendering_method() == &"forward_plus"

static func renderer_label() -> String:
	match RenderingServer.get_current_rendering_method():
		&"forward_plus": return "Forward+"
		&"mobile": return "Mobile"
		&"gl_compatibility": return "OpenGL Compatibility"
		_: return "Unavailable"

static func apply_current() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		var host := tree.get_first_node_in_group(HOST_GROUP)
		if is_instance_valid(host):
			host.apply_graphics_settings()

static func viewport_settings(viewport: Viewport, percent: int, shadows: int) -> void:
	if not is_instance_valid(viewport):
		return
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = float(percent) / 100.0
	viewport.positional_shadow_atlas_size = [0, 512, 2048][shadows]

static func sun_settings(sun: DirectionalLight3D, shadows: int) -> void:
	if not is_instance_valid(sun):
		return
	sun.shadow_enabled = shadows != 0
	sun.directional_shadow_max_distance = 42.0 if shadows == 1 else 80.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if shadows == 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS

static func reflection_settings(env: Environment, quality: int) -> void:
	if not is_instance_valid(env):
		return
	env.ssr_enabled = quality != 0 and supports_screen_reflections()

static func material_settings(quality: int) -> void:
	var light := quality == 1 or (quality == 0 and OS.has_feature("android"))
	Mats.set_handheld_materials(light)
	Terrain.set_handheld_materials(light)
