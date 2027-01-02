extends SceneTree
## Run with --fixed-fps 30, 60 or 120. Observe real SkeletonModifier3D output before
## Godot restores the input pose, including interruptions and short calls.
const Face := preload("res://scripts/face_pose.gd")
const Delivery := preload("res://scripts/visual/line_delivery.gd")
const Variants := {"casey_overdrive":"casey", "walter_playable":"walter", "cheeks_playable_airhorn":"cheeks"}
var checks := 0
var failed := 0

class Speaker extends Node3D:
	var anim: AnimationPlayer
	var extra := {}
	var guitar_visual: Node

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var cue := Delivery.new()
	for key in Delivery.STYLE:
		cue.prepare(key, "A,A")
		check(cue.articulation(.5) == 0. and cue.articulation(.14) > .9, key + " pause")
		cue.prepare(key, "apa")
		check(cue.articulation(.5) == 0., key + " closed lips")
		cue.prepare(key, "What? ")
		var question := cue.sample(.77, 1., .4, 1.)
		cue.prepare(key, "What!")
		var command := cue.sample(.77, 1., .4, 1.)
		check(command.y > question.y and command.w < question.w, key + " inflection")
		await probe(key, key)
	for variant in Variants:
		await probe(variant, Variants[variant])
	print("Line delivery ", checks - failed, "/", checks)
	quit(1 if failed else 0)


func probe(file: String, key: String) -> void:
	var path := "res://assets/models/" + ("" if file in ["stiffles","larry"] else "folk/") + file
	path += ".gltf" if file.ends_with("face_fidget") else ".glb"
	var imported := (load(path) as PackedScene).instantiate() as Node3D
	var actor := Speaker.new()
	root.add_child(actor)
	actor.add_child(imported)
	var sk := imported.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var players := imported.find_children("*", "AnimationPlayer", true, false)
	if players: actor.anim = players[0]
	if file == "cheeks_playable_airhorn":
		preload("res://scripts/visual/cheeks_gait.gd").apply(actor.anim)
	var face := Face.on_model(imported, .4, key, actor)
	check(face != null, file + " attached")
	if not face:
		actor.free()
		return
	var head: int = face.head
	var jaw: int = face.jaw
	var rest := sk.get_bone_pose_rotation(head)
	var jaw_rest := sk.get_bone_pose_rotation(jaw) if jaw >= 0 else Quaternion.IDENTITY
	var poses := []
	var snakes := {}
	face.modification_processed.connect(func():
		var nod := rest.angle_to(sk.get_bone_pose_rotation(head))
		var opening := jaw_rest.angle_to(sk.get_bone_pose_rotation(jaw)) if jaw >= 0 else 0.
		var bill: float = face.bill.get_blend_shape_value(face._bill_shape) if face.bill else 0.
		poses.append(Vector4(face.mouth_amount, nod, opening, bill))
		for bone in face._snake_jaws:
			var angle := sk.get_bone_pose_rotation(bone).get_euler().z
			if absf(angle) > .025 and not snakes.has(bone): snakes[bone] = [face.speech_age, angle]
	)
	if key == "medusa":
		preload("res://scripts/character_walk.gd").apply(actor.anim, key)
		preload("res://scripts/visual/gait_continuity.gd").apply(actor.anim, key)
		actor.anim.play("walk")
	face.speaking("Aah, over here!")
	face.voice_beat(.92, true)
	for i in 80:
		if face.speech_age >= .40: break
		sk.set_bone_pose_rotation(0, sk.get_bone_pose_rotation(0))
		await process_frame
	check(not poses.is_empty(), file + " sampled")
	var peak := Vector4.ZERO
	for p: Vector4 in poses:
		peak = peak.max(p)
		check(p.is_finite() and p.x >= 0. and p.x <= 1., file + " finite")
	check(peak.x > .12 and peak.y > .006, file + " mouth and head")
	if jaw >= 0: check(peak.z > .005 and peak.z < .32, file + " hinge")
	if file == "cheeks_playable_airhorn":
		check(peak.w > .15, "Cheeks talks through fitted bill")
		actor.anim.play("chick_rally")
		actor.anim.seek(.22, true)
		await process_frame
		await process_frame
		check(face.bill.get_blend_shape_value(face._bill_shape) > .4, "Rally owns beak")
		actor.anim.play("idle")
	if key == "medusa":
		check(snakes.size() == 6, "Six snake jaws")
		var first := INF
		var last := 0.
		for joint in snakes:
			first = minf(first, snakes[joint][0])
			last = maxf(last, snakes[joint][0])
			check((snakes[joint][1] < 0.) == sk.get_bone_name(joint).ends_with(".L"), "Mirrored hinges")
		check(last - first >= .1, "Staggered snake replies")
	if key == "queenbee":
		var story := SkeletonModifier3D.new()
		story.name = "OpeningQueenSilentExpression"
		sk.add_child(story)
		await process_frame
		await process_frame
		check(face.mouth_amount == 0., "Queen yields to opening")
		story.free()
	face.speaking("Oh?")
	face.voice_beat(.14, true)
	for i in 40:
		if not face.active: break
		sk.set_bone_pose_rotation(0, sk.get_bone_pose_rotation(0))
		await process_frame
	check(not face.active and face.mouth_amount == 0., file + " returned to rest")
	if face.bill: check(face.bill.get_blend_shape_value(face._bill_shape) == 0., file + " bill closed")
	actor.free()
