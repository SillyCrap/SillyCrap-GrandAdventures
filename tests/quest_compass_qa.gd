extends SceneTree

func _initialize() -> void:
	call_deferred("run")

var checks := 0
func need(ok: bool, label: String) -> bool:
	if not ok:
		printerr("COMPASS_FAIL ", label)
		quit(1)
	else:
		checks += 1
		print("COMPASS_PASS ", label)
	return ok

func direction(c, slot: int, target: Node3D) -> bool:
	c._process(.016)
	var m: Node3D = c._markers[slot]
	var n: Node3D = m.get_node("Needle")
	return m.visible and (-n.global_transform.basis.z).dot((target.global_position - n.global_position).normalized()) > .98

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	for i in 480:
		if game.is_processing() and game.pause != null and game.quests.props.has("hat") and is_instance_valid(game.quests.rocco_job.cache):
			break
		await process_frame
	game.start(0,0)
	var c = game.quest_compass
	var p = game.player(1).pet
	var q = game.quests
	var r = q.rocco_job
	if not need(game.story.found == 0 and not c.can_track(1,"story") and not c.select_quest(1,"story"),"zero fragments blocks tracker"): return
	game.story._take(game.story.pieces[0],p)
	if not need(game.story.found == 1 and not c.can_track(1,"story") and c.available_fragments() == 0,"real permanent story scrap does not award usable travel paper"): return
	# Use the real vendor transaction callback as this tracker fixture. The
	# independent map_shop_purchase_qa drives authenticated payment/stock.
	c.credit_purchase(1)
	if not need(c.can_track(1,"story") and not c.can_track(1,"hat") and c.available_fragments() == 1,"purchased fragment unlocks active story only"): return
	var bits: int = game.story.save_map()
	var gold: int = root.get_node("Game").gold
	if not need(c.select_quest(1,"story") and direction(c,1,c._target(1,"story")),"physical torn map points at real remaining scrap"): return
	if not need(c.available_fragments()==0 and c.selected_quest(1)=="story" and not c.can_track(1,"story") and c.select_quest(1,"story"),"spent one; same selection idempotent; tracking continues at zero stock"): return
	if not need(c.available_fragments()==0 and not c.select_quest(1,"hat"),"invalid choice cannot spend or switch"): return
	var m: Node3D = c._markers[1]
	var before: Vector3 = m.global_position
	p.global_position += Vector3(2,0,1)
	c._process(.016)
	if not need(m.global_position.distance_to(before)>1.9,"marker follows moved actual player"): return
	p.menu_input_blocked = true
	c._process(.016)
	if not need(not m.visible and c.selected_quest(1)=="story","map hidden while pause owner uses menu"): return
	p.menu_input_blocked = false
	if not need(c._pickups.is_empty() and c.find_children("TravelFragment_*","",true,false).is_empty(),"no free travel paper spawns near towns"): return
	var p2 = game.join(2,101).pet
	c.credit_purchase(1)
	if not need(c.available_fragments(1)==1 and c.available_fragments(2)==0 and not c.select_quest(2,"story"),"P2 cannot spend P1's purchased fragment"): return
	game.story._take(game.story.pieces[0],p2)
	bits = game.story.save_map()
	if not need(game.story.found==2 and c.available_fragments(1)==1 and c.available_fragments(2)==0,"second permanent story discovery is shared but never awards travel paper"): return
	for i in 4:
		c.credit_purchase(2)
	if not need(c.available_fragments(2)==4 and c.available_fragments(1)==1,"P2's purchased stock is independent"): return
	q._take("delivery",p2,game.folk.by_name.get("Innkeeper Bo"))
	q._take("hat",p2,game.folk.by_name.get("Old Wen"))
	for i in 256:
		if r.offer_available():break
		q.schedule._seed=i+1
	r._talk(p2)
	if not need(c.select_quest(2,"delivery") and direction(c,2,game.folk.by_name.get("Abbot Gyal")) and c.selected_quest(1)=="story","second local player separately points at accepted delivery"): return
	if not need(c.select_quest(2,"hat") and direction(c,2,q.props["hat"]),"hat quest points to physical hat"): return
	p2.global_position = q.props["hat"].global_position
	for i in 4: q._process(.65)
	if not need(q.hat_recovered and direction(c,2,game.folk.by_name.get("Old Wen")),"hat recovery retargets actual giver"): return
	if not need(c.select_quest(2,"rocco") and direction(c,2,r.cache),"Rocco points to actual clapper cache"): return
	r._pickup(p2)
	if not need(direction(c,2,r.referee),"Rocco recovery retargets actual referee"): return
	for slot in [3,4,5]:
		game.join(slot,100+slot)
		c.credit_purchase(slot)
		if not need(c.available_fragments(slot)==1 and c.select_quest(slot,"story") and direction(c,slot,c._target(slot,"story")),"local seat %d tracks independently" % slot): return
	if not need(c._pickups.is_empty() and c._markers.size()==5 and c.selected_quest(2)=="rocco","all five local seats have separate world markers"): return
	c.clear_quest(3)
	if not need(c.selected_quest(3)=="" and c.selected_quest(1)=="story" and c.selected_quest(4)=="story","put-away only clears owning seat"): return
	p.fainted = true
	c._process(.016)
	if not need(not m.visible,"fainted actor hidden"): return
	p.fainted = false
	c._process(.016)
	if not need(m.visible and c.selected_quest(1)=="story","revived player resumes selected compass"): return
	game.player(5).leaving=true
	c._process(.016)
	if not need(c.selected_quest(5)=="" and not c._markers.has(5),"departing player's marker removed"): return
	if not need(game.story.save_map()==bits and root.get_node("Game").gold==gold,"tracking does not mutate map bits or rewards"): return
	var stock: int = c.available_fragments(1)
	var stock2: int = c.available_fragments(2)
	if not need(stock==1 and stock2==1 and c.available_fragments(3)==0 and c.available_fragments(4)==0 and c.available_fragments(5)==0,"each selection spent only its owner’s inventory, no refund"): return
	var saver: Script = load("res://scripts/save_game.gd")
	if not need(saver.save(game), "save real campaign inventory"): return
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	if not need(data.quest_compass_inventory.stocks.get("1")==stock and data.quest_compass_inventory.stocks.get("2")==stock2 and data.quest_compass_inventory.collected.is_empty() and data.quest_compass_inventory.purchase_only and data.quest_compass_inventory.tracked.get("1")=="story","save has paid active guide and purchase-only policy"): return
	if not need(saver.load_into(game), "reopen saved campaign"): return
	c._process(.016)
	if not need(c.available_fragments(1)==stock and c.available_fragments(2)==stock2 and c.selected_quest(1)=="story" and c._pickups.is_empty(),"reopen no extra fragments or second charge; paid tracker persists"): return
	c.restore({"stock": 1, "credited": 3, "collected": [], "tracked": {}},3)
	if not need(c.available_fragments(1)==1 and c.available_fragments(2)==0, "previous shared stock migrates only to primary seat"): return
	var legacy: Dictionary = c.to_save()
	c.restore(legacy,7)
	if not need(c.available_fragments(1)==1 and c._credited==3, "grandfathered usable stock persists without crediting new permanent discoveries"): return
	c.restore(null,3)
	if not need(c.available_fragments(1)==0 and c.available_fragments(2)==0, "older story-only save does not mint travel paper"): return
	var migrated: Dictionary = c.to_save()
	c.restore(migrated,3)
	if not need(c.available_fragments(1)==0 and c.available_fragments(2)==0, "migrated story-only stock stays zero across another reopen"): return
	game.guest=true
	c._process(.016)
	if not need(c._selected.is_empty() and c._markers.is_empty(),"guest cannot reveal markers from host objectives"): return
	print("QUEST_COMPASS_QA_PASS ",checks)
	quit(0)
