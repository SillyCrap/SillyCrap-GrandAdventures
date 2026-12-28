extends SceneTree
const PLAN=preload("res://scripts/rider_waite_guide_plan.gd")
class Seat extends RefCounted:
	var remote:=true
	var leaving:=false
	var pet
class FolkStub extends Node:
	var by_name={}
class WorldStub extends Node3D:
	var guest:=false
	var level
	var folk
	var in_cutscene:=false
	var seats:Dictionary={}
	func player(slot:int):return seats.get(slot)
	func is_playing()->bool:return true
	func ferry_input_blocked(_slot:int)->bool:return false
class DocStub extends CharacterBody3D:
	pass
var net
var world:=WorldStub.new()
var pet
var role:String
var phase:=0
var deadline:=0
var completed_at:=0
var checks:=0
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("FAIL "+msg)
	quit(1)
func check(ok:bool,msg:String)->void:
	if not ok:fail(msg)
	else:checks+=1;print("PASS ",msg)
func run()->void:
	role=OS.get_cmdline_user_args()[0]
	var game=root.get_node("Game")
	game.reset()
	root.add_child(world);world.name="Fixture"
	world.level=Node3D.new();world.add_child(world.level)
	var manor=Node3D.new();manor.name="ScaryMansion";world.level.add_child(manor)
	world.folk=FolkStub.new();world.add_child(world.folk)
	var doc=DocStub.new();doc.set_meta("stable_character_id","professor_chan_temporal_molter");world.folk.add_child(doc);world.folk.by_name[PLAN.SPECS[0].name]=doc
	pet=load("res://scripts/pet_stub.gd").new();pet.prefix="p2_";world.add_child(pet)
	pet.position=Vector3(2,0,0)
	var seat=Seat.new();seat.pet=pet;world.seats[2]=seat
	net=load("res://scripts/jui_net_fixture.gd").new()
	net.main=world;net.name="Protocol";root.add_child(net)
	await physics_frame
	await physics_frame
	var peer:=ENetMultiplayerPeer.new()
	if role=="host":
		net.mode=net.Mode.HOST
		game.jui_conversions.store_berry(1) # private other seat must not leak
		for i in 10:game.jui_conversions.store_berry(2)
		game.jui_conversions.award_part(2,"fixture_dungeon","gloves")
		var err:=peer.create_server(19489,2)
		if err!=OK:fail("ENet server error "+str(err));return
		root.multiplayer.multiplayer_peer=peer
		root.multiplayer.peer_connected.connect(func(id:int):
			net.guests[id]={"slot":2,"blocked":false}
			net._sync_jui_inventory())
	else:
		world.guest=true
		net.mode=net.Mode.GUEST
		net.my_slot=2
		var err:=peer.create_client("127.0.0.1",19489)
		if err!=OK:fail("ENet client error "+str(err));return
		root.multiplayer.multiplayer_peer=peer
	deadline=Time.get_ticks_msec()+9000
func _process(_dt:float)->bool:
	if not is_instance_valid(net) or deadline==0:return false
	if Time.get_ticks_msec()>deadline:fail("timed out role="+role+" phase="+str(phase));return false
	if role=="host":
		if net.guests.size()>0:
			net._sync_jui_inventory()
			if pet.grants==1 and phase!=4:
				var game=root.get_node("Game")
				check(game.jui_conversions.berries(1)==1 and game.jui_conversions.berries(2)==0,"host private seat ownership and exact debit")
				check(game.jui_conversions.row(2).converted.is_empty() and pet.power=="gloves","host applied only equipped crafted charge")
				# Guest must receive final state; quit after its disconnect.
				completed_at=Time.get_ticks_msec()
				phase=4
		if phase==4 and Time.get_ticks_msec()-completed_at>1000:
			print("HOST JUI LAN QA complete checks ",checks)
			quit(0)
	else:
		if net.guest_jui.is_empty():return false
		match phase:
			0:
				check(net.guest_jui[0].berries==10 and net.guest_jui[0].parts.gloves=="fixture_dungeon" and net.guest_jui[1],"guest sees only its own unlocked recipe and berries")
				check(net.request_jui("gloves","convert"),"guest sends serial-bound craft")
				check(not net.request_jui("gloves","convert"),"guest duplicate while in flight refused")
				phase=1
			1:
				if net.guest_jui_result=="ok" and net.guest_jui[0].converted.get("gloves",0)==1:
					check(net.request_jui("gloves","equip"),"guest equips crafted charge")
					phase=2
			2:
				if net.guest_jui[0].equipped=="gloves":
					check(not net.request_jui("giant","use"),"forged kind activation refused")
					check(net.request_jui("","use"),"guest emits one equipped-charge use")
					phase=3
			3:
				if net.guest_jui[0].converted.is_empty() and net._jui_request_ack==net._jui_request_serial:
					check(net.guest_jui[0].equipped=="" and net.guest_jui[0].berries==0,"guest receives exact post-use projection")
					print("GUEST JUI LAN QA complete checks ",checks)
					root.multiplayer.multiplayer_peer.close()
					quit(0)
	return false
