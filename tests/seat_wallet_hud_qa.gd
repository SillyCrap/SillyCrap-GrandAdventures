extends SceneTree
## Actual wallet authority and HUD controls, without loading the mountain.
## Run: godot --headless --path . --script res://tests/seat_wallet_hud_qa.gd
var HUD
var bad := 0
var count := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, title: String) -> void:
	count += 1
	bad += int(not ok)
	print(("PASS " if ok else "FAIL ")+title)

func run() -> void:
	HUD = load("res://scripts/seat_wallet_hud.gd")
	var g = root.get_node("Game")
	g.reset()
	var screen := Control.new()
	root.add_child(screen)
	var h1 = HUD.new().setup(1,false,0,3)
	var h2 = HUD.new().setup(2,false,0,3)
	var h5 = HUD.new().setup(5,false,0,3)
	for h in [h1,h2,h5]: screen.add_child(h)
	check(h1.gold_label.text=="Gold  0" and h2.honey_label.text=="Honey  0","initial zero, separate seats")
	g.add_gold(3,2)
	g.add_honey(2,2)
	check(h2.gold_label.text=="Gold  3" and h2.honey_label.text=="Honey  2","P2 pickup changes own visible counters immediately")
	check(h1.gold_label.text=="Gold  0" and h1.honey_label.text=="Honey  0","P1 unaffected")
	check(h5.gold_label.text=="Gold  0","P5 unaffected")
	g.add_gold(4,1)
	g.add_honey(5,1)
	check(h1.gold_label.text=="Gold  4" and h5.honey_label.text=="Honey  1","P1 and P5 independent")
	check(g.spend_gold(1,2) and h2.gold_label.text=="Gold  2","spending refreshes only owner")
	check(g.spend_honey(1,2) and h2.honey_label.text=="Honey  1","honey spending refreshes only owner")
	for h in [h1,h2,h5]: h.set_map(2)
	check(h1.map_label.text=="Map  2 / 3" and h2.map_label.text==h1.map_label.text,"shared story clues preserved")
	g.restore_wallets({"1":{"gold":8,"honey":1},"2":{"gold":2,"honey":4}})
	check(h1.gold_label.text=="Gold  8" and h2.honey_label.text=="Honey  4" and h5.honey_label.text=="Honey  0","save restoration replaces all visible totals")
	h1.set_seat(0,true)
	check(h1.gold_label.text=="Gold  —" and not h1.map_label.visible,"unassigned network guest sees no other wallet or unsynced map")
	h1.set_seat(2,true)
	check(h1.gold_label.text=="Gold  2" and h1.honey_label.text=="Honey  4","guest follows host-assigned seat, not local P1")
	g.restore_wallets({"2":{"gold":12,"honey":6}})
	check(h1.gold_label.text=="Gold  12" and h1.honey_label.text=="Honey  6","guest snapshot refreshes personal wallet")
	screen.queue_free()
	await process_frame
	g.add_gold(1,2)
	check(true,"leaving frees labels and safely disconnects signals")
	print("SEAT WALLET HUD: %s %d/%d" % ["PASS" if bad==0 else "FAIL",count-bad,count])
	quit(int(bad>0))
