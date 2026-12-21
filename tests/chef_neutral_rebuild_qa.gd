extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size=Vector2i(850,640)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#536777")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e8f4ff")
	env.environment.ambient_light_energy = .65
	root.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35,-24,0)
	light.light_energy = .92
	root.add_child(light)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.30
	root.add_child(cam)
	var docs := GLTFDocument.new()
	var state := GLTFState.new()
	var source := OS.get_environment("CHEF_NEUTRAL")
	assert(not source.is_empty() and docs.append_from_file(source,state)==OK)
	var candidate := docs.generate_scene(state) as Node3D
	root.add_child(candidate)
	var rig := candidate.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	print("Bones ",rig.get_bone_count(),"; custom wrist indices ",rig.find_bone("chef_wrist.L"),", ",rig.find_bone("chef_wrist.R"))
	var body := candidate.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	assert(body.skin.get_bind_count() == 22)
	var face_bone := rig.find_bone("head")
	var face_before := rig.get_bone_global_pose(face_bone)
	var w_before := {}
	var wrist_vertices := {}
	for side in ["L", "R"]:
		var shoulder := rig.find_bone("upperarm."+side)
		var elbow := rig.find_bone("forearm."+side)
		var wrist := rig.find_bone("chef_wrist."+side)
		var bind := -1
		for b in body.skin.get_bind_count():
			if body.skin.get_bind_name(b) == "chef_wrist."+side or body.skin.get_bind_bone(b) == wrist:
				bind = b
				break
		assert(bind >= 0 and shoulder >= 0 and elbow >= 0 and wrist >= 0)
		var influence := 0
		for n in body.mesh.get_surface_count():
			var arrays := body.mesh.surface_get_arrays(n)
			for k in arrays[Mesh.ARRAY_BONES].size():
				if arrays[Mesh.ARRAY_BONES][k] == bind and float(arrays[Mesh.ARRAY_WEIGHTS][k]) > .25:
					influence += 1
		assert(influence > 20)
		wrist_vertices[side] = influence
		var a := rig.get_bone_global_pose(shoulder).origin
		var b := rig.get_bone_global_pose(elbow).origin
		var c := rig.get_bone_global_pose(wrist).origin
		assert(absf(a.y - c.y) < .02 and a.distance_to(b) > .105 and b.distance_to(c) > .080)
		w_before[side] = c

	var dir := OS.get_environment("CHEF_NEUTRAL_DIR")
	for i in 6:
		var p := [Vector3(.067,.54,3.6),Vector3(2.24,.76,3.3),Vector3(-2.38,.65,3.2),Vector3(2.6,.7,3.45),Vector3(.88,.78,1.40),Vector3(.73,.08,1.45)][i] as Vector3
		if i==3:
			for side in ["L","R"]:
				var fore := rig.find_bone("forearm."+side)
				var wrist := rig.find_bone("chef_wrist."+side)
				var a := rig.get_bone_global_pose(fore).basis.orthonormalized().transposed() * Vector3.FORWARD
				var b := rig.get_bone_global_pose(wrist).basis.orthonormalized().transposed() * Vector3.UP
				var sign_ := -1.0 if side=="L" else 1.0
				rig.set_bone_pose_rotation(fore,rig.get_bone_pose_rotation(fore)*Quaternion(a,sign_*.68))
				rig.set_bone_pose_rotation(wrist,rig.get_bone_pose_rotation(wrist)*Quaternion(b,sign_*.35))
			for side in ["L", "R"]:
				var after := rig.get_bone_global_pose(rig.find_bone("chef_wrist."+side)).origin
				assert(after.distance_to(w_before[side]) > .04)
			assert(rig.get_bone_global_pose(face_bone).is_equal_approx(face_before))
			print("CHEF NEUTRAL PASS: 22 bound joints, real shoulder/elbow/wrist chains, wrists move while the head stays fixed. Weighted paw entries: ", wrist_vertices)
		if i>=4:
			for b: int in rig.get_bone_count():
				rig.reset_bone_pose(b)
			cam.size = .34
		cam.look_at_from_position(p,Vector3(.479,.488,.087) if i>=4 else Vector3(.067,.53,.03))
		cam.make_current()
		for k in 3:await process_frame
		if DisplayServer.get_name() != "headless" and not dir.is_empty():
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(dir.path_join("Chef-%d.png"%i))==OK)
	var fur = load("res://tools/rig/chef_fur_preview.gd").new()
	var fur_bend := {}
	for side: String in ["L","R"]:
		var guide := rig.find_bone("chef_fur1." + side)
		assert(guide >= 0 and rig.get_bone_parent(guide) == rig.find_bone("chef_wrist." + side))
		var guide_bind := -1
		for b in body.skin.get_bind_count():
			if body.skin.get_bind_name(b) == "chef_fur1." + side or body.skin.get_bind_bone(b) == guide:
				guide_bind = b
				break
		assert(guide_bind >= 0)
		var tuft_tip_entries := 0
		for surface in body.mesh.get_surface_count():
			var arrays := body.mesh.surface_get_arrays(surface)
			for k in arrays[Mesh.ARRAY_BONES].size():
				if arrays[Mesh.ARRAY_BONES][k] == guide_bind and float(arrays[Mesh.ARRAY_WEIGHTS][k]) > .7:
					tuft_tip_entries += 1
		assert(tuft_tip_entries >= 20)
		fur_bend[side] = rig.get_bone_pose_rotation(guide)
	fur.step(rig, 1.0/60.0, Vector3.ZERO)
	# Wind by itself moves both sets of fur while Chef stays planted.
	var planted_at := candidate.position
	var gust := Vector3(3.0, .7, 6.0)
	for k: int in 30:
		fur.step(rig, 1.0/60.0, gust)
	var tilt := {}
	for side: String in ["L","R"]:
		var guide := rig.find_bone("chef_fur1." + side)
		tilt[side] = fur_bend[side].inverse() * rig.get_bone_pose_rotation(guide)
		assert((tilt[side] as Quaternion).get_angle() > .07)
	assert(candidate.position.is_equal_approx(planted_at))
	for k: int in 42:
		fur.step(rig, 1.0/60.0, -gust)
	for side: String in ["L","R"]:
		var guide := rig.find_bone("chef_fur1." + side)
		var reverse := (fur_bend[side] as Quaternion).inverse() * rig.get_bone_pose_rotation(guide)
		assert(reverse.get_axis().dot((tilt[side] as Quaternion).get_axis()) < -.92)
	for k: int in 90:
		fur.step(rig, 1.0/60.0, Vector3.ZERO)
	for side: String in ["L","R"]:
		var guide := rig.find_bone("chef_fur1." + side)
		assert(rig.get_bone_pose_rotation(guide).angle_to(fur_bend[side]) < .005)
	candidate.position.z += 100.0
	fur.step(rig, 1.0/60.0, Vector3.ZERO)
	for side: String in ["L","R"]:
		assert(rig.get_bone_pose_rotation(rig.find_bone("chef_fur1." + side)).angle_to(fur_bend[side]) < .005)
	print("CHEF FUR PASS: stationary fur responds to both wind directions, relaxes in calm, and resets on teleport")
	quit()
