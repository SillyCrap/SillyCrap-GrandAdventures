extends RefCounted
class_name GameGraphics
## Local-device options only. Neither play data nor another machine's renderer
## is affected, and each active split-screen viewport keeps its own camera.

const HOST_GROUP := &"stiffles_graphics_host"
const SNOW_CASTERS := &"graphics_snow_shadow_casters"
const OUTPUT_MODES := {
	0: Vector2i.ZERO, 1: Vector2i(960, 540), 2: Vector2i(1280, 720),
	3: Vector2i(1280, 800), 4: Vector2i(1600, 900), 5: Vector2i(1920, 1080),
	6: Vector2i(1920, 1200), 7: Vector2i(2560, 1440), 8: Vector2i(3840, 2160),
}
enum AA { OFF, MSAA_2X, MSAA_4X, FXAA, SMAA, TAA }
const AA_LABELS := ["Off", "MSAA 2×", "MSAA 4×", "FXAA", "SMAA", "TAA"]
static var _automatic_window_size := Vector2i.ZERO
static var _set_resolution := false

const OPTIONS := {
	"output_resolution": [0, 1, 2, 3, 4, 5, 6, 7, 8],
	"anti_aliasing": [0, 1, 2, 3, 4, 5],
	"render_scale": [50, 65, 75, 85, 100],
	"material_quality": [0, 1, 2],
	"texture_detail": [0, 1, 2],
	"shadow_quality": [0, 1, 2],
	"reflections": [0, 1],
	"fluid_refraction": [0, 1],
}

# Track only material lifetimes. High textures are referenced solely by the
# live shader parameters, so switching back to Standard frees them.
static var _detail_materials: Array[WeakRef] = []


static func register_texture_detail(material: Material, parameter: StringName, standard: Texture2D, higher_paths: PackedStringArray, quality: int, presence: StringName = &"") -> void:
	var already_tracked := material.has_meta(&"texture_detail_channels")
	var channels: Dictionary = material.get_meta(&"texture_detail_channels", {})
	channels[parameter] = {"standard": standard, "higher": higher_paths, "presence": presence}
	material.set_meta(&"texture_detail_channels", channels)
	if not already_tracked:
		_prune_texture_detail()
		_detail_materials.append(weakref(material))
	_update_texture_channel(material, parameter, channels[parameter], quality, {})


static func _prune_texture_detail() -> void:
	for i in range(_detail_materials.size() - 1, -1, -1):
		if _detail_materials[i].get_ref() == null:
			_detail_materials.remove_at(i)


static func apply_texture_detail(quality: int) -> void:
	_prune_texture_detail()
	var loaded := {}
	for entry in _detail_materials:
		var material := entry.get_ref() as Material
		if material:
			_update_texture_detail(material, quality, loaded)


static func _update_texture_detail(material: Material, quality: int, loaded: Dictionary) -> void:
	var channels: Dictionary = material.get_meta(&"texture_detail_channels", {})
	for channel: StringName in channels:
		_update_texture_channel(material, channel, channels[channel], quality, loaded)


static func _update_texture_channel(material: Material, channel: StringName, settings: Dictionary, quality: int, loaded: Dictionary) -> void:
	var chosen := settings.standard as Texture2D
	if quality > 0:
		var paths: PackedStringArray = settings.higher
		# Walk toward Standard if a particular channel has no texture for a tier.
		for tier in range(mini(quality, paths.size()) - 1, -1, -1):
			var path := paths[tier]
			if path.is_empty():
				continue
			if not loaded.has(path):
				loaded[path] = ResourceLoader.load(path, "Texture2D") as Texture2D if ResourceLoader.exists(path, "Texture2D") else null
			var detail := loaded[path] as Texture2D
			if detail:
				chosen = detail
				break
	if material is ShaderMaterial:
		material.set_shader_parameter(channel, chosen)
		if settings.presence != &"":
			material.set_shader_parameter(settings.presence, chosen != null)
	elif material is BaseMaterial3D:
		material.set(channel, chosen)
		if settings.presence != &"":
			material.set(settings.presence, chosen != null)


static func default_value(key: String) -> int:
	match key:
		"render_scale": return 85 if OS.has_feature("android") else 100
		"shadow_quality": return 1 if OS.has_feature("android") else 2
		"fluid_refraction": return 1 if supports_screen_reflections() and not OS.has_feature("android") else 0
		_: return 0

static func clean_value(key: String, value) -> int:
	if (value is int or value is float) and int(value) in OPTIONS.get(key, []):
		return int(value)
	return default_value(key)

## Only advertise methods implemented by the live renderer. Compatibility
## supports 3D MSAA (without alpha-to-coverage), not shader-based AA.
static func aa_choices(renderer: StringName, handheld := false) -> Array[int]:
	if renderer not in [&"forward_plus", &"mobile", &"gl_compatibility"]:
		return [AA.OFF]
	var choices: Array[int] = [AA.OFF, AA.MSAA_2X]
	if not handheld:
		choices.append(AA.MSAA_4X)
	if renderer != &"gl_compatibility":
		choices.append_array([AA.FXAA, AA.SMAA])
	if renderer == &"forward_plus" and not handheld:
		choices.append(AA.TAA)
	return choices


static func available_aa() -> Array[int]:
	return aa_choices(RenderingServer.get_current_rendering_method(), OS.has_feature("android") or OS.has_feature("ios"))


static func can_set_window_resolution() -> bool:
	if DisplayServer.get_name() == "headless" or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web"):
		return false
	# In Steam Deck Gaming Mode the compositor owns the output size;
	# Desktop Mode (including on Deck) retains ordinary window presets.
	var session := (OS.get_environment("XDG_CURRENT_DESKTOP") + " " + OS.get_environment("XDG_SESSION_DESKTOP")).to_lower()
	return not session.contains("gamescope") and not (OS.get_environment("SteamDeck") == "1" and OS.get_environment("SteamGamepadUI") == "1")


static func output_choices(limit: Vector2i) -> Array[int]:
	var choices: Array[int] = [0]
	for id: int in OUTPUT_MODES:
		var size: Vector2i = OUTPUT_MODES[id]
		if id != 0 and size.x <= limit.x and size.y <= limit.y:
			choices.append(id)
	return choices


static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
	]


static func available_output() -> Array[int]:
	if not can_set_window_resolution() or is_fullscreen():
		return [0]
	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
	return output_choices(usable)


static func pixel_label(size: Vector2i) -> String:
	return "%d × %d" % [size.x, size.y]


static func apply_output_resolution(preset: int) -> void:
	if not can_set_window_resolution() or is_fullscreen():
		return
	var work_area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var target: Vector2i = OUTPUT_MODES.get(preset, Vector2i.ZERO)
	if target == Vector2i.ZERO or preset not in output_choices(work_area.size):
		# Auto never forces a size on first launch. Returning from an
		# explicit preset restores the original ordinary window size.
		if not _set_resolution or _automatic_window_size == Vector2i.ZERO:
			return
		target = _automatic_window_size.min(work_area.size)
		_set_resolution = false
	else:
		if _automatic_window_size == Vector2i.ZERO:
			_automatic_window_size = DisplayServer.window_get_size()
		_set_resolution = true
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var window := tree.root
	if window.mode == Window.MODE_MAXIMIZED:
		window.mode = Window.MODE_WINDOWED
	if DisplayServer.get_name() != "Wayland":
		window.position = window.position.clamp(work_area.position, work_area.end - target)
	# Window.size updates both the native window and Godot's stretch and
	# viewport state. Calling DisplayServer directly bypasses Window's
	# viewport size notification on some window managers.
	window.size = target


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

## The underlying terrain and ordinary props still cast shadows on Low.
## Leave materials unchanged: this only controls the optional snow caster pass.
static func mark_snow_shadow(caster: GeometryInstance3D) -> void:
	caster.add_to_group(SNOW_CASTERS)
	_snow_cast_mode(caster, SaveGame.get_setting("shadow_quality"))


static func snow_shadow_settings(tree: SceneTree, quality: int) -> void:
	for caster: GeometryInstance3D in tree.get_nodes_in_group(SNOW_CASTERS):
		_snow_cast_mode(caster, quality)


static func _snow_cast_mode(caster: GeometryInstance3D, quality: int) -> void:
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Spot and omni shadow maps belong to each viewport. Reserve the larger
# atlas for views with enough pixels to use it. The sun is independent.
static func local_shadow_atlas(viewport: Viewport, shadows: int, compact: bool) -> void:
	if not is_instance_valid(viewport):
		return
	var side: int = [0,512,1024 if compact else 2048][shadows]
	if viewport.positional_shadow_atlas_size != side:
		viewport.positional_shadow_atlas_size = side


static func viewport_settings(viewport: Viewport, percent: int, shadows: int, compact := false, aa := AA.OFF) -> void:
	if not is_instance_valid(viewport):
		return
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = float(percent) / 100.0
	local_shadow_atlas(viewport,shadows,compact)
	var active := aa if aa in available_aa() else AA.OFF
	viewport.msaa_3d = Viewport.MSAA_2X if active == AA.MSAA_2X else (Viewport.MSAA_4X if active == AA.MSAA_4X else Viewport.MSAA_DISABLED)
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if active == AA.FXAA else (Viewport.SCREEN_SPACE_AA_SMAA if active == AA.SMAA else Viewport.SCREEN_SPACE_AA_DISABLED)
	viewport.use_taa = active == AA.TAA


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
	SmokePlume.light = light
	Terrain.set_handheld_materials(light)

