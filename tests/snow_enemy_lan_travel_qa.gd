extends SceneTree
const EAST="snow_east_approach"
class Map:
	extends Node
	func snow_travel_town(at:Vector3,_origin:="",margin:=0.)->String:
		if absf(at.x)<2.+margin:return "A"
		if absf(at.x-24.)<2.+margin:return "B"
		if absf(at.x-48.)<2.+margin:return "C"
		return ""
class Net:
	extends Node
	var mode:=1
	var admitted:=true
	func snow_remote_ready(slot:int)->bool:return slot==2 and admitted
class FakeNet:
	extends Node
	var mode:=1
class Seat:
	var slot:=2
	var pet
	var remote:=true
	var leaving:=false
class TravelPet:
	extends CharacterBody3D
	signal respawned()
	var controlled:=true
	var puppet:=false
	var prefix:="p2_"
	func can_return_to_checkpoint():return not puppet
class Board:
	extends Node3D
	var guest:=false
	var exploration_map:=Map.new()
	var players:Array=[]
	var net
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func is_playing():return true
var checks:=0
var failed:=0
var board
var ledger
var pet
var game
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:failed+=1;push_error("FAIL "+what)
	else:print("PASS "+what)
func step(at:float):
	pet.global_position=Vector3(at,.025,0.)
	pet.velocity=Vector3.DOWN*4.
	pet.move_and_slide()
	ledger.observe(board,game,.05)
	await physics_frame
func dwell(at:float):
	for i in range(15):await step(at)
func walk(a:float,b:float):
	for i in range(1,49):await step(lerpf(a,b,float(i)/48.))
	await dwell(b)
func run():
	game=root.get_node("Game")
	board=Board.new();root.add_child(board);board.add_child(board.exploration_map)
	var floor_body:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(120.,2.,10.);shape.shape=box;floor_body.add_child(shape);floor_body.position=Vector3(24.,-1.,0.);board.add_child(floor_body)
	pet=TravelPet.new();var col:=CollisionShape3D.new();var capsule:=CapsuleShape3D.new()
	capsule.radius=.25;capsule.height=1.;col.shape=capsule;col.position.y=.5;pet.add_child(col);board.add_child(pet)
	var seat:=Seat.new();seat.pet=pet;board.players.append(seat)
	board.net=Net.new();board.add_child(board.net)
	ledger=load("res://scripts/snow_encounter_state.gd").new();ledger.cleared(EAST)
	await physics_frame
	await dwell(0.);await walk(0.,24.)
	check(int(ledger.save_state().get(EAST,0))==1,"admitted host remote avatar earns continuous wallet-owned first town arrival")
	await walk(24.,48.)
	check(ledger.ready(EAST),"second distinct remote journey rearms shared cooldown")
	ledger.cleared(EAST);ledger._reset_journeys()
	await dwell(0.);await dwell(48.)
	check(int(ledger.save_state().get(EAST,0))==2,"remote teleport cannot fake travel")
	ledger._reset_journeys();await dwell(0.)
	board.net.admitted=false;await walk(0.,24.)
	board.net.admitted=true;await dwell(24.)
	check(int(ledger.save_state().get(EAST,0))==2,"stale or blocked remote journey invalidated")
	ledger._reset_journeys();board.net.queue_free();board.net=FakeNet.new();board.add_child(board.net)
	await dwell(0.);await walk(0.,24.)
	check(int(ledger.save_state().get(EAST,0))==2,"fake host mode without transport does not authorize remote travel")
	board.net.queue_free();board.net=Net.new();board.add_child(board.net)
	ledger._reset_journeys();pet.prefix="p3_";await dwell(0.);await walk(0.,24.)
	check(int(ledger.save_state().get(EAST,0))==2,"wrong wallet owner rejects remote travel")
	pet.prefix="p2_";board.guest=true;ledger._reset_journeys();await dwell(0.);await walk(0.,24.)
	check(int(ledger.save_state().get(EAST,0))==2,"guest replica cannot rearm shared ledger")
	print("SNOW LAN TRAVEL QA ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
