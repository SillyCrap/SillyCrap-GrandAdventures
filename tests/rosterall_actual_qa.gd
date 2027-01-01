extends Node
const DEV:=preload("res://scripts/dev_cheats.gd")
const SAVE:="user://rosterall-native-fixture.json"
var game
var checks:=0
var bad:=0
func _ready()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func frames(n:int)->void:
 for i in n:await get_tree().physics_frame
func run()->void:
 Characters.set_slug(false)
 game=load("res://tests/rosterall_actual_fixture_main.gd").new()
 get_tree().root.add_child(game);get_tree().current_scene=game
 await frames(35)
 var p1=game.player(1);var p2=game.player(2)
 var ring_before:Dictionary=game.golden.cavern.keeper.clock.save_state()
 var ordinary_count=Characters.ALL.size()
 check(ordinary_count==Characters.STARTERS.size() and Characters.named("Super Slug").is_empty(),"normal ring-locked campaign roster remains 12")
 check(not game.play_as(p1,"Super Slug"),"actual Main cannot choose unearned Super Slug before opt-in")
 var menu=game.pause
 menu.open(1);menu._show("chars");await get_tree().create_timer(.25,true).timeout
 check(menu.roster_hint.text.begins_with("1/12"),"ordinary real roster UI excludes unearned Super Slug")
 menu._show("extras");menu._dev_settings_button.pressed.emit();await get_tree().create_timer(.65,true).timeout
 menu.dev_enable_button.pressed.emit();await get_tree().create_timer(.65,true).timeout
 menu.pages.dev_cheats.find_child("RosterCode",true,false).pressed.emit()
 var dev=game.get_node(DEV.SESSION_NAME)
 check(dev.force_roster and DEV.roster_entries(game,1).size()==13 and DEV.roster_entries(game,2).size()==13,"real ROSTERALL menu enables 13 authored choices for local seats")
 var authored:Array=Characters.STARTERS.duplicate();authored.append(Characters.SLUG)
 var entries:Array=DEV.roster_entries(game,1)
 var names:Array=entries.map(func(d):return d.name)
 check(names==authored.map(func(d):return d.name) and names.count("Super Slug")==1 and not names.has("Mayor"),"all and only the 13 actually authored playable characters")
 check(entries.all(func(d):return DEV.can_select(game,1,d.name) and DEV.selection_def(game,1,d.name)==d),"every enumerated choice resolves to its exact actual playable definition")
 check(Characters.ALL.size()==ordinary_count and Characters.named("Super Slug").is_empty() and game.golden.cavern.keeper.clock.save_state()==ring_before,"global roster and actual ring clock unchanged by enabling cheat")
 p2.remote=true
 check(DEV.roster_entries(game,2).size()==ordinary_count and not game.play_as(p2,"Super Slug"),"remote seat never receives unearned test body")
 p2.remote=false
 game.net.mode=NetCoop.Mode.HOST
 check(DEV.roster_entries(game,1).size()==ordinary_count and not game.play_as(p1,"Super Slug"),"LAN mode never sees unearned roster override")
 game.net.mode=NetCoop.Mode.OFF
 menu._show("chars");menu._char(entries.size()-1,0)
 check(menu.char_name_label.text=="Super Slug" and not menu.pick_button.disabled and is_instance_valid(menu.roster_preview_slug),"actual character picker shows and enables the authentic Super Slug preview")
 var old:Vector3=p1.pet.global_position;var other:Vector3=p2.pet.global_position
 menu.pick_button.pressed.emit()
 await frames(35)
 check(p1.pet.char_name=="Super Slug" and p1.pet.who=="super_slug" and p1.pet.kit=="slug" and p1.pet.controlled and is_instance_valid(p1.pet.model),"actual Main chooses real procedural playable Super Slug body")
 check(p1.pet.is_on_floor() and p1.pet.global_position.distance_to(old)<.4 and p2.pet.global_position.distance_to(other)<.2,"selected body grounded at original slot and separate seat unchanged")
 if p1.pet.char_name=="Super Slug":
  var y:float=p1.pet.global_position.y
  p1.pet.forced={"jump":true,"hold":true}
  await frames(1);p1.pet.forced={"hold":true}
  await frames(55)
  check(p1.pet.global_position.y>y+2.0 and not p1.pet.is_on_floor(),"actual Super Slug flight input works on test body")
  p1.pet.forced={"move":Vector3.ZERO};await frames(100)
 check(dev.has_test_roster_bodies() and dev.has_visitors() and not SaveGame.save(game,SAVE) and not FileAccess.file_exists(SAVE),"unearned actual test body blocks save without creating save bytes")
 check(not game.net.host() and not game.net.join("localhost") and game.net.mode==NetCoop.Mode.OFF,"actual network host/join paths reject active unearned test body")
 check(DEV.disable_all(game,1).contains("earned character") and dev.force_roster,"cannot disable authority while still using an unearned body")
 menu.open(1);menu._show("chars");menu._char(0,0);menu.pick_button.pressed.emit()
 await frames(35)
 check(p1.pet.char_name=="Stiffles" and p1.pet.is_on_floor() and not dev.has_test_roster_bodies(),"ordinary hero can be selected back and test-body guard clears")
 check(DEV.disable_all(game,1).contains("disabled") and not dev.force_roster and DEV.roster_entries(game,1).size()==ordinary_count,"disable removes test-only catalogue, ordinary unlock still locked")
 check(game.golden.cavern.keeper.clock.save_state()==ring_before and Characters.named("Super Slug").is_empty(),"actual Ring Island clock and global unlock unchanged")
 check(SaveGame.save(game,SAVE),"ordinary save resumes after returning to earned body")
 var data=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
 check(data is Dictionary and data.get("ring_island",{})==ring_before and not data.has("force_roster") and not data.has("dev_cheats_opted_in") and not data.has("Super Slug"),"ordinary saved bytes retain original ring progress without cheat state")
 # Normal earned unlock is still accepted independently from the cheat.
 var advanced:bool=game.golden.cavern.keeper.clock.advance(3603.4,1)
 if advanced:Characters.set_slug(true)
 check(advanced and DEV.roster_entries(game,1).size()==13 and not Characters.named("Super Slug").is_empty() and DEV.can_select(game,1,"Super Slug"),"genuine original clock completion still earns normal Super Slug without cheat")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
 Characters.set_slug(false)
 print("ROSTERALL ACTUAL QA ",checks-bad,"/",checks)
 get_tree().quit(int(bad>0))
