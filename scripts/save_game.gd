extends RefCounted
class_name SaveGame
## Saving and loading the adventure (user://save.json), and the settings (user://settings.cfg).
## The save holds what you've done: honey found (and which pots), each controller seat’s latest campfire, the ice wall smashed.
## Starting the game picks up where you left off; "New game" in the pause menu wipes it.

const HONEY_PICKUPS := preload("res://scripts/honey_collectible_save.gd")
const SAVE := "user://save.json"
const SETTINGS := "user://settings.cfg"
const DEFAULTS := {"master": 1.0, "effects": 1.0, "voices": 1.0, "narrator": true, "rumble": true, "fullscreen": false, "camera": 1,
	"camera_p1": -1, "camera_p2": -1, "camera_p3": -1, "camera_p4": -1, "camera_p5": -1,
	"render_scale": 100, "material_quality": 0, "texture_detail": 0, "shadow_quality": 2, "reflections": 0}   # (each player's own view; -1: the shared one)

static var settings := {}


static func exists() -> bool:
	return FileAccess.file_exists(SAVE)


static func save(main, path := SAVE) -> bool:
	var session = main.get_node_or_null("DevelopmentSession")
	if session and session.has_visitors():
		return false
	var g = main.get_node("/root/Game")
	var gold_cooldowns := {}
	for node in main.get_tree().get_nodes_in_group("gold"):
		var nugget := node as GoldNugget
		if nugget != null and nugget.cooldown_to_save() > 0.0:
			gold_cooldowns[nugget.save_position_key()] = nugget.cooldown_to_save()
	var honey_state := HONEY_PICKUPS.capture(main)
	var golden = main.level.get_node_or_null("GoldenHoneyRoute")
	var data := {
		"ring_island": golden.cavern.keeper.clock.save_state() if golden else {},
		"version": 1,
		"honey": g.honey + int(honey_state[HONEY_PICKUPS.POUCH_CREDIT]),
		"gold": g.gold,
		"gold_cooldowns": gold_cooldowns,
		"weather": main.weather.kind if main.weather else "snow",
		"honey_left": honey_state[HONEY_PICKUPS.LEGACY_KEY],
		HONEY_PICKUPS.KEY: honey_state[HONEY_PICKUPS.KEY],
		"checkpoint": [g.checkpoint.x, g.checkpoint.y, g.checkpoint.z],
		"seat_checkpoints": g.secondary_checkpoints_to_save(),
		"story_map_scraps": main.story.save_map() if main.get("story") else 0,
		"bear_ending_completed": main.story.beaten if main.get("story") else false,
		"explored_places": main.exploration_map.to_save() if main.get("exploration_map") else [],
		"rocco_bell_quest": main.quests.rocco_job.to_save() if main.quests and main.quests.rocco_job else 0,
		"rocco_bell_carrier": main.quests.rocco_job.carrier_seat if main.quests and main.quests.rocco_job else 1,
		"side_jobs": main.quests.to_save() if main.quests else {},
		"ice_smashed": main.level.ice == null or not is_instance_valid(main.level.ice) or main.level.ice.get("broken") == true,
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "  "))
	return true


## Put a saved adventure back into a freshly built level. Returns true if there was one.
static func load_into(main, path := SAVE) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text()) if f else null
	if not (data is Dictionary):
		return false
	var g = main.get_node("/root/Game")
	var golden = main.level.get_node_or_null("GoldenHoneyRoute")
	var slug_state = data.get("ring_island",{})
	if golden:
		golden.cavern.keeper.restore(slug_state if slug_state is Dictionary else {})
	if main.get("exploration_map"):
		main.exploration_map.restore(data.get("explored_places", []))
	if main.get("story"):
		main.story.restore_map(int(data.get("story_map_scraps",0)))
		var ending = data.get("bear_ending_completed", false)
		main.story.restore_bear_ending(ending is bool and ending)
	if main.quests:
		main.quests.restore(data.get("side_jobs",{}))
		if main.quests.rocco_job:
			main.quests.rocco_job.restore(int(data.get("rocco_bell_quest",0)),data.get("rocco_bell_carrier",1))
	HONEY_PICKUPS.restore(main,data)
	g.honey = int(data.get("honey", 0))
	g.gold = int(data.get("gold", 0))
	var cooldowns = data.get("gold_cooldowns",{})
	if cooldowns is Dictionary:
		for node in main.get_tree().get_nodes_in_group("gold"):
			var nugget := node as GoldNugget
			if nugget == null:
				continue
			var remaining = cooldowns.get(nugget.save_position_key(),0.0)
			if remaining is float or remaining is int:
				nugget.restore_cooldown(float(remaining))
	g.gold_changed.emit(g.gold)
	if main.weather and data.get("weather", "snow") in Weather.KINDS:
		main.weather.kind = data.get("weather", "snow")
		main.weather.mix = 0.0
	g.honey_changed.emit(g.honey, g.honey_total)
	g.restore_checkpoints(data.get("checkpoint"),data.get("seat_checkpoints"))
	if data.get("ice_smashed", false) and main.level.ice and is_instance_valid(main.level.ice):
		main.level.ice.smash(true)
	return true


static func wipe() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


# ------------------------------------------------------------------ settings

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


static func apply_settings(apply_window := true) -> void:
	_bus("Master", settings.master)
	_bus("SFX", settings.effects)
	_bus("Ambience", settings.effects)
	_bus("Voice", settings.voices)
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
