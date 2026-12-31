extends SceneTree
## godot --headless --fixed-fps 60 -s tests/resident_details_qa.gd
## Exercise the imported mesh and live Npc signals. Inspect the actual bind
## transforms, including the displacement of the weighted lower lip vertices.
const DETAILS := preload("res://scripts/visual/resident_details.gd")
const NAMES := ["mayor_chuanshan", "cheeks", "chick", "yak"]


const CAST := {"mayor_chuanshan":"mayor_chuanshan", "cheeks":"cheeks", "chick":"chick", "yak":"yak"}
var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ",label)


func _ground(n: CharacterBody3D) -> void:
	n.set_physics_process(false)
	n.next_fidget = INF
	await physics_frame
	n.position.y = .003
	n.velocity = Vector3.DOWN * 3.0
	n.move_and_slide()
	n.velocity = Vector3.ZERO
	check(n.is_on_floor(), n.name + " grounded")


func _spawn(key: String) -> CharacterBody3D:
	# In a standalone -s run the Game autoload first becomes available
	# after initialization. Resolve Npc here so its wallet calls compile.
	var actor: CharacterBody3D = load("res://scripts/npc.gd").new()
	actor.setup({"model":key, "role":CAST[key], "name":"Resident", "height":1.,
		"vary":false, "at":Vector3.ZERO, "face":0.}, null)
	root.add_child(actor)
	await _ground(actor)
	actor.state = "idle"
	actor.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	actor.face_pose.get_skeleton().modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	return actor


func _advance(actor: CharacterBody3D, dt: float) -> void:
	actor.clock += dt
	actor._animate(dt)
	actor.anim.advance(dt)
	actor.face_pose.get_skeleton().advance(dt)
	await process_frame


func _lip_samples(d: DETAILS) -> Array[Vector4]:
	var a := d.body.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joint: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weight: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var stride := joint.size() / pos.size()
	var result: Array[Vector4] = []
	var valid := true
	var totals := PackedFloat32Array()
	totals.resize(d._rest.size())
	for i in pos.size():
		var total := 0.
		for j in range(i * stride,(i + 1) * stride):
			var bind := joint[j]
			total += weight[j]
			if bind >= d._index and weight[j] > 0.:
				valid = valid and pos[i].y > .25 and bind < d.body.skin.get_bind_count()
				totals[bind - d._index] += weight[j]
				if bind == d._index:
					result.append(Vector4(pos[i].x,pos[i].y,pos[i].z,weight[j]))
		valid = valid and absf(total - 1.) < .0004
	check(valid, d.key + " normalized skin, no support vertex in new binds")
	for mass in totals:
		check(mass > 4., d.key + " weighted control")
	return result


func _motion(key: String, hz: int) -> void:
	var dt := 1. / hz
	var n := await _spawn(key)
	var sk: Skeleton3D = n.face_pose.get_skeleton()
	var d := sk.get_node_or_null("ResidentDetails") as DETAILS
	var label := "%s %d Hz " % [key,hz]
	check(is_instance_valid(d), label + "mounted")
	if not d:
		n.free()
		return
	var other := await _spawn(key)
	var second := other.face_pose.get_skeleton().get_node("ResidentDetails") as DETAILS
	check(second.body.mesh == d.body.mesh and second.body.skin != d.body.skin, label + "shared art, independent pose")
	var lips := _lip_samples(d)
	check(lips.size() > 6, label + "selected lip on original mesh")
	var original := n.global_transform
	await _advance(n,dt)
	await _advance(other,dt)
	var rest := d.body.skin.get_bind_pose(d._index)
	var still := second.body.skin.get_bind_pose(second._index)
	n.speech.line_started.emit("Who goes there?")
	n.speech.voice_beat.emit(.84,true)
	var peak := 0.
	var pulses := 0
	var raised := false
	var lift := 0.
	for step in hz:
		await _advance(n,dt)
		if d._opening > peak:
			peak = d._opening
			var current := d.body.skin.get_bind_pose(d._index)
			for sample in lips:
				var v := Vector3(sample.x,sample.y,sample.z)
				lift = maxf(lift,sample.w * (current * v).distance_to(rest * v))
		if d._opening > .30 and not raised:
			pulses += 1
			raised = true
		if d._opening < .20:
			raised = false
	check(lift > .003 and lift < .14 and pulses >= 2, label + "real weighted lip pulses")
	check(d._opening < .012 and n.global_transform == original and n.velocity == Vector3.ZERO, label + "line ends, no body motion")
	check(still == second.body.skin.get_bind_pose(second._index), label + "no speech leakage")
	if key == "chick":
		var horn := sk.get_node("ChickOriginalPartyBlower") as MeshInstance3D
		check(horn.skin != d.body.skin and horn.skin.get_bind_count() == 21, label + "original blower isolated")
	n.state = "walk"
	n.velocity = Vector3(0,0,1.7)
	var swing := 0.
	var accessory := 0.
	var bounded := true
	for i in hz:
		n.facing += (3. if i < hz/2 else -3.) * dt
		await _advance(n,dt)
		var pose := d.body.skin.get_bind_pose(d._index + 1)
		accessory = maxf(accessory, d._rest[1].basis.get_rotation_quaternion().angle_to(pose.basis.get_rotation_quaternion()))
		swing = maxf(swing, d._angle.length())
		bounded = bounded and pose.is_finite() and d._angle.length() <= DETAILS.RESPONSE[key].z + .0001
	check(bounded and accessory > .005, label + "direction reversal moves real accessory within limits")
	n.state = "idle"
	n.velocity = Vector3.ZERO
	await _advance(n,dt)
	for i in hz * 2:
		d._advance(dt, Vector2.ZERO, Vector2.ZERO)
	check(d._angle.length() < .001 and d._speed.length() < .003, label + "damped rest")
	n.chew()
	for i in int(hz * .28):
		await _advance(n,dt)
	check(d._opening > .001, label + "chew")
	n.state = "flung"
	await _advance(n,dt)
	check(d._angle == Vector2.ZERO and d._opening == 0. and not d._primed, label + "interrupt clears")
	n.state = "idle"
	for i in 3:await _advance(n,dt)
	n.position += Vector3.RIGHT * 4.
	await _advance(n,dt)
	check(not d._primed and d._speed == Vector2.ZERO, label + "warp resets")
	print(label, " lip peak=",lift," pulses=",pulses," swing=",swing)
	other.free()
	n.free()


func _run() -> void:
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var plane := BoxShape3D.new()
	plane.size = Vector3(20,1,20)
	collision.shape = plane
	ground.add_child(collision)
	ground.position.y = -.5
	root.add_child(ground)
	for hz in [30,60,120]:
		for key in NAMES:
			await _motion(key,hz)
	ground.free()
	print("RESIDENT DETAIL SUMMARY ",passed,"/",passed + failed)
	quit(1 if failed or passed < 201 else 0)
