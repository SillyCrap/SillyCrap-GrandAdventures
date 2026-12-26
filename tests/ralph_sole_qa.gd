extends SceneTree
## Actual skinned webbing, not ankle positions. Exercise both controllers.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ", message)
		failures += 1

func measure(actor, mode: String, role: String) -> void:
	var ap: AnimationPlayer = actor.anim
	var sk: Skeleton3D = actor._find_skeleton(actor.model)
	var mesh: MeshInstance3D = actor.model.find_children("*", "MeshInstance3D", true, false)[0]
	var data := mesh.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
	var joints: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var width := int(weights.size() / verts.size())
	var feet := [[], []]
	for i in verts.size():
		var v := verts[i]
		if v.y > .12:
			continue
		var influence := 0.
		for j in range(i * width, (i + 1) * width):
			var name := String(mesh.skin.get_bind_name(joints[j]))
			if name.begins_with("foot.") or name.begins_with("webbed_toes."):
				influence += weights[j]
		if influence >= .55:
			feet[int(v.x > 0)].append(i)
	ap.stop()
	sk.reset_bone_poses()
	ap.play(mode, 0.)
	var duty := 1. if mode == "idle" else (.29 if mode == "walk" else .25)
	var frames := 60 if mode == "idle" else 96
	var worst := 0.
	var spread := [0., 0.]
	var contacts := [1000, 1000]
	var lift := [0., 0.]
	for frame in frames:
		var phase := float(frame)/frames
		ap.seek(phase * ap.get_animation(mode).length, true)
		ap.advance(0.)
		sk.force_update_all_bone_transforms()
		var transforms: Array[Transform3D] = []
		for bind in mesh.skin.get_bind_count():
			var bone := sk.find_bone(mesh.skin.get_bind_name(bind))
			transforms.append(sk.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
		for side in 2:
			var zone := [INF, INF, INF, INF, INF]
			var low := INF
			var support := 0
			for i in feet[side]:
				var point := Vector3.ZERO
				for k in range(i * width, (i+1) * width):
					point += (transforms[joints[k]] * verts[i]) * weights[k]
				low = minf(low, point.y)
				if phase >= duty:
					continue
				if absf(point.y) < .010:
					support += 1
				var d := -verts[i].z if side == 0 else verts[i].z
				var lateral := absf(verts[i].x)
				var section := 0 if d < .065 else (1 if d < .133 else 2)
				zone[section] = minf(zone[section], point.y)
				if lateral < .18:
					zone[3] = minf(zone[3], point.y)
				if lateral > .22:
					zone[4] = minf(zone[4], point.y)
			lift[side] = maxf(lift[side], low)
			if phase < duty:
				worst = maxf(worst, absf(low))
				spread[side] = maxf(spread[side], zone.max() - zone.min())
				contacts[side] = mini(contacts[side], support)
	var label := role + " " + mode
	print(label, " floor ", worst, " five-zone spread ", spread, " contacts ", contacts, " lift ", lift)
	check(worst < .008, label + " support height")
	check(spread.max() < .010, label + " broad sole")
	check(contacts.min() >= 30, label + " supported vertices")
	if mode != "idle":
		check(lift.min() > .080, label + " takeoff")

func run() -> void:
	var npc_script = load("res://scripts/npc.gd")
	var definition = load("res://scripts/folk.gd").CAST.filter(func(d): return d.name == "Ralph")[0]
	var npc = npc_script.new().setup(definition.duplicate(), null)
	var pet = load("res://scripts/pet.gd").new()
	pet.setup(Characters.named("Ralph"), "p1_")
	for actor in [npc, pet]:
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		root.add_child(actor)
		check(actor._ralph_hop, "controller attached")
		for mode in ["idle", "walk", "run"]:
			measure(actor, mode, "NPC" if actor == npc else "Pet")
	npc.state = "walk"
	npc.velocity = Vector3(0, 0, .95)
	npc._animate(1.0)
	check(npc.cur_anim == "walk" and is_zero_approx(npc.model_root.position.y), "no double bounce")
	check(npc.anim.get_animation_library(&"") != pet.anim.get_animation_library(&""), "private role library")
	npc.queue_free()
	pet.queue_free()
	await process_frame
	print("RALPH SOLE FAILURES ", failures)
	quit(int(failures != 0))
