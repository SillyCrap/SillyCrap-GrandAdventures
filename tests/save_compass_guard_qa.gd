extends SceneTree
## Real SaveGame disk admission and real QuestCompass; isolated profile only.
class LevelFixture extends Node3D:
	var ice = null
class MainFixture extends Node:
	var level := LevelFixture.new()
	var quests = null
	var weather = null
	var exploration_map
	var quest_compass
	func _ready():
		exploration_map = load("res://scripts/exploration_map.gd").new()
		quest_compass = load("res://scripts/quest_compass.gd").new()
		add_child(level)
		add_child(quest_compass)
		quest_compass.set_process(false)
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	passed+=int(ok);failed+=int(not ok)
	print("COMPASS SAVE ", "PASS " if ok else "FAIL ",label)
func write(path:String,data:Dictionary):
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data));f.close()
func run():
	if not OS.get_user_data_dir().contains("save-compass-qa."):
		quit(2);return
	var saver=load("res://scripts/save_game.gd")
	var m:=MainFixture.new()
	root.add_child(m)
	var g=root.get_node("Game")
	var c=m.quest_compass
	var path:="user://compass.json"
	g.reset()
	g.restore_wallets({"1":{"gold":8},"2":{"gold":19}})
	m.exploration_map.restore(["lantern_town"])
	c.restore({"stocks":{"1":2,"2":4},"purchased":{"1":3,"2":5},"credited":0,"purchase_only":true},0)
	var old_map=m.exploration_map.to_save()
	for field in ["credited","stock"]:
		for bad in [{},[],"3",true,.5,1e20]:
			var inv={"stock":1,"credited":3}
			inv[field]=bad
			write(path,{"version":1,"gold":1,"explored_places":["jade_mine"],"quest_compass_inventory":inv})
			var raw:=FileAccess.get_file_as_bytes(path)
			var loaded:bool=saver.load_into(m,path)
			check(not loaded and c.available_fragments(1)==2 and c.available_fragments(2)==4 and g.gold_for(2)==19 and m.exploration_map.to_save()==old_map and FileAccess.get_file_as_bytes(path)==raw,"refuse malformed "+field+" "+str(bad)+" before mutation")
			# Independent scenarios, including if baseline failed.
			g.restore_wallets({"1":{"gold":8},"2":{"gold":19}})
			m.exploration_map.restore(["lantern_town"])
			c.restore({"stocks":{"1":2,"2":4},"purchased":{"1":3,"2":5},"credited":0,"purchase_only":true},0)
	write(path,{"version":1,"gold":3,"quest_compass_inventory":{"stock":2,"credited":3}})
	check(saver.load_into(m,path) and c.available_fragments(1)==2 and c.available_fragments(2)==0,"legacy paid inventory remains primary-seat only")
	write(path,{"version":1,"gold":3,"quest_compass_inventory":{"stocks":{"1":1,"2":4},"purchased":{"1":2,"2":5},"credited":0,"purchase_only":true}})
	check(saver.load_into(m,path) and c.available_fragments(1)==1 and c.available_fragments(2)==4,"valid independent paid stock restores")
	write(path,{"version":1,"gold":3})
	check(saver.load_into(m,path) and c.available_fragments(1)==0 and c.available_fragments(2)==0,"missing compass inventory backward compatible")
	m.queue_free()
	await process_frame
	print("COMPASS SAVE QA ",passed,"/",passed+failed)
	quit(int(failed>0))
