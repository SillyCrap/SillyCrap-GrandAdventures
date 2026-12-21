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
	assert(body.skin.get_bind_count() == 85)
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
		assert(absf(a.y - b.y) < .001 and absf(a.y - c.y) < .001 and a.distance_to(b) > .105 and b.distance_to(c) > .080)
		w_before[side] = c

	var coat = load("res://tools/rig/chef_jacket_cloth.gd").new()
	assert(coat.setup(rig))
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
			print("CHEF NEUTRAL PASS: 85 bound joints, real shoulder/elbow/wrist chains, wrists move while the head stays fixed. Weighted paw entries: ", wrist_vertices)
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
	# Verify actual garment bind weights, not just motion in unused guides.
	var hem_bone := rig.find_bone("chef_coat_00_01")
	var hem_bind := -1
	for b in body.skin.get_bind_count():
		if body.skin.get_bind_name(b) == "chef_coat_00_01" or body.skin.get_bind_bone(b) == hem_bone:
			hem_bind=b
			break
	assert(hem_bind>=0)
	var fabric_vertices := 0
	for si in body.mesh.get_surface_count():
		var ar := body.mesh.surface_get_arrays(si)
		for k in ar[Mesh.ARRAY_BONES].size():
			if ar[Mesh.ARRAY_BONES][k] == hem_bind and float(ar[Mesh.ARRAY_WEIGHTS][k])>.05:
				fabric_vertices+=1
	assert(fabric_vertices>10)
	# Reinitialize at current world location after the unrelated fur teleport test.
	coat.step(.25,Vector3.ZERO)
	var fabric_peak := 0.0
	var worst_edge := 1.0
	var anchor := rig.get_bone_pose_position(rig.find_bone("chef_coat_03_07"))
	var wrist_pose := rig.get_bone_pose_rotation(rig.find_bone("chef_wrist.R"))
	for k in 120:
		var fw := Vector3(8.0,0.0,1.6) if k<42 else (Vector3(-8.0,0.0,-1.6) if k<78 else Vector3.ZERO)
		if k<56:
			candidate.rotation.y=sin(float(k)*.11)*.54
		coat.step(1.0/60.0,fw)
		fabric_peak=maxf(fabric_peak,coat.peak_offset())
		worst_edge=maxf(worst_edge,coat.max_edge_ratio())
		assert(rig.get_bone_pose_position(rig.find_bone("chef_coat_03_07")).is_equal_approx(anchor))
		assert(rig.get_bone_pose_rotation(rig.find_bone("chef_wrist.R")).is_equal_approx(wrist_pose))
	assert(fabric_peak>.032 and fabric_peak<.10 and worst_edge<1.35)
	assert(coat.peak_offset()<.032)
	var reset_before: int=coat.resets
	candidate.position.x+=12.0
	coat.step(1.0/60.0,Vector3.ZERO)
	assert(coat.resets==reset_before+1 and coat.peak_offset()<.001)
	print("CHEF CLOTH PASS: %d hem weights; %.3f m peak fabric travel, %.3fx peak seam length, anchored sleeves and teleport reset" % [fabric_vertices,fabric_peak,worst_edge])
	var tongue = load("res://tools/rig/chef_tongue_cloth.gd").new()
	assert(tongue.setup(rig))
	var tip := rig.find_bone("chef_tongue_2")
	var tip_bind := -1
	for b in body.skin.get_bind_count():
		if body.skin.get_bind_name(b)=="chef_tongue_2" or body.skin.get_bind_bone(b)==tip:
			tip_bind=b
			break
	assert(tip_bind>=0)
	var tip_verts := 0
	for si in body.mesh.get_surface_count():
		var arr := body.mesh.surface_get_arrays(si)
		for k in arr[Mesh.ARRAY_BONES].size():
			if arr[Mesh.ARRAY_BONES][k]==tip_bind and float(arr[Mesh.ARRAY_WEIGHTS][k])>.18:
				tip_verts+=1
				var stride := float(arr[Mesh.ARRAY_BONES].size())/float(arr[Mesh.ARRAY_VERTEX].size())
				var v := arr[Mesh.ARRAY_VERTEX][floori(float(k)/stride)] as Vector3
				assert(v.y<.574 and v.z>.233 and v.x<.108, str(v))
	assert(tip_verts>=16)
	var face_rest := rig.get_bone_rest(face_bone).basis.get_rotation_quaternion()
	var flop := 0.0
	for k in 90:
		var q := 0.0 if k>=48 else sin(float(k)*.23)*.39
		rig.set_bone_pose_rotation(face_bone,face_rest*Quaternion(Vector3.RIGHT,q))
		tongue.step(1.0/60.0)
		assert(rig.get_bone_pose_rotation(face_bone).is_equal_approx(face_rest*Quaternion(Vector3.RIGHT,q)))
		assert((tongue.points[0] as Vector3).is_equal_approx(tongue.bind[0]))
		flop=maxf(flop,tongue.offset(2))
	assert(flop>.008 and flop<.022 and tongue.offset(2)<.009)
	var tongue_resets: int=tongue.resets
	candidate.position.x+=8.0
	tongue.step(1.0/60.0)
	assert(tongue.resets==tongue_resets+1 and tongue.offset(2)<.0001)
	print("CHEF TONGUE PASS: %d tip-weight entries, %.3f m of tip flop; mouth root pinned" %[tip_verts,flop])
	var jaw = load("res://tools/rig/chef_jaw_preview.gd").new()
	assert(jaw.setup(rig))
	var jaw_node := rig.find_bone("chef_jaw")
	assert(rig.get_bone_parent(rig.find_bone("chef_tongue_1"))==jaw_node)
	var jaw_bind_index := -1
	for b in body.skin.get_bind_count():
		if body.skin.get_bind_name(b)=="chef_jaw" or body.skin.get_bind_bone(b)==jaw_node:
			jaw_bind_index=b
			break
	assert(jaw_bind_index>=0)
	var jaw_vertices := 0
	for si in body.mesh.get_surface_count():
		var ar := body.mesh.surface_get_arrays(si)
		for k in ar[Mesh.ARRAY_BONES].size():
			if ar[Mesh.ARRAY_BONES][k]==jaw_bind_index and float(ar[Mesh.ARRAY_WEIGHTS][k])>.82:
				var stride := float(ar[Mesh.ARRAY_BONES].size())/float(ar[Mesh.ARRAY_VERTEX].size())
				var p := ar[Mesh.ARRAY_VERTEX][floori(float(k)/stride)] as Vector3
				assert(p.y<.563, "Upper mouth must not use mandible weights: "+str(p))
				jaw_vertices+=1
	assert(jaw_vertices>55)
	var hold_head := rig.get_bone_global_pose(face_bone)
	var skull_rest := rig.get_bone_global_rest(face_bone)
	var hinge_start := rig.get_bone_global_pose(jaw_node).origin
	var relative_tooth := rig.get_bone_global_rest(jaw_node).affine_inverse()*Vector3(.112,.531,.279)
	var gap_before := 0.0
	var gap_after := 0.0
	var upper_tooth := Vector3(.112,.582,.278)
	for k in 180:
		jaw.step(1.0/60.0,1.0 if k>=90 else 0.0)
		tongue.step(1.0/60.0)
		var tooth := rig.get_bone_global_pose(jaw_node)*relative_tooth
		var gap := upper_tooth.y-tooth.y
		if k==80: gap_before=gap
		if k==170: gap_after=gap
		assert(gap>.018)
		var into_skull := skull_rest*rig.get_bone_global_pose(face_bone).affine_inverse()*rig.get_bone_global_pose(jaw_node)
		assert((into_skull*(tongue.points[1] as Vector3)).y<=.553)
		assert((into_skull*(tongue.points[2] as Vector3)).y<=.536)
		assert(rig.get_bone_global_pose(jaw_node).origin.distance_to(hinge_start)<.0001)
		assert(rig.get_bone_global_pose(face_bone).is_equal_approx(hold_head))
	assert(gap_after-gap_before>.018)
	var wobble := 0.0
	for k in 96:
		var nod := sin(k*.19)*.37 if k<54 else 0.0
		rig.set_bone_pose_rotation(face_bone,face_rest*Quaternion(Vector3.RIGHT,nod))
		jaw.step(1.0/60.0,.50)
		tongue.step(1.0/60.0)
		if k>12 and k<54: wobble=maxf(wobble,absf(jaw.angle-.0495))
		assert(jaw.angle>=-.097 and jaw.angle<=.208 and tongue.offset(2)<.030)
	assert(wobble>.024 and wobble<.12)
	assert(absf(jaw.angle-.0495)<.012)
	print("CHEF JAW PASS: %d weighted jaw entries, %.3f m bite swing, %.1f deg damped flop, hinge and skull steady" % [jaw_vertices,gap_after-gap_before,rad_to_deg(wobble)])
	var clip_dir := OS.get_environment("CHEF_CLOTH_CLIP_DIR")
	if DisplayServer.get_name() != "headless" and not clip_dir.is_empty():
		candidate.position=Vector3.ZERO
		candidate.rotation=Vector3.ZERO
		coat.step(.25,Vector3.ZERO)
		fur.step(rig,1.0/60.0,Vector3.ZERO)
		cam.size=.69
		cam.look_at_from_position(Vector3(.62,.70,3.2),Vector3(.066,.645,.085))
		jaw.step(.25,.25)
		tongue.step(.25)
		for frame in 81:
			for substep in 2:
				var t := float(frame*2+substep)/60.0
				var turn := .51*smoothstep(.34, .78, t)-.85*smoothstep(1.01,1.52,t)+.34*smoothstep(1.84,2.30,t)
				candidate.rotation.y=turn
				var chest := rig.find_bone("chest")
				rig.set_bone_pose_rotation(chest,rig.get_bone_rest(chest).basis.get_rotation_quaternion()*Quaternion(Vector3.FORWARD,-.12*sin(turn*2.0)))
				var wind := Vector3(0,0,1.2)
				wind+=Vector3(-6.4,1.0,4.2)*sin(PI*smoothstep(.25,1.49,t))
				wind+=Vector3(7.0,1.6,4.8)*sin(PI*smoothstep(1.32,2.61,t))
				rig.set_bone_pose_rotation(face_bone,face_rest*Quaternion(Vector3.RIGHT,.19*sin(9*t)*sin(PI*smoothstep(.07,2.50,t))))
				jaw.step(1.0/60.0,.45+.41*sin(8.4*t))
				tongue.step(1.0/60.0)
				coat.step(1.0/60.0,wind)
				fur.step(rig,1.0/60.0,wind)
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(clip_dir.path_join("frame-%04d.png"%frame))==OK)
	quit()
