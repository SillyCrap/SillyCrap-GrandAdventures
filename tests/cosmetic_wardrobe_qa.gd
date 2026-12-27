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
class Level:
	extends Node3D
	var ice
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
		s.pet=make_pet(["Stiffles","Walter","Ralph"][mini(slot-1,2)],Vector3(100.,.025,-276.))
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
func make_board():
	board=Board.new();board.name="Board";root.add_child(board);board.add_child(board.level)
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
	for name_ in ["Pipkin","Mittens McSpool"]:
		for j in plan.VENDORS.size():
			var spec=plan.VENDORS[j]
			if spec[0]!=name_:continue
			var index:int=plan.MARKET_SELLERS[j]
			var at:Vector3=plan.vendor_site(j).seller
			var merchant=board.folk._add({"name":spec[0],"role":"keeper","model":spec[1],"voice":spec[2],"calls":spec[3],"height":spec[4],"at":at,"roam":.18,"speed":.72,"vary":false})
			merchant.set_process(false);merchant.set_physics_process(false)
	var noodles_at:Array=load("res://scripts/world/lantern_yard.gd").seller("noodles")
	var noodles=board.folk._add({"name":"Noodles","role":"keeper","model":"rat","height":.90,"at":noodles_at[0],"voice":"rat","pitch":.95,"roam":.12,"face":noodles_at[1],"calls":"noodles"})
	noodles.set_process(false);noodles.set_physics_process(false)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.set_process(false)
	var piece=board.story._piece(Vector3(120.,10.,-254.));piece.set_meta("map_index",0);board.add_child(piece);board.story.pieces.append(piece);board.story._guest_bear_initialized=true
	board.quest_compass=load("res://scripts/quest_compass.gd").new().setup(board);board.add_child(board.quest_compass)




const W:=preload("res://scripts/cosmetic_wardrobe.gd")
const BALLOON:="lantern_party_balloon"
const HELMET:="walter_cloud_helmet"
const BOOTS:="ralph_squeak_boots"
func near(p,keeper):
	p.global_position=keeper.global_position+Vector3(.7,0.,0.)
func update_look(p):
	p.cosmetic_wearable.auto_update(p,.016)
func mounts(p)->Array:
	return p.cosmetic_wearable._mounts
func model_ok(p,count:int)->bool:
	update_look(p)
	var found:=0
	for part in mounts(p):
		if part is BoneAttachment3D and part.bone_idx>=0 and part.find_children("*","MeshInstance3D",true,false).size()>0 and part.find_children("*","CollisionObject3D",true,false).is_empty():found+=1
	return found==count
func make_menu(slot:int):
	var m=load("res://scripts/pause_menu.gd").new()
	m.main=board;m.by_slot=slot;m.page="inventory"
	board.add_child(m);m.set_process(false)
	m.add_child(m._inventory_page());m._refresh_wardrobe()
	return m
func local_checks(g):
	var noodles=board.folk.by_name["Noodles"]
	var pipkin=board.folk.by_name["Pipkin"]
	var mittens=board.folk.by_name["Mittens McSpool"]
	var p1=board.player(1).pet
	var p2=board.join(2).pet
	var p3=board.join(3).pet
	g.restore_wallets({"1":{"gold":20},"2":{"gold":20},"3":{"gold":20}})
	check(W.assets_present(BALLOON) and W.assets_present(HELMET) and W.assets_present(BOOTS),"actual four source GLBs available")
	check(g.wardrobe.request(board,g,1,BALLOON,"buy")=="too_far" and g.gold_for(1)==20,"far actual vendor cannot debit")
	near(p1,noodles);near(p2,pipkin);near(p3,mittens)
	check(g.wardrobe.request(board,g,1,HELMET,"buy")=="unavailable","wrong character rejected")
	check(g.wardrobe.request(board,g,1,BALLOON,"toggle")=="unavailable","unowned fit cannot equip")
	p1.prefix="p2_"
	check(g.wardrobe.request(board,g,1,BALLOON,"buy")=="unavailable" and g.gold_for(1)==20,"actual seat/prefix wallet mismatch denied")
	p1.prefix="p1_"
	g.spend_gold(20,1)
	check(g.wardrobe.request(board,g,1,BALLOON,"buy")=="no_gold" and board.folk.shop_stock.status("Noodles::"+BALLOON).quantity==3,"failed wallet debit never spends cosmetic stock")
	g.add_gold(20,1)
	var old:Dictionary=board.folk.shop_stock.to_save()
	var candidate=load("res://scripts/shop_stock.gd").new()
	candidate.configure(board.folk.shop_stock._catalog,321578,100)
	var theft:Array=[]
	for i in 300:theft.append_array(candidate.advance(1.,true,true))
	print("LEGACY THEFT SEED TARGET ",theft)
	var st=board.folk.shop_stock
	var balloon_key="Noodles::"+BALLOON
	st._empty(balloon_key,"thief")
	check(g.wardrobe.request(board,g,1,BALLOON,"buy")=="sold_out" and g.gold_for(1)==20,"Thief Cat stockout rejects purchase")
	for i in 180:st.advance(1.,true,true)
	check(st.status(balloon_key).quantity==3,"original stock clock restocks cosmetic")
	var menu=make_menu(1)
	var b:Button=menu._wardrobe_buttons[BALLOON]
	check(b.visible and not b.disabled and "5g" in b.text,"actual Inventory purchase button and local counter price")
	var old_shape:Vector3=p1.col.shape.size
	b.pressed.emit()
	check(g.wardrobe.owns(1,BALLOON) and g.gold_for(1)==15 and st.status(balloon_key).quantity==2,"actual pressed Inventory button buys once for P1")
	check(model_ok(p1,1) and p1.col.shape.size==old_shape,"authentic balloon rendered on fitted hips; collision unchanged")
	var motion:Node3D=p1.cosmetic_wearable._sway
	check(is_instance_valid(motion),"balloon has tether sway root")
	if is_instance_valid(motion):
		var before:=motion.rotation;update_look(p1);p1.cosmetic_wearable.auto_update(p1,.3)
		check(motion.rotation!=before,"balloon animated without moving anchor")
		p1.model_root.rotation.z=.44
		p1.cosmetic_wearable.auto_update(p1,.2)
		check(motion.global_basis.y.normalized().dot(Vector3.UP)>.96,"balloon stays buoyantly upright when weighted actor banks")
		p1.model_root.rotation.z=0.
	check(g.wardrobe.request(board,g,1,BALLOON,"buy")=="already_owned" and g.gold_for(1)==15,"no duplicate debit")
	check(not g.wardrobe.owns(2,BALLOON),"other numbered seat cannot inherit purchase")
	p1.global_position+=Vector3(20,0,0);menu._refresh_wardrobe();b.pressed.emit()
	check(g.wardrobe.equipped(1,"stiffles")=="" and mounts(p1).is_empty(),"remove accessory from inventory away from shop; releases mount")
	b.pressed.emit()
	check(g.wardrobe.equipped(1,"stiffles")==BALLOON and model_ok(p1,1) and g.gold_for(1)==15,"owned item re-equips free anywhere")
	check(g.wardrobe.request(board,g,2,HELMET,"buy")=="ok" and g.gold_for(2)==13 and model_ok(p2,1),"actual Walter fitted helmet purchase")
	var rotor:Node3D=p2.cosmetic_wearable._rotor
	check(is_instance_valid(rotor),"helmet has separate real propeller")
	if is_instance_valid(rotor):
		var before:=rotor.rotation.y;p2.cosmetic_wearable.auto_update(p2,.2)
		check(rotor.rotation.y!=before,"cosmetic helmet rotor really spins")
	p2.visible=false;update_look(p2)
	check(mounts(p2).is_empty() and g.wardrobe.equipped(2,"walter")==HELMET,"hidden actor releases wearable without losing ownership")
	p2.visible=true;check(model_ok(p2,1),"returning visible actor reloads equipped helmet")
	p2.model_root.hide();update_look(p2)
	check(mounts(p2).is_empty(),"stream-presenter hidden model root releases accessory")
	p2.model_root.show();check(model_ok(p2,1),"stream-presenter shown root remounts without state loss")
	check(g.wardrobe.request(board,g,3,BOOTS,"buy")=="ok" and g.gold_for(3)==14 and model_ok(p3,2),"actual Ralph paired boots on foot bones")
	check(p3.cosmetic_wearable._squeak==null,"boots silent when newly equipped and stationary")
	p3.cosmetic_wearable.grounded_step(p3,p3.global_position,.016)
	check(p3.cosmetic_wearable._squeak==null,"boots silent without actual displacement")
	p3.global_position=Vector3(100.,.03,-275.)
	for i in 36:
		await physics_frame
		var before_feet:Vector3=p3.global_position
		p3.velocity=Vector3(2.,-1.,0.)
		p3.move_and_slide()
		p3.cosmetic_wearable.grounded_step(p3,before_feet,.016)
	check(p3.is_on_floor() and is_instance_valid(p3.cosmetic_wearable._squeak),"native grounded travel creates actual rubber squeak player")
	if is_instance_valid(p3.cosmetic_wearable._squeak):
		check(p3.cosmetic_wearable._squeak.stream is AudioStreamWAV and p3.cosmetic_wearable._squeak.volume_db==-19.,"original short rubber sample at bounded volume")
	var sav=load("res://scripts/save_game.gd")
	check(sav.save(board,"user://cosmetic-qa.json"),"real adventure SaveGame writes wardrobe")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://cosmetic-qa.json"))
	check(data.cosmetic_wardrobe["1"].owned==[BALLOON] and data.cosmetic_wardrobe["2"].owned==[HELMET] and data.cosmetic_wardrobe["3"].equipped.ralph==BOOTS,"save has individual character IDs per seat")
	g.wardrobe.reset()
	check(sav.load_into(board,"user://cosmetic-qa.json") and g.wardrobe.equipped(1,"stiffles")==BALLOON and g.wardrobe.equipped(3,"ralph")==BOOTS and g.gold_for(1)==15,"real SaveGame restores ownership, equip and wallet")
	var prior:Dictionary=st.to_save();for id in W.stock_rows():prior.state.erase(id)
	var old_food:Dictionary=st.status("Noodles::noodles")
	board.folk.restore_shop_stock(prior)
	check(st.status(balloon_key).quantity==3 and st.status("Noodles::noodles")==old_food,"legacy stock migration adds wardrobe without disturbing food")
	g.wardrobe.restore({"1":{"owned":[BALLOON,BALLOON,"fake"],"equipped":{"walter":HELMET,"stiffles":BALLOON}}})
	check(g.wardrobe.owns(1,BALLOON) and g.wardrobe.equipped(1,"walter")=="" and g.wardrobe.to_save()["1"].owned.size()==1,"strict restore excludes unowned, duplicate and unknown IDs")
	menu.queue_free()

func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	var g=root.get_node("Game");g.reset();make_board();await physics_frame
	if role=="local":
		await local_checks(g)
	elif role=="host":
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"real numbered guest admitted")
		var p1=board.player(1).pet;var p2=board.player(2).pet
		g.restore_wallets({"1":{"gold":20},"2":{"gold":14}})
		near(p1,board.folk.by_name["Noodles"]);near(p2,board.folk.by_name["Pipkin"])
		check(g.wardrobe.request(board,g,1,BALLOON,"buy")=="ok","host real wearable purchase")
		mark("ready")
		check(await wait_for(func():return g.wardrobe.owns(2,HELMET)),"guest actual inventory request validated by host")
		check(g.gold_for(2)==7 and g.gold_for(1)==15 and g.wardrobe.equipped(2,"walter")==HELMET and model_ok(p2,1),"exact seat debit and real host helmet fitted")
		check(await wait_for(func():return exists("removed")),"guest receives own toggle ack")
		check(g.wardrobe.equipped(2,"walter")=="" and g.gold_for(2)==7,"guest removal not a debit");mark("removed_seen")
		check(await wait_for(func():return exists("equipped")),"guest gets re-equip ack")
		check(g.wardrobe.equipped(2,"walter")==HELMET and g.gold_for(2)==7 and not g.wardrobe.owns(1,HELMET),"guest re-equip free and no cross-seat ownership")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1"),"actual ENet connect")
		check(await wait_for(func():return net.is_guest() and exists("ready") and net.guest_wardrobe.size()==1 and net.guest_wardrobe[0][0]==HELMET and net.guest_wardrobe[0][3]),"authority projects nearby helmet stock")
		check(net.guest_wardrobe.all(func(row):return row[0]!=BALLOON) and net.guest_worn.get("stiffles","")==BALLOON,"other seat inventory private while worn visual visible")
		var menu=make_menu(1)
		var button:Button=menu._wardrobe_buttons[HELMET]
		check(button.visible and not button.disabled,"guest actual inventory buy button")
		button.pressed.emit()
		check(await wait_for(func():return net.guest_wardrobe[0][1] and net.guest_wardrobe[0][2] and g.gold_for(2)==7),"authenticated guest purchase updates wallet+owned/equipped")
		var p=board.player(1).pet;update_look(p)
		check(model_ok(p,1),"actual replicated helmet visual on correct guest actor")
		check(not g.wardrobe.owns(2,HELMET),"guest doesn't mutate authoritative wardrobe storage")
		net.rpc_id(1,"_wardrobe_request",1,HELMET,"buy")
		menu._refresh_wardrobe();button.pressed.emit()
		check(await wait_for(func():return not net.guest_wardrobe[0][2]),"guest remove through inventory")
		mark("removed")
		check(await wait_for(func():return exists("removed_seen")),"host observes remove before re-equip")
		menu._refresh_wardrobe();button.pressed.emit()
		check(await wait_for(func():return net.guest_wardrobe[0][2]),"guest re-equip through inventory")
		mark("equipped")
		check(await wait_for(func():return exists("done")),"host finished, serial replay did not debit")
		menu.queue_free()
	if role!="local":net.stop()
	print("COSMETIC WARDROBE ",role," ",checks-failed,"/",checks)
	quit(1 if failed else 0)
