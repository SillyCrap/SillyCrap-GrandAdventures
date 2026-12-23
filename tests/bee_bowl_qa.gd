extends SceneTree
## The ring of peaks round Bee-lantis (scripts/world/bee_bowl.gd) and the cloud lying in it (hollow_cloud.gd): nobody comes in over the top. Whoever tumbles in off the mountain is
## carried back to where they last stood, in one go, seeing nothing of the city. And all the honey has somewhere to run down.
##   godot --headless --path . --fixed-fps 60 --script res://tests/bee_bowl_qa.gd
var bad := 0
func check(ok: bool, what: String) -> void: print("BOWL ", "ok   " if ok else "BAD  ", what); bad += 0 if ok else 1
func _initialize() -> void: run.call_deferred()


func run() -> void:
	var world := Node3D.new(); root.add_child(world); current_scene = world; var BOWL = load("res://scripts/world/bee_bowl.gd"); var VIEW = load("res://scripts/bee_latis_view_access.gd"); var it = load("res://assets/land/high_mountain.res"); it.press(load("res://scripts/world/mountain_rock.gd").bee_lantis())
	var ring: Node3D = BOWL.rock(it.land().skin()); world.add_child(ring); var cloud = load("res://scripts/world/hollow_cloud.gd").put(world); var here: Transform3D = BOWL.there(); var honey: Node3D = BOWL.honey(); honey.transform = here; world.add_child(honey)
	for i in 3: await physics_frame
	# somewhere to stand, up on the ring: the flattest spot there is outside
	var space := world.get_world_3d().direct_space_state; var spots: PackedFloat32Array = load("res://assets/models/bee_bowl/spots.res").get_meta("spots"); var foot := Vector3.ZERO; var flat := 0.0
	for k in range(0, spots.size(), 5):
		if spots[k + 3] > 0.5 or spots[k + 1] < 20.0 or spots[k + 4] <= flat: continue
		var p: Vector3 = here * Vector3(spots[k], spots[k + 1], spots[k + 2]); var low := INF; var high := -INF
		for d in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2), Vector3.ZERO]:
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + d + Vector3.UP * 4.0, p + d + Vector3.DOWN * 4.0, 1)); low = minf(low, h.position.y if h else -INF); high = maxf(high, h.position.y if h else INF)
		if high - low < 0.9: flat = spots[k + 4]; foot = p + Vector3.UP * (high - p.y)
	check(flat > 0.0, "somewhere to stand on the ring %s" % foot); if flat == 0.0: quit(1); return
	for name: String in ["stiffles", "larry"]:
		var p = load("res://scripts/pet.gd").new(); p.setup(name, "p1_"); world.add_child(p); p.controlled = true; p.forced = {"move": Vector3.ZERO}; p.global_position = foot + Vector3.UP * 0.4; for i in 90: await physics_frame
		check(p.is_on_floor(), name + " stands up there"); var stood: Vector3 = p.global_position; p.global_position = here * Vector3(-20, 34, -70); p.velocity = Vector3.ZERO; p.reset_physics_interpolation()
		var t := 0; var caught := false; var most := 0.0; var was: Vector3 = p.global_position; var low := 99.0; var saw := false; var cam := Camera3D.new(); world.add_child(cam)
		while t < 60 * 40:
			t += 1; await physics_frame; most = maxf(most, was.distance_to(p.global_position)); was = p.global_position; low = minf(low, (here.affine_inverse() * was).y); VIEW.apply_view(cam, p); saw = saw or cam.get_cull_mask_value(VIEW.LAYER) or cam.get_cull_mask_value(VIEW.CLIFFS_LAYER)
			if cloud.lifts.has(p): caught = true
			elif caught: break
		check(caught and low > -12.0, "%s tumbles in and the cloud has him (down to %.1f)" % [name, low]); check(most < 0.9, "%s: no jump on the way (%.2f m)" % [name, most]); check(not saw, name + " saw nothing of the city")
		for i in 60: await physics_frame
		check(not p.frozen and p.is_on_floor() and p.global_position.distance_to(stood) < 4.0, "%s is back where he stood (%.1f m off, %.1f s)" % [name, p.global_position.distance_to(stood), t / 60.0]); p.queue_free(); await physics_frame
	# each run of honey starts from the rock and stays off it on its way down
	var lines: Array = load("res://assets/models/bee_bowl/spots.res").get_meta("lines"); var out := 0
	for line: PackedVector3Array in lines:
		for i in range(2, line.size()): if space.intersect_ray(PhysicsRayQueryParameters3D.create(here * line[i - 1], here * line[i], 1)): out += 1; print("BOWL      into the rock at ", line[i]); break
		if line[-1].y > -30.0: out += 1; print("BOWL      stops at ", line[-1])
	check(lines.size() >= 12 and out == 0, "%d springs, and all of them run down into the clouds (%d don't)" % [lines.size(), out])
	print("BOWL PASS" if bad == 0 else "BOWL %d BAD" % bad); quit(mini(bad, 1))
