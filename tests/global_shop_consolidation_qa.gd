extends SceneTree
## Actual existing world counters, one physical seller per region.
var board
var good:=0
var bad:=0
var role:String
var plan
var RETAIL
var MAP
var SIG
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
	var areas=[Rect2(-112,-434,53,49),Rect2(-31,-599,49,48),Rect2(-90,-880,55,120),Rect2(22,-527,76,70),Rect2(-123,-515,105,95)]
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
	lv._build_base_paths();lv._build_terrain({});lv._build_lantern({});lv._build_canyon();lv._build_river()
	lv._build_farm({});lv._build_lower_approaches({});lv._build_valley({})
	for node in lv.find_children("*","Node",true,false):
		node.set_process(false);node.set_physics_process(false)
	var high=FlatHigh.new();board.level.add_child(high);board.level.high=high


func build_city():
	var ROCK=load("res://scripts/world/mountain_rock.gd")
	var SKIN=load("res://scripts/land/skin.gd")
	var high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";board.level.high=high;board.level.add_child(high)
	high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
	var land:=Node3D.new();land.name="Land";high.add_child(land);var body=StaticBody3D.new();body.name="Ground";land.add_child(body);body.add_to_group("land")
	var it=high.rock.land();var count:=0;var bounds:Rect2=load("res://scripts/snow_city_plan.gd").BOUNDS
	for q in high.rock.cells:
		var a:AABB=q[0].get_aabb()
		if not bounds.intersects(Rect2(a.position.x,a.position.z,a.size.x,a.size.z)):continue
		SKIN.show(land,body,q,it.skin(),SKIN.CELL*high.rock.step);count+=1
	print("CITY ACTUAL NATIVE CELLS ",count)
	var city=load("res://scripts/world/city_place.gd").new().prepare(high,{});high.add_child(city)
	for node in city.find_children("*","Node",true,false):
		node.set_process(false);node.set_physics_process(false)
	return city

func add_lantern_merchant(name_:String,seller_key:String,calls:String):
	var at:Array=load("res://scripts/world/lantern_yard.gd").seller(seller_key)
	var n=board.folk._add({"name":name_,"role":"keeper","model":"rat","height":.90,"at":at[0],"voice":"rat","face":at[1],"calls":calls,"roam":.12})
	n.set_physics_process(false);return n

func at_actor(p,n):
	p.global_position=n.global_position+Vector3(.30,0,.30);p.power_t+=1.;p.last_interact_t=p.power_t

func buy(g,p,logical:String,product:String,physical:String)->void:
	var n=board.folk.by_name[physical]
	at_actor(p,n)
	var key:String=logical+"::"+product;var ledger=board.folk.shop_stock
	var before:int=g.gold_for(1);var qty:int=ledger.status(key).quantity;var price:int=board.folk.SHOP[product].price
	var sold:bool=board.folk.buy_counter_item(1,logical,product);var back:int=g.gold_for(1)-(before-price)
	# (a lucky charm may turn out lucky there and then: folk.gd's "lucky" gives 2 to 4 back)
	check(sold and (back==0 or product=="charms" and back>=2 and back<=4) and ledger.status(key).quantity==qty-1,logical+" SKU buys only at "+physical+" and charges exact existing stock/price")

func reject_old(g,p,logical:String,product:String)->void:
	var n=board.folk.by_name[logical];at_actor(p,n)
	var before:int=g.gold_for(1);var sales:int=board.folk.sales;var press:Variant=p.get_meta("last_shop_press",-1.)
	n._serve(product)
	check(not board.folk.is_active_counter(n,product) and not board.folk.buy_counter_item(1,logical,product) and g.gold_for(1)==before and board.folk.sales==sales and p.get_meta("last_shop_press",-1.)==press,logical+" no old outlet, press capture or debit")

func fit_sign(id:String,actor)->void:
	var at:Transform3D=SIG.location(id,actor);var space:PhysicsDirectSpaceState3D=board.get_world_3d().direct_space_state
	var fit:Dictionary=SIG.fit_site(space,id,at)
	print("GLOBAL SIGN ",id," origin=",at.origin," fit=",fit)
	check(not fit.is_empty(),id+" supported actual unobstructed physical sign site")

func run():
	role=OS.get_environment("SHOP_REGION")
	plan=load("res://scripts/high_lake_market_plan.gd");RETAIL=load("res://scripts/shop_site_registry.gd");MAP=load("res://scripts/lan_shop_map.gd");SIG=load("res://scripts/cosmetic_shop_signs.gd")
	board=Board.new();root.add_child(board);board.add_child(board.level)
	var city
	if role=="city":city=build_city()
	elif role=="high":build_high()
	else:build_lower()
	board.join(1)
	var fixture:=GDScript.new()
	fixture.source_code="""extends "res://scripts/folk.gd"
func _ready():pass
func _add(def:Dictionary)->Npc:
	var row:=def.duplicate()
	row["stream_visual"]=true
	return super(row)
"""
	assert(fixture.reload()==OK)
	board.folk=fixture.new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	# Actual protected map credit system, never synthetic direct award.
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.set_process(false)
	var piece=board.story._piece(Vector3(120.,10.,-254.));piece.set_meta("map_index",0);board.add_child(piece);board.story.pieces.append(piece);board.story._guest_bear_initialized=true
	board.quest_compass=load("res://scripts/quest_compass.gd").new().setup(board);board.add_child(board.quest_compass)
	if role=="city":
		board.folk.install_snow_city_locals(city)
		var locals=board.folk.get_node("ThreeLanternCityLocals")
		locals._set_awake(true);locals.set_process(false)
	else:
		board.folk._high_lake_sellers()
		if role=="high":
			var camp=load("res://scripts/chick_camp_landform.gd");var cheeks=board.folk._add({"name":"Cheeks","role":"cheeks","model":"cheeks","height":.8,"at":camp.SELL,"voice":"chick","roam":0.})
			board.level.high.add_child(load("res://scripts/chick_camp.gd").new().build(board.level.high,cheeks))
		if role=="lower":
			var granny=board.folk._add({"name":"Granny Ram","role":"ram","model":"ram","height":1.15,"at":Vector3(-.6,2.46,-36.4),"voice":"ram","roam":0.})
			granny.extra["sells"]="charms"
			add_lantern_merchant("Honey Fern","honey","honey")
			add_lantern_merchant("Noodles","noodles","noodles")
	for n in board.folk.all:n.set_physics_process(false)
	for i in 8:await physics_frame
	if role=="high":
		board.folk.install_saddle_folk(board.level.high.get_node("Saddle"))
		for i in 3:await physics_frame
	var g=root.get_node("Game");g.reset();g.add_gold(90,1)
	var p=board.player(1).pet
	var ledger=board.folk.shop_stock
	if role=="lower":
		reject_old(g,p,"Honey Fern","honey")
		buy(g,p,"Honey Fern","honey","Noodles")
		buy(g,p,"Carl","milk","Noodles");buy(g,p,"Belton","gloves","Noodles")
		reject_old(g,p,"Mugsy","market_tea")
		buy(g,p,"Mugsy","market_tea","Pipkin")
		buy(g,p,"Pipkin","market_pickle","Pipkin")
		buy(g,p,"Mittens McSpool","market_wrap","Mittens McSpool")
		fit_sign("lantern_party_balloon",board.folk.by_name["Noodles"])
		fit_sign("walter_cloud_helmet",board.folk.by_name["Pipkin"])
		fit_sign("ralph_squeak_boots",board.folk.by_name["Mittens McSpool"])
		buy(g,p,"Granny Ram","charms","Granny Ram");fit_sign("terrace_shop",board.folk.by_name["Granny Ram"])
	elif role=="high":
		var ren=board.folk.by_name["Wrong-Way Ren"]
		reject_old(g,p,"Tilly Fir","market_chestnut")
		buy(g,p,"Tilly Fir","market_chestnut","Wrong-Way Ren")
		buy(g,p,"Wrong-Way Ren","market_map","Wrong-Way Ren")
		check(board.quest_compass.available_fragments(1)==1,"actual protected map credited to numbered buyer")
		ledger._empty("Tilly Fir::market_chestnut","thief");at_actor(p,ren)
		check(SIG.stolen_state(ledger).high_lake_shop and not board.folk.buy_counter_item(1,"Wrong-Way Ren","market_map") and ledger.status("Wrong-Way Ren::market_map").quantity==3 and not board.folk.buy_counter_item(1,"Wick","market_lantern"),"aliased theft closes whole High Lake store even protected map")
		for i in 180:ledger.advance(1.,true,true)
		buy(g,p,"Wrong-Way Ren","market_map","Wrong-Way Ren")
		buy(g,p,"Juniper","market_slush","Juniper")
		buy(g,p,"Auntie Ginger","market_cider","Auntie Ginger")
		buy(g,p,"Gomez","chestnuts","Auntie Ginger")
		reject_old(g,p,"Cloud Cream Mei","milk")
		buy(g,p,"Cloud Cream Mei","milk","Copper Nose");buy(g,p,"Copper Nose","market_bells","Copper Nose")
		fit_sign("wind_bell_shop",board.folk.by_name["Copper Nose"])
		fit_sign("high_lake_shop",ren);fit_sign("spires_shop",board.folk.by_name["Juniper"]);fit_sign("lantern_pass_shop",board.folk.by_name["Auntie Ginger"])
		buy(g,p,"Cheeks","eggs","Cheeks");fit_sign("boot_camp_shop",board.folk.by_name["Cheeks"])
	else:
		var active=board.folk.by_name[RETAIL.CITY_ACTIVE]
		var loc=board.folk.get_node("ThreeLanternCityLocals")
		var instances:Array=loc.vendors.filter(func(n):return board.folk.is_active_counter(n,"market_map"))
		check(instances.size()==1 and instances[0]==active and active.home.is_equal_approx(city.vendor_spots[0][1]),"exact first authentic city map counter only, no duplicate source names")
		var other:Array=load("res://scripts/snow_city_locals.gd").vendor_rows().filter(func(row):return row[1]!="market_map" and board.folk.by_name.has(row[0]))[0]     # (another keeper of the city's, and what their old counter sold)
		var logical:String=other[0];var product:String=other[1]
		reject_old(g,p,logical,product)
		buy(g,p,logical,product,RETAIL.CITY_ACTIVE)
		buy(g,p,RETAIL.CITY_ACTIVE,"market_map",RETAIL.CITY_ACTIVE)
		check(board.quest_compass.available_fragments(1)==1,"protected city map remains purchasable")
		at_actor(p,active)
		var rows:Array=MAP.nearby(board,p)
		check(rows.any(func(row):return row[1]=="market_map") and rows.size()>3 and rows.size()<=16,"all nearby unique city products incl protected map visible at one counter")
		fit_sign("three_lantern_city_shop",active)
	# Actual audio resources all decode from authorized files; no imitation.
	check(SIG.SHOP_GAGS.size()==3 and SIG.SHOP_GAGS.all(func(path):return SIG.gag_clip(path) is AudioStreamWAV),"all three distinct original local voice choices decode")
	print("GLOBAL_SHOP_QA ",role," ",good,"/",good+bad);quit(int(bad>0))
