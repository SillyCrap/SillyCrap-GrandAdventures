extends SceneTree
## Native source and helper regression. Uses the actual production GLBs (no substitute).
const EXPRESSION = preload("res://scripts/props/dolphin_expression.gd")
const MODELS = ["res://assets/models/sky/dolphin_seraphic.glb", "res://assets/models/sky/dolphin_angelwing.glb"]
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func need(value: bool, label: String) -> bool:
	if not value:
		printerr("DOLPHIN_LID_FAIL ", label)
		quit(1)
		return false
	checks += 1
	print("DOLPHIN_LID_PASS ", label)
	return true

func run() -> void:
	for i in MODELS.size():
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if not need(doc.append_from_file(MODELS[i], state) == OK, "actual source %s" % i): return
		var model := doc.generate_scene(state) as Node3D
		root.add_child(model)
		var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var ap := model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
		var mi := EXPRESSION._skin(model)
		if not need(sk.get_bone_count() == (15 if i == 0 else 17) and ap.has_animation("fly"), "original rig and flight clip %s" % i): return
		var original := mi.mesh.surface_get_arrays(0)
		var original_mat := mi.get_active_material(0)
		var poses := []
		var bones := []
		for name in ["pectoral.L","pectoral.R","fluke_tip.L","fluke_tip.R"]:
			var bone := sk.find_bone(name)
			if not need(bone >= 0, "flight bone %s/%s" % [i,name]): return
			bones.append(bone)
		for f in [0.0,0.25,0.5,0.75]:
			ap.stop(); sk.reset_bone_poses(); ap.play("fly",0.0)
			ap.seek(ap.get_animation("fly").length*f,true); ap.pause(); ap.advance(0.0)
			var row := []
			for bone in bones: row.append(sk.get_bone_pose_rotation(bone))
			poses.append(row)
		var face := EXPRESSION.attach(model,1.1)
		if not need(face != null and face.lids != null and face.lids.skin == mi.skin, "actual skinned eyelid %s" % i): return
		if not need(mi.get_active_material(0) == original_mat and mi.mesh.surface_get_arrays(0) == original, "source arrays and material retained %s" % i): return
		var patch: Array = face.lids.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = patch[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = patch[Mesh.ARRAY_TEX_UV2]
		var colors: PackedColorArray = patch[Mesh.ARRAY_COLOR]
		var valid := not verts.is_empty() and verts.size() == uv.size() and verts.size() == colors.size()
		var left := 0; var right := 0
		for v in verts.size():
			valid = valid and uv[v].distance_to(Vector2(verts[v].y,verts[v].z)) < 0.001
			valid = valid and (colors[v].r > 0.5) == (verts[v].x > 0.0)
			if colors[v].r > 0.5: right += 1
			else: left += 1
		if not need(valid and left > 0 and right > 0, "both eyelids retain unskinned coordinates %s" % i): return
		face.process_mode = Node.PROCESS_MODE_DISABLED
		var phase := 0
		for f in [0.0,0.25,0.5,0.75]:
			ap.stop(); sk.reset_bone_poses(); ap.play("fly",0.0)
			ap.seek(ap.get_animation("fly").length*f,true); ap.pause(); ap.advance(0.0)
			for j in bones.size():
				if not need(sk.get_bone_pose_rotation(bones[j]).is_equal_approx(poses[phase][j]),"flight pose unchanged %s/%s/%s" % [i,phase,j]): return
			phase += 1
		face.clock = 5.7+fposmod(face.phase_offset,1.7)-face.phase_offset-0.15
		var open := 0; var half := 0; var closed := 0; var reopened := false
		for f in 45:
			face._process_modification_with_delta(1.0/60.0)
			var a: float = face.lid_amount
			if a < 0.015:
				open += 1
				if closed > 0: reopened = true
			elif a > 0.97: closed += 1
			elif a > 0.15 and a < 0.85: half += 1
			if not need(face.lids.visible == (a > 0.015), "timed lid visibility %s/%s" % [i,f]): return
		if not need(open > 3 and half > 3 and closed > 0 and reopened,"timed blink closes and reopens %s" % i): return
		model.queue_free()
		await process_frame
	print("DOLPHIN_BLINK_QA_PASS ", checks)
	quit(0)
