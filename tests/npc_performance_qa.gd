extends SceneTree
## Real imported animations through Npc. Run with
## godot --headless --fixed-fps 60 -s tests/npc_performance_qa.gd
const Motion := preload("res://scripts/visual/town_reaction.gd")
const CAST := {
	"medusa":"medusa", "mayor_chuanshan":"mayor_chuanshan", "jui_herder":"herder",
	"cat_frantic":"cat", "cat_honey":"cat", "casey":"casey", "cheeks":"cheeks",
	"goat":"mountain_local", "llama":"mountain_local", "ralph":"ralph", "gomez":"gomez",
	"ram":"ram", "belton":"belton", "alf":"alf", "carl":"carl", "ratkid":"ratkid",
	"badger":"local", "badger_patrol":"cop", "chick":"chick", "walter":"penguin",
	"rat":"keeper", "yak":"yak",
}
var passed := 0
var failed := 0
var matched := 0.0
var reset := 0.0
var samples := 0
var seen := {}

# Sample immediately before and after TownReaction, including any motion
# already given to the hands by the original character-specific modifiers.
class Probe extends SkeletonModifier3D:
	var feet: Array[int] = []
	var previous := {}
	var head := -1
	var ear := -1
	var jaw := -1
	var joints := {}
	var contact_ok := true
	var tilt := Vector3.ZERO
	var ear_motion := 0.0
	var jaw_motion := 0.0
	var moving := {}
	var peak := 0.0
	var frames := 0
	var tail := -1
	var hem := -1
	var tail_before := Transform3D.IDENTITY
	var hem_before := Quaternion.IDENTITY
	var hem_peak := 0.0
	var tail_peak := 0.0
	var tail_lift := 0.0

	func watch(sk: Skeleton3D, layer: SkeletonModifier3D) -> void:
		sk.add_child(self)
		sk.move_child(self, layer.get_index())
		head = sk.find_bone("head")
		ear = sk.find_bone("ear.L")
		jaw = sk.find_bone("casey_npc_jaw")
		tail = sk.find_bone("tail_04")
		hem = sk.find_bone("robe_l")
		for i in sk.get_bone_count():
			var bone := String(sk.get_bone_name(i))
			if bone.get_slice(".",0) in ["foot", "frontfetlock", "backfetlock"]:
				feet.append(i)
			if bone.begins_with("serpent.") or bone.begins_with("serpent_tip."):
				joints[i] = Quaternion.IDENTITY
			if bone.get_slice(".",0) in ["root","hips","pelvis","chest","wrist","paw_digits","foot",
					"thigh","shin","upperarm","frontupper","frontlower","backupper","backlower",
					"frontfetlock","backfetlock","toe_pad","toe_fan","grip","honey_hold","staff",
					"foot_r","foot_l","hand_r","hand_l","forearm","pipe_grip","pipe","coil","cane"] \
					or bone.ends_with("_hoof") or bone.ends_with("_lower") or bone.ends_with("_upper"):
				previous[i] = Transform3D.IDENTITY
		layer.modification_processed.connect(after)

	var before: Basis
	var ear_before: Quaternion
	func _process_modification_with_delta(_dt: float) -> void:
		var sk := get_skeleton()
		for i in previous:previous[i] = sk.get_bone_global_pose(i)
		for i in joints:joints[i] = sk.get_bone_pose_rotation(i)
		before = sk.get_bone_global_pose(head).basis.orthonormalized()
		if tail >= 0:tail_before = sk.get_bone_global_pose(tail)
		if hem >= 0:hem_before = sk.get_bone_pose_rotation(hem)
		if ear >= 0:ear_before = sk.get_bone_pose_rotation(ear)
		if jaw >= 0:
			var rest := sk.get_bone_rest(jaw).basis.orthonormalized().get_rotation_quaternion()
			jaw_motion = maxf(jaw_motion,rest.angle_to(sk.get_bone_pose_rotation(jaw)))

	func after() -> void:
		frames += 1
		var sk := get_skeleton()
		for i in previous:
			if not sk.get_bone_global_pose(i).is_equal_approx(previous[i]):contact_ok = false
		for i in joints:
			if sk.get_bone_pose_rotation(i).angle_to(joints[i]) > .018:moving[i] = true
		var pose := sk.get_bone_global_pose(head).basis.orthonormalized()
		if tail >= 0:
			var shift := sk.get_bone_global_pose(tail).origin - tail_before.origin
			tail_peak = maxf(tail_peak,shift.length())
			tail_lift = maxf(tail_lift,absf(shift.y))
		if hem >= 0:hem_peak = maxf(hem_peak,sk.get_bone_pose_rotation(hem).angle_to(hem_before))
		tilt = (pose * before.inverse()).get_euler()
		peak = maxf(peak,tilt.length())
		if ear >= 0:ear_motion = maxf(ear_motion,sk.get_bone_pose_rotation(ear).angle_to(ear_before))


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ",label)


func _ground(n: Npc) -> void:
	n.set_physics_process(false)
	n.next_fidget = INF
	await physics_frame
	n.position.y = .003
	n.velocity = Vector3.DOWN * 3.0
	n.move_and_slide()
	n.velocity = Vector3.ZERO
	check(n.is_on_floor(), n.name + " grounded")


func _step(n: Npc, probe: Probe, duration: float, dt: float, turn := 0.) -> void:
	for i in maxi(1,roundi(duration / dt)):
		n.clock += dt
		n.facing = wrapf(n.facing + turn * dt, -PI, PI)
		n._animate(dt)
		n.anim.advance(dt)
		probe.tilt = Vector3.ZERO
		probe.get_skeleton().advance(dt)
		await process_frame


func _feet(n: Npc, probe: Probe, clip: String, t: float) -> PackedVector3Array:
	# Compare the actual target pose selected by the controller in isolation
	# so the outgoing .2 second crossfade can't hide a wrong-footed landing.
	n.anim.stop()
	n.anim.play(clip, 0.)
	n.anim.seek(t, true, true)
	var pose := PackedVector3Array()
	for id in probe.feet:pose.append(probe.get_skeleton().get_bone_global_pose(id).origin)
	return pose


# Interrupt gestures at different poses. Independently resample the actual
# target AnimationPlayer, ignoring the crossfade, to check the chain cache.
func _walk_start(n: Npc, layer: Motion, label: String) -> void:
	var sk := layer.get_skeleton()
	var matcher := layer._stride_match
	var valid := true
	var reset_cost := 0.
	var chosen_cost := 0.
	var samples_taken := 0
	n.state = "walk"
	for source in ["idle","act","sit","fidget"]:
		if not n.anim.has_animation(source):continue
		for phase in [.23,.51,.87]:
			n.anim.stop()
			n.anim.play(source,0.)
			n.anim.seek(n.anim.current_animation_length*phase,true,true)
			n.cur_anim = source
			n._drive_anim(n.speed,1./60.)
			var chosen := n.anim.current_animation_position
			var live := matcher.points(sk)
			if n.cur_anim != "walk" or live.size() < 2:
				valid = false
				continue
			n.anim.stop()
			n.anim.play("walk",0.)
			n.anim.seek(0.,true,true)
			var zero := matcher.points(sk)
			n.anim.seek(chosen,true,true)
			var selected := matcher.points(sk)
			for j in live.size():
				reset_cost += live[j].distance_squared_to(zero[j])
				chosen_cost += live[j].distance_squared_to(selected[j])
			samples_taken += 1
	check(valid and samples_taken >= 3,label + "live gait entry")
	check(chosen_cost <= reset_cost + .00001,label + "entry pose error")
	print("ENTRY ",label,reset_cost," -> ",chosen_cost)
	n.state = "idle"


func _stride(n: Npc, probe: Probe, key: String) -> void:
	if not Motion.STRIDE.has(key):return
	check(not probe.feet.is_empty(), key + " measured feet")
	n.state = "walk"
	for to in ["run","walk"]:
		var from := "walk" if to == "run" else "run"
		var base := _feet(n,probe,to,0.)
		var plain := 0.
		var aligned := 0.
		var times_ok := true
		for i in 64:
			n.cur_anim = from
			var src := _feet(n,probe,from,n.anim.get_animation(from).length * i / 64.)
			n._drive_anim(n.speed * (2.0 if to == "run" else .9), 1./60.)
			var target := n.anim.current_animation_position
			var sign_ := 1. if to == "run" else -1.
			var cycle := fposmod((i + sign_ * Motion.STRIDE[key]) / 64., 1.)
			if n.cur_anim != to or absf(target - cycle * n.anim.current_animation_length) > .0001:
				times_ok = false
			var dst := _feet(n,probe,to,target)
			for k in src.size():
				aligned += src[k].distance_squared_to(dst[k])
				plain += src[k].distance_squared_to(base[k])
				samples += 1
		check(times_ok, key + " " + to + " phase, including wrap")
		check(plain > .0 and aligned < .65 * plain, key + " " + to + " smaller mismatch")
		reset += plain
		matched += aligned
	seen[key] = true
	n.state = "idle"


func _ridge() -> StaticBody3D:
	# Two different inclines meet at z=0. Check the automatic modifier
	# stack over the crest without asserting the original clip has IK.
	var ridge := StaticBody3D.new()
	ridge.position.x = 15.
	for side in [-1.,1.]:
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(4.,1.,4.)
		col.shape = box
		col.rotation.x = -.15 if side < 0. else .11
		col.position = col.basis * Vector3(0.,-.5,2.*side)
		ridge.add_child(col)
	root.add_child(ridge)
	return ridge


func _reverse(n: Npc, probe: Probe, label: String) -> void:
	# Unlike the phase sweep above, both the mixer and the skeleton now
	# advance automatically. Reverse with a crossfade already in flight.
	var sk := probe.get_skeleton()
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	n.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	n.position = Vector3(15.,.04,-.41)
	n.facing = 0.
	n.state = "walk"
	n.cur_anim = "walk"
	n.anim.play("walk",0.)
	n.anim.seek(n.anim.current_animation_length * .67,true,true)
	n.velocity = Vector3.DOWN * 9.
	n.move_and_slide()
	var start := probe.frames
	var up := false
	var down := false
	var clips := {}
	var dt := 1./Engine.physics_ticks_per_second
	for frame in 46:
		await physics_frame
		var speed := n.speed * (2. if frame >= 8 and frame < 29 else .95)
		n.velocity = Vector3(0.,-1.,speed if frame < 25 else -speed)
		n.move_and_slide()
		if n.is_on_floor():
			up = up or n.get_floor_normal().z < -.05
			down = down or n.get_floor_normal().z > .05
		n.facing = lerp_angle(n.facing,PI if frame >= 25 else 0.,.24)
		n.clock += dt
		n._animate(dt)
		clips[n.cur_anim] = true
	await physics_frame
	check(up and down,label + "both slopes")
	check(clips.has("walk") and clips.has("run") and n.cur_anim == "walk",label + "blended reversal")
	check(probe.frames - start >= 12 and probe.contact_ok,label + "automatic pre/post limb transforms")
	n.position = Vector3(0.,.003,0.)
	n.velocity = Vector3.DOWN * 3.
	n.move_and_slide()
	n.velocity = Vector3.ZERO
	n.facing = PI - .08
	n._current_reaction().reset()
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	n.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func _perch() -> void:
	var n = load("res://scripts/world/city_life.gd").Fixed.new()
	var at := Vector3(0.,4.,0.)
	n.setup({"model":"llama","role":"mountain_local","name":"Resident","height":1.,
		"vary":false,"at":at,"face":0.},null)
	root.add_child(n)
	n.set_physics_process(false)
	n.routine = [[at,"idle",1.,0.]]
	n.pose = "crouch"
	n.next_fidget = INF
	n.speech.line_started.emit("You heard me?")
	for frame in 20:
		n._physics_process(1./60.)
		await process_frame
	check(n.cur_anim == "crouch" and n._town_reaction.active, "perched conversation")
	check(n.position == at and not n.is_on_floor(), "placement belongs to the perch")
	n.anim.speed_scale = 0.
	n._physics_process(1./60.)
	check(not n._town_reaction.active, "frozen statue")
	n.free()


func _interrupt(n: Npc, label: String) -> void:
	if not n.anim.has_animation("fidget"):return
	n.clock = 7.
	n.next_fidget = 0.
	n.state = "idle"
	n._drive_anim(0.,1./60.)
	check(n.cur_anim == "fidget" and n.act_until > n.clock,label + " idle fidget")
	n._drive_anim(n.speed,1./60.)
	check(n.cur_anim == "walk" and n.act_until <= n.clock,label + " move interrupts idle")
	n.hold("fidget", 1.)
	n._drive_anim(n.speed,1./60.)
	check(n.cur_anim == "fidget" and n.act_until > n.clock,label + " deliberate hold")
	n.clock += 2.
	n.next_fidget = 0.
	n._drive_anim(0.,1./60.)
	n.speech.line_started.emit("Over there!")
	n._drive_anim(0.,1./60.)
	check(n.cur_anim == "idle",label + " voice interrupts idle")
	n.next_fidget = 0.
	n._drive_anim(0.,1./60.)
	check(n.cur_anim == "idle",label + " no fidget over voice")
	n.next_fidget = INF


# Measure the imported skin, including the fitted coat on the ordinary
# chef. Multiple UVs can share one anchor. Check every matching copy.
func _pins(mesh: MeshInstance3D, lining: MeshInstance3D, expected: int, label: String) -> void:
	var base := mesh.mesh.surface_get_arrays(0)
	var patch := lining.mesh.surface_get_arrays(1)
	var edge: PackedVector3Array = patch[Mesh.ARRAY_VERTEX]
	var found := {}
	var leak := 0.
	for pair in [[base,mesh,true],[patch,lining,false]]:
		var a: Array = pair[0]
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var width := bones.size() / p.size()
		for i in p.size():
			if pair[2]:
				if p[i].y < .59:continue
				var match_row := -1
				for j in edge.size():
					if p[i].distance_squared_to(edge[j]) < .00000001:
						match_row = j
						break
				if match_row < 0:continue
				found[edge[match_row]] = true
			var anchored := 0.
			for k in width:
				var row := width * i + k
				if pair[1].skin.get_bind_name(bones[row]) == &"head":anchored += weights[row]
			leak = maxf(leak,absf(1. - anchored))
	check(found.size() == expected,label + " distinct anchors")
	check(leak < .0001,label + " head-only attachment")
	print(label," anchors=",found.size()," attachment error=",leak)


func _chef(n: Npc, jar: bool) -> void:
	if jar:
		var carry := n.alt.find_child("Meshy_AI_Honey_Chef*",true,false) as MeshInstance3D
		# Both centers are interior. Only 22 of the 24 distinct points
		# share a rendered edge. All 33 UV copies must remain on the head.
		_pins(carry,carry,22,"Jar chef pupils")
		return
	var hat := n.model.find_child("ChefHatCrown",true,false) as MeshInstance3D
	var body := n.model.find_child("Meshy_AI_Frantic_Chef*",true,false) as MeshInstance3D
	_pins(hat,body,41,"Chef hat")
	var a := hat.mesh.surface_get_arrays(0)
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var mixed := 0
	var free := 0
	for i in weights.size():
		if hat.skin.get_bind_name(bones[i]) != &"chef_hat_crown":continue
		if weights[i] > .999:free += 1
		elif weights[i] > .001:mixed += 1
	check(mixed > 40 and free > 40 and n.face_pose.get_skeleton().has_node("ChefMotion"),
			"hat has a flexible transition and an active spring")


func _boots(n: Npc) -> void:
	var body := n.model.find_child("Mayor_Chuanshan_Normal_Mesh",true,false) as MeshInstance3D
	var a := body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var width := joints.size() / vertices.size()
	var tested := Vector2i.ZERO
	var leak := 0.
	for i in vertices.size():
		var p := vertices[i]
		if p.y >= .069 or p.z <= -.13 or p.z >= .14 or absf(p.x) <= .10 or absf(p.x) >= .259:
			continue
		var side := int(p.x > 0.)
		tested[side] += 1
		var suffix := "_l" if side else "_r"
		var leg := 0.
		for k in width:
			var row := width * i + k
			if weights[row] <= 0.:continue
			var name := String(body.skin.get_bind_name(joints[row]))
			if name.ends_with(suffix) and name.get_slice("_",0) in ["toe","foot","shin","thigh"]:
				leg += weights[row]
		leak = maxf(leak,absf(1. - leg))
	check(tested.x > 1500 and tested.y > 1500 and leak < .0002, "both soles independent of robe and tail")
	print("Mayor boot samples ", tested, " max attachment error=",leak)


func _actor(model: String, hz: int) -> void:
	var n := Npc.new()
	var key := "cat_frantic" if model == "cat_honey" else model
	var title := "Officer Brock" if key == "badger_patrol" else "Resident"
	if key == "badger_patrol":key = "badger"
	n.setup({"model":key,"role":CAST[model],"name":title,"height":1.,"vary":false,
			"at":Vector3.ZERO,"face":PI - .08},null)
	root.add_child(n)
	await _ground(n)
	if model == "cat_honey":
		n.alt_model(model)
		n._swap(true)
		n.extra["carrying"] = true
		n._drive_anim(0.,1./60.)
	var label := "%s %d Hz " % [model, hz]
	var layer := n._current_reaction()
	check(is_instance_valid(layer),label + "mounted")
	if not layer:
		n.free()
		return
	var sk := layer.get_skeleton()
	var probe := Probe.new()
	probe.watch(sk,layer)
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	n.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var dt := 1. / hz
	if hz == 60:
		if model in ["cat_frantic","cat_honey"]:_chef(n,model == "cat_honey")
		if model == "mayor_chuanshan":_boots(n)
		_walk_start(n,layer,label)
		_stride(n,probe,model)
		if Motion.STRIDE.has(model):
			await _reverse(n,probe,label)
		_interrupt(n,label)
	n.state = "idle"
	n.speech.line_started.emit("You heard me!")
	n.speech.voice_beat.emit(.84,true)
	await _step(n,probe,.36,dt)
	var command := probe.tilt.x
	if model == "jui_herder":
		check(probe.ear_motion > .09 and probe.peak < .001,label + "ears only at the pipe")
	else:
		check(command > .015 and command < .32,label + "spoken accent")
	if model == "medusa":
		check(probe.moving.size() == 24,label + "12 independent serpent pairs")
	if model == "casey":
		check(n.face_pose.jaw == sk.find_bone("casey_npc_jaw") and probe.jaw_motion > .009,label + "weighted jaw")
	await _step(n,probe,1.5,dt)
	check(not layer.active,label + "settled between lines")
	n.speech.line_started.emit("You heard me?")
	n.speech.voice_beat.emit(.84,true)
	await _step(n,probe,.73,dt)
	if model != "jui_herder":
		check(probe.tilt.x < -.012,label + "question lifts chin")
	if model == "casey":
		n.state = "sit"
		n.speech.line_started.emit("*hic*")
		await _step(n,probe,.13,dt)
		check(n.cur_anim == "sit" and probe.tilt.x < -.075,label + "seated hiccup")
		await _step(n,probe,.21,dt)
		check(probe.tilt.x > .025,label + "hiccup recovery")
	n.state = "walk"
	n.velocity = Vector3.BACK * n.speed
	await _step(n,probe,.30,dt,3.5)
	if model != "jui_herder":check(probe.tilt.y > .066,label + "turn across PI")
	await _step(n,probe,.30,dt,-3.5)
	if model != "jui_herder":check(probe.tilt.y < -.059,label + "counter-turn")
	check(probe.frames > hz * .4 and probe.contact_ok,label + "no contact drift")
	check(n.velocity == Vector3.BACK * n.speed,label + "no gameplay velocity writes")
	if model == "cat_honey":
		n._swap(false)
		check(not layer.active and n._current_reaction() == n._town_reaction,label + "jar swap releases pose")
	elif model == "mayor_chuanshan":
		check(probe.hem_peak > .016 and probe.hem_peak < .10,label + "bounded coat swing")
		check(probe.tail_peak > .01 and probe.tail_peak < .06,label + "tail trails the turn")
		check(probe.tail_lift < .00001,label + "tail height")
		n.velocity = Vector3.ZERO
		n.state = "idle"
		await _step(n,probe,.18,dt)
		check(layer._mantle.angle.w > .01,label + "hem follows braking")
		await _step(n,probe,1.9,dt)
		check(not layer.active and layer._mantle.velocity == Vector4.ZERO,label + "springs settle")
		print(label,"hem=",probe.hem_peak," tip travel=",probe.tail_peak," vertical=",probe.tail_lift)
		n.extra["opening_story_target"] = Vector3.ZERO
		await _step(n,probe,dt,dt)
		check(not layer.active,label + "opening owns Mayor")
		n.extra.erase("opening_story_target")
		n.hold("staff_swing", 1.)
		await _step(n,probe,dt,dt)
		check(not layer.active and n.cur_anim == "staff_swing",label + "staff swing")
	else:
		n.state = "flung"
		await _step(n,probe,dt,dt)
		check(not layer.active,label + "flung owns pose")
	n.free()


func _run() -> void:
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(20,1,20)
	collision.shape = floor_box
	floor_body.add_child(collision)
	floor_body.position.y = -.5
	root.add_child(floor_body)
	var ridge := _ridge()
	await _perch()
	for hz in [30,60,120]:
		for model in CAST:
			await _actor(model,hz)
	floor_body.free()
	ridge.free()
	check(seen.size() == Motion.STRIDE.size(), "every matched gait measured")
	if samples > 0:
		print("Foot pose gap RMS at clip handoff, model units, samples=", samples,
				" reset=",sqrt(reset/samples)," aligned=",sqrt(matched/samples))
	print("NPC PERFORMANCE SUMMARY ", passed, "/", passed + failed)
	quit(1 if failed else 0)
