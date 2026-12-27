extends SceneTree
## Two real ENet peers. Exact author merchant plan, genuine Npc/Pet,
## Story and QuestCompass. No whole world duplication.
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
	var level:=Level.new()
	var exploration_map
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
		s.pet=make_pet("Stiffles" if slot==1 else "Larry",Vector3(100.,.025,-276.))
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
		guest=true;player(1).pet.char_name=n;player(1).pet.puppet=true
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
var cast
var BOG
func make_board():
	board=Board.new();board.name="Board";root.add_child(board)
	var high:=FlatHigh.new();board.add_child(high);board.level.high=high
	var LAND=load("res://scripts/world/bog_land.gd")
	var TOWN=load("res://scripts/world/bog_town.gd")
	BOG=load("res://scripts/bog_retail_sites.gd")
	var scope=load("res://scripts/honey_bog.gd").new();scope.name="HoneyBog";board.add_child(scope);board.level.valley.bog=scope
	scope.land=LAND.land().build();scope.add_child(scope.land);scope.made=TOWN.build(scope,LAND.ground_y)
	scope.pads=load("res://scripts/liquid/lily_pads.gd").new().build({"level":LAND.HONEY,"patches":[],"big":scope.BIG_PADS,"free":scope._room,"seed":6});scope.add_child(scope.pads)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
	var fixture:=GDScript.new()
	fixture.source_code="""extends "res://scripts/folk.gd"
func _ready():pass
"""
	assert(fixture.reload()==OK)
	board.folk=fixture.new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	cast=load("res://scripts/world/frogs.gd").on(board.folk,scope);cast.set_process(false)
	var rows:Array=cast._to_make.duplicate();cast._to_make.clear()
	for row in rows:
		if row[0] in BOG.SITES:
			cast._make(row);cast.frogs[-1].set_physics_process(false)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.set_process(false)
	var piece=board.story._piece(Vector3(120.,10.,-254.));board.add_child(piece);board.story.pieces.append(piece)
	board.quest_compass=load("res://scripts/quest_compass.gd").new().setup(board);board.add_child(board.quest_compass)

func trigger_from_peer(p,keeper,what)->bool:
	if not await wait_for(func():return p.forced.get("interact",false),10.):return false
	load("res://scripts/powers.gd").tick(p,1.0)
	load("res://scripts/powers.gd").steer(p,p._read_input(),.016)
	keeper._serve(what)
	return true

func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	var g=root.get_node("Game");g.reset();make_board()
	for i in 4:await physics_frame
	var ledger=board.folk.shop_stock
	var v:String=BOG.TEA;var data:Dictionary=BOG.SITES[v];var key:String=v+"::"+data.product
	var rice:String=BOG.EXCHANGE+"::market_rice_cake"
	if role=="host":
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"numbered guest admitted")
		var p=board.player(2).pet;var p1=board.player(1).pet
		g.restore_wallets({"1":{"gold":20},"2":{"gold":14}})
		p.global_position=BOG.SITES[BOG.EXCHANGE].customer;p1.global_position=Vector3(100,5,0)
		var qty:int=ledger.status(key).quantity;mark("at")
		check(await wait_for(func():return g.gold_for(2)==13),"authenticated explicit tea purchase at physical exchange")
		check(g.gold_for(1)==20 and ledger.status(key).quantity==qty-1,"actual separate wallet and old SKU debit")
		check(await wait_for(func():return exists("replay")),"guest attempted repeated serial")
		check(g.gold_for(2)==13 and ledger.status(key).quantity==qty-1,"same serial duplicate debit rejected")
		ledger._empty(key,"thief");mark("theft")
		check(await wait_for(func():return exists("blocked")),"guest observed whole shop closure and attempted other products")
		check(g.gold_for(2)==13 and ledger.status(rice).quantity==4,"other stocked ordinary SKU and wardrobe blocked")
		for i in 180:ledger.advance(1.,true,true)
		check(await wait_for(func():return exists("restock_seen")),"client sees actual whole shop reopen")
		mark("done")
	else:
		check(await wait_for(func():return exists("server"),30.),"host ready")
		check(net.join("127.0.0.1"),"actual ENet connect")
		check(await wait_for(func():return net.is_guest() and exists("at") and net.guest_shop_status(v,data.product).get("quantity",-1)==6),"nearby old tea SKU at sole geographic counter projected")
		check(net.request_counter_item(v,data.product) and await wait_for(func():return g.gold_for(2)==13 and net._map_request_serial==net._map_ack),"explicit remote request exact tea debit")
		net.rpc_id(1,"_counter_item_request",net._map_request_serial,v,data.product);await create_timer(.20).timeout;mark("replay")
		check(await wait_for(func():return exists("theft") and net.guest_shop_status(v,data.product).get("cause","")=="thief" and net.guest_shop_status(BOG.EXCHANGE,"market_rice_cake").get("quantity",-1)==0 and net.guest_wardrobe_notices.get("bog_honey_exchange",false)),"actual loss closes entire site; one wanted sign flag")
		check(net.request_counter_item(BOG.EXCHANGE,"market_rice_cake") and await wait_for(func():return net._map_request_serial==net._map_ack and "Unavailable" in net.guest_counter_result),"guest cannot purchase unaffected stored rice")
		mark("blocked")
		check(await wait_for(func():return net.guest_shop_status(v,data.product).get("quantity",-1)==6 and not net.guest_wardrobe_notices.get("bog_honey_exchange",true)),"actual timed restock clears site")
		mark("restock_seen")
		check(await wait_for(func():return exists("done")),"host confirms completion")
	net.stop()
	print("BOG_SHOP_LAN ",role," ",checks-failed,"/",checks);quit(int(failed>0))
