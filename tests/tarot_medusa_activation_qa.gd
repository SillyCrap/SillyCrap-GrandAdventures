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
	check(activation.pending_card(main,med,p1)==1 and activation.pending_card(main,med,p2)==1,"Both actual local owners eligible at canonical Medusa")
	var compass=load("res://scripts/quest_compass.gd").new().setup(main);compass.process_mode=Node.PROCESS_MODE_DISABLED;main.add_child(compass)
	compass.credit_story(0,p1);compass.credit_story(1,p2)
	check(compass.can_track(1,"tarot_medusa") and compass.can_track(2,"tarot_medusa"),"Only actual owned found cards have a physical Medusa objective")
	check(compass.select_quest(1,"tarot_medusa") and compass.selected_quest(1)=="tarot_medusa" and compass.available_fragments(1)==0 and compass.available_fragments(2)==1,"Actual physical guide consumes exactly one fragment from the selected seat")
	check(compass.target_position(1,"tarot_medusa")==med.global_position and compass._markers[1].visible,"Actual guide aims at true Medusa, not a placeholder location")
	med._medusa()
	check(game.tarot_progression.state(1).phase=="found" and game.tarot_progression.state(2).phase=="found","Proximity alone never activates")
	p1.last_interact_t=9.
	check(activation.consume_interact(main,med,p1)==0,"Stale interact ignored")
	p1.last_interact_t=10.1
	check(activation.consume_interact(main,med,p1)==0,"Future interact rejected")
	p1.last_interact_t=10.
	p1.menu_input_blocked=true
	check(activation.consume_interact(main,med,p1)==0,"Paused player cannot activate")
	p1.menu_input_blocked=false;p1.set_meta("dev_encounter_practice",true)
	check(activation.consume_interact(main,med,p1)==0,"Practice visit cannot progress normal Tarot")
	p1.remove_meta("dev_encounter_practice")
	main.in_cutscene=true
	check(activation.consume_interact(main,med,p1)==0,"Cutscene blocks unrelated interaction")
	main.in_cutscene=false;main.guest=true
	check(activation.consume_interact(main,med,p1)==0,"Guest cannot activate")
	main.guest=false;main.players[0].remote=true
	check(activation.consume_interact(main,med,p1)==0,"Remote seat cannot activate")
	main.players[0].remote=false
	var at:=p1.global_position;p1.global_position+=Vector3(0,0,10)
	check(activation.consume_interact(main,med,p1)==0,"Far away cannot activate")
	p1.global_position=at
	med.home+=Vector3(0,0,10)
	check(activation.consume_interact(main,med,p1)==0,"Wrong Medusa location rejected")
	med.home=hollow.home
	med._medusa() # Actual Npc dispatch; P2 is closer, P1's own interact still works.
	check(game.tarot_progression.state(1).phase=="activated" and game.tarot_progression.state(2).phase=="found","Actual Medusa dispatch activates only pressing seat")
	check(main.notices==[[1,"Tarot #1 activated"]] and game.gold_for(1)==8 and game.gold_for(2)==7,"Seat-specific notice; no gold/weather charged")
	check(game.tarot_save()=={"1":[1],"2":[1],"3":[],"4":[],"5":[]} or (game.tarot_for(1)==[1] and game.tarot_for(2)==[1]),"No next card was granted")
	check(game.tarot_progression.active_encounter_card(1)==0 and game.tarot_progression.required_pot_entitlements(1).is_empty(),"Activation alone is not a fight or reward")
	compass._update(1,0.)
	check(compass.saved_quest(1)=="" and not compass._markers.has(1) and not compass.can_track(1,"tarot_medusa") and compass.can_track(2,"tarot_medusa"),"Paid physical objective ends only for activated seat; other owner retains quest")

	p2.global_position=med.global_position+Vector3(0,0,12)
	med._medusa()
	check(game.gold_for(1)==8,"Same press cannot also purchase weather on following tick")
	p2.global_position=med.global_position+Vector3(0,0,1.3);p2.last_interact_t=10.
	med._medusa()
	check(game.tarot_progression.state(2).phase=="activated" and game.gold_for(2)==7,"Second seat can activate independently")
	var state=game.tarot_progression.save_state()
	game.tarot_progression.restore(state,game)
	check(game.tarot_progression.state(1).phase=="activated" and game.tarot_progression.state(2).phase=="activated","Activation survives actual chain persistence")
	var journal=load("res://scripts/pause_adventure.gd")
	check(journal.tarot_snapshot(1).status=="Activated" and journal.tarot_snapshot(1).detail.contains("not connected"),"Journal reports actual activation but not invented portal")
	main.queue_free();await process_frame
	print("MEDUSA ACTIVATION %d passed / %d failed"%[passed,failed]);quit(1 if failed else 0)
