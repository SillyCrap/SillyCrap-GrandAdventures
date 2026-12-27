extends SceneTree
## Actual second-wave Bog gear; per-character counter lists, multi-slot save and ENet.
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
		var names:Array=["Larry","Ralph","Stiffles"]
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
const BOOTS="ralph_squeak_boots"
const CROWN="bog_reed_crown"
const BADGE="bog_teaspoon_badge"
const CAP="bog_shower_cap"
const WATCH="bog_pond_watch"
var larry_items:Array=[KETTLE,CROWN,BADGE]
var ralph_items:Array=[PARASOL,CAP,WATCH]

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
	scope.pads=load("res://scripts/liquid/lily_pads.gd").new().build({"level":LAND.HONEY,"patches":[],"big":scope.BIG_PADS,"free":scope._room,"seed":6});scope.add_child(scope.pads)
	var cast=load("res://scripts/world/frogs.gd").on(board.folk,scope);cast.set_process(false)
	var rows:Array=cast._to_make.duplicate();cast._to_make.clear()
	for row in rows:
		if row[0] in BOG.SITES:cast._make(row)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.set_process(false)
	var piece=board.story._piece(Vector3(120.,10.,-254.));piece.set_meta("map_index",0);board.add_child(piece);board.story.pieces.append(piece);board.story._guest_bear_initialized=true
	board.quest_compass=load("res://scripts/quest_compass.gd").new().setup(board);board.add_child(board.quest_compass)

func near(p,vendor:String):
	p.global_position=BOG.SITES[BOG.active_seller(vendor)].customer+Vector3.UP*.04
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
	var expected:int=ids.size()+int(BOOTS in ids)
	return mounted.size()==expected and ids.all(func(id):return mounted.count(id)==(2 if id==BOOTS else 1))
func row_for(rows:Array,id:String)->Array:
	for row in rows:
		if row[0]==id:return row
	return []
func button_buy(m,id:String):
	m._refresh_wardrobe()
	var b:Button=m._wardrobe_buttons[id]
	return b.visible and not b.disabled and "Buy" in b.text
func available(m)->Array:
	m._refresh_wardrobe()
	return m._wardrobe_buttons.keys().filter(func(id):var b:Button=m._wardrobe_buttons[id];return b.visible and not b.disabled and "Buy" in b.text)
func local_checks(g):
	board.join(2);board.join(3)
	var l=board.player(1).pet;var r=board.player(2).pet;var st=board.player(3).pet
	g.restore_wallets({"1":{"gold":20},"2":{"gold":20},"3":{"gold":20}})
	g.wardrobe.restore({"2":{"owned":[BOOTS],"equipped":{"ralph":BOOTS}},"3":{"owned":[BALLOON],"equipped":{"stiffles":BALLOON}}})
	check([CROWN,BADGE,CAP,WATCH].all(func(id):return W.assets_present(id)),"four actual new GLB assets available")
	var ledger=board.folk.shop_stock
	var prior:Dictionary=ledger.to_save()
	for id in [CROWN,BADGE,CAP,WATCH]:prior.state.erase(W.CATALOG[id].vendor+"::"+id)
	var original:Dictionary=ledger.status(BOG.TEA+"::"+KETTLE)
	board.folk.restore_shop_stock(prior)
	check([CROWN,BADGE,CAP,WATCH].all(func(id):return ledger.status(W.CATALOG[id].vendor+"::"+id).quantity==3) and ledger.status(BOG.TEA+"::"+KETTLE)==original,"old first-wave stock save extends with four new rows without changing original stock")
	near(l,BOG.TEA);near(r,BOG.EXCHANGE);near(st,BOG.EXCHANGE)
	var lm=menu(1);var rm=menu(2);var sm=menu(3)
	check(available(lm)==larry_items,"only three eligible genuine Larry Bog items at sole exchange counter")
	check(available(rm)==ralph_items,"only three eligible genuine Ralph Bog items at exchange; boots owned elsewhere")
	check(available(sm)==first,"first-wave Stiffles three Bog items remain present")
	check(g.wardrobe.request(board,g,1,CAP,"buy")=="unavailable" and g.wardrobe.request(board,g,2,CROWN,"buy")=="unavailable","wrong selected character cannot buy")
	var lshape:Vector3=l.col.shape.size;var rshape:Vector3=r.col.shape.size
	for id in larry_items:
		check(button_buy(lm,id),"actual Larry buy button "+id)
		lm._wardrobe_buttons[id].pressed.emit()
	for id in ralph_items:
		check(button_buy(rm,id),"actual Ralph buy button "+id)
		rm._wardrobe_buttons[id].pressed.emit()
	var all_r:Array=[BOOTS]+ralph_items
	check(g.gold_for(1)==12 and g.wardrobe.equipped_ids(1,"larry")==larry_items,"Larry exact 8 gold and three simultaneous fit slots")
	check(g.gold_for(2)==10 and g.wardrobe.equipped_ids(2,"ralph")==all_r,"Ralph exact 10 gold and four fit slots including existing boots")
	check(mounts_ok(l,larry_items) and l.col.shape.size==lshape and mounts_ok(r,all_r) and r.col.shape.size==rshape,"actual all seven wearable fits (incl two boots) with no collision changes")
	check(g.wardrobe.request(board,g,1,CROWN,"buy")=="already_owned" and g.gold_for(1)==12 and g.wardrobe.request(board,g,2,CAP,"buy")=="already_owned" and g.gold_for(2)==10,"no duplicate debit for either hero")
	# Actual existing same-slot alternative is Stiffles balloon versus moss mantle.
	sm._wardrobe_buttons[MANTLE].pressed.emit();sm._wardrobe_buttons[CHARM].pressed.emit();sm._wardrobe_buttons[HAT].pressed.emit()
	check(g.wardrobe.equipped_ids(3,"stiffles")==first and g.wardrobe.owns(3,BALLOON),"same-slot old balloon replaced, other slots equipped")
	sm._refresh_wardrobe();sm._wardrobe_buttons[BALLOON].pressed.emit()
	check(g.wardrobe.equipped_ids(3,"stiffles")==[BALLOON,CHARM,HAT] and g.gold_for(3)==11,"free same-slot switch leaves other two fits")
	var saved:Dictionary=g.wardrobe.to_save()
	g.wardrobe.reset();g.wardrobe.restore(saved)
	check(g.wardrobe.equipped_ids(1,"larry")==larry_items and g.wardrobe.equipped_ids(2,"ralph")==all_r,"all multislots survive save and restore")
	check(W.validate_view(g.wardrobe.projection(board,1),g.wardrobe.worn(board)) and W.validate_view(g.wardrobe.projection(board,2),g.wardrobe.worn(board)),"current-character private rows validate, all worn groups public")
	rm._refresh_wardrobe();rm._wardrobe_buttons[CAP].pressed.emit()
	check(g.wardrobe.equipped_ids(2,"ralph")==[BOOTS,PARASOL,WATCH] and g.gold_for(2)==10,"Ralph removes only head slot, free")
	rm._wardrobe_buttons[CAP].pressed.emit()
	check(g.wardrobe.equipped_ids(2,"ralph")==all_r and mounts_ok(r,all_r),"Ralph free re-equip restores only missing head")
	var shops:Array=load("res://scripts/lan_shop_map.gd").nearby(board,l)
	lm._refresh_counter_shop(shops)
	var tea_index:=-1
	for i in shops.size():
		if shops[i][0]==BOG.TEA and shops[i][1]=="market_tea":tea_index=i
	check(tea_index>=0 and lm._counter_buttons[tea_index].visible and not lm._counter_buttons[tea_index].disabled,"actual sole counter ordinary tea purchase button")
	if tea_index>=0:lm._counter_buttons[tea_index].pressed.emit()
	check(g.gold_for(1)==11 and board.folk.shop_stock.status(BOG.TEA+"::market_tea").quantity==5,"actual pressed ordinary tea UI purchase from sole exchange")
	lm.queue_free();rm.queue_free();sm.queue_free()

func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	W=load("res://scripts/cosmetic_wardrobe.gd");BOG=load("res://scripts/bog_retail_sites.gd")
	var g=root.get_node("Game");g.reset();make_board()
	for i in 5:await physics_frame
	var all_r:Array=[BOOTS]+ralph_items
	if role=="local":await local_checks(g)
	elif role=="host":
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"numbered Ralph guest admitted")
		var l=board.player(1).pet;var r=board.player(2).pet
		g.restore_wallets({"1":{"gold":20},"2":{"gold":20}})
		g.wardrobe.restore({"2":{"owned":[BOOTS],"equipped":{"ralph":BOOTS}}})
		near(l,BOG.TEA);near(r,BOG.EXCHANGE)
		var m=menu(1)
		check(available(m)==larry_items,"host actual three Larry counter controls")
		for id in larry_items:m._wardrobe_buttons[id].pressed.emit()
		check(g.gold_for(1)==12 and mounts_ok(l,larry_items),"host buys all three, exact 8g")
		mark("ready")
		check(await wait_for(func():return g.wardrobe.equipped_ids(2,"ralph")==all_r,30.),"guest buys three native items plus legacy feet")
		check(g.gold_for(2)==10 and g.gold_for(1)==12 and mounts_ok(r,all_r),"host authority exact separate debit and actual four remote slots")
		check(await wait_for(func():return exists("removed")),"guest independently removes hat")
		check(g.wardrobe.equipped_ids(2,"ralph")==[BOOTS,PARASOL,WATCH] and g.gold_for(2)==10 and not g.wardrobe.owns(1,CAP),"free removal leaves other slots and wallets private")
		mark("done");m.queue_free()
	else:
		check(await wait_for(func():return exists("server"),30.),"host ready")
		check(net.join("127.0.0.1"),"actual ENet join")
		check(await wait_for(func():return net.is_guest() and exists("ready") and row_for(net.guest_wardrobe,PARASOL).size()==7 and row_for(net.guest_wardrobe,PARASOL)[3],30.),"host projects Ralph current-character native Bog offers")
		check(net.guest_wardrobe.size()==4 and net.guest_wardrobe.all(func(row):return W.CATALOG[row[0]].character=="ralph") and net.guest_worn.get("larry",[])==larry_items,"only private Ralph rows, host Larry worn IDs visible")
		var m=menu(1)
		check(available(m)==ralph_items,"exact three current Bog purchase controls, no other character stock")
		for id in ralph_items:
			m._refresh_wardrobe();m._wardrobe_buttons[id].pressed.emit()
			check(await wait_for(func():return row_for(net.guest_wardrobe,id).size()==7 and row_for(net.guest_wardrobe,id)[2]),"actual host confirms "+id)
		var p=board.player(1).pet
		check(await wait_for(func():return net.guest_worn.get("ralph",[])==all_r and g.gold_for(2)==10),"all four remote slot IDs, exact seat wallet")
		check(mounts_ok(p,all_r) and not g.wardrobe.owns(2,CAP),"actual guest fit four groups without forged authoritative ownership")
		check(net.request_wardrobe(CAP,"buy") and await wait_for(func():return net.guest_wardrobe_result=="already_owned" and net._wardrobe_serial==net._wardrobe_ack) and g.gold_for(2)==10,"repeat authenticated buy refused; no second debit")
		m._refresh_wardrobe();m._wardrobe_buttons[CAP].pressed.emit()
		check(await wait_for(func():return net.guest_worn.get("ralph",[])==[BOOTS,PARASOL,WATCH]),"host-authoritative individual slot removal")
		mark("removed");check(await wait_for(func():return exists("done")),"host verified free removal and independent ownership")
		m.queue_free()
	if role!="local":net.stop()
	print("BOG_WARDROBE_WAVE2_QA ",role," ",checks-failed,"/",checks);quit(int(failed>0))
