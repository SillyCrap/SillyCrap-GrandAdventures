extends SceneTree
## Scoped native real Npc + Pet + Game and the exact MedusaHollow class, with
## an isolated level/seat wrapper. No complete mountain or portal certification.
class TestSeat extends RefCounted:
	var slot: int
	var pet: Node3D
	var remote:=false
	var leaving:=false
class TestLevel extends Node3D:
	var hollow: Node3D
class TestFolk extends Node:
	var main
	var by_name := {}
	func pets()->Array:return main.players.map(func(p):return p.pet)
class TestMain extends Node3D:
	var level: TestLevel
	var folk: TestFolk
	var net
	var weather
	var story: Node
	var guest:=false
	var in_cutscene:=false
	var players:Array=[]
	var notices:Array=[]
	func is_playing()->bool:return true
	func player(slot:int):
		for p in players:
			if p.slot==slot:return p
		return null
	func menu_for(_slot:int):return null
	func _show_local_notice(pl,message:String):notices.append([pl.slot,message])
var passed:=0
var failed:=0
func check(ok:bool,what:String):
	if ok:passed+=1;print("PASS ",what)
	else:failed+=1;push_error("FAIL "+what)
func _initialize():run.call_deferred()
func pet(main:Node3D,slot:int,at:Vector3) -> Node3D:
	var p=load("res://scripts/pet.gd").new();p.setup("stiffles" if slot==1 else "larry","p%d_"%slot);p.process_mode=Node.PROCESS_MODE_DISABLED
	main.add_child(p);p.global_position=at
	var seat=TestSeat.new();seat.slot=slot;seat.pet=p;main.players.append(seat)
	return p
func run():
	var main=TestMain.new();main.name="Main";root.add_child(main)
	var game=root.get_node("Game")
	main.story=load("res://scripts/story.gd").new();main.story.process_mode=Node.PROCESS_MODE_DISABLED;main.add_child(main.story)
	main.level=TestLevel.new();main.add_child(main.level)
	var hs=load("res://scripts/medusa_hollow.gd");var hollow=hs.new();hollow.name="MedusaHollow";hollow.home=hs.CENTER+Vector3(.8,.3,-.6);main.level.add_child(hollow);main.level.hollow=hollow
	main.folk=TestFolk.new();main.folk.main=main;main.add_child(main.folk)
	var def:Dictionary
	for row in load("res://scripts/folk.gd").CAST:
		if row.name=="Medusa":def=row.duplicate();break
	def.at=hollow.home
	var med=load("res://scripts/npc.gd").new().setup(def,main.folk);med.process_mode=Node.PROCESS_MODE_DISABLED;main.folk.add_child(med);main.folk.by_name["Medusa"]=med
	var p1:=pet(main,1,med.global_position+Vector3(0,0,1.8))
	var p2:=pet(main,2,med.global_position+Vector3(0,0,1.3))
	var activation=load("res://scripts/tarot_medusa_activation.gd")
	game.add_gold(8,1);game.add_gold(7,2)
	p1.power_t=10.;p2.power_t=10.
	check(game.tarot_progression.find_first(1,"rider_waite",game) and game.tarot_progression.find_first(2,"rider_waite",game),"Both independent seats own actual #1 from mansion")
	check(activation.pending_card(main,med,p1)==0 and activation.pending_card(main,med,p2)==0,"First card no longer activates at Medusa")
	for slot in [1,2]:
		var chain=game.tarot_progression
		check(chain.activate(slot,1,"rider_waite",game) and chain.start_encounter(slot,1,"rider_waite",game) and chain.encounter_defeated(slot,1) and chain.seal(slot,1,game),"Test fixture establishes sealed first encounter for seat %d"%slot)
	check(activation.pending_card(main,med,p1)==2 and activation.pending_card(main,med,p2)==2,"Real Medusa recognizes second card handoff")
	var compass=load("res://scripts/quest_compass.gd").new().setup(main);compass.process_mode=Node.PROCESS_MODE_DISABLED;main.add_child(compass)
	compass.credit_purchase(1);compass.credit_purchase(2)      # (maps are only ever bought, since Dec 27)
	check(compass.can_track(1,"tarot_medusa") and compass.can_track(2,"tarot_medusa"),"Medusa remains physical next objective")
	check(compass.select_quest(1,"tarot_medusa") and compass.available_fragments(1)==0 and compass.available_fragments(2)==1,"Guide spends selected seat fragment only")
	check(compass.target_position(1,"tarot_medusa")==med.global_position,"Physical guide aims at canonical Medusa")
	p1.last_interact_t=10.;p2.last_interact_t=10.
	med._medusa()
	check(game.tarot_progression.state(1).phase=="found" and game.tarot_progression.state(2).phase=="found","Second-card activation held pending playtest")
	check(game.gold_for(1)==8 and game.gold_for(2)==7,"Next-card interaction never charges weather")
	check(game.tarot_for(1)==[1,2] and game.tarot_for(2)==[1,2],"Exactly earned cards retained")
	check(game.tarot_progression.active_encounter_card(1)==0 and game.tarot_progression.active_encounter_card(2)==0,"No new boss activated")
	var journal=load("res://scripts/pause_adventure.gd")
	check(journal.tarot_snapshot(1).status=="Visit Medusa" and journal.tarot_snapshot(1).detail.contains("not open yet"),"Journal accurately holds next summoning")
	main.queue_free();await process_frame
	print("MEDUSA HANDOFF %d passed / %d failed"%[passed,failed]);quit(1 if failed else 0)
