extends SceneTree
## Source-wiring smoke: exact shipped Main script, not assembled world.
## Run from real repository root or copy exact candidate Main to
## res://qa_main_source.gd.txt in focused story fixture.
var ok:=0
var bad:=0
func check(value:bool,msg:String):
	if value:ok+=1
	else:bad+=1;push_error(msg)
func _initialize():run.call_deferred()
func run():
	var path:="res://scripts/main.gd"
	if FileAccess.file_exists("res://qa_main_source.gd.txt"):path="res://qa_main_source.gd.txt"
	var source:=FileAccess.get_file_as_string(path)
	var ready_start:=source.find("exploration_map.register_landmarks(level)")
	var daughter:=source.find('load("res://scripts/narrator_daughter.gd").install(self)',ready_start)
	var normal:=source.find('preload("res://scripts/snow_enemy_encounters.gd").new().setup(self)',ready_start)
	var opening:=source.find('preload("res://scripts/opening_story_ambush.gd").new().configure(self)',ready_start)
	var cast:=source.find('load("res://scripts/opening_story_cast.gd").install(self)',ready_start)
	var director:=source.find('preload("res://scripts/story/opening_cinematics.gd").new().setup(self, Game)',ready_start)
	check(ready_start>=0 and normal>ready_start and daughter>ready_start,"normal encounter and daughter after actual world/atlas setup")
	check(opening>normal and cast>daughter and director>cast and director>opening,"dedicated producer and canonical cast before cinematic director")
	check(source.count("opening_story_ambush.gd")==1 and source.count("opening_story_cast.gd")==1 and source.count("opening_cinematics.gd")==1 and source.count("narrator_daughter.gd")==1,"one install per persistent component")
	var finish:=source.find("func _finish_title_adventure(request: Dictionary)")
	var finish_end:=source.find("\nfunc ",finish+1)
	var title:=source.substr(finish,finish_end-finish) if finish>=0 and finish_end>finish else ""
	var load_:=title.find("SaveGame.load_into(self)")
	var resolved:=title.find("_title_save_resolved = true")
	var sync:=title.find("await get_tree().physics_frame")
	var prepare:=title.find('preload("res://scripts/opening_story_start.gd").prepare(self,fresh)')
	var start:=title.find("start(0,int(devices[0]),devices)")
	var save:=title.find("if fresh and not SaveGame.save(self)")
	check(load_>=0 and resolved>load_ and sync>resolved and prepare>sync and start>prepare and save>start,"selected save then actual physics sync; readiness before play cameras and first save")
	check(source.count("opening_story_start.gd")==1 and title.count("opening_story_start.gd")==1,"only explicit selected title path can enroll story")
	check(title.contains('if state != State.TITLE:') and title.contains('var fresh := bool(request.get("fresh",false))'),"title state and explicit fresh selection remain authoritative")
	check(title.contains('if not fresh and not loaded:') and title.contains('The save was not changed.'),"existing failed save handling intact")
	check(title.contains('if hosting:') and title.contains('get_tree().multiplayer_poll = previous_poll'),"existing host lifecycle intact")
	check(title.contains('preload("res://scripts/world/stump_morning.gd").wake(self)') and title.contains("exploration_map.from_home()"),"existing actual opening home waking and chart unchanged")
	print("OPENING_MAIN_WIRING QA ",ok," PASS / ",bad," FAIL (source ordering, not assembled world)")
	quit(0 if bad==0 else 1)
