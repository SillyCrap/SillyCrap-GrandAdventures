extends RefCounted
class_name SaveGame
## Local adventure saves. Older builds' user://save.json remains a separate
## Legacy Adventure. Named slots store their label and progress together,
## while settings stay shared across all adventures.

const SAVE := "user://save.json" # Legacy path; still usable explicitly.
const LEGACY_SLOT := "legacy"
const LEGACY_NAME := "Legacy Adventure"
const SLOT_DIR := "user://adventures"
const SLOT_SCHEMA := 1
const MAX_NAME_LENGTH := 32
const SETTINGS := "user://settings.cfg"
const DEFAULTS := {"master": 1.0, "effects": 1.0, "voices": 1.0, "music": .8, "narrator": true, "intro_film": true, "rumble": true, "fullscreen": false, "camera": 1,
	"camera_p1": -1, "camera_p2": -1, "camera_p3": -1, "camera_p4": -1, "camera_p5": -1,
	"render_scale": 100, "material_quality": 0, "texture_detail": 0, "shadow_quality": 2, "reflections": 0}   # (each player's own view; -1: the shared one)

static var settings := {}
static var _active_slot := LEGACY_SLOT


static func get_setting(key: String):
	if settings.is_empty():
		load_settings()
	return settings.get(key, DEFAULTS.get(key))


static func set_setting(key: String, value) -> void:
	if settings.is_empty():
		load_settings()
	if key in GameGraphics.OPTIONS:
		settings[key] = GameGraphics.clean_value(key, value)
		if key == "output_resolution":
			GameGraphics.apply_output_resolution(settings[key])
		elif key == "texture_detail":
			GameGraphics.apply_texture_detail(settings[key])
		elif key == "fluid_refraction":
			preload("res://scripts/surface_optics.gd").apply(int(settings[key]) == 1)
		elif key in ["asset_physics", "snow_footprints"]:
			_apply_decorative_graphics()
		elif key in ["frame_limit", "vsync"]:
			GameGraphics.display_settings()
		else:
			GameGraphics.apply_current()
	else:
		settings[key] = value
		apply_settings(key == "fullscreen")
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("game", k, settings[k])
	cf.save(SETTINGS)


static func load_settings() -> void:
	settings = DEFAULTS.duplicate()
	for key: String in GameGraphics.OPTIONS:
		settings[key] = GameGraphics.default_value(key)
	var cf := ConfigFile.new()
	if cf.load(SETTINGS) == OK:
		for k in settings:
			var value = cf.get_value("game", k, settings[k])
			settings[k] = GameGraphics.clean_value(k, value) if k in GameGraphics.OPTIONS else value


static func _apply_decorative_graphics() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	preload("res://scripts/visual/asset_physics.gd").apply(tree, int(get_setting("asset_physics")) == 1)
	preload("res://scripts/visual/snow_footprints.gd").apply(tree, int(get_setting("snow_footprints")) == 1)


static func apply_settings(apply_window := true) -> void:
	_apply_decorative_graphics()
	GameGraphics.display_settings()
	_bus("Master", settings.master)
	_bus("SFX", settings.effects)
	_bus("Ambience", settings.effects)
	_bus("Voice", settings.voices)
	_bus("Music", settings.music)
	if apply_window and GameGraphics.can_set_window_resolution():
		var fs := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != fs:
			DisplayServer.window_set_mode(fs)
		if not settings.fullscreen:
			GameGraphics.apply_output_resolution(settings.output_resolution)


static func _bus(name_: String, v: float) -> void:
	var i := AudioServer.get_bus_index(name_)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)


