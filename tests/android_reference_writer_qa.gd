extends "res://tests/combined_authoring_cache_full_qa.gd"
## Actual Linux source-only Android-like lite/plain reference; never an
## Android-native report. Separate isolated save/author scope is mandatory.
func _run():
 var fine=load("res://scripts/visual/how_fine.gd")
 if OS.get_name()!="Linux" or not fine.lite or OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 var save=load("res://scripts/save_game.gd")
 save.load_settings();save.set_setting("material_quality",1)
 load("res://scripts/game_graphics.gd").material_settings(1)
 print("ANDROID REFERENCE native Linux only lite=",fine.lite," plain=",fine.plain_materials()," handheld=",fine.handheld)
 await super._run()
