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
class Level:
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
func make_board():
	board=Board.new();board.name="Board";root.add_child(board)
	var high:=FlatHigh.new();board.add_child(high);board.level.high=high
	var land:=Node3D.new();land.name="Land";high.add_child(land)
	var ground:=StaticBody3D.new();ground.name="Ground";var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(80.,2.,110.);shape.shape=box;ground.add_child(shape)
	ground.position=Vector3(100.,-1.,-275.);land.add_child(ground)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
	var fixture:=GDScript.new()
	fixture.source_code="""extends "res://scripts/folk.gd"
func _ready():pass
"""
	assert(fixture.reload()==OK)
	board.folk=fixture.new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	var plan=load("res://scripts/high_lake_market_plan.gd")
	for name_ in ["Wrong-Way Ren","Mugsy","Pipkin"]:
		for j in plan.VENDORS.size():
			var spec=plan.VENDORS[j]
			if spec[0]!=name_:continue
			var index:int=plan.MARKET_SELLERS[j]
			var at:Vector3=plan.vendor_site(j).seller
			var merchant=board.folk._add({"name":spec[0],"role":"keeper","model":spec[1],"voice":spec[2],"calls":spec[3],"height":spec[4],"at":at,"roam":.18,"speed":.72,"vary":false})
			merchant.set_process(false);merchant.set_physics_process(false)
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
	root.get_node("Game").reset();make_board();await physics_frame
	var g=root.get_node("Game")
	var compass=board.quest_compass
	var ren=board.folk.by_name["Wrong-Way Ren"]
	var mugsy=board.folk.by_name["Pipkin"]
	var ledger=board.folk.shop_stock
	var map_id="Wrong-Way Ren::market_map"
	var tea_id="Mugsy::market_tea"
	if role=="host":
		check(compass._pickups.is_empty() and compass.find_children("TravelFragment_*","",true,false).is_empty(),"host never spawns free travel paper")
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"real numbered guest admitted")
		var p=board.player(2).pet
		var p1=board.player(1).pet
		g.restore_wallets({"1":{"gold":20},"2":{"gold":14}})
		p1.global_position=ren.global_position+Vector3(.15,0,0)
		p.global_position=ren.global_position+Vector3(.6,0,0)
		# Three legitimate local purchases leave exactly one real map fragment.
		for i in 3:
			load("res://scripts/powers.gd").tick(p1,1.0);load("res://scripts/powers.gd").steer(p1,{"interact":true},.016);ren._serve("market_map")
		check(g.gold_for(1)==14 and compass.available_fragments(1)==3 and ledger.status(map_id).quantity==1,"authored Ren: one map remaining")
		mark("ren")
		check(await trigger_from_peer(p,ren,"market_map"),"actual remote B travels through NetCoop/Pet/Powers/Npc fresh interaction")
		check(g.gold_for(2)==12 and compass.available_fragments(2)==1 and ledger.status(map_id).quantity==0 and compass.available_fragments(1)==3,"remote last map charges exactly 2 to seat 2; idle closer P1 untouched")
		ren._serve("market_map")
		check(g.gold_for(2)==12 and compass.available_fragments(2)==1,"same physical press cannot buy twice")
		check(not board.folk.sell_as(ren,"market_map",p1) and g.gold_for(1)==14,"last item cannot be sold twice")
		check(compass.saved_quest(2)=="" and not compass._markers.has(2) and board.story.save_map()==0,"buying never auto-activates or discovers story")
		check(await wait_for(func():return compass.saved_quest(2)=="story"),"authenticated remote explicit paid selection")
		check(compass.available_fragments(2)==0 and not compass._markers.has(2) and compass.available_fragments(1)==3,"one private remote credit consumed; no host ghost marker")
		check(await wait_for(func():return exists("pointed")),"guest confirms physical guide")
		check(await wait_for(func():return compass.saved_quest(2)==""),"authenticated put away")
		check(compass.available_fragments(2)==0 and compass.available_fragments(1)==3,"no consume again or refund on put away")
		check(not board.folk.sell_as(ren,"market_map",p) and g.gold_for(2)==12,"sold-out map cannot debit")
		for i in 180:ledger.advance(1.,true,true)
		check(ledger.status(map_id).quantity==4,"host authoritative fixed restock")
		p1.global_position=mugsy.global_position+Vector3(.15,0,0)
		p.global_position=mugsy.global_position+Vector3(.6,0,0)
		mark("mugsy")
		check(await wait_for(func():return g.gold_for(2)==11),"ordinary hot cocoa old SKU remote explicit purchase at sole Pipkin counter")
		check(g.gold_for(2)==11 and g.gold_for(1)==14 and ledger.status(tea_id).quantity==5,"only seat 2 pays original 1 gold and ordinary stock decrements")
		ledger._empty(tea_id,"thief")
		check(not board.folk.buy_counter_item(2,"Mugsy","market_tea") and not board.folk.buy_counter_item(2,"Pipkin","market_pickle") and g.gold_for(2)==11 and "Thief Cat" in board.folk.shop_pitch(mugsy,"market_tea","Mugsy"),"host thief stockout retains price and no false purchase")
		check(await wait_for(func():return exists("thief_seen")),"guest sees authoritative theft timer")
		for i in 180:ledger.advance(1.,true,true)
		check(await wait_for(func():return exists("restock_seen")),"guest sees host restock")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1"),"actual ENet loopback connect")
		check(await wait_for(func():return net.is_guest() and compass.guest_ready() and exists("ren")),"private projection ready")
		check(compass._pickups.is_empty() and compass.find_children("TravelFragment_*","",true,false).is_empty(),"guest projection never spawns free travel paper")
		check(await wait_for(func():return net.guest_shop_status("Wrong-Way Ren","market_map").get("quantity",-1)==1),"guest sees only nearby last stock before purchase")
		check(compass.available_fragments(1)==0 and compass.available_fragments(2)==0 and compass.saved_quest(1)=="" and not is_instance_valid(compass._guest_marker),"no handholding, no other seat inventory")
		Input.action_press("p1_interact");await create_timer(.16).timeout;Input.action_release("p1_interact")
		check(await wait_for(func():return compass.available_fragments(1)==1 and g.gold_for(2)==12),"actual host wallet and bought map received")
		check(compass.can_track(1,"story") and not compass.can_track(1,"not_a_quest") and compass.saved_quest(1)=="","explicit chooser only accepted objective")
		check(compass.select_quest(1,"story"),"guest sends actual inventory selector")
		check(await wait_for(func():return compass.saved_quest(1)=="story" and compass.available_fragments(1)==0 and is_instance_valid(compass._guest_marker) and compass._guest_marker.visible),"authority accepted guide and local actual physical marker materializes")
		var mark_=compass._guest_marker
		var needle:Node3D=mark_.get_node("Needle")
		var target:Vector3=compass.target_position(1,"story")
		check(target.is_finite() and (-needle.global_transform.basis.z).dot((target-needle.global_position).normalized())>.98,"actual physical compass needle points at authoritative coordinate")
		check(compass._stocks.is_empty() and compass.to_save().is_empty(),"guest projection cannot be saved or mutate authoritative state")
		net.rpc_id(1,"_map_guide_request",1,"story") # deliberate repeat of same serial
		mark("pointed")
		compass.clear_quest(1)
		check(await wait_for(func():return compass.saved_quest(1)=="" and not mark_.visible),"remote clear removes guide without refund")
		check(await wait_for(func():return exists("mugsy") and net.guest_shop_status("Mugsy","market_tea").get("quantity",-1)==6),"ordinary nearby stock projection at consolidated Pipkin shop")
		check(net.request_counter_item("Mugsy","market_tea"),"actual remote explicit SKU request")
		check(await wait_for(func():return net.guest_shop_status("Mugsy","market_tea").get("cause","")=="thief" and net.guest_shop_status("Pipkin","market_pickle").get("quantity",-1)==0 and g.gold_for(2)==11),"actual aliased purchase and whole-site theft closure arrive")
		check(net.guest_shop_status("Mugsy","market_tea").seconds==180 and "Thief Cat" in board.folk.shop_pitch(mugsy,"market_tea","Mugsy"),"guest sees exact remaining timer and closure pitch")
		mark("thief_seen")
		check(await wait_for(func():return net.guest_shop_status("Mugsy","market_tea").get("quantity",-1)==6),"guest sees authoritative restock")
		mark("restock_seen")
		check(await wait_for(func():return exists("done")),"host complete")
	net.stop()
	print("SHOP MAP LAN SUMMARY ",role," ",checks-failed,"/",checks)
	quit(1 if failed else 0)
