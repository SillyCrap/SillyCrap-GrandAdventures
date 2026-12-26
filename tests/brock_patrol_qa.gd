extends SceneTree
## Run with godot --headless -s tests/brock_patrol_qa.gd after asset import.
var checks := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)

func spawn(row: Dictionary):
	var actor = load("res://scripts/npc.gd").new().setup(row.duplicate(true), null)
	root.add_child(actor)
	actor.set_physics_process(false)
	return actor

func gait(actor, clip: String, speed: float, stride: float, stance: float) -> void:
	var sk: Skeleton3D = actor._find_skeleton(actor.model)
	var mesh: MeshInstance3D = actor.model.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays := mesh.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var width := int(weights.size() / verts.size())
	var soles := [[], []]
	for i in verts.size():
		if verts[i].y < 0.035:
			soles[int(verts[i].x > 0)].append(i)
	var ap: AnimationPlayer = actor.anim
	actor.velocity = Vector3(0, 0, speed)
	actor.state = "walk"
	actor._animate(1.0)
	check(actor.cur_anim == clip, "real controller drives " + clip)
	var length := ap.get_animation(clip).length
	check(absf(speed * length / ap.speed_scale - stride * actor.height) < 0.002, clip + " distance")
	check(absf(actor.model_root.position.y) < .0001, "no extra root lift")
	ap.stop()
	sk.reset_bone_poses()
	ap.play(clip, 0.0)
	var clearance := [0.0, 0.0]
	var support := 0.0
	var drift := 0.0
	var first := [Vector2.INF, Vector2.INF]
	for frame in 60:
		var t := frame / 60.0
		ap.seek(t * length, true)
		ap.advance(0)
		sk.force_update_all_bone_transforms()
		var mats: Array[Transform3D] = []
		for bind in mesh.skin.get_bind_count():
			var bone := sk.find_bone(mesh.skin.get_bind_name(bind))
			mats.append(sk.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
		for side in 2:
			var low := INF
			var center := Vector2.ZERO
			for i in soles[side]:
				var pt := Vector3.ZERO
				for k in range(i * width, (i + 1) * width):
					pt += (mats[bones[k]] * verts[i]) * weights[k]
				low = minf(low, pt.y)
				center += Vector2(pt.x, pt.z)
			clearance[side] = maxf(clearance[side], low)
			var phase := fposmod(t + .5 * side, 1.0)
			if phase < stance:
				support = maxf(support, absf(low))
				var planted: Vector2 = center / soles[side].size() + Vector2(0, phase * stride)
				if not first[side].is_finite():
					first[side] = planted
				drift = maxf(drift, first[side].distance_to(planted))
	print(clip, " normalized stance height error ", support, " drift ", drift, " lift ", clearance)
	check(soles[0].size() > 20 and soles[1].size() > 20, "both real paw groups")
	check(support < .004 and drift < .006, clip + " stance")
	check(minf(clearance[0], clearance[1]) > (.055 if clip == "walk" else .095), clip + " swing")

func run() -> void:
	var cast = load("res://scripts/folk.gd").CAST
	var row: Dictionary = cast.filter(func(d): return d.name == "Officer Brock")[0]
	var cop = spawn(row)
	var guest = spawn(row)
	var yak = spawn(cast.filter(func(d): return d.name == "Moo Shu")[0])
	cop.ice_cream(true)
	var sk: Skeleton3D = cop._find_skeleton(cop.model)
	check(cop.model.scene_file_path.ends_with("/badger_patrol.glb"), "standing blue uniform")
	check(sk.get_bone_global_rest(sk.find_bone("hips")).origin.y > .40, "extended hips")
	check(cop.alt.scene_file_path.ends_with("/badger.glb") and not cop.alt.visible, "original seated source")
	check(cop.extra.cone.get_parent() is BoneAttachment3D and cop.extra.cone.get_parent().bone_name == "paw_digits.R", "grip")
	for key in ["idle","walk","run","act","air","crouch","special","fidget"]:
		check(cop.anim.has_animation(key), key)
	gait(cop, "walk", .792, .66, .54)
	gait(cop, "run", 2.0, 1.03, .40)
	var patrol = load("res://scripts/props/honey_patrol.gd").new()
	root.add_child(patrol)
	patrol.build(null, cop, yak)
	patrol.set_physics_process(false)
	guest.puppet = true
	guest.net_pos = cop.global_position
	cop.play_act()
	patrol.board()
	cop._physics_process(.016)
	check(cop.alt.visible and not cop.model.visible and cop.cur_anim == "sit" and cop.anim.is_playing(), "ride during action")
	check(cop.global_position.is_equal_approx(patrol.seat.global_position) and not cop.extra.cone.is_visible_in_tree(), "sits on bench")
	guest.net_anim = cop.cur_anim
	guest._physics_process(.016)
	check(guest.alt.visible and guest.anim.current_animation == "sit", "guest seated")
	patrol.park()
	cop.state = "walk"
	cop.velocity = Vector3(0, 0, .792)
	cop._animate(.016)
	guest.net_anim = cop.cur_anim
	guest._physics_process(.016)
	for actor in [cop, guest]:
		check(actor.model.visible and not actor.alt.visible and actor.cur_anim == "walk", "back on foot")
	check(cop.extra.cone.is_visible_in_tree() and cop._current_face() == cop.face_pose, "cone and face restored")
	cop.ice_cream(false)
	check(not cop.extra.has("cone"), "grip released")
	for node in [patrol, cop, guest, yak]:
		node.queue_free()
	await process_frame
	print("BROCK PATROL ", checks - failed, "/", checks)
	quit(int(failed > 0))
