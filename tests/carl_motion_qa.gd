extends "res://tests/roster_moves_qa.gd"
## Exercise an ordinary Carl through real input on a flat test pad at 60 Hz.
## Optional CARL_CAPTURE supplies the output filename for the offline skin fit.
const FEET := [&"frontfetlock.L", &"frontfetlock.R", &"backfetlock.L", &"backfetlock.R"]
const BODY := "Meshy_AI_Carl_the_Champion_Cow_20261215_texture"
const DT := 1.0 / 60.0
var sk: Skeleton3D
var joints: Dictionary
var soles: PackedFloat32Array
var fresh := false
var tracing := false
var wing := 0.0
var ear := 0.0
var tag := 0.0


func matrix(t: Transform3D) -> Array:
	var b := t.basis.transposed()
	var v := t.origin
	return [b.x.x,b.x.y,b.x.z,v.x,b.y.x,b.y.y,b.y.z,v.y,b.z.x,b.z.y,b.z.z,v.z]


func swing(joint: StringName) -> float:
	var i := sk.find_bone(joint)
	return sk.get_bone_rest(i).basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(i))


func sample_pose() -> void:
	# This signal runs while the temporary SkeletonModifier3D poses are live.
	soles.clear()
	for side in FEET.size():
		var i := sk.find_bone(FEET[side])
		var skin := sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()
		var pt: Vector3 = sk.global_transform * skin * p._carl_jump.SOLES[side]
		soles.append(pt.y - 50.0)
	wing = swing(&"carl_wing.R")
	ear = swing(&"carl_ear.L")
	tag = swing(&"carl_ear_tag_swing")
	if tracing:
		joints = {}
		for i in sk.get_bone_count():
			joints[sk.get_bone_name(i)] = matrix(sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse())
	fresh = true


func check_finish() -> void:
	var main := p.model.find_child(BODY, true, false) as MeshInstance3D
	var mat := main.get_active_material(0) as BaseMaterial3D
	var source := main.mesh.surface_get_material(0) as BaseMaterial3D
	var bell := p.model.find_child("CarlCollarBell", true, false) as MeshInstance3D
	var metal := bell.get_active_material(0) as BaseMaterial3D
	var normal := metal.normal_texture
	check(mat != source and mat.next_pass == source.next_pass, "single-pass private coat")
	for tier in [0,2,1,0]:
		load("res://scripts/game_graphics.gd").apply_texture_detail(tier)
		var size := 512 if tier == 2 else 256
		check(mat.normal_texture.get_width() == size, "coat size at tier %d" % tier)
		check(mat.normal_texture.resource_path.ends_with("carl_directional_coat_normal.png") == (tier == 2), "quality switch")
		check(mat.albedo_texture == source.albedo_texture and metal.normal_texture == normal, "paint and bell retained")
	load("res://scripts/game_graphics.gd").apply_texture_detail(load("res://scripts/save_game.gd").get_setting("texture_detail"))


func check_npc() -> void:
	for row in load("res://scripts/folk.gd").CAST:
		if row.model != "carl":
			continue
		var npc = load("res://scripts/npc.gd").new().setup(row.duplicate(true), null)
		stage.add_child(npc)
		npc.set_physics_process(false)
		var other: Skeleton3D = p._find_skeleton(npc.model)
		var acting = other.get_node_or_null("CarlMotion")
		check(acting != null and acting != sk.get_node("CarlMotion") and acting.jump == null, "independent resident, no player flip")
		check(npc.model.find_child(BODY, true, false).mesh == p.model.find_child(BODY, true, false).mesh, "shared imported skin")
		await process_frame
		npc.free()
		return
	check(false, "canonical resident missing")


func run() -> void:
	stage = Stage.new()
	root.add_child(stage)
	stage.add_to_group("stiffles_graphics_host")
	stage.add_to_group("snow_enemy_encounter_director")
	stage.active = true
	solid(StaticBody3D.new(), Vector3(0,49.5,0), Vector3(160,1,160))
	for spec in Characters.STARTERS:
		if spec.model == "carl":
			p = load("res://scripts/pet.gd").new()
			p.setup(spec, "p1_")
			break
	p.position = start
	p.forced = {"move": Vector3.ZERO}
	p.facing = Vector3.BACK
	stage.add_child(p)
	stage.players = [{"pet":p,"leaving":false,"remote":false,"slot":1}]
	p.set_physics_process(false)
	sk = p._find_skeleton(p.model)
	var motion = sk.get_node_or_null("CarlMotion")
	check(sk.get_bone_count() == 45 and motion != null, "baked rig and secondary motion")
	if errors:
		stage.free()
		quit(1)
		return
	check_finish()
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	sk.skeleton_updated.connect(sample_pose)
	p.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var filename := OS.get_environment("CARL_CAPTURE")
	tracing = not filename.is_empty()
	var trace := []
	var origin := Vector3.ZERO
	var peak_front := 0.0
	var peak_back := 0.0
	var peak_wing := 0.0
	var peak_ear := 0.0
	var peak_tag := 0.0
	var blink := 0.0
	var first_kick := 0.0
	var flipped := [false, false]
	var caught := [false, false]
	var flew := [false, false]
	var collider: Transform3D = p.col.transform
	for j in range(-24,510):
		await physics_frame
		p.forced = {"move":Vector3.ZERO,"jump":j in [7,65,71,162,169],"hold":j<170}
		if j >= 245:
			var move := Vector3.BACK*.2 if j<305 else (Vector3.BACK*.90 if j<365 else Vector3.ZERO)
			p.forced = {"move":Vector3.RIGHT if j==445 else move,"action":j==385,"action_held":j==385,"signature":j==445}
		p._physics_process(DT)
		p.anim.advance(DT)
		fresh = false
		sk.advance(DT)
		if not fresh:
			await sk.skeleton_updated
		if j < 0:
			continue
		if j == 0:
			origin = p.position
		var jump = p._carl_jump
		var attempt := 1 if j >= 162 else 0
		check(p.col.transform.is_equal_approx(collider), "collider unchanged at frame %d" % j)
		if jump.phase == 1:
			peak_front = maxf(peak_front, maxf(absf(soles[0]), absf(soles[1])))
			first_kick = maxf(first_kick, minf(soles[2],soles[3]))
			check(motion.airborne == 0.0, "bird stays perched for first jump")
		elif jump.phase == 2:
			peak_wing = maxf(peak_wing, wing)
			if jump.pitch < -TAU:
				flipped[attempt] = true
			if motion.airborne > .99 and motion.bird_height > 1.8:
				flew[attempt] = true
		elif jump.phase == 3:
			peak_back = maxf(peak_back, maxf(absf(soles[2]), absf(soles[3])))
			if minf(soles[0], soles[1]) > .43 and p.is_on_floor():
				caught[attempt] = true
		if j in [150,224,444,509]:
			check(jump.phase == 0 and motion.airborne == 0.0 and wing < .01, "bird returned and folded wings")
			check(Array(soles).min() > -.012 and Array(soles).max() < .012, "no stale leg tracks after recovery at %d" % j)
		if j in [285,335,400]:
			check(p.cur_anim == {285:"walk",335:"run",400:"moves/double_buck"}[j], "live clip at %d" % j)
		peak_ear = maxf(peak_ear, ear)
		peak_tag = maxf(peak_tag, tag)
		blink = maxf(blink, motion.closure)
		if tracing:
			var pivot := sk.global_transform
			pivot.origin -= origin
			trace.append({"j":j,"name":p.cur_anim,"phase":jump.phase,"age":jump.age,"pitch":jump.pitch,
				"bird":motion.bird_height,"fly":motion.airborne,"blink":motion.closure,"y":p.position.y-origin.y,
				"pose":joints,"transform":matrix(pivot)})
	check(first_kick > .60 and peak_front < .010, "forehoof plant and rear extension")
	check(peak_back < .010 and caught.all(func(v): return v), "both hind-first catches")
	check(flipped.all(func(v): return v) and flew.all(func(v): return v), "held and tapped flips with bird")
	check(peak_wing > .7 and peak_ear > .17 and peak_tag > .12 and blink > .9, "wing, ear, tag and blink travel")
	if tracing:
		var file := FileAccess.open(filename, FileAccess.WRITE)
		check(file != null, "capture destination writable")
		if file:
			file.store_string(JSON.stringify(trace))
			file.close()
	await check_npc()
	stage.players.clear()
	stage.free()
	print("CARL MOTION QA ", checks-errors, "/", checks, " • peak sole error (m) ", peak_front, " / ", peak_back)
	quit(1 if errors else 0)
