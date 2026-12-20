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
	var second: Node = pots[1]
	var site: Vector3 = pot.authored_site
	var id: String = pot.collectible_id
	var other_id: String = second.collectible_id
	var shrine_pot = scene.level.goat_shrine.offerings[0]
	var shrine_id: String = shrine_pot.collectible_id
	if not check(pot.smash(true),"real pot smash emitted drop"):return
	var drop = get_first_node_in_group("authored_honey_drop")
	if not check(drop!=null and drop.collectible_id==id and g.honey==0, "pending drop not yet credited"):return
	var path := "user://honey-test.json"
	if not check(save_cls.save(scene,path),"real SaveGame write"):return
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(json.honey_collectibles_v2.size()==pots.size() and json.honey_collectibles_v2[id] is Array and json.honey_collectibles_v2[other_id]=="pot" and json.honey_collectibles_v2[shrine_id]=="pot","saved loose record and intact neighbor"):return
	drop.queue_free()
	await process_frame
	var original = load("res://scripts/props/honey.gd").new().build(site)
	second.get_parent().add_child(original)
	if not check(save_cls.load_into(scene,path), "real save reload"):return
	var restored = get_first_node_in_group("authored_honey_drop")
	if not check(restored!=null and restored.collectible_id==id and original.is_queued_for_deletion() and g.honey==0 and not second.is_queued_for_deletion(),"pending drop restored, no duplicate pot/credit"):return
	player.global_position=restored.global_position
	player.velocity=Vector3.ZERO
	for _i in 20:
		await physics_frame
		if g.honey>0: break
	if not check(g.honey==1,"native Area3D body enter collected the restored honey"):return
	# If the pickup is still awaiting queue_free, another simultaneous callback must be harmless.
	if is_instance_valid(restored): restored._on_body(player)
	if not check(g.honey==1,"second callback doesn't grant twice"):return
	if not check(save_cls.save(scene,path),"real SaveGame after pickup"):return
	json=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(json.honey_collectibles_v2[id]=="taken" and json.honey==1,"taken ID and count persisted"):return
	await process_frame
	var again = load("res://scripts/props/honey.gd").new().build(site)
	second.get_parent().add_child(again)
	if not check(save_cls.load_into(scene,path) and again.is_queued_for_deletion() and get_first_node_in_group("authored_honey_drop")==null,"reopened world cannot collect it twice"):return
	var shrine_site: Vector3 = shrine_pot.authored_site
	shrine_pot._on_body(player)
	if not check(save_cls.save(scene,path),"nested shrine pickup save"):return
	json=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(json.honey_collectibles_v2[shrine_id]=="taken" and json.honey==2,"nested shrine honey taken state"):return
	await process_frame
	var shrine_again = load("res://scripts/props/honey.gd").new().build(shrine_site)
	scene.level.goat_shrine.add_child(shrine_again)
	if not check(save_cls.load_into(scene,path) and shrine_again.is_queued_for_deletion(),"nested shrine honey not duplicated"):return
	var legacy_path := "user://honey-legacy-test.json"
	FileAccess.open(legacy_path,FileAccess.WRITE).store_string(JSON.stringify({"version":1,"honey_left":[[second.authored_site.x,second.authored_site.z]],"honey":4}))
	if not check(save_cls.load_into(scene,legacy_path) and g.honey==4 and not second.is_queued_for_deletion(),"backwards v1 coordinate migration"):return
	print("HONEY ROUNDTRIP PASS ", pots.size(), " authored spots; smash → pending save → native pickup → no respawn, neighbor preserved, v1 migration.")
	quit()
