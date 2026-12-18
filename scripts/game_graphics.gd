extends RefCounted
class_name GameGraphics
## Local-device options only. Neither play data nor another machine's renderer
## is affected, and each active split-screen viewport keeps its own camera.

const HOST_GROUP := &"stiffles_graphics_host"
const OPTIONS := {
	"render_scale": [50, 65, 75, 85, 100],
	"material_quality": [0, 1, 2],
	"shadow_quality": [0, 1, 2],
	"reflections": [0, 1],
}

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
