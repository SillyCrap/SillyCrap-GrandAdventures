extends SceneTree
## Real game shop purchase and SaveGame roundtrip. Run in isolated user data.
var checks := 0
var failed := false
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	if ok:
		checks += 1
		print("SHOP_LIVE_PASS ",label)
	else:
		failed = true
		printerr("SHOP_LIVE_FAIL ",label)
func advance(ledger, seconds: int) -> Array:
	var found := []
	for i in seconds:
		found.append_array(ledger.advance(1.0,true,true))
	return found
func run() -> void:
	var m = load("res://scenes/main.tscn").instantiate()
	m.force_mobile_budget = true
	root.add_child(m)
	current_scene = m
	for i in 600:
		if m.is_processing() and m.pause != null and m.folk.by_name.has("Mugsy"): break
		await process_frame
	var mugsy = m.folk.by_name.get("Pipkin")
	if not is_instance_valid(mugsy):
		printerr("SHOP_LIVE_FAIL actual vendor missing")
		quit(1)
		return
	m.start(0,0)
	var p1 = m.player(1).pet
	var p2 = m.join(2,101).pet
	var g = root.get_node("Game")
	g.restore_wallets({})
	g.add_gold(10,1)
	g.add_gold(10,2)
	m.folk.set_process(false)
	var ledger = m.folk.shop_stock
	var id := "Mugsy::market_tea"
	check(ledger._catalog.has("Carl::milk") and ledger._catalog.has("Wrong-Way Ren::market_map") and ledger.status(id).quantity==6,"existing physical vendors plus city map stalls")
	check(not m.folk.buy_counter_item(2,"Mugsy","market_tea") and g.gold_for(2)==10,"remote sale denied")
	p2.global_position = mugsy.global_position + Vector3(.5,0,0)
	check(m.folk.buy_counter_item(2,"Mugsy","market_tea") and g.gold_for(1)==10 and g.gold_for(2)==9 and ledger.status(id).quantity==5,"actual explicit SKU buys mug from P2 at consolidated Pipkin")
	var former=m.folk.by_name.get("Mugsy")
	p2.global_position=former.global_position+Vector3(.5,0,0)
	p2.power_t+=1.;p2.last_interact_t=p2.power_t
	former._serve("market_tea")
	check(g.gold_for(2)==9 and ledger.status(id).quantity==5,"former merchant cannot capture or sell via fresh B")
	p2.global_position=mugsy.global_position+Vector3(.5,0,0)
	g.spend_gold(9,2)
	check(not m.folk.buy_counter_item(2,"Mugsy","market_tea") and ledger.status(id).quantity==5,"no money does not consume stock")
	g.add_gold(20,2)
	for i in 5:
		check(m.folk.buy_counter_item(2,"Mugsy","market_tea"),"buy remaining mug "+str(i))
	check(ledger.status(id).quantity==0 and ledger.status(id).cause=="sold_out" and ledger.status(id).seconds==180,"normal sellout starts fixed restock")
	check(not m.folk.buy_counter_item(2,"Mugsy","market_tea") and g.gold_for(2)==15,"sold out cannot charge")
	advance(ledger,180)
	check(ledger.status(id).quantity==6,"normal stock restores")
	var rows: Dictionary = ledger._catalog.duplicate(true)
	var candidates:Array=[]
	for k in rows:
		if rows[k].stealable:candidates.append(k)
	candidates.sort()
	var chosen_seed:=1
	for seed_ in range(1,10000):
		ledger.configure(rows,seed_,100)
		if candidates[ledger._roll(1,"choice")%candidates.size()]==id:
			chosen_seed=seed_;break
	ledger.configure(rows,chosen_seed,100)
	var stolen = advance(ledger,300)
	check(stolen.size()==1,"only one item stolen even across all stores")
	if stolen.size()!=1:
		quit(1)
		return
	var target: String = stolen[0]
	var row: Dictionary = rows[target]
	var keeper = m.folk.by_name.get(load("res://scripts/shop_site_registry.gd").active_seller(row.shop))
	if not is_instance_valid(keeper):
		printerr("SHOP_LIVE_FAIL missing stolen-item vendor")
		quit(1)
		return
	var others := true
	for k in rows:
		if k != target and ledger.status(k).quantity != rows[k].capacity: others = false
	check(others and rows[target].stealable and ledger.status(target).quantity==0,"other items and protected goods unchanged")
	p2.global_position=keeper.global_position+Vector3(.5,0,0)
	var balance: int = g.gold_for(2)
	check("Thief Cat" in m.folk.shop_pitch(keeper,row.item,row.shop) and not m.folk.buy_counter_item(2,row.shop,row.item) and g.gold_for(2)==balance,"stolen item explains stockout, no charge")
	advance(ledger,50)
	var save = load("res://scripts/save_game.gd")
	check(save.save(m,"user://shop_stock_qa.json"),"real save with theft in progress")
	ledger.configure(rows,1,0)
	check(save.load_into(m,"user://shop_stock_qa.json") and ledger.status(target).cause=="thief" and ledger.status(target).seconds==130,"real load preserves item and exact remaining timer")
	advance(ledger,130)
	check(ledger.status(target).quantity==row.capacity,"stolen item fully replenished")
	p2.global_position=keeper.global_position+Vector3(.5,0,0)
	check(m.folk.buy_counter_item(2,row.shop,row.item) and g.gold_for(2)==balance-row.price,"replenished item can be purchased")
	print("SHOP_LIVE_FINISH ",checks)
	quit(1 if failed else 0)
