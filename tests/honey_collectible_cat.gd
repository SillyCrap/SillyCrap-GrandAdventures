extends SceneTree


func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> bool:
	if not ok:
		printerr("HONEY ROUNDTRIP FAIL ",reason)
		quit(1)
	return ok

func run() -> void:
	var save_cls = load("res://scripts/save_game.gd")
	var scene = load("res://scenes/main.tscn").instantiate()
	scene.force_mobile_budget=true
	root.add_child(scene)
	current_scene = scene
	for i in 500:
		if scene.pause != null and scene.is_processing(): break
		await process_frame
	if not check(scene.pause!=null and scene.level!=null,"Build actual Main"):return
	scene.start(0,0)
	var player = scene.player(1).pet
	var g = root.get_node("Game")
	var pots := get_nodes_in_group("honey")
	if not check(pots.size()>2, "authored pots available in level"):return
	var pot: Node = pots[0]
	var id: String = pot.collectible_id
	var site: Vector3 = pot.authored_site
	var host = pot.get_parent()
	var cat: Node
	for npc in get_nodes_in_group("folk"):
		if npc.get("role") == "cat":
			cat=npc
			break
	if not check(cat!=null,"actual thief cat present"):return
	cat.global_position=pot.global_position
	cat.extra["mark"]=pot
	cat.extra["mark_until"]=cat.clock+10.0
	cat._cat()
	if not check(pot.is_queued_for_deletion() and cat.extra.get("carrying")==true and cat.extra.get("stolen_authored_honey")==id and g.honey==0,"native NPC took authored honey"):return
	var path: String = "user://cat-honey-test.json"
	if not check(save_cls.save(scene,path),"save during ongoing chase"):return
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(doc.honey_collectibles_v2[id] is Array and doc.honey==0,"cat's finite cargo persisted without already crediting it"):return
	cat._drop_honey()
	var drop = get_first_node_in_group("authored_honey_drop")
	if not check(drop!=null and drop.collectible_id==id,"bonked thief releases same finite collectible ID"):return
	drop.queue_free()
	await process_frame
	var mirror = load("res://scripts/props/honey.gd").new().build(site)
	host.add_child(mirror)
	if not check(save_cls.load_into(scene,path) and mirror.is_queued_for_deletion(),"reopened chase returns one loose drop, not a second pot"):return
	var recovered = get_first_node_in_group("authored_honey_drop")
	recovered._on_body(player)
	if not check(g.honey==1,"one recovered honey"):return
	cat.global_position=player.global_position
	cat.extra["mark"]=player
	cat.extra["mark_until"]=cat.clock+10.0
	cat._cat()
	if not check(g.honey==0 and cat.extra.get("stolen_from_pouch",false),"cat stole one counted honey"):return
	if not check(save_cls.save(scene,path),"save another active chase"):return
	doc=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(doc.honey==1 and g.honey==0,"resume credits still-recoverable pouch honey without paying it in live gameplay"):return
	cat._drop_honey()
	if not check(save_cls.save(scene,path),"save during the dropped pouch-honey arc"):return
	doc=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(doc.honey==1 and g.honey==0,"loose pouch honey credits exactly once"):return
	print("HONEY CAT PASSED native thief take, authored ID on spill, recover from saved chase exactly once.")
	quit()
