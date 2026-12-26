extends SceneTree
## godot --headless -s tests/ice_riders_qa.gd -- --ice-bench
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _run() -> void:
	var zone := Node3D.new()
	root.add_child(zone)
	var ice = load("res://scripts/land/ice_sheets.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 893
	for i in 16:
		ice._add({"l":{"y":0.0}, "home":Vector2(i * 5, 0)}, 1.25, rng)
	zone.add_child(ice)
	ice.set_physics_process(false)
	ice._awake = 100.0
	# Place one real rider over a solid pad at the same height as the ice.
	# Keep the pad separate from ice movement for a repeatable contact.
	var floor_body := StaticBody3D.new()
	var pad := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(1400,1,1400)
	pad.shape = floor_box
	floor_body.position.y = -0.3
	floor_body.collision_layer = 2
	floor_body.add_child(pad)
	zone.add_child(floor_body)
	var actors: Array[CharacterBody3D] = []
	var shape := SphereShape3D.new()
	shape.radius = .12
	for i in 225:
		var actor := CharacterBody3D.new()
		var col := CollisionShape3D.new()
		col.shape = shape
		actor.add_child(col)
		actor.collision_layer = 0
		actor.collision_mask = 2
		actor.add_to_group("folk")
		if i < 5:
			actor.add_to_group("pet")
		actor.position = Vector3(i + 200,0.33,205)
		zone.add_child(actor)
		actors.append(actor)
	actors[0].position = Vector3(0.6,0.33,0.3)
	actors[1].position = Vector3(75.25,0.33,0.2)
	actors[2].position = Vector3(0,3,0)
	for tick in 3:
		await physics_frame
	for actor in actors:
		actor.velocity.y = -1.5
		actor.move_and_slide()
	check(actors[0].is_on_floor() and actors[1].is_on_floor() and actors[224].is_on_floor(), "native rider contacts")
	check(not actors[2].is_on_floor(), "falling body remains airborne")
	actors[0].set_meta(&"ice_fell", -5.0)
	ice._physics_process(1.0 / 60.0)
	var first: Dictionary = ice.sheets.front()
	var last: Dictionary = ice.sheets.back()
	check(first.dip < last.dip and last.dip < 0.0, "first landing and separated rider both load the ice")
	check(first.tip.length() > 0.0 and last.tip.length() > 0.0, "offset feet tip both sheets")
	check(ice.sheets[8].dip == 0.0, "no false contact on the intervening sheets")
	check(actors[0].get_meta(&"ice_fell") == 0.0 and actors[2].get_meta(&"ice_fell") == -1.5, "landing and fall history")
	var expected := -0.1 * 5.0 * (1.2 * 1.2 * 0.42) / (3.0 * 1.25 * 1.25)
	expected += (-minf(1.2 * 1.2 * .42 / (3.0 * 1.25 * 1.25) * .10, first.thick * .8) * 22.0 - expected * 3.4) / 60.0
	check(is_equal_approx(first.dipping, expected), "pet also listed as folk contributes once")
	actors[0].position = Vector3(200, 0.33, 100)
	actors[1].position = Vector3(200, 0.33, 105)
	if "--ice-bench" in OS.get_cmdline_user_args():
		var times := []
		for tick in 121:
			var start := Time.get_ticks_usec()
			ice._physics_process(1.0 / 60.0)
			times.append(Time.get_ticks_usec() - start)
		times.sort()
		print("16 sheets, 225 bodies, median_us=", times[60], " p90_us=", times[108])
	for s in ice.sheets:
		s.gone = 1.0
	actors[2].velocity.y = -8.0
	ice._physics_process(1.0 / 60.0)
	check(actors[2].get_meta(&"ice_fell") == -1.5, "no history change when all sheets are gone")
	zone.free()
	print("ICE RIDERS ", checks - failures, "/", checks)
	quit(int(failures > 0))
