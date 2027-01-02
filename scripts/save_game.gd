extends RefCounted
class_name SaveGame
## Local adventure saves. Older builds' user://save.json remains a separate
## Legacy Adventure. Named slots store their label and progress together,
## while settings stay shared across all adventures.

const HONEY_PICKUPS := preload("res://scripts/honey_collectible_save.gd")
const SAVE := "user://save.json" # Legacy path; still usable explicitly.
const LEGACY_SLOT := "legacy"
const LEGACY_NAME := "Legacy Adventure"
const SLOT_DIR := "user://adventures"
const SLOT_SCHEMA := 1
const MAX_NAME_LENGTH := 32
const SETTINGS := "user://settings.cfg"
const DEFAULTS := {"master": 1.0, "effects": 1.0, "voices": 1.0, "music": .8, "narrator": true, "child_voice_conversation": true, "child_mic_permission_requested": false, "child_ai_experimental": false, "child_ai_consent": "unset", "child_ai_auto": true, "child_ai_provider": "", "child_ai_port": 11434, "child_ai_model": "", "intro_film": true, "rumble": true, "fullscreen": false, "camera": 1,
	"camera_p1": -1, "camera_p2": -1, "camera_p3": -1, "camera_p4": -1, "camera_p5": -1,
	"render_scale": 100, "material_quality": 0, "texture_detail": 0, "shadow_quality": 2, "reflections": 0}   # (each player's own view; -1: the shared one)

static var settings := {}
static var _active_slot := LEGACY_SLOT


## Records are display-only. No user-provided names become filenames.
static func list_slots() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	var folder := DirAccess.open(SLOT_DIR)
	if folder:
		for file: String in folder.get_files():
			if not file.ends_with(".json"):
				continue
			var id := file.trim_suffix(".json")
			if not _valid_id(id):
				continue
			var record := _slot_record(id)
			if not record.is_empty():
				slots.append({"id": id, "name": record.name, "has_save": record.progress is Dictionary})
	slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name.naturalnocasecmp_to(b.name) < 0)
	if FileAccess.file_exists(SAVE):
		slots.push_front({"id": LEGACY_SLOT, "name": LEGACY_NAME, "has_save": _read_json(SAVE) is Dictionary})
	return slots


## Create an empty, independent slot. Selection and entering the game are
## separate so an invalid name never changes the running save destination.
static func create_slot(title: String) -> Dictionary:
	var clean := title.strip_edges()
	var validation := _name_error(clean)
	if not validation.is_empty():
		return {"error": validation}
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SLOT_DIR)) != OK:
		return {"error": "Couldn’t open the adventure folder."}
	var id := ""
	for attempt in 8:
		id = "slot_%08x%08x" % [randi(), randi()]
		if not FileAccess.file_exists(_slot_path(id)):
			break
		id = ""
	if id.is_empty() or not _write_json(_slot_path(id), {"schema": SLOT_SCHEMA, "name": clean, "progress": null}):
		return {"error": "Couldn’t create the adventure. Your other saves are unchanged."}
	return {"id": id, "name": clean, "has_save": false}


static func rename_slot(id: String, title: String) -> Dictionary:
	var data := _slot_record(id)
	if data.is_empty():
		return {"error": "That adventure can’t be renamed."}
	var clean := title.strip_edges()
	var validation := _name_error(clean, id)
	if not validation.is_empty():
		return {"error": validation}
	data.name = clean
	if not _write_json(_slot_path(id), data):
		return {"error": "Couldn’t rename the adventure."}
	return {"id": id, "name": clean, "has_save": data.progress is Dictionary}


## Permanent deletion is only called after explicit UI confirmation. Names
## never become paths, and deleting an active save must not redirect future
## writes to an unrelated adventure (especially Legacy).
static func delete_slot(id: String) -> Dictionary:
	var path: String
	if id == LEGACY_SLOT:
		path = SAVE
	elif _valid_id(id) and not _slot_record(id).is_empty():
		path = _slot_path(id)
	else:
		return {"error": "That adventure could not be found."}
	if not FileAccess.file_exists(path):
		return {"error": "That adventure no longer exists."}
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		return {"error": "Couldn’t delete the adventure. Your other saves are unchanged."}
	if _active_slot == id:
		_active_slot = "" # require a new explicit selection before saving
	return {"id": id}


static func activate_slot(id: String) -> bool:
	if id != LEGACY_SLOT and _slot_record(id).is_empty():
		return false
	_active_slot = id
	return true


static func active_slot() -> String:
	return _active_slot


static func _name_error(clean: String, except_id := "") -> String:
	if clean.is_empty() or clean.length() > MAX_NAME_LENGTH:
		return "Use an adventure name from 1 to %d characters." % MAX_NAME_LENGTH
	for i in clean.length():
		var code := clean.unicode_at(i)
		if code < 32 or (code >= 127 and code <= 159) or code in [0x2028, 0x2029, 0x200e, 0x200f, 0x061c] or (code >= 0x202a and code <= 0x202e) or (code >= 0x2066 and code <= 0x2069):
			return "Use a single line without control characters."
	if clean.nocasecmp_to(LEGACY_NAME) == 0 or clean.nocasecmp_to("Legacy") == 0:
		return "That name is reserved for older saves."
	for slot in list_slots():
		if slot.id != except_id and clean.nocasecmp_to(slot.name) == 0:
			return "An adventure already has that name."
	return ""


static func _valid_id(id: String) -> bool:
	if not id.begins_with("slot_") or id.length() != 21:
		return false
	for i in range(5, id.length()):
		if not "0123456789abcdef".contains(id[i]):
			return false
	return true


static func _slot_path(id: String) -> String:
	return SLOT_DIR.path_join(id + ".json")


static func _slot_record(id: String) -> Dictionary:
	if not _valid_id(id):
		return {}
	var data: Variant = _read_json(_slot_path(id))
	if not data is Dictionary or data.get("schema") != SLOT_SCHEMA or not data.get("name") is String or not data.has("progress"):
		return {}
	if data.progress != null and not data.progress is Dictionary:
		return {}
	return data


static func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(file.get_as_text()) if file else null


## Finish and close the replacement before renaming it in the same directory.
## If writing or replacing fails, leave the last complete save untouched.
static func _write_json(path: String, content: Dictionary) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(content, "  "))
	file.flush()
	var written := file.get_error() == OK
	file.close()
	var temp_absolute := ProjectSettings.globalize_path(temp)
	if written and DirAccess.rename_absolute(temp_absolute, ProjectSettings.globalize_path(path)) == OK:
		return true
	DirAccess.remove_absolute(temp_absolute)
	return false


static func exists() -> bool:
	if _active_slot == LEGACY_SLOT:
		return FileAccess.file_exists(SAVE)
	return _slot_record(_active_slot).get("progress") is Dictionary


static func save(main, path := "") -> bool:
	# A confirmed deletion of the active slot leaves no implicit destination.
	if path.is_empty() and _active_slot.is_empty():
		return false
	# A guest is viewing someone else's world, never an owner of this save.
	if "guest" in main and main.guest:
		return false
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
		"wallets": g.wallet_save(honey_state[HONEY_PICKUPS.POUCH_CREDIT_BY_SEAT]),
		"doc_installed_tools":g.jui_conversions.installed_tools(),
		"tarot_cards": g.tarot_save(),
		"cosmetic_wardrobe":g.wardrobe.to_save(),
		"tarot_progression": g.tarot_progression.save_state(),
		"snow_encounters": g.snow_encounters.save_state(),
		"rare_gold": g.rare_gold.save_state(),
		"opening_chapter": g.opening_chapter.save_state(),
		"mansion_entry":g.mansion_entry.save_state(),
		"gold_cooldowns": gold_cooldowns,
		"weather": main.weather.kind if main.weather else "snow",
		"honey_left": honey_state[HONEY_PICKUPS.LEGACY_KEY],
		"finite_pot_receipts":g.finite_pot_receipts_to_save(),
		"checkpoint_bear":main.story.checkpoint_bear.save_state() if main.get("story") else {},
		HONEY_PICKUPS.KEY: honey_state[HONEY_PICKUPS.KEY],
		"checkpoint": [g.checkpoint.x, g.checkpoint.y, g.checkpoint.z],
		"seat_checkpoints": g.secondary_checkpoints_to_save(),
		"quest_compass_inventory": main.quest_compass.to_save() if main.get("quest_compass") else {},
		"story_map_scraps": main.story.save_map() if main.get("story") else 0,
		"bear_ending_completed": main.story.beaten if main.get("story") else false,
		"narrated": main.narrator.to_save() if main.get("narrator") else [],
		"explored_places": main.exploration_map.to_save() if main.get("exploration_map") else [],
		"rocco_bell_quest": main.quests.rocco_job.to_save() if main.quests and main.quests.rocco_job else 0,
		"rocco_bell_carrier": main.quests.rocco_job.carrier_seat if main.quests and main.quests.rocco_job else 1,
		"rocco_bell_delivered": main.quests.rocco_job.cache_delivered if main.quests and main.quests.rocco_job else false,
		"side_jobs": main.quests.to_save() if main.quests else {},
		"shop_stock": main.folk.shop_stock_to_save() if main.get("folk") else {},
		"ice_smashed": main.level.ice == null or not is_instance_valid(main.level.ice) or main.level.ice.get("broken") == true,
	}
	if not path.is_empty():
		return _write_json(path, data) # Explicit paths preserve the original save format.
	if _active_slot == LEGACY_SLOT:
		return _write_json(SAVE, data)
	var record := _slot_record(_active_slot)
	if record.is_empty():
		return false # A missing/corrupted active slot must not overwrite Legacy.
	record.progress = data
	return _write_json(_slot_path(_active_slot), record)


## The root counters below are directly consumed by integer constructors.
## JSON syntax alone does not establish valid progress: reject a malformed
## counter before changing map, quest, collectible or wallet state.
## Absent fields remain compatible with older saves.
static func _valid_integer_fields(data: Dictionary, keys: Array) -> bool:
	for key in keys:
		if not data.has(key):
			continue
		var value: Variant = data[key]
		if not (value is int or value is float):
			return false
		var number := float(value)
		if not is_finite(number) or number != floor(number) or absf(number) > 9007199254740991.0:
			return false
	return true


static func _valid_root_counters(data: Dictionary) -> bool:
	return _valid_integer_fields(data, ["gold", "honey", "story_map_scraps", "rocco_bell_quest"])


## QuestCompass restores its legacy credit mask and shared stock using direct
## integer conversions. A bad nested value otherwise interrupts its restore
## after clearing paid inventory while the outer load reports success.
static func _valid_compass_counters(data: Dictionary) -> bool:
	var inventory = data.get("quest_compass_inventory")
	if not inventory is Dictionary or not (inventory.has("stock") or inventory.has("stocks")):
		return true
	var fields := ["credited"]
	if not (inventory.has("stocks") and inventory.get("stocks") is Dictionary):
		fields.append("stock")
	return _valid_integer_fields(inventory, fields)


## Put a saved adventure back into a freshly built level. Returns true if there was one.
static func load_into(main, path := "") -> bool:
	var data: Variant
	if not path.is_empty():
		data = _read_json(path)
	elif _active_slot == LEGACY_SLOT:
		data = _read_json(SAVE)
	else:
		data = _slot_record(_active_slot).get("progress")
	if not data is Dictionary or not _valid_root_counters(data) or not _valid_compass_counters(data):
		return false
	var g = main.get_node("/root/Game")
	var golden = main.level.get_node_or_null("GoldenHoneyRoute")
	var slug_state = data.get("ring_island",{})
	if golden:
		golden.cavern.keeper.restore(slug_state if slug_state is Dictionary else {})
	if main.get("narrator"):
		main.narrator.restore(data.get("narrated", []))
	if main.get("exploration_map"):
		main.exploration_map.restore(data.get("explored_places"))
	if main.get("story"):
		main.story.restore_map(int(data.get("story_map_scraps",0)))
		var ending = data.get("bear_ending_completed", false)
		main.story.restore_bear_ending(ending is bool and ending)
		main.story.checkpoint_bear.restore(data.get("checkpoint_bear",{}))
	if main.get("quest_compass"):
		main.quest_compass.restore(data.get("quest_compass_inventory"), main.story.save_map() if main.get("story") else 0)
	if main.quests:
		main.quests.restore(data.get("side_jobs",{}))
		if main.quests.rocco_job:
			main.quests.rocco_job.restore(int(data.get("rocco_bell_quest",0)),data.get("rocco_bell_carrier",1),data.get("rocco_bell_delivered",false))
	if main.get("folk"):
		main.folk.restore_shop_stock(data.get("shop_stock",{}))
	g.restore_finite_pot_receipts(data.get("finite_pot_receipts",[]))
	HONEY_PICKUPS.restore(main,data)
	g.restore_wallets(data.get("wallets"),int(data.get("gold",0)),int(data.get("honey",0)))
	g.jui_conversions.restore_installed(data.get("doc_installed_tools"))
	g.restore_tarot(data.get("tarot_cards"))
	g.wardrobe.restore(data.get("cosmetic_wardrobe"))
	g.tarot_progression.restore(data.get("tarot_progression"),g)
	g.snow_encounters.restore(data.get("snow_encounters"))
	g.rare_gold.restore(data.get("rare_gold"))
	g.opening_chapter.restore(data.get("opening_chapter"))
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
	# Old saves may already own an inside kettle or the Mansion Tarot.
	# Do not shut physical gates behind an established campaign resident.
	var inside:=false
	for slot in range(1,6):
		if preload("res://scripts/story/mansion_entry_state.gd").inside_checkpoint(g.checkpoint_for(slot)):inside=true
		if not data.has("mansion_entry") and (1 in g.tarot_for(slot) or 2 in g.tarot_for(slot)):inside=true
	g.mansion_entry.restore(data.get("mansion_entry"),inside)
	var entry=main.level.get_node_or_null("ScaryMansion/MansionEntry")
	if is_instance_valid(entry):entry.sync_saved_state()
	if data.get("ice_smashed", false) and main.level.ice and is_instance_valid(main.level.ice):
		main.level.ice.smash(true)
	return true


## Reset only the current adventure. A named slot keeps its label.
static func wipe() -> bool:
	if _active_slot == LEGACY_SLOT:
		return not FileAccess.file_exists(SAVE) or DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE)) == OK
	var record := _slot_record(_active_slot)
	if record.is_empty():
		return false
	record.progress = null
	return _write_json(_slot_path(_active_slot), record)


# ------------------------------------------------------------------ settings

static func get_setting(key: String):
	if settings.is_empty():
		load_settings()
	return settings.get(key, DEFAULTS.get(key))


# Only opt-in staged title uses this boundary. Persist user choices while
# detached construction owns shared texture/refraction material registries.
static var _world_graphics_deferred := false
static var _deferred_detail_dirty := false
static var _deferred_refraction_dirty := false

static func defer_world_graphics(deferred: bool) -> void:
	if _world_graphics_deferred == deferred: return
	_world_graphics_deferred = deferred
	if not deferred:
		if _deferred_detail_dirty:
			GameGraphics.apply_texture_detail(get_setting("texture_detail"))
		if _deferred_refraction_dirty:
			preload("res://scripts/surface_optics.gd").apply(int(get_setting("fluid_refraction")) == 1)
		_deferred_detail_dirty = false
		_deferred_refraction_dirty = false


static func set_setting(key: String, value) -> void:
	if settings.is_empty():
		load_settings()
	if key in GameGraphics.OPTIONS:
		settings[key] = GameGraphics.clean_value(key, value)
		if key == "output_resolution":
			GameGraphics.apply_output_resolution(settings[key])
		elif key == "texture_detail":
			if _world_graphics_deferred: _deferred_detail_dirty = true
			else: GameGraphics.apply_texture_detail(settings[key])
		elif key == "fluid_refraction":
			if _world_graphics_deferred: _deferred_refraction_dirty = true
			else: preload("res://scripts/surface_optics.gd").apply(int(settings[key]) == 1)
		elif key in ["asset_physics", "snow_footprints", "decorative_particle_rest", "opaque_panel_occlusion"]:
			_apply_decorative_graphics()
		elif key in ["frame_limit", "vsync"]:
			GameGraphics.display_settings()
		elif key == "quality_preset":
			GameGraphics.apply_quality_preset(int(settings[key]))
			GameGraphics.apply_current()
		else:
			GameGraphics.apply_current()
	else:
		settings[key] = _clean_local_ai_setting(key,value)
		if key=="child_ai_experimental" and value is bool:settings.child_ai_consent="allowed" if value else "disabled"
		if key not in ["child_voice_conversation", "child_mic_permission_requested", "child_ai_experimental", "child_ai_consent", "child_ai_auto", "child_ai_provider", "child_ai_port", "child_ai_model"]:apply_settings(key == "fullscreen")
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
			settings[k] = GameGraphics.clean_value(k, value) if k in GameGraphics.OPTIONS else _clean_local_ai_setting(k,value)
		# Existing manual provider configuration is an explicit override.
		if not cf.has_section_key("game","child_ai_auto") and str(settings.child_ai_provider)!="":settings.child_ai_auto=false
		if not cf.has_section_key("game","child_ai_consent") and cf.has_section_key("game","child_ai_experimental"):settings.child_ai_consent="allowed" if settings.child_ai_experimental==true else "disabled"


static func _clean_local_ai_setting(key:String,value:Variant)->Variant:
	match key:
		"child_ai_auto":return value if value is bool else false
		"child_ai_consent":return value if value is String and value in ["unset","allowed","disabled"] else "disabled"
		"child_ai_provider":return value if value is String and value in ["","ollama","llama_cpp","foundry_local","lm_studio"] else ""
		"child_ai_port":return int(value) if value is int and (value==0 or (value>=1024 and value<=65535)) else 11434
		"child_ai_model":
			if value is String and (value.is_empty() or preload("res://scripts/story/child_ai_local_models.gd").safe_name(value,true)):return value
			return ""
	return value


static func _apply_decorative_graphics() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	preload("res://scripts/visual/asset_physics.gd").apply(tree, int(get_setting("asset_physics")) == 1)
	preload("res://scripts/visual/snow_footprints.gd").apply(tree, int(get_setting("snow_footprints")) == 1)
	preload("res://scripts/visual/opaque_panel_runtime.gd").apply_settings(tree, int(get_setting("opaque_panel_occlusion")) == 1, int(get_setting("decorative_particle_rest")) == 1)


static func apply_settings(apply_window := true) -> void:
	GameGraphics.apply_spom_quality(int(settings.texture_detail),int(settings.material_quality))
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


