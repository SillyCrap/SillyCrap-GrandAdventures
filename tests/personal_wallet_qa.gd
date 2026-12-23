extends SceneTree
## Run with an isolated XDG_DATA_HOME; creates a temporary wallet_test.json save.
var checks:=0
var failed := false
func _initialize():
	call_deferred("run")
func check(ok: bool,msg: String):
	if not ok:
		printerr("WALLET_FAIL ",msg)
		failed = true
	else:
		checks+=1
		print("WALLET_PASS ",msg)
func run():
	var g=root.get_node("Game")
	g.reset()
	g.restore_wallets(null,12,8)
	check(g.gold_for(1)==12 and g.honey_for(1)==8 and g.gold_for(2)==0,"legacy goes once to P1")
	check(not g.spend_gold(1,2) and not g.spend_honey(1,2),"P2 cannot spend P1")
	for i in range(2,6):
		g.add_gold(i,i)
		g.add_honey(i,i)
		check(g.gold_for(i)==i and g.honey_for(i)==i,"seat owns inventory "+str(i))
		check(g.spend_gold(1,i) and g.spend_honey(1,i),"seat spends own "+str(i))
	check(g.gold_for(1)==12 and g.honey_for(1)==8,"P1 stays unchanged")
	var data=JSON.parse_string(JSON.stringify(g.wallet_save({4:1})))
	g.reset()
	g.restore_wallets(data,999,999)
	check(g.gold_for(1)==12 and g.honey_for(1)==8 and g.gold_for(5)==4 and g.honey_for(4)==4,"JSON restore no duplicate legacy credits")
	check(not g.spend_gold(1,0) and not g.spend_honey(1,6),"invalid seat rejected")
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget = true
	root.add_child(main)
	current_scene=main
	for i in 480:
		if main.is_processing() and main.pause!=null and main.quests.props.has("hat"): break
		await process_frame
	main.start(0,0)
	var p1=main.player(1).pet
	var p2=main.join(2,101).pet
	g.restore_wallets({})
	var n=load("res://scripts/props/gold_nugget.gd").new().build(p2.global_position)
	main.add_child(n)
	n._on_body(p2)
	check(g.gold_for(2)==1 and g.gold_for(1)==0,"real P2 nugget credited")
	var d=load("res://scripts/props/honey_drop.gd").new().build(p2.global_position)
	main.add_child(d)
	d._on_body(p2)
	check(g.honey_for(2)==1 and g.honey_for(1)==0,"real P2 drop credited")
	var shop=main.folk.all[0]
	g.add_gold(3,1)
	check(not main.folk.sell_as(shop,"market_pickle",p2) and g.gold_for(1)==3 and g.gold_for(2)==1,"shop denies purchases from another player's wallet")
	check(main.folk.sell_as(shop,"milk",p2) and g.gold_for(1)==3 and g.gold_for(2)==0,"shop debits actual customer")
	var q=main.quests
	var to=main.folk.all[0]
	q._finish("hat",p2,to)
	check(g.gold_for(2)>0 and g.gold_for(1)==3,"quest reward paid to finisher")
	for slot in range(3,6):
		var p=main.join(slot,100+slot).pet
		g.add_gold(slot,g.wallet_owner(p))
		g.add_honey(slot,g.wallet_owner(p))
	var before=g.wallet_save()
	var save=load("res://scripts/save_game.gd")
	check(save.save(main,"user://wallet_test.json"),"real SaveGame stores personal inventory")
	g.restore_wallets({})
	check(save.load_into(main,"user://wallet_test.json") and g.wallet_save()==before,"real SaveGame restores five wallets")
	g.restore_wallets({})
	g.add_honey(5,50)
	var leaving = main.player(5)
	leaving.leaving = true
	main.story.hunger = 3
	main.story.pots_t = 0
	main.story._honey_supply(0.01)
	check(main.story.pots_t == 6.0 and g.honey_for(5)==50,"departing wallet does not suppress bear emergency honey")
	main.story.pots_t = 0
	g.add_honey(2,3)
	main.story._honey_supply(0.01)
	check(main.story.pots_t < 0 and g.honey_for(2)==3,"live wallet satisfies bear emergency guard without spending")
	print("WALLET_FINISH ",checks)
	quit(1 if failed else 0)
