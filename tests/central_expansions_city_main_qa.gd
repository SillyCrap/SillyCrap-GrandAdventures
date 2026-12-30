extends SceneTree
## One assembled Main: the city, the Rider–Waite mansion, the Pit Coliseum and High Lake together.
## Map arrivals stand on a floor, every tea fire has its five seats, and from the mansion's roof you see the Bear's peak and the city.
## (Walking the city itself: three_lantern_city_qa.gd.)
const FIRES := ["ThreeLanternCityFire", "HauntedMansionFire", "PitColiseumFire", "GreatWallLakeshoreFire", "GreatWallPlayShoreFire", "CheeksChickCampFire", "BootsAndPantsHallFire", "BootsAndPantsSpiresFire"]
var game


func _initialize() -> void: create_timer(900.0).timeout.connect(quit.bind(2)); run.call_deferred()


func run() -> void:
	game = load("res://scenes/main.tscn").instantiate(); game.force_mobile_budget = true; root.add_child(game); current_scene = game
	while not game.is_processing() or game.pause == null: await process_frame
	game.start(0, 0)
	for i in 50: await physics_frame
	quit(0 if look() else 1)


func look() -> bool:
	var high: Node = game.level.high; var mansion = game.level.get_node_or_null("ScaryMansion"); var town = load("res://scripts/world/city_town.gd")
	if mansion == null or high.get_node_or_null("PitColiseum") == null: printerr("CENTRAL missing mansion/pit"); return false
	var space := root.world_3d.direct_space_state; var map = game.exploration_map
	for id in ["three_lantern_city", "haunted_mansion", "pit_coliseum"]:
		if not map._built.has(id): printerr("CENTRAL missing map ", id); return false
		var at: Vector3 = map._built[id].at
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.46, at - Vector3.UP * 0.54, 1))
		if hit.is_empty() or absf(hit.position.y - at.y) > 0.24: printerr("CENTRAL ungrounded map ", id, " ", hit); return false
	for id in FIRES:
		var fire = game.level.get_node_or_null(id)
		if fire == null or fire.seat_pads.size() != 5: printerr("CENTRAL missing five-seat checkpoint ", id); return false
	var eyes := [mansion.to_global(mansion.PLAN.N_LOOK) + Vector3.UP * 1.8, mansion.to_global(mansion.PLAN.S_LOOK) + Vector3.UP * 1.8]
	var tall := func(id: String, up: float) -> Vector3: var q: Array = (town.HOUSES + town.BIG).filter(func(h): return h[0] == id)[0]; return Vector3(q[1].x, load("res://scripts/world/city_land.gd").ground_y(q[1].x, q[1].y) + up, q[1].y)
	for row: Array in [[eyes[0], Vector3(0, 197, -925), "Bear"], [eyes[1], tall.call("Guild", 13.0), "city guild"], [eyes[1], tall.call("TemplePagoda", 20.0), "city pagoda"]]:
		var a: Vector3 = row[0]; var b: Vector3 = row[1]; var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
		if not hit.is_empty() and hit.position.distance_to(b) > 12.0 and not (str(row[2]).begins_with("city") and str(hit.collider.get_path()).contains("Three Lantern City")):
			printerr("CENTRAL blocked ", row[2], " ", hit.position, " ", hit.collider.get_path()); return false
		print("CENTRAL VISTA PASS ", row[2])
	print("CENTRAL PASS three map arrivals, eight 5-seat checkpoints, all 3 rooftop rays")
	return true
