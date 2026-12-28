extends SceneTree
## Real authored NPC purchases, stock, seat wallets, actual SaveGame and guide.
var checks := 0
var failed := false
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> bool:
	if ok:
		checks += 1
		print("MAP_SHOP_PASS ",label)
	else:
		failed = true
		printerr("MAP_SHOP_FAIL ",label)
	return ok
func advance(ledger, seconds: int) -> Array:
	var found := []
	for i in seconds: found.append_array(ledger.advance(1.0,true,true))
	return found
func buy(keeper, customer) -> void:
	customer.power_t += 1.0
	customer.last_interact_t = customer.power_t
	keeper._serve("market_map")
func point(compass, slot: int, id: String) -> bool:
	compass._process(.016)
	var marker = compass._markers.get(slot)
	if not is_instance_valid(marker):return false
	var needle: Node3D = marker.get_node("Needle")
	var target: Vector3 = compass.target_position(slot,id)
	return marker.visible and target.is_finite() and (-needle.global_transform.basis.z).dot((target-needle.global_position).normalized())>.98
func run() -> void:
	var m = load("res://scenes/main.tscn").instantiate()
	m.force_mobile_budget = true
	root.add_child(m)
	current_scene=m
	for i in 900:
		if m.is_processing() and m.pause != null and m.folk.by_name.has("Wrong-Way Ren"): break
		await process_frame
	var vendor = m.folk.by_name.get("Wrong-Way Ren")
	if not check(is_instance_valid(vendor),"authored High Lake merchant"):
		quit(1);return
	m.start(0,0)
	var p1=m.player(1).pet
	var p2=m.join(2,101).pet
	var g=root.get_node("Game")
	var compass=m.quest_compass
	var ledger=m.folk.shop_stock
	m.folk.set_process(false)
	g.restore_wallets({})
	g.add_gold(20,2)
	var id := "Wrong-Way Ren::market_map"
	var city_names: Array = load("res://scripts/snow_city_locals.gd").map_vendor_names()
	print("MAP_CITY_SELLERS ",city_names)
	if not check(city_names.size()>0,"city map vendor catalog derived from authored lots"):
		quit(1);return
	var city_id: String = city_names[0]+"::market_map"
	var city_vendor=m.folk.by_name.get(city_names[0])
	if not check(is_instance_valid(city_vendor),"authored Mountain Paper & Ink counter"):
		quit(1);return
	check(ledger.status(id).quantity==4 and not ledger._catalog[id].stealable and ledger.status(city_id).quantity==4 and not ledger._catalog[city_id].stealable,"both existing map stores are protected at 2 gold")
	check(ledger._catalog[id].price==2 and ledger._catalog[city_id].price==2 and m.story.save_map()==0 and compass.available_fragments(2)==0,"new campaign has no discovery or usable credit")
	check(compass._pickups.is_empty() and compass.find_children("TravelFragment_*","",true,false).is_empty(),"no free travel paper appears at town anchors")
	check(not m.folk.sell_as(vendor,"market_map",p2) and g.gold_for(2)==20,"remote purchase denied")
	p2.global_position=vendor.global_position+Vector3(.5,0,0)
	m.guest=true
	check(not m.folk.sell_as(vendor,"market_map",p2) and ledger.status(id).quantity==4,"guest cannot buy")
	m.guest=false
	p2.fainted=true
	check(not m.folk.sell_as(vendor,"market_map",p2) and g.gold_for(2)==20,"fainted buyer denied")
	p2.fainted=false
	p1.global_position=vendor.global_position+Vector3(.25,0,0)
	check(not m.folk.sell_as(m.folk.by_name["Rusty"],"market_map",p2),"non-map vendor no fallback")
	buy(vendor,p2)
	check(compass.available_fragments(2)==1 and compass.available_fragments(1)==0 and g.gold_for(2)==18 and ledger.status(id).quantity==3,"actual fresh B buys one fragment for P2 despite idle P1 closer")
	vendor._serve("market_map")
	check(compass.available_fragments(2)==1 and g.gold_for(2)==18 and ledger.status(id).quantity==3,"same press cannot buy twice")
	check(m.story.save_map()==0 and compass._collected.is_empty() and compass._credited==0,"purchase never grants story discoveries")
	check(compass.can_track(2,"story") and not compass.can_track(1,"story") and compass.select_quest(2,"story") and point(compass,2,"story"),"purchased fragment selects actual physical guide")
	check(compass.available_fragments(2)==0 and compass.select_quest(2,"story"),"selection consumes exactly one without repeat charge")
	for i in 3:buy(vendor,p2)
	check(compass.available_fragments(2)==3 and ledger.status(id).quantity==0 and ledger.status(id).seconds==180 and g.gold_for(2)==12,"normal 4-fragment stockout starts fixed timer")
	buy(vendor,p2)
	check(compass.available_fragments(2)==3 and g.gold_for(2)==12,"sold out cannot charge or mint")
	advance(ledger,180)
	check(ledger.status(id).quantity==4,"map restocks on existing clock")
	g.spend_gold(12,2)
	buy(vendor,p2)
	check(compass.available_fragments(2)==3 and ledger.status(id).quantity==4,"failed spend does not consume stock or award a fragment")
	g.add_gold(20,2)
	for i in 2:buy(vendor,p2)
	check(compass.available_fragments(2)==5 and g.gold_for(2)==16,"repurchase beyond exhausted finite story inventory")
	# Existing stock migration retains timer for all previous vendors.
	var old: Dictionary=ledger.to_save()
	old.state.erase(city_id)
	var reference: Dictionary=ledger.status(id)
	m.folk.restore_shop_stock(old)
	check(ledger.status(id)==reference and ledger.status(city_id).quantity==4,"old shop save gains city map stock without resetting Ren")
	# Move the local buyer to the existing city storefront and wake through
	# its actual proximity policy. No synthetic seller or inventory grant.
	p2.global_position=city_vendor.global_position+Vector3(.5,0,0)
	var locals=m.folk.get_node("ThreeLanternCityLocals")
	locals._process(1.0)
	check(city_vendor.visible and locals.awake,"actual city seller wakes for nearby resident")
	buy(city_vendor,p2)
	check(compass.available_fragments(2)==6 and g.gold_for(2)==14 and ledger.status(city_id).quantity==3,"city counter gives same usable fragment")
	# Another local buyer remains strictly independent.
	p1.global_position=city_vendor.global_position+Vector3(.40,0,0)
	p2.global_position+=Vector3(5,0,0)
	g.add_gold(2,1)
	buy(city_vendor,p1)
	check(compass.available_fragments(1)==1 and compass.available_fragments(2)==6 and g.gold_for(1)==0,"P1 purchased credit independently")
	var before_story2: int=compass.available_fragments(2)
	m.story._take(m.story.pieces[0],p2)
	check(m.story.found==1 and compass.available_fragments(2)==before_story2 and compass._credited==0,"real story discovery never awards a consumable map")
	var bits: int=m.story.save_map()
	var saver=load("res://scripts/save_game.gd")
	check(saver.save(m,"user://map-shop-purchase.json"),"real save")
	var data=JSON.parse_string(FileAccess.get_file_as_string("user://map-shop-purchase.json"))
	check(data.quest_compass_inventory.purchased["1"]==1 and data.quest_compass_inventory.purchased["2"]==7 and data.quest_compass_inventory.stocks["2"]==6 and data.quest_compass_inventory.tracked["2"]=="story" and data.quest_compass_inventory.purchase_only,"save records lifetime paid credits and spent guide independently")
	check(saver.load_into(m,"user://map-shop-purchase.json"),"real load")
	check(compass.available_fragments(1)==1 and compass.available_fragments(2)==6 and compass.saved_quest(2)=="story" and g.gold_for(2)==14 and ledger.status(city_id).quantity==2 and ledger.status(id).quantity==2,"load preserves both stores, gold, inventory and paid selection")
	check(m.story.save_map()==bits and compass._collected.is_empty() and compass._credited==0 and compass.find_children("TravelFragment_*","",true,false).is_empty(),"permanent story progress survives but no free pickup returns after save/load")
	var clean: Dictionary=compass.to_save()
	var forged=clean.duplicate(true)
	forged.stocks["1"]=7
	forged.stocks["2"]=7
	compass.restore(forged,bits)
	check(compass.available_fragments(1)==1 and compass.available_fragments(2)==7,"restore bounds each seat by its own purchased credits absent world pickups")
	compass.restore(clean,bits)
	# Theft rolls retain protected items.
	var rows: Dictionary=ledger._catalog.duplicate(true)
	ledger.configure(rows,735,100)
	var theft=advance(ledger,300)
	check(theft.size()==1 and theft[0]!=id and theft[0]!=city_id and ledger.status(id).quantity==4 and ledger.status(city_id).quantity==4,"Thief Cat leaves maps protected")
	print("MAP_SHOP_FINISH ",checks)
	quit(1 if failed else 0)
