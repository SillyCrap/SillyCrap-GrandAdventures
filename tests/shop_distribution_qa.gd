extends SceneTree
## Scoped actual lower and upper world merchant anchors, real host wallet and sale.
var board
var good:=0
var bad:=0
var role:String
var plan
var stock
var wardrobe
class FlatHigh:
	extends Node3D
	func land_face_y(_x:float,_z:float)->float:return 0.
class Level:
	extends Node3D
	var ice
	var high:Node3D
	var campfires:Array=[]
	var mine
	var snow_ground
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
func check(ok:bool,label:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)

func build_high():
	var ROCK=load("res://scripts/world/mountain_rock.gd")
	var SKIN=load("res://scripts/land/skin.gd")
	var DRESS=load("res://scripts/land/dress.gd")
	var areas=[Rect2(-112,-434,53,49),Rect2(-31,-599,49,48),Rect2(-90,-880,55,120)]
	var high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";board.level.high=high;board.level.add_child(high)
	high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
	var land:=Node3D.new();land.name="Land";high.add_child(land);var body=StaticBody3D.new();body.name="Ground";land.add_child(body);body.add_to_group("land")
	var it=high.rock.land();var count=0
	for q in high.rock.cells:
		var a:AABB=q[0].get_aabb()
		var rect=Rect2(a.position.x,a.position.z,a.size.x,a.size.z)
		if not areas.any(func(r):return r.intersects(rect)):continue
		SKIN.show(land,body,q,it.skin(),SKIN.CELL*high.rock.step);count+=1
	var things=DRESS.make_things(it,land)
	for k in DRESS.chosen(it):
		if k.get("near",false) or not high.rock.strewn.has(k.name):continue
		var paint=DRESS.material(it,k)
		for q in high.rock.strewn[k.name]:
			if not q[2].any(func(row):return areas.any(func(r):return r.grow(12).has_point(Vector2(row[0].origin.x,row[0].origin.z)))):continue
			DRESS.put_batch(it,land,things,k,q,paint)
	print("MOUNT ",count," native terrain cells ",things.list.size()," scatter")
	var saddle:Node3D=load("res://scripts/world/saddle_place.gd").new();high.add_child(saddle);saddle.build(null,true,high)      # (Lantern Pass and Wind-Bell, as they are now)
	var spires=load("res://scripts/penguin_town_first_pass.gd").new().build(high);high.add_child(spires)
	# Existing unrelocated High Lake market remains real geography.
	var adventure:=Node3D.new();adventure.name="HighLakeAdventure";high.add_child(adventure)
	adventure.add_child(load("res://scripts/props/high_lake_shops.gd").new().build(high))
	for node in high.find_children("*","Node",true,false):
		node.set_process(false);node.set_physics_process(false)

func build_lower():
	var lv=load("res://scripts/level.gd").new();lv.name="ActualLowerRegion";board.add_child(lv)
	lv._build_base_paths();lv._build_terrain({});lv._build_lantern({});lv._build_river()
	lv._build_farm({});lv._build_lower_approaches({});lv._build_valley({})
	for node in lv.find_children("*","Node",true,false):
		node.set_process(false);node.set_physics_process(false)
	var high=FlatHigh.new();board.level.add_child(high);board.level.high=high

func run():
	plan=load("res://scripts/high_lake_market_plan.gd")
	stock=load("res://scripts/shop_stock.gd")
	wardrobe=load("res://scripts/cosmetic_wardrobe.gd")
	role=OS.get_environment("SHOP_REGION")
	board=Board.new();root.add_child(board);board.add_child(board.level)
	if role=="high":build_high()
	else:build_lower()
	board.join(1);board.join(2);board.join(3)
	var fixture:=GDScript.new()
	fixture.source_code="""extends "res://scripts/folk.gd"
func _ready():pass
"""
	assert(fixture.reload()==OK)
	board.folk=fixture.new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	board.folk._high_lake_sellers();board.folk._high_lake_sellers()
	for n in board.folk.all:n.set_physics_process(false)
	for i in 8:await physics_frame
	var expected:int=plan.VENDORS.size() if role=="high" else plan.RELOCATED.size()
	check(board.folk.all.size()==expected and board.folk.by_name.size()==expected,"existing vendor IDs enrolled once, no clones")
	var ledger=board.folk.shop_stock
	check(ledger._catalog.has("Wrong-Way Ren::market_map") and not ledger._catalog["Wrong-Way Ren::market_map"].stealable,"protected paid map stock unchanged")
	check(ledger._catalog.has("Pipkin::walter_cloud_helmet") and ledger._catalog.has("Mittens McSpool::ralph_squeak_boots"),"unchanged wearable stock keys")
	var g=root.get_node("Game");g.reset();g.add_gold(90,1);g.add_gold(90,2);g.add_gold(90,3)
	var space:PhysicsDirectSpaceState3D=board.get_world_3d().direct_space_state
	var ran:=0
	for j in plan.VENDORS.size():
		var spec:Array=plan.VENDORS[j];var name_:String=spec[0];var site:Dictionary=plan.vendor_site(j)
		if not plan.RELOCATED.has(name_):continue
		if (site.seller.y>50.)!=(role=="high"):continue
		var n=board.folk.by_name[name_];var slot:int=2 if name_=="Pipkin" else 3 if name_=="Mittens McSpool" else 1
		var p=board.player(slot).pet
		for other in board.all_pets():other.global_position=Vector3(300,30,-1000)
		var buyer:Vector3=site.customer
		var seller_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(site.seller+Vector3.UP*.6,site.seller-Vector3.UP*.8,1))
		var buyer_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(buyer+Vector3.UP*.6,buyer-Vector3.UP*.8,1))
		check(not seller_hit.is_empty() and absf(seller_hit.position.y-site.seller.y)<.07 and not buyer_hit.is_empty() and absf(buyer_hit.position.y-buyer.y)<.07,name_+" existing native seller and buyer support")
		p.global_position=buyer+Vector3.UP*.04;p.last_interact_t=-100.
		n.set_physics_process(true)
		for i in 30:await physics_frame
		var physical:String=load("res://scripts/shop_site_registry.gd").active_seller(name_)
		var cashier=board.folk.by_name[physical]
		var price:int=board.folk.SHOP[spec[3]].price;var count:int=board.folk.sales;var before:int=g.gold_for(slot);var key:String=stock.item_key(name_,spec[3]);var qty:int=ledger.status(key).quantity
		check(n.global_position.distance_to(site.seller)<.35 and n.is_on_floor() and n.collision_layer==0 and n.has_visual(),name_+" original rig grounded, nonblocking")
		if physical!=name_:
			check(not board.folk.buy_counter_item(slot,name_,spec[3]),name_+" old physical outlet no checkout")
			p.global_position=cashier.global_position+Vector3(.6,0,0)
		check(board.folk.buy_counter_item(slot,name_,spec[3]) and board.folk.sales==count+1 and g.gold_for(slot)==before-price and ledger.status(key).quantity==qty-1,name_+" consolidated real SKU purchase deducts exact price and stock")
		if name_ in ["Pipkin","Mittens McSpool"]:
			var id:String="walter_cloud_helmet" if name_=="Pipkin" else "ralph_squeak_boots"
			var old:Vector3=plan.seller(plan.MARKET_SELLERS[j]);old.y=plan.DECK_Y
			p.global_position=old
			check(g.wardrobe.request(board,g,slot,id,"buy")=="too_far",name_+" old porch no longer retails wearable")
			p.global_position=buyer+Vector3.UP*.04
			check(g.wardrobe.request(board,g,slot,id,"buy")=="ok" and g.wardrobe.owns(slot,id),name_+" new physical location buys wearable")
		n.set_physics_process(false);ran+=1
	check(ran==(2 if role=="high" else 3),"all surveyed destinations in this scope exercised")
	print("SHOP_DISTRIBUTION_QA ",role," ",good,"/",good+bad);quit(int(bad>0))
