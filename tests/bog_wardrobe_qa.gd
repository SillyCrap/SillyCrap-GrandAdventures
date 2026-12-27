extends SceneTree
## Scoped genuine authored merchants/players and actual cosmetic GLBs; real local menu and two ENet processes.
var role:String
var sync_dir:String
var board
var net
var checks:=0
var failed:=0
class FlatHigh:
	extends Node3D
	func land_face_y(_x:float,_z:float)->float:return 0.
class ValleyScope:
	var bog
class Level:
	extends Node3D
	var ice
	var valley=ValleyScope.new()
	var high:Node3D
	var campfires:Array=[]
	var mine
class Seat:
	var slot:int
	var pet:Node3D
	var remote:=false
	var leaving:=false
	var view:=Control.new()
	var cam
	var tag:=Label.new()
	var hold:=0.
	var device:=-1
class Cam:
	var yaw:=0.
	var pending_drag:=Vector2.ZERO
	var menu_input_blocked:=false
	func follow(_p):pass
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
class SlugModel:
	extends Node3D
	var swig:=0.
	func pose(_a,_b,_c,_d):pass
class Board:
	extends Node3D
	const HONEY_SWAP=Swap
	var net
	var stiffles
	var players:Array=[]
	var extra_pets:Array=[]
	var state:=1
	var guest:=false
	var test_role:=""
	var level:=Level.new()
	var exploration_map
	var narrator
	var hud
	var touch
	var weather
	var folk
	var story
	var quest_compass
	var quests
	var in_cutscene:=false
	func is_playing():return state==1
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
	func _layout(_b):pass
	var fare_gate
	func _refresh_menu_pause():
		for seat in players:
			seat.pet.menu_input_blocked=ferry_input_blocked(seat.slot)
	func ferry_input_blocked(slot):return fare_gate and fare_gate.blocks(slot)
	func ferry_wire_offer(_p):return []
	func ferry_receive_offer(_row):pass
	func ferry_remote_reply(p,id,accept):return fare_gate.reply_remote(p,id,accept)
	func consume_menu_back(_slot):pass
	func _flash(_s):pass
	func all_pets():return players.map(func(s):return s.pet)+extra_pets
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func free_slot():
		for slot in range(1,6):
			if player(slot)==null:return slot
		return -1
	func make_pet(n:String,at:Vector3):
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").named(n),"p1_")
		p.controlled=true
		add_child(p);p.global_position=at;p.set_physics_process(false)
		return p
	func join(slot:int,device:=0):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300
		var names:Array=["Larry","Stiffles","Ralph"] if test_role!="local" else ["Stiffles","Larry","Ralph"]
		s.pet=make_pet(names[mini(slot-1,2)],Vector3(100.,.025,-276.))
		s.pet.prefix="p%d_"%slot;s.cam=Cam.new()
		add_child(s.view);s.view.size=Vector2(640,400);add_child(s.tag);players.append(s)
		if slot==1:stiffles=s.pet
		return s
	func leave(s):
		players.erase(s);s.pet.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(n,Vector3(100.,.025,-276.));extra_pets.append(p);return p
	func become_guest(n):
		guest=true
		var seat=player(1)
		var previous=seat.pet
		var p=puppet_pet(n)
		if p!=previous:
			extra_pets.erase(p);previous.controlled=false;previous.puppet=true;extra_pets.append(previous);seat.pet=p
		p.puppet=true
	func stop_being_guest():guest=false
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:failed+=1;push_error("FAIL "+what)
	else:print("PASS "+what)
func mark(s:String):
	var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:
		await process_frame
	return c.call()
var W
var BOG
const MANTLE="bog_moss_mantle"
const CHARM="bog_honey_medallion"
const HAT="bog_cattail_hatpin"
const KETTLE="bog_frog_kettle"
const PARASOL="bog_lilypad_parasol"
const BALLOON="lantern_party_balloon"
var first:Array=[MANTLE,CHARM,HAT]

func make_board():
	board=Board.new();board.name="Board";board.test_role=role;root.add_child(board);board.add_child(board.level)
	var high:=FlatHigh.new();board.add_child(high);board.level.high=high
	var scope=load("res://scripts/honey_bog.gd").new();scope.name="HoneyBog";board.level.add_child(scope);board.level.valley.bog=scope
	var LAND=load("res://scripts/world/bog_land.gd");var TOWN=load("res://scripts/world/bog_town.gd")
	scope.land=LAND.land().build();scope.add_child(scope.land);scope.made=TOWN.build(scope,LAND.ground_y)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
	var fixture:=GDScript.new()
	fixture.source_code="""extends "res://scripts/folk.gd"
func _ready():pass
"""
	assert(fixture.reload()==OK)
	board.folk=fixture.new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.set_process(false)
	var piece=board.story._piece(Vector3(120.,10.,-254.));piece.set_meta("map_index",0);board.add_child(piece);board.story.pieces.append(piece);board.story._guest_bear_initialized=true
	board.quest_compass=load("res://scripts/quest_compass.gd").new().setup(board);board.add_child(board.quest_compass)

func near(p,vendor:String):
	p.global_position=BOG.SITES[vendor].customer+Vector3.UP*.04
func menu(slot:int):
	var m=load("res://scripts/pause_menu.gd").new();m.main=board;m.by_slot=slot;m.page="inventory"
	board.add_child(m);m.set_process(false);m.add_child(m._inventory_page());m._refresh_wardrobe()
	return m
func mounts_ok(p,ids:Array)->bool:
	p.cosmetic_wearable.auto_update(p,0.)
	var mounted:Array=[]
	for n in p.cosmetic_wearable._mounts:
		if not is_instance_valid(n) or not n.get_parent() is Skeleton3D or n.find_children("*","MeshInstance3D",true,false).is_empty() or not n.find_children("*","CollisionObject3D",true,false).is_empty():return false
		mounted.append(n.get_meta("cosmetic_item",""))
	return mounted.size()==ids.size() and ids.all(func(id):return id in mounted)
func row_for(rows:Array,id:String)->Array:
	for row in rows:
		if row[0]==id:return row
	return []
func button_buy(m,id:String):
	m._refresh_wardrobe()
	var b:Button=m._wardrobe_buttons[id]
	return b.visible and not b.disabled and "Buy" in b.text
func local_checks(g):
	board.join(2);board.join(3)
	var p=board.player(1).pet;var l=board.player(2).pet;var r=board.player(3).pet
	g.restore_wallets({"1":{"gold":30},"2":{"gold":20},"3":{"gold":20}})
	check(first.all(func(id):return W.assets_present(id)) and W.assets_present(KETTLE) and W.assets_present(PARASOL),"all five genuine assets available")
	check(g.wardrobe.request(board,g,1,MANTLE,"buy")=="too_far","outside physical Bog counter cannot purchase")
	g.wardrobe.restore({"1":{"owned":[BALLOON],"equipped":{"stiffles":BALLOON}}})
	check(mounts_ok(p,[BALLOON]),"legacy single-fit save still mounts original balloon")
	near(p,BOG.EXCHANGE);near(l,BOG.TEA);near(r,BOG.EXCHANGE)
	var m=menu(1)
	var available:Array=m._wardrobe_buttons.keys().filter(func(id):return button_buy(m,id))
	check(available==first,"three genuine Bog goods visible and purchasable for Stiffles only")
	var ledger=board.folk.shop_stock;var key:String=BOG.EXCHANGE+"::"+HAT
	ledger._empty(key,"thief");m._refresh_wardrobe()
	check(m._wardrobe_buttons[HAT].disabled and "restock" in m._wardrobe_buttons[HAT].text and g.wardrobe.request(board,g,1,HAT,"buy")=="sold_out","actual thief stockout disables only matching purchase")
	for i in 180:ledger.advance(1.,true,true)
	check(button_buy(m,HAT),"same original restock enables actual item")
	var collision:Vector3=p.col.shape.size
	for id in first:
		check(button_buy(m,id),"real inventory buy button "+id)
		m._wardrobe_buttons[id].pressed.emit()
	check(g.gold_for(1)==21 and g.wardrobe.equipped_ids(1,"stiffles")==first and g.wardrobe.owns(1,BALLOON),"three nonconflicting slots equipped, old same-slot balloon kept owned, exact 9 gold")
	check(mounts_ok(p,first) and p.col.shape.size==collision,"all three original bone-mounted visuals present simultaneously; no collision change")
	check(g.wardrobe.request(board,g,1,MANTLE,"buy")=="already_owned" and g.gold_for(1)==21,"no duplicate debit")
	check(g.wardrobe.request(board,g,1,KETTLE,"buy")=="unavailable","wrong character cannot purchase")
	var saved:Dictionary=g.wardrobe.to_save()
	check(saved["1"].equipped.stiffles=={"head":HAT,"neck":CHARM,"back":MANTLE},"multi-slot fit serialized by exact slot")
	g.wardrobe.reset();g.wardrobe.restore(saved)
	check(g.wardrobe.equipped_ids(1,"stiffles")==first and g.wardrobe.owns(1,BALLOON),"multi-slot restore exact")
	p.global_position=Vector3.ZERO
	m._refresh_wardrobe();m._wardrobe_buttons[HAT].pressed.emit()
	check(g.wardrobe.equipped_ids(1,"stiffles")==[MANTLE,CHARM] and g.gold_for(1)==21,"individual head slot removal from anywhere free")
	m._wardrobe_buttons[BALLOON].pressed.emit()
	check(g.wardrobe.equipped_ids(1,"stiffles")==[BALLOON,CHARM] and mounts_ok(p,[BALLOON,CHARM]),"same-slot switch replaces only back, retains neck, free")
	check(g.wardrobe.request(board,g,2,KETTLE,"buy")=="ok" and mounts_ok(l,[KETTLE]) and g.gold_for(2)==17,"Larry authentic saddle kettle bought and fitted")
	check(g.wardrobe.request(board,g,3,PARASOL,"buy")=="ok" and mounts_ok(r,[PARASOL]) and g.gold_for(3)==16,"Ralph authentic shoulder parasol bought and fitted")
	check(g.wardrobe.projection(board,2).all(func(row):return W.CATALOG[row[0]].character=="larry") and not g.wardrobe.owns(2,MANTLE),"only selected character rows; no cross-seat ownership")
	var worn:Dictionary=g.wardrobe.worn(board)
	check(W.validate_view(g.wardrobe.projection(board,1),worn) and worn.stiffles==[BALLOON,CHARM],"bounded multi-fit public worn data validates")
	var forged=worn.duplicate();forged.stiffles=[MANTLE,BALLOON]
	check(not W.validate_view(g.wardrobe.projection(board,1),forged),"reject two same-slot public fittings")
	p.model_root.hide();p.cosmetic_wearable.auto_update(p,0.)
	check(p.cosmetic_wearable._mounts.is_empty(),"hidden model releases all worn geometry")
	p.model_root.show();check(mounts_ok(p,[BALLOON,CHARM]),"visible model reacquires only equipped groups")
	m.queue_free()

func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	W=load("res://scripts/cosmetic_wardrobe.gd");BOG=load("res://scripts/bog_retail_sites.gd")
	var g=root.get_node("Game");g.reset();make_board()
	for i in 5:await physics_frame
	if role=="local":await local_checks(g)
	elif role=="host":
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"numbered guest admitted")
		var l=board.player(1).pet;var p=board.player(2).pet
		g.restore_wallets({"1":{"gold":20},"2":{"gold":20}})
		near(l,BOG.TEA);near(p,BOG.EXCHANGE)
		check(g.wardrobe.request(board,g,1,KETTLE,"buy")=="ok","host Larry own item")
		mark("ready")
		check(await wait_for(func():return g.wardrobe.equipped_ids(2,"stiffles")==first,30.),"guest actual three-item inventory requests")
		check(g.gold_for(2)==11 and g.gold_for(1)==17 and mounts_ok(p,first),"exact remote debit, independent three actual host-mounted visuals")
		check(await wait_for(func():return exists("removed")),"guest removes one visible slot")
		check(g.wardrobe.equipped_ids(2,"stiffles")==[MANTLE,CHARM] and g.gold_for(2)==11 and not g.wardrobe.owns(1,HAT),"remaining remote slots and ownership intact; free removal")
		mark("done")
	else:
		check(await wait_for(func():return exists("server"),30.),"host ready")
		check(net.join("127.0.0.1"),"actual ENet join")
		check(await wait_for(func():return net.is_guest() and exists("ready") and row_for(net.guest_wardrobe,MANTLE).size()==7 and row_for(net.guest_wardrobe,MANTLE)[3],30.),"host projects current-character actual three Bog items")
		check(net.guest_wardrobe.all(func(row):return W.CATALOG[row[0]].character=="stiffles") and net.guest_worn.get("larry","")==KETTLE,"only own private current-character rows, host worn kettle visible")
		var m=menu(1)
		for id in first:
			check(button_buy(m,id),"guest actual buy control "+id)
			m._wardrobe_buttons[id].pressed.emit()
			check(await wait_for(func():return row_for(net.guest_wardrobe,id).size()==7 and row_for(net.guest_wardrobe,id)[2]),"host-confirmed purchase "+id)
		var p=board.player(1).pet
		check(await wait_for(func():return net.guest_worn.get("stiffles",[])==first and g.gold_for(2)==11),"public multi-worn IDs and exact private wallet")
		check(mounts_ok(p,first) and not g.wardrobe.owns(2,HAT),"actual remote multiple visuals without local authoritative ownership mutation")
		m._refresh_wardrobe();m._wardrobe_buttons[HAT].pressed.emit()
		check(await wait_for(func():return net.guest_worn.get("stiffles",[])==[MANTLE,CHARM]),"individual slot removed via host authority")
		mark("removed")
		check(await wait_for(func():return exists("done")),"host verified no debit and private ownership")
		m.queue_free()
	if role!="local":net.stop()
	print("BOG_WARDROBE_QA ",role," ",checks-failed,"/",checks);quit(int(failed>0))
