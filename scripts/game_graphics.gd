extends RefCounted
class_name GameGraphics
## Local-device options only. Neither play data nor another machine's renderer
## is affected, and each active split-screen viewport keeps its own camera.

const HOST_GROUP := &"stiffles_graphics_host"
const SNOW_CASTERS := &"graphics_snow_shadow_casters"
## Keep settings IDs 0–8 stable. Display fit is dynamic and never stores
## the dimensions of a particular monitor.
const OUTPUT_DISPLAY_FIT := 9
const OUTPUT_MODES := {
	0: Vector2i.ZERO, 1: Vector2i(960, 540), 2: Vector2i(1280, 720),
	3: Vector2i(1280, 800), 4: Vector2i(1600, 900), 5: Vector2i(1920, 1080),
	6: Vector2i(1920, 1200), 7: Vector2i(2560, 1440), 8: Vector2i(3840, 2160),
	10: Vector2i(1366, 768), 11: Vector2i(1680, 1050), 12: Vector2i(2560, 1080),
	13: Vector2i(3440, 1440), 14: Vector2i(3840, 1080), 15: Vector2i(3840, 1600),
	16: Vector2i(5120, 1440), 17: Vector2i(5120, 2160), 18: Vector2i(7680, 2160),
	19: Vector2i(2560, 1600), 20: Vector2i(2880, 1800),
}
enum AA { OFF, MSAA_2X, MSAA_4X, FXAA, SMAA, TAA }
const AA_LABELS := ["Off", "MSAA 2×", "MSAA 4×", "FXAA", "SMAA", "TAA"]
# Preserve the existing on-disk 0/1 IDs. FSR2 is the engine's native temporal upscaler.
enum FILTER { BILINEAR, FSR1, FSR2 }
static var _automatic_window_size := Vector2i.ZERO
static var _set_resolution := false

const OPTIONS := {
	"output_resolution": [0, 1, 2, 3, 4, 5, 6, 7, 8, OUTPUT_DISPLAY_FIT, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
	"anti_aliasing": [0, 1, 2, 3, 4, 5],
	"render_scale": [50, 65, 75, 85, 100, 125, 150, 200],
	"material_quality": [0, 1, 2],
	"texture_detail": [0, 1, 2],
	"shadow_quality": [0, 1, 2],
	"reflections": [0, 1],
	"fluid_refraction": [0, 1],
	"frame_limit": [0, 30, 40, 45, 60, 90, 120, 144, 165, 240],
	"vsync": [0, 1],
	"scaling_filter": [0, 1, 2],
	"anisotropy": [0, 1, 2, 3, 4],
	"mesh_detail": [0, 1, 2, 4],
	"bloom": [0, 1],
	"ambient_occlusion": [0, 1],
	"indirect_light": [0, 1],
	"debanding": [0, 1],
	"asset_physics": [0, 1],
	"snow_footprints": [0, 1],
	"decorative_particle_rest": [0, 1],
	"opaque_panel_occlusion": [0, 1],
}

# Track only material lifetimes. High textures are referenced solely by the
# live shader parameters, so switching back to Standard frees them.
static var _detail_materials: Array[WeakRef] = []
static var _next_detail_prune := 64


static func register_texture_detail(material: Material, parameter: StringName, standard: Texture2D, higher_paths: PackedStringArray, quality: int, presence: StringName = &"") -> void:
	var already_tracked := material.has_meta(&"texture_detail_channels")
	var channels: Dictionary = material.get_meta(&"texture_detail_channels", {})
	channels[parameter] = {"standard": standard, "higher": higher_paths, "presence": presence}
	material.set_meta(&"texture_detail_channels", channels)
	if not already_tracked:
		# Amortize the live list sweep while constructing or streaming a
		# batch. Only weak handles can linger between sweeps.
		if _detail_materials.size() >= _next_detail_prune:
			_prune_texture_detail()
		_detail_materials.append(weakref(material))
	_update_texture_channel(material, parameter, channels[parameter], quality, {})


static func _prune_texture_detail() -> void:
	var live := 0
	for i in _detail_materials.size():
		var entry := _detail_materials[i]
		if entry.get_ref() != null:
			if i != live: _detail_materials[live] = entry
			live += 1
	_detail_materials.resize(live)
	_next_detail_prune = live + maxi(64, live >> 1)


## Local-device global shading quality; no per-mesh scan, no new setting.
static func apply_spom_quality(texture_quality:int,material_quality:int)->void:
	var light:= material_light(material_quality)
	var active:=preload("res://scripts/visual/spom_painted_materials.gd").quality_policy(texture_quality,RenderingServer.get_current_rendering_method(),handheld_graphics(),light)
	RenderingServer.global_shader_parameter_set(&"stiffles_spom_quality",active)


static func apply_texture_detail(quality: int) -> void:
	apply_spom_quality(quality,int(SaveGame.get_setting("material_quality")))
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


# The Linux package is authored with Full materials. Keep that immutable
# terrain/profile selection on Deck; lower only independent render costs.
# Explicit saved graphics settings still take precedence.
static func steam_deck() -> bool:
	return preload("res://scripts/performance/hardware_worker_budget.gd").steam_deck()


static func default_value(key: String) -> int:
	var deck := steam_deck()
	match key:
		"render_scale": return 75 if deck else (85 if OS.has_feature("android") else 100)
		"shadow_quality": return 1 if deck or OS.has_feature("android") else 2
		"scaling_filter": return FILTER.FSR1 if deck and supports_effect("scaling_filter", RenderingServer.get_current_rendering_method()) else FILTER.BILINEAR
		"mesh_detail": return 2 if deck else 1
		"fluid_refraction": return 1 if supports_screen_reflections() and not deck and not OS.has_feature("android") else 0
		"vsync", "bloom", "decorative_particle_rest", "opaque_panel_occlusion": return 1
		"anisotropy": return int(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level", 2))
		_: return 0

static func clean_value(key: String, value) -> int:
	if key == "output_resolution":
		if not (value is int or value is float) or not is_finite(float(value)) or value not in OPTIONS[key]:
			return 0
		return int(value)
	if key in ["decorative_particle_rest", "opaque_panel_occlusion"]:
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) not in [0.0, 1.0]:
			return 0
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
	# FSR 2.2 already performs temporal AA, including at native resolution.
	# Keep the saved AA preference intact for when the user leaves FSR2.
	if temporal_aa_active():
		return [AA.OFF]
	return aa_choices(RenderingServer.get_current_rendering_method(), OS.has_feature("android") or OS.has_feature("ios"))


static func can_set_window_resolution() -> bool:
	if DisplayServer.get_name() == "headless" or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web"):
		return false
	# In Steam Deck Gaming Mode the compositor owns the output size;
	# Desktop Mode (including on Deck) retains ordinary window presets.
	var session := (OS.get_environment("XDG_CURRENT_DESKTOP") + " " + OS.get_environment("XDG_SESSION_DESKTOP")).to_lower()
	return not session.contains("gamescope") and not (steam_deck() and OS.get_environment("SteamGamepadUI") == "1")


## Largest client rectangle with the current monitor's real aspect ratio.
## Window decorations/taskbars may make this smaller than fullscreen.
static func fit_display(limit: Vector2i, native: Vector2i) -> Vector2i:
	if limit.x < 2 or limit.y < 2 or native.x < 2 or native.y < 2:
		return Vector2i.ZERO
	var factor := minf(1.0, minf(float(limit.x) / native.x, float(limit.y) / native.y))
	return Vector2i((Vector2(native) * factor).floor()).min(limit)

static func output_choices(limit: Vector2i, native := Vector2i.ZERO) -> Array[int]:
	var choices: Array[int] = [0]
	for id: int in OUTPUT_MODES:
		var size: Vector2i = OUTPUT_MODES[id]
		if id != 0 and size.x <= limit.x and size.y <= limit.y:
			choices.append(id)
	if fit_display(limit, native) != Vector2i.ZERO:
		choices.append(OUTPUT_DISPLAY_FIT)
	return choices


static func _window_client_limit(work_area: Vector2i) -> Vector2i:
	var decorations := (DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()).max(Vector2i.ZERO)
	return (work_area - decorations).max(Vector2i(2, 2))


static func output_target(preset: int, limit: Vector2i, native: Vector2i) -> Vector2i:
	if preset == OUTPUT_DISPLAY_FIT:
		return fit_display(limit, native)
	var chosen: Vector2i = OUTPUT_MODES.get(preset, Vector2i.ZERO)
	return chosen if chosen.x <= limit.x and chosen.y <= limit.y else Vector2i.ZERO


static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
	]


static func available_output() -> Array[int]:
	if not can_set_window_resolution() or is_fullscreen():
		return [0]
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen).size
	return output_choices(_window_client_limit(usable), DisplayServer.screen_get_size(screen))


static func pixel_label(size: Vector2i) -> String:
	return "%d × %d" % [size.x, size.y]


static func output_preset_label(preset: int) -> String:
	if preset == OUTPUT_DISPLAY_FIT:
		var screen := DisplayServer.window_get_current_screen()
		var usable := DisplayServer.screen_get_usable_rect(screen).size
		return "Fit display (" + pixel_label(fit_display(_window_client_limit(usable), DisplayServer.screen_get_size(screen))) + ")"
	return pixel_label(OUTPUT_MODES.get(preset, Vector2i.ZERO))


static func apply_output_resolution(preset: int) -> void:
	if not can_set_window_resolution() or is_fullscreen():
		return
	var screen := DisplayServer.window_get_current_screen()
	var work_area := DisplayServer.screen_get_usable_rect(screen)
	var client_limit := _window_client_limit(work_area.size)
	var target := output_target(preset, client_limit, DisplayServer.screen_get_size(screen))
	if target == Vector2i.ZERO:
		# Auto never forces a size on first launch. Returning from an
		# explicit preset restores the original ordinary window size.
		if not _set_resolution or _automatic_window_size == Vector2i.ZERO:
			return
		target = _automatic_window_size.min(client_limit)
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


## Supersampling uses more GPU memory per active seat. A saved desktop
## preference is retained if a handheld opens it, but its active scale is capped.
static func handheld_graphics() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web") or steam_deck()


static func render_scale_choices(handheld: bool) -> Array:
	return [50, 65, 75, 85, 100] if handheld else OPTIONS["render_scale"].duplicate()


static func available_render_scales() -> Array:
	return render_scale_choices(handheld_graphics())


static func effective_render_scale(percent: int) -> int:
	return mini(percent, 100) if handheld_graphics() else percent


## Pure capability matrix, also usable by hardware-independent unit tests.
## Godot 4.8 introduced Compatibility SSAO. FSR and SSIL remain Forward+.
static func supports_effect(key: String, renderer: StringName) -> bool:
	match key:
		"scaling_filter", "reflections", "indirect_light": return renderer == &"forward_plus"
		"ambient_occlusion": return renderer in [&"forward_plus", &"gl_compatibility"]
		"debanding": return renderer in [&"forward_plus", &"mobile"]
		"bloom": return renderer in [&"forward_plus", &"mobile", &"gl_compatibility"]
		_: return true


static func supports_screen_reflections() -> bool:
	return supports_effect("reflections", RenderingServer.get_current_rendering_method())


static func scaling_filter_choices(renderer: StringName, percent: int) -> Array:
	if not supports_effect("scaling_filter", renderer) or percent > 100:
		return [FILTER.BILINEAR]
	# FSR1 is spatial and has no effect at native size. FSR2 at 100% is
	# a real native-resolution temporal AA solution; don't disable that choice.
	return [FILTER.BILINEAR, FILTER.FSR1, FILTER.FSR2] if percent < 100 else [FILTER.BILINEAR, FILTER.FSR2]


static func effective_scaling_filter(renderer: StringName, percent: int, chosen: int) -> int:
	return chosen if chosen in scaling_filter_choices(renderer, percent) else FILTER.BILINEAR


static func temporal_aa_active() -> bool:
	return effective_scaling_filter(RenderingServer.get_current_rendering_method(),
		effective_render_scale(SaveGame.get_setting("render_scale")), SaveGame.get_setting("scaling_filter")) == FILTER.FSR2


static func scaling_filter_label(renderer: StringName, percent: int, chosen: int) -> String:
	match effective_scaling_filter(renderer, percent, chosen):
		FILTER.FSR1: return "FSR 1"
		FILTER.FSR2: return "FSR 2.2 (native AA)" if percent == 100 else "FSR 2.2 (temporal)"
	if not supports_effect("scaling_filter", renderer):
		return "Bilinear (FSR unavailable)"
	if percent > 100:
		return "Bilinear (SSAA)"
	if percent == 100 and chosen == FILTER.FSR1:
		return "Bilinear (FSR1 <100%)"
	return "Bilinear"


static func available_scaling_filter() -> Array:
	return scaling_filter_choices(RenderingServer.get_current_rendering_method(), effective_render_scale(SaveGame.get_setting("render_scale")))


## This is the actual Godot viewport setter used by both the desktop root
## and every local player view. A supplied renderer is the live renderer in
## production; the pure capability matrix also permits isolated native QA.
static func apply_resolution_scaling(viewport: Viewport, percent: int, renderer: StringName, chosen: int) -> int:
	var filter := effective_scaling_filter(renderer, percent, chosen)
	var mode := Viewport.SCALING_3D_MODE_BILINEAR
	match filter:
		FILTER.FSR1: mode = Viewport.SCALING_3D_MODE_FSR
		FILTER.FSR2: mode = Viewport.SCALING_3D_MODE_FSR2
	# Leave an upscaler before setting an above-native scale. Enter an
	# upscaler only after the new scale is set. Avoid redundant writes.
	if mode == Viewport.SCALING_3D_MODE_BILINEAR and viewport.scaling_3d_mode != mode:
		viewport.scaling_3d_mode = mode
	if not is_equal_approx(viewport.scaling_3d_scale, float(percent) / 100.0):
		viewport.scaling_3d_scale = float(percent) / 100.0
	if viewport.scaling_3d_mode != mode:
		viewport.scaling_3d_mode = mode
	return filter


static func can_set_vsync() -> bool:
	# Phones, browsers, Deck Gaming Mode and headless sessions are
	# synchronized by the display/compositor, not this game's window.
	return can_set_window_resolution()


static func display_settings() -> void:
	Engine.max_fps = int(SaveGame.get_setting("frame_limit"))
	if can_set_vsync():
		var mode := DisplayServer.VSYNC_ENABLED if SaveGame.get_setting("vsync") != 0 else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != mode:
			DisplayServer.window_set_vsync_mode(mode)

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
	var render_percent := effective_render_scale(percent)
	var renderer := RenderingServer.get_current_rendering_method()
	var filter := apply_resolution_scaling(viewport, render_percent, renderer, int(SaveGame.get_setting("scaling_filter")))
	viewport.anisotropic_filtering_level = int(SaveGame.get_setting("anisotropy")) as Viewport.AnisotropicFiltering
	# Mesh LOD threshold is in viewport pixels; zero forces original meshes.
	# Authored distance visibility/far-dormant logic is intentionally unchanged.
	viewport.mesh_lod_threshold = float(SaveGame.get_setting("mesh_detail"))
	viewport.use_debanding = SaveGame.get_setting("debanding") != 0 and supports_effect("debanding", renderer)
	local_shadow_atlas(viewport,shadows,compact)
	var active := aa if filter != FILTER.FSR2 and aa in aa_choices(renderer, OS.has_feature("android") or OS.has_feature("ios")) else AA.OFF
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

## Optional effects are user-owned local graphics preferences. Leave all
## authored exposure, color, fog, emissive and local lighting parameters intact.
static func environment_settings(env: Environment, reflections: int) -> void:
	if not is_instance_valid(env):
		return
	reflection_settings(env, reflections)
	var renderer := RenderingServer.get_current_rendering_method()
	env.glow_enabled = SaveGame.get_setting("bloom") != 0 and supports_effect("bloom", renderer)
	env.ssao_enabled = SaveGame.get_setting("ambient_occlusion") != 0 and supports_effect("ambient_occlusion", renderer)
	env.ssil_enabled = SaveGame.get_setting("indirect_light") != 0 and supports_effect("indirect_light", renderer)


static func deck_native_profile() -> bool:
	return preload("res://scripts/visual/how_fine.gd").deck_native_profile()


static func material_light(quality: int) -> bool:
	# A dedicated Lite export may not silently switch to nonmatching physical
	# terrain. Full desktop retains the user's ordinary selectable profile.
	return deck_native_profile() or quality == 1 or (quality == 0 and OS.has_feature("android"))


static func material_settings(quality: int) -> void:
	var light := material_light(quality)
	# Relief is local visual quality, independent of whether the signed
	# native terrain material profile can change before title reload.
	apply_spom_quality(int(SaveGame.get_setting("texture_detail")),quality)
	var host=load("res://scripts/world/world_stream_host_candidate.gd").active
	if is_instance_valid(host) and not host.allow_material_profile(preload("res://scripts/visual/how_fine.gd").lite,light,int(light)):
		return
	Mats.set_handheld_materials(light)
	SmokePlume.light = light
	Terrain.set_handheld_materials(light)

