extends SceneTree
## The mountain as it stands: its heights, what's painted on it, what's built on it and what runs through it. sculpt_mountain.py works from
## this. Run by tools/land/mountain.sh:  godot --headless --script res://tools/land/survey_mountain.gd  with OUT=<folder>

func _initialize(): run.call_deferred()
func run():
	load("res://scripts/high_mountain.gd").set("bare", true)      # (the ground as it's written down, not as it was baked)
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	for i in 10: await physics_frame
	var hi = main.level.high; var T0 := Time.get_ticks_msec()
	# every drawn mesh and every shape: which 2 m squares does it cover, and between what heights?
	var few := PackedFloat32Array(); var tris := PackedVector3Array(); var soft := PackedFloat32Array(); var big := []
	var away := ["EasternValeVista", "ValleyBackdropFloor", "GloomAshCeiling", "Volcano/Smoke", "SkyDolphins", "/PassengerDolphin", "RiderWaiteDimensionBoundary", "LowCloudBank", "StormCloud", "Mountains/", "Backdrop", "DistantRanges"]
	var skip := ["Land/", "OuterRock", "Plants_", "LandSeam", "RockAroundMine", "GlacialCut", "CameraWall", "Cairn", "SwitchbackFence", "BuriedLand", "HighLakeAdventure/HighLakeDistantSnowrange", "HighLakeAdventure/HighLakePhotographicMassif"]
	for m in main.level.find_children("*", "GeometryInstance3D", true, false):
		if not m.is_inside_tree(): continue
		var p := str(hi.get_path_to(m)); var q := str(main.level.get_path_to(m)); if q.begins_with("Terrain") or skip.any(func(s): return p.begins_with(s)) or q.contains("Parallax") or q.contains("Valley/") or away.any(func(s): return q.contains(s)): continue
		if m is Label3D or m is GPUParticles3D or m is CPUParticles3D or m is Sprite3D: continue
		var mesh: Mesh = m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh else m.mesh if m is MeshInstance3D else null
		var many: int = m.multimesh.instance_count if m is MultiMeshInstance3D and m.multimesh else 1
		if mesh == null: continue
		var bb: AABB = mesh.get_aabb(); var faces := PackedVector3Array(); var first := true
		for i in many:
			var x: Transform3D = m.global_transform * m.multimesh.get_instance_transform(i) if m is MultiMeshInstance3D else m.global_transform; var a: AABB = x * bb
			if a.position.z > -108.0 or a.end.z < -1204.0 or a.end.y < -60.0 or a.end.x < -444.0 or a.position.x > 444.0 or a.size.length() < 0.01: continue
			if maxf(a.size.x, a.size.z) < 7.0: few.append_array([a.position.x, a.position.y, a.position.z, a.end.x, a.end.y, a.end.z]); continue
			if first: faces = mesh.get_faces(); first = false
			big.append("%s %d %s" % [q, faces.size() / 3, a.size.snappedf(1.0)])
			if faces.is_empty(): few.append_array([a.position.x, a.position.y, a.position.z, a.end.x, a.end.y, a.end.z]); print("SURV no faces ", q); continue
			tris.append_array(x * faces)
	for c in main.level.find_children("*", "CollisionShape3D", true, false):
		var p := str(hi.get_path_to(c)); var q := str(main.level.get_path_to(c)); if c.shape == null or c.disabled or c.shape is HeightMapShape3D or q.begins_with("Terrain") or c.shape is WorldBoundaryShape3D or q.contains("Valley/") or skip.any(func(s): return p.begins_with(s)) or c.get_parent() is Area3D: continue
		if p.begins_with("@StaticBody3D"): continue
		var dm: Mesh = c.shape.get_debug_mesh(); var a: AABB = c.global_transform * dm.get_aabb()
		if a.position.z > -108.0 or a.end.z < -1204.0 or a.end.y < -60.0 or a.end.x < -444.0 or a.position.x > 444.0: continue
		if maxf(a.size.x, a.size.z) < 7.0: few.append_array([a.position.x, a.position.y, a.position.z, a.end.x, a.end.y, a.end.z])
		elif c.shape is ConcavePolygonShape3D: tris.append_array(c.global_transform * c.shape.get_faces()); big.append("#%s %d" % [q, c.shape.get_faces().size() / 3])
		elif c.shape is BoxShape3D: var bm := BoxMesh.new(); bm.size = c.shape.size; tris.append_array(c.global_transform * bm.get_faces())
		else: few.append_array([a.position.x, a.position.y, a.position.z, a.end.x, a.end.y, a.end.z])
	print("SURV small ", few.size() / 6, " tris ", tris.size() / 3, " in ", Time.get_ticks_msec() - T0)
	var out_ := OS.get_environment("OUT")
	var f := FileAccess.open(out_ + "/few.bin", FileAccess.WRITE); f.store_buffer(few.to_byte_array()); f.close(); f = FileAccess.open(out_ + "/tris.bin", FileAccess.WRITE); f.store_buffer(tris.to_byte_array()); f.close(); f = FileAccess.open(out_ + "/big.txt", FileAccess.WRITE); f.store_string("\n".join(big)); f.close()
	var J = load("res://scripts/jade_bores.gd"); var bore := PackedVector3Array()
	for route in [J.DESCENT, J.CLIFF, J.GLOOM, J.SECRET.WEST, J.SECRET.EAST, J.FALLS.ROCK, J.FALLS.TRACK, J.MARKET.PASSAGE, J.SOUTH_WET.KNOTS]: bore.append_array(J.line(route))
	for i in 76: bore.append(J.ROYAL_PATH.ORIGIN + J.ROYAL_PATH.point(i * 2.0).rotated(Vector3.UP, J.ROYAL_PATH.YAW))
	f = FileAccess.open(out_ + "/bores.bin", FileAccess.WRITE); f.store_buffer(bore.to_byte_array()); f.close()
	var ra := PackedVector3Array(); for m in hi.get_node("RockAroundMine").find_children("*", "CollisionShape3D", true, false): ra.append_array(m.shape.get_faces())
	f = FileAccess.open(out_ + "/apron.bin", FileAccess.WRITE); f.store_buffer(ra.to_byte_array()); f.close()
	# the dolphins' ways: no ridge may stand in them (x, y, z, how far round)
	var ways := PackedFloat32Array()
	for boat in main.level.find_children("*", "Node", true, false):
		if boat.has_method("circuit_point") and boat.get("stops") != null:
			for leg in boat.stops.size(): for i in 201: var p: Vector3 = boat.circuit_point(leg, i / 200.0); ways.append_array([p.x, p.y - 24.0, p.z, 20.0])
		if boat.has_method("_far_course"):
			for pod in boat._pods: for i in 400: var p: Vector3 = boat._far_course(pod, i * TAU / 400.0); ways.append_array([p.x, p.y - 16.0, p.z, 24.0])
		if boat.has_method("_dolphin_course"):
			for lane in 3: for i in 200: var p: Vector3 = boat.global_transform * boat._dolphin_course(i * TAU / 200.0, lane) if boat is Node3D else boat._dolphin_course(i * TAU / 200.0, lane); ways.append_array([p.x, p.y - 12.0, p.z, 14.0])
	f = FileAccess.open(out_ + "/ways.bin", FileAccess.WRITE); f.store_buffer(ways.to_byte_array()); f.close(); print("SURV ways ", ways.size() / 4)
	var t1 := Time.get_ticks_msec(); var ink := PackedFloat32Array(); var HM = load("res://scripts/high_mountain.gd")
	for z in range(-1000, -239, 2):
		for x in range(-260, 261, 2):
			var at := Vector2(x, z)
			ink.append(maxf(maxf(HM.FROSTBITE.ink(at),HM.MANSION.ink(at)),maxf(HM.SNOW_CITY.ink(at),maxf(HM.BOOTS_CLUB.ink(at),maxf(hi._trail_wear(at.x,at.y),HM.HIGH_LAKE.trail_ink(at)))))); ink.append(HM.HIGH_LAKE.wet_stone(at)); ink.append(load("res://scripts/paths.gd").scorch(at.x, at.y)); ink.append(1.0 if HM.clear(at.x, at.y) else 0.0)
	print("SURV ink took ", Time.get_ticks_msec() - t1); var fi := FileAccess.open(OS.get_environment("OUT") + "/ink.bin", FileAccess.WRITE); fi.store_buffer(ink.to_byte_array()); fi.close()
	t1 = Time.get_ticks_msec(); var s0 := 0.0
	for j in range(0, hi.d, 4): for i in range(0, hi.w, 4): s0 += hi.height_at(hi.X0 + i * 4.0, hi.Z0 + j * 4.0)
	print("SURV height_at for 1/16 of it took ", Time.get_ticks_msec() - t1)
	var tr := FileAccess.open(OS.get_environment("OUT") + "/terrain.bin", FileAccess.WRITE); var T = main.level.terrain; tr.store_32(T.w); tr.store_32(T.d); tr.store_buffer(T.heights.to_byte_array()); tr.close()
	var cut: PackedFloat32Array = hi.get_node("Ground").get_child(0).shape.map_data; var cf := FileAccess.open(OS.get_environment("OUT") + "/cut.bin", FileAccess.WRITE); cf.store_buffer(cut.to_byte_array()); cf.close()
	var g := FileAccess.open(OS.get_environment("OUT") + "/heights.bin", FileAccess.WRITE); g.store_32(hi.w); g.store_32(hi.d); g.store_buffer(hi.heights.to_byte_array())
	g.close(); print("SURV done ", Time.get_ticks_msec() - T0); quit()
