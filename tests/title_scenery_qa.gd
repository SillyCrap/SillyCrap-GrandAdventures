extends SceneTree
## Actual title SubViewport, with real maker results and its original stage.
var failed := 0
var checked := 0
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, message: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		push_error(message)
	else: print("PASS ", message)
func scenery_local(node: Node3D, world: Node3D) -> Vector3: return world.to_local(node.global_position)
func run() -> void:
	var title = load("res://scripts/cliffside_title.gd").new()
	var start := Time.get_ticks_msec()
	root.add_child(title)
	print("Title build milliseconds: ", Time.get_ticks_msec() - start)
	await process_frame
	var scenic: Node3D = title.find_child("TitleMountainHamlet", true, false)
	expect(scenic != null and scenic.get_viewport() == title._stage, "scenery stays inside title's isolated world")
	var ground: Node3D = scenic.get_node("ErodedTitleRange")
	var land = ground.get_meta("land")
	expect(land != null and land.g.h.size() > 1500, "real LandMaker height grid built")
	var roof_styles: Array[String] = []
	for b: Node3D in [scenic.get_node("DistantHoneyRest"), scenic.get_node("DistantSnowPagoda")]:
		var order: Dictionary = b.get_meta("order")
		roof_styles.append(order.style)
		expect(b.has_meta("size") and b.has_node("Near") and b.has_node("Far"), "native near and far architectural meshes for " + str(b.name))
		expect(absf(b.position.y - land.height(b.position.x, b.position.z)) < 0.055, "building grounded on maker yard")
		expect(b.position.z < -40.0, "building behind animated summit")
	expect(roof_styles == ["teahouse", "pagoda"], "two distinct building styles")
	var drifts := scenic.find_children("LeewardSnowHeap*", "Node3D", true, false)
	expect(drifts.size() == 2, "two native Snow.heap drifts")
	for drift in drifts:
		var p: Vector3 = scenery_local(drift, title._title_world)
		expect(drift.much() > 0.01 and drift.top(drift.global_position) > title._hill_height(p.x, p.z) + 0.12, "drift volume rests above actual summit")
		expect(absf(p.y - title._hill_height(p.x, p.z)) < 0.01, "drift grounded at its real hill position")
	expect(title.find_child("SummitTitleLetters",true,false).get_child_count() == 14 and title.find_child("SummitLowerLetters",true,false).get_child_count() == 15, "original two sculpted letter rows preserved")
	expect(title._stiffles != null and title._larry != null and title._drift_ice != null, "hero actors and live creek ice preserved")
	title.skip_intro()
	expect(title._menu.visible and title.play_button.has_focus(), "skip reveals existing New Game focus")
	title.queue_free()
	await process_frame
	expect(not is_instance_valid(scenic), "no live scenery nodes after title teardown")
	print("TITLE SCENERY QA: ", checked - failed, "/", checked)
	quit(0 if failed == 0 else 1)
