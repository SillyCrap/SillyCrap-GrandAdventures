extends SceneTree
## Isolated real SaveGame disk-read/load boundary, original Game wallet and exploration map.
## Run with fresh XDG_DATA_HOME from a temporary test directory; never a player profile.
class LevelFixture extends Node3D:
	var ice = null
class MainFixture extends Node:
	var level := LevelFixture.new()
	var quests = null
	var weather = null
	var exploration_map
	func _ready() -> void:
		exploration_map = load("res://scripts/exploration_map.gd").new()
		add_child(level)
var passed:=0
var failed:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	passed+=int(ok); failed+=int(not ok)
	print("SAVE PAYLOAD ", "PASS " if ok else "FAIL ",label)
func write(path:String,data:Dictionary)->void:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data));f.close()
func run()->void:
	if not OS.get_user_data_dir().contains("save-payload-qa."):
		printerr("Use isolated profile");quit(2);return
	var saver=load("res://scripts/save_game.gd")
	var m:=MainFixture.new()
	root.add_child(m)
	var g=root.get_node("Game")
	g.reset()
	g.restore_wallets({"1":{"gold":8,"honey":4},"2":{"gold":19,"honey":2}})
	m.exploration_map.restore(["lantern_town"])
	var initial=m.exploration_map.to_save()
	var p:="user://payload-guard.json"
	var bad:={"version":1,"gold":{"bad":2},"honey":1,"explored_places":["jade_mine"]}
	write(p,bad)
	var raw:=FileAccess.get_file_as_bytes(p)
	var loaded:bool=saver.load_into(m,p)
	check(not loaded,"malformed currency rejects load")
	check(m.exploration_map.to_save()==initial,"failed load does not mutate discovered map")
	check(g.gold_for(1)==8 and g.gold_for(2)==19,"failed load preserves both seat wallets")
	check(FileAccess.get_file_as_bytes(p)==raw,"failed load leaves original disk bytes untouched")
	# Reject the same corruption through the real named-slot path, not just
	# explicit developer paths; the valid envelope must never be rewritten.
	var slot:Dictionary=saver.create_slot("Guarded Trail")
	check(slot.has("id") and saver.activate_slot(slot.id),"actual named slot selected")
	var named:String=saver.SLOT_DIR.path_join(slot.id+".json")
	write(named,{"schema":1,"name":slot.name,"progress":bad})
	var named_before:=FileAccess.get_file_as_bytes(named)
	check(not saver.load_into(m),"malformed named progress rejected")
	check(m.exploration_map.to_save()==initial and g.gold_for(2)==19,"named refusal preserves in-memory progress")
	check(FileAccess.get_file_as_bytes(named)==named_before,"named refusal preserves original disk bytes")
	# Old versions do not need the new fields. Validate all four direct root
	# conversions, using actual disk JSON to exercise numbers and types.
	for field in ["gold","honey","story_map_scraps","rocco_bell_quest"]:
		for invalid in [[],{},"5",true,.5,1e20]:
			var record:Dictionary={"version":1,"gold":3,"honey":2,"explored_places":["jade_mine"]}
			record[field]=invalid
			write(p,record)
			check(not saver.load_into(m) and m.exploration_map.to_save()==initial and g.gold_for(2)==19,
				"reject invalid "+field+" type/value "+str(invalid))
	check(saver.activate_slot(saver.LEGACY_SLOT),"legacy selected independently")
	write(saver.SAVE,bad)
	var legacy_before:=FileAccess.get_file_as_bytes(saver.SAVE)
	check(not saver.load_into(m) and m.exploration_map.to_save()==initial,"malformed legacy save refuses before map mutation")
	check(FileAccess.get_file_as_bytes(saver.SAVE)==legacy_before,"legacy refusal preserves disk bytes")
	var good:Dictionary={"version":1,"gold":5,"honey":3,"explored_places":["jade_mine"]}
	write(saver.SAVE,good)
	check(saver.load_into(m),"valid minimal legacy payload restores via actual loader")
	check(g.gold_for(1)==5 and g.honey_for(1)==3 and g.gold_for(2)==0,"legacy wallet migrates to primary seat")
	check(m.exploration_map.to_save().has("jade_mine"),"valid payload restores map")
	# Actual SaveGame writer still emits compatible data and preserves seats.
	var safe_slot:Dictionary=saver.create_slot("Safe Trail")
	check(safe_slot.has("id") and saver.activate_slot(safe_slot.id),"separate fresh named slot selected")
	g.restore_wallets({"1":{"gold":7,"honey":4},"2":{"gold":22,"honey":17}})
	check(saver.save(m),"actual named-slot writer accepts valid current state")
	g.reset()
	check(saver.load_into(m) and g.gold_for(1)==7 and g.gold_for(2)==22 and g.honey_for(2)==17,
		"named slot current writer roundtrip retains separate wallets")
	check(m.exploration_map.to_save().has("jade_mine"),"named roundtrip retains discovered map")
	check(FileAccess.get_file_as_bytes(named)==named_before,"saving another adventure never rewrites unreadable named save")
	m.queue_free()
	await process_frame
	print("SAVE PAYLOAD QA ",passed,"/",passed+failed)
	quit(int(failed>0))
