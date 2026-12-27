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
		var names:Array=[OS.get_environment("SNOW_WARDROBE_HERO") if not OS.get_environment("SNOW_WARDROBE_HERO").is_empty() else "Walter","Chef Whiskers","Stiffles"]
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
func wait_for(c:Callable,seconds:=90.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:
		await process_frame
	return c.call()
var W
var BOG
var exact_carl:PackedScene

func bog_items(who:String)->Array:
	return W.character_ids(who).filter(func(id):return W.CATALOG[id].region=="Honey Bog")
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
	var expected:int=0
	for id in ids:expected+=W.CATALOG[id].assets.size()
	return mounted.size()==expected and ids.all(func(id):return mounted.count(id)==W.CATALOG[id].assets.size())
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
	var p=board.player(1).pet
	if p.who=="carl":
		check(p._find_skeleton(p.model).find_bone("carl_tail_mid")>=0,"actual current Carl native tail rig loaded")
	board.join(3)
	g.restore_wallets({"1":{"gold":30},"3":{"gold":30}})
	g.wardrobe.restore({"3":{"owned":[BALLOON],"equipped":{"stiffles":BALLOON}}})
	var items:Array=bog_items(p.who)
	check(items.size()==3 and items.all(func(id):return W.display_vendor(W.CATALOG[id].vendor)==BOG.EXCHANGE and W.assets_present(id)),"exactly three actual selected-character Bog entries "+p.who)
	var ledger=board.folk.shop_stock
	var save:Dictionary=ledger.to_save()
	for id in items:save.state.erase(W.CATALOG[id].vendor+"::"+id)
	var old=ledger.status(BOG.EXCHANGE+"::"+MANTLE)
	board.folk.restore_shop_stock(save)
	check(items.all(func(id):return ledger.status(W.CATALOG[id].vendor+"::"+id).quantity==3) and ledger.status(BOG.EXCHANGE+"::"+MANTLE)==old,"missing stock migrated, old stock intact")
	near(p,BOG.TEA)
	var m=menu(1);check(available(m)==items,"only selected three actual buttons at sole exchange")
	var shape=p.col.shape.size
	var debit:=0
	for id in items:
		debit+=W.CATALOG[id].price
		check(button_buy(m,id),"actual purchase button "+id)
		m._wardrobe_buttons[id].pressed.emit()
	check(g.gold_for(1)==30-debit and g.wardrobe.equipped_ids(1,p.who)==items,"exact debit and simultaneous three slots")
	check(mounts_ok(p,items) and p.col.shape.size==shape,"native actual weighted mounts incl paired pieces, no physics change")
	if p.who=="belton":
		p.power="gloves";p.cosmetic_wearable.auto_update(p,0.)
		var mounts:Array=p.cosmetic_wearable._mounts
		check(mounts.all(func(n):return n.visible==(n.get_meta("cosmetic_item")!="bog_mud_mitts")),"combat gloves suppress only cosmetic mitts")
		p.power="";p.cosmetic_wearable.auto_update(p,0.)
		check(mounts.all(func(n):return n.visible),"cosmetic mitts restore after power")
	check(items.all(func(id):return g.wardrobe.request(board,g,1,id,"buy")=="already_owned") and g.gold_for(1)==30-debit,"duplicate buys blocked permanently")
	check(g.wardrobe.request(board,g,3,items[0],"buy")=="unavailable" and g.wardrobe.owns(3,BALLOON) and g.gold_for(3)==30,"wrong character rejected, prior private ownership intact")
	var state:Dictionary=g.wardrobe.to_save();g.wardrobe.reset();g.wardrobe.restore(state)
	check(g.wardrobe.equipped_ids(1,p.who)==items and g.wardrobe.owns(3,BALLOON),"multislot state round-trip")
	check(W.validate_view(g.wardrobe.projection(board,1),g.wardrobe.worn(board)) and g.wardrobe.projection(board,1).filter(func(row):return row[0] in items).all(func(row):return row[1] and not row[3]),"owned permanent items not on sale; private view valid")
	# Free removal and re-equip, no gold.
	m._refresh_wardrobe();m._wardrobe_buttons[items[0]].pressed.emit()
	check(g.wardrobe.equipped_ids(1,p.who).size()==2 and g.gold_for(1)==30-debit,"free individual slot removal")
	m._refresh_wardrobe();m._wardrobe_buttons[items[0]].pressed.emit()
	check(g.wardrobe.equipped_ids(1,p.who)==items and g.gold_for(1)==30-debit,"free re-equip")
	m.queue_free()

func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	W=load("res://scripts/cosmetic_wardrobe.gd");BOG=load("res://scripts/bog_retail_sites.gd")
	var g=root.get_node("Game");g.reset()
	var chars=load("res://scripts/characters.gd");chars.set_slug(true)
	# Source-only fixture can load the precise current committed Carl GLB
	# independently of the older import cache, no rig/source edits.
	if OS.get_environment("SNOW_WARDROBE_HERO")=="Carl" and not OS.get_environment("CARL_EXACT_GLB").is_empty():
		var doc:=GLTFDocument.new();var state:=GLTFState.new()
		var err:=doc.append_from_file(OS.get_environment("CARL_EXACT_GLB"),state)
		check(err==OK,"exact current source Carl native GLB decode")
		var model:=doc.generate_scene(state)
		exact_carl=PackedScene.new();check(exact_carl.pack(model)==OK,"native exact Carl source packed in memory")
		exact_carl.take_over_path("res://assets/models/folk/carl.glb");model.free()
	check(chars.ALL.size()==13 and chars.ALL.all(func(row):return bog_items(row.model).size()==3 and bog_items(row.model).all(func(id):return W.assets_present(id))),"all 13 ordinary playable characters exactly 3 genuine Bog choices")
	make_board()
	for i in 5:await physics_frame
	var host_items:Array=bog_items("walter");var guest_items:Array=bog_items("cat_frantic")
	if role=="local":local_checks(g)
	elif role=="host":
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null,120.),"numbered Chef guest admitted")
		var p=board.player(1).pet;var r=board.player(2).pet
		g.restore_wallets({"1":{"gold":30},"2":{"gold":30}})
		near(p,BOG.EXCHANGE);near(r,BOG.EXCHANGE)
		var m=menu(1)
		check(available(m)==host_items,"host Walter three actual controls")
		for id in host_items:m._wardrobe_buttons[id].pressed.emit()
		check(g.gold_for(1)==20 and mounts_ok(p,host_items),"host exact 10g and fitted gear")
		mark("ready")
		check(await wait_for(func():return g.wardrobe.equipped_ids(2,"cat_frantic")==guest_items,90.),"actual guest purchases all three")
		check(g.gold_for(2)==21 and g.gold_for(1)==20 and mounts_ok(r,guest_items) and not g.wardrobe.owns(1,guest_items[0]),"guest debit separate, real host fits ownership and slots")
		check(await wait_for(func():return exists("removed")),"guest independently removes one")
		check(g.wardrobe.equipped_ids(2,"cat_frantic")==guest_items.slice(1) and g.gold_for(2)==21,"free removal private seat")
		mark("done");m.queue_free()
	else:
		check(await wait_for(func():return exists("server"),120.),"host ready")
		check(net.join("127.0.0.1"),"actual ENet join")
		check(await wait_for(func():return net.is_guest() and exists("ready") and row_for(net.guest_wardrobe,guest_items[0]).size()==7 and row_for(net.guest_wardrobe,guest_items[0])[3],90.),"host Chef current three offers")
		check(net.guest_wardrobe.size()==3 and net.guest_wardrobe.all(func(row):return W.CATALOG[row[0]].character=="cat_frantic") and net.guest_worn.get("walter",[])==host_items,"private rows and public host worn IDs")
		var m=menu(1);check(available(m)==guest_items,"actual three guest UI buttons")
		for id in guest_items:
			m._refresh_wardrobe();m._wardrobe_buttons[id].pressed.emit()
			check(await wait_for(func():return row_for(net.guest_wardrobe,id).size()==7 and row_for(net.guest_wardrobe,id)[2]),"host confirms "+id)
		var p=board.player(1).pet
		check(await wait_for(func():return net.guest_worn.get("cat_frantic",[])==guest_items and g.gold_for(2)==21),"remote three fits and exact seat wallet")
		check(mounts_ok(p,guest_items) and not g.wardrobe.owns(2,guest_items[0]),"actual guest meshes without forged authority")
		check(net.request_wardrobe(guest_items[0],"buy") and await wait_for(func():return net.guest_wardrobe_result=="already_owned" and net._wardrobe_serial==net._wardrobe_ack) and g.gold_for(2)==21,"duplicate authenticated request denied")
		m._refresh_wardrobe();m._wardrobe_buttons[guest_items[0]].pressed.emit()
		check(await wait_for(func():return net.guest_worn.get("cat_frantic",[])==guest_items.slice(1)),"individual free slot removal")
		mark("removed");check(await wait_for(func():return exists("done")),"host verifies free removal")
		m.queue_free()
	if role!="local":net.stop()
	print("BOG_FINAL_RETAIL_QA ",role," ",checks-failed,"/",checks);quit(int(failed>0))
