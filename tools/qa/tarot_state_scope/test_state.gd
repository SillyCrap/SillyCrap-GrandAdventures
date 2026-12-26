extends SceneTree

const DEV := preload("res://scripts/dev_cheats.gd")
const SAVE_GAME := preload("res://scripts/save_game.gd")
const DECK := preload("res://assets/ui/tarot/deck.gd")
class Seat extends RefCounted:
	var slot: int
	var remote := false
	var leaving := false
	func _init(slot_: int) -> void: slot = slot_
class LevelMock extends Node:
	var ice
class MainMock extends Node:
	var guest := false
	var net: NetCoop
	var players: Array
	var level := LevelMock.new()
	var quests
	var weather
	var quest_compass
	var story
	var narrator
	var exploration_map
	func _ready() -> void: add_child(level)
	func player(slot: int):
		for seat in players:
			if seat.slot == slot: return seat
		return null

var total := 0
var failed := 0
func _initialize() -> void: call_deferred("_run")
func check(value: bool,label: String) -> void:
	total+=1
	if not value:
		failed+=1
		push_error("FAIL: "+label)

func _run() -> void:
	var game = root.get_node("Game")
	game.reset()
	for slot in range(1,6):
		check(game.tarot_for(slot).is_empty(),"new slot is empty")
		check(game.award_tarot(slot,slot),"award own ID")
	check(not game.award_tarot(1,1),"duplicate rejected")
	check(not game.award_tarot(1,16),"missing card 16 rejected")
	check(not game.award_tarot(1,25),"outside rejected")
	check(not game.award_tarot(0,1) and not game.award_tarot(6,1),"invalid seats rejected")
	for slot in range(1,6):
		check(game.tarot_for(slot)==[slot],"seat wallet independent")
	var copy: Array = game.tarot_for(1)
	copy.append(24)
	check(game.tarot_for(1)==[1],"read cannot mutate state")
	check(game.award_tarot(1,-1),"negative authentic ID")
	check(game.tarot_for(1)==[-1,1],"stable sorted")
	var owner := MainMock.new()
	root.add_child(owner)
	owner.players = [Seat.new(1),Seat.new(2)]
	check(not DEV.available(owner,1),"default cheat disabled")
	check(not DEV.tarot_preview(owner,1),"default preview disabled")
	check(not DEV.opt_in(owner,2),"second seat cannot opt in")
	check(DEV.opt_in(owner,1),"primary can opt in")
	var before: Dictionary = game.tarot_save()
	check(DEV.run_code(owner,2," tarotall ").begins_with("Tarot preview on"),"code normalization and toggle")
	check(DEV.tarot_preview(owner,2) and not DEV.tarot_preview(owner,1),"private seat preview")
	check(game.tarot_save()==before,"developer preview gives no cards")
	owner.net = NetCoop.new()
	owner.net.mode = NetCoop.Mode.HOST
	check(not DEV.tarot_preview(owner,2),"network session disables cheats")
	check(DEV.run_code(owner,2,"TAROTALL").begins_with("Developer codes require"),"network code denied")
	owner.net.mode=NetCoop.Mode.OFF
	owner.players[1].remote=true
	check(not DEV.tarot_preview(owner,2),"remote seat denied")
	owner.players[1].remote=false
	owner.players[1].leaving=true
	check(not DEV.tarot_preview(owner,2),"leaving seat denied")
	owner.players[1].leaving=false
	owner.guest=true
	check(not DEV.tarot_preview(owner,2),"guest denied")
	owner.guest=false
	var old_seat = owner.players[1]
	owner.players[1]=Seat.new(2)
	check(not DEV.tarot_preview(owner,2),"reused seat doesn't inherit")
	DEV.run_code(owner,2,"TAROTALL")
	check(DEV.tarot_preview(owner,2),"new seat may explicitly enable")
	DEV.run_code(owner,2,"TAROTALL")
	check(not DEV.tarot_preview(owner,2),"toggle off")
	DEV.run_code(owner,1,"TAROTALL")
	check(DEV.tarot_preview(owner,1),"P1 preview")
	check(SAVE_GAME.save(owner,"user://tarot-qa.json"),"native SaveGame save")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://tarot-qa.json"))
	check(saved.has("tarot_cards") and not saved.has("tarot_preview_seats"),"ownership only persisted")
	game.reset()
	check(game.tarot_for(1).is_empty() and game.tarot_for(5).is_empty(),"reset clears all")
	check(SAVE_GAME.load_into(owner,"user://tarot-qa.json"),"native SaveGame load")
	check(game.tarot_save()==before,"all five restored, negative retained")
	game.restore_tarot({"1":[16,-1,-1,1.5,24.0,"2",null,9999],"2":"garbage","5":[4],"6":[2]})
	check(game.tarot_for(1)==[-1,24] and game.tarot_for(2).is_empty() and game.tarot_for(5)==[4],"malformed and duplicates rejected")
	game.restore_tarot(null)
	check(game.tarot_for(1).is_empty() and game.tarot_for(5).is_empty(),"legacy restore clears")
	# The authentic Game/SaveGame entrypoint: card ownership, progression and
	# reward entitlement coexist with legacy wallet data and cheat isolation.
	game.reset()
	var chain = game.tarot_progression
	check(not chain.find_first(1,"wrong",game),"wrong initial source")
	check(chain.find_first(1,chain.FIRST_SOURCE,game),"mansion find -> inventory")
	check(chain.find_first(2,chain.FIRST_SOURCE,game),"second seat first found")
	check(not chain.start_encounter(1,1,chain.FIRST_ENTRANCE,game),"inactive key")
	check(chain.activate(1,1,chain.FIRST_SOURCE,game),"mansion activates first card")
	check(not chain.start_encounter(1,1,"wrong",game),"wrong entrance")
	check(chain.start_encounter(1,1,chain.FIRST_ENTRANCE,game),"start designated entrance")
	check(not chain.seal(1,1,game),"no seal before combat defeat")
	check(chain.encounter_defeated(1,1),"mark authoritative victory")
	check(SAVE_GAME.save(owner,"user://tarot-chain-qa.json"),"native save while defeated")
	game.reset()
	check(SAVE_GAME.load_into(owner,"user://tarot-chain-qa.json"),"native restore")
	check(not chain.seal(1,1,game),"defeat never persists as free reward")
	check(chain.start_encounter(1,1,chain.FIRST_ENTRANCE,game),"retry after load")
	check(chain.encounter_defeated(1,1),"retry victory")
	check(chain.seal(1,1,game),"seal and next key")
	check(game.tarot_for(1)==[1,2] and game.tarot_for(2)==[1],"actual inventory isolation")
	check(chain.required_pot_entitlements(1)==[1] and chain.required_pot_entitlements(2).is_empty(),"one entitlement")
	check(not chain.seal(1,1,game),"double seal blocked")
	check(game.honey==0,"ordinary wallet unmodified")
	check(chain.activate(1,2,chain.ACTIVATION_SOURCE,game),"next key activation")
	check(not chain.start_encounter(1,2,"unknown",game),"no invented #2 entrance")
	check(SAVE_GAME.save(owner,"user://tarot-chain-qa.json"),"save completed")
	game.reset()
	check(SAVE_GAME.load_into(owner,"user://tarot-chain-qa.json"),"load completed")
	check(chain.state(1).get("card")==2 and chain.state(2).get("card")==1,"per-seat progress roundtrip")
	check(chain.required_pot_entitlements(1)==[1],"entitlement roundtrip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tarot-chain-qa.json"))
	owner.net.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tarot-qa.json"))
	print("Tarot ownership, SaveGame, developer policy: %d/%d passed"%[total-failed,total])
	quit(1 if failed else 0)
