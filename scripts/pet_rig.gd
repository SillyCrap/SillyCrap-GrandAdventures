extends Node
class_name PetRig
## The physical side of a pet's skeleton, on top of its animations:
##   - springs: the tail, tongue, Stiffles' bell, Larry's mug and legacy scarves swing and bounce as they move
##   - look-at: the head turns towards whatever's interesting (the other pet, honey, where they're going)
##   - ragdoll: knocked over, a big fall, smacking into a wall, tumbling into the chasm: the body goes limp,
##     tumbles with real physics, then they scramble back up (the ragdoll blends back into the animation)
## Built from the skeleton in code, so the models need nothing extra.

signal ragdoll_started
signal got_up

## The order modifiers run in: animation -> look-at -> springs -> ragdoll (ragdoll wins while it's on).
var pet: Node3D
var sk: Skeleton3D
var look: LookAtModifier3D
var look_target: Node3D
var springs: SpringBoneSimulator3D
var sim: PhysicalBoneSimulator3D
var bodies := {}                    # bone name -> PhysicalBone3D

var kind := "stiffles"
var ragdolling := false
var recovering := false
var rag_t := 0.0
var rag_min := 1.4
var rest_t := 0.0
var _recovery_tween:Tween

const RAGDOLL_LAYER := 8            # physics layer 4: ragdoll parts (they collide with the world only)

# what each part is made of: [bone, child to measure to (or "" for a fixed length), radius, mass, joint, swing, twist]
const PARTS_SCALE := 1.0


func setup(owner_pet: Node3D, skeleton: Skeleton3D, who: String, detached_scarf := false) -> PetRig:
	pet = owner_pet
	sk = skeleton
	name = "Rig"
	_look_at()
	_springs(who, detached_scarf)
	kind = who
	return self


# ------------------------------------------------------------------ look-at

func _look_at() -> void:
	var head := sk.find_bone("head")
	if head < 0:
		return
	look_target = Node3D.new()
	look_target.name = "LookTarget"
	look_target.top_level = true
	pet.add_child(look_target)
	look = LookAtModifier3D.new()
	look.name = "HeadLook"
	sk.add_child(look)
	look.bone = head
	# which of the head bone's own axes points out of the face, and which is "up" for turning left / right
	var rest := sk.get_bone_global_rest(head).basis.orthonormalized()
	var fwd := rest.inverse() * Vector3(0, 0, 1)                 # the models look down +Z
	var up := rest.inverse() * Vector3(0, 1, 0)
	look.forward_axis = _axis_enum(fwd)
	look.primary_rotation_axis = _axis_index(up)
	look.use_secondary_rotation = true
	look.use_angle_limitation = true
	look.symmetry_limitation = true
	look.primary_limit_angle = deg_to_rad(140.0)                  # 70 each way
	look.primary_damp_threshold = 0.7
	look.secondary_limit_angle = deg_to_rad(70.0)
	look.secondary_damp_threshold = 0.7
	look.duration = 0.35
	look.transition_type = Tween.TRANS_SINE
	look.ease_type = Tween.EASE_IN_OUT
	look.influence = 0.8
	look.target_node = look_target.get_path()


func _axis_enum(v: Vector3) -> int:
	var a := v.abs()
	if a.x >= a.y and a.x >= a.z:
		return SkeletonModifier3D.BONE_AXIS_PLUS_X if v.x > 0 else SkeletonModifier3D.BONE_AXIS_MINUS_X
	if a.y >= a.z:
		return SkeletonModifier3D.BONE_AXIS_PLUS_Y if v.y > 0 else SkeletonModifier3D.BONE_AXIS_MINUS_Y
	return SkeletonModifier3D.BONE_AXIS_PLUS_Z if v.z > 0 else SkeletonModifier3D.BONE_AXIS_MINUS_Z


func _axis_index(v: Vector3) -> int:
	var a := v.abs()
	if a.x >= a.y and a.x >= a.z:
		return Vector3.AXIS_X
	return Vector3.AXIS_Y if a.y >= a.z else Vector3.AXIS_Z


## Point the head at [at] (world), or let it rest ([at] null: straight ahead).
func look_at_point(at: Variant, weight := 0.8) -> void:
	if look == null:
		return
	if at == null:
		look.influence = move_toward(look.influence, 0.0, 0.05)
		return
	look_target.global_position = at
	look.influence = move_toward(look.influence, weight, 0.05)


# ------------------------------------------------------------------ springs

func _springs(who: String, detached_scarf: bool) -> void:
	springs = SpringBoneSimulator3D.new()
	springs.name = "Springs"
	sk.add_child(springs)
	var chains := [                                               # [root, end, tip length, stiffness, drag, gravity]
		["tail", "tail", 0.22, 1.6, 0.35, 0.4],
		["tongue", "tongue_3", 0.05, 1.2, 0.45, 0.9],
	]
	if (who=="casey" and sk.find_bone("casey_tail_tip")>=0) or who=="belton":
		chains.pop_front() # Their dedicated modifiers already own the tail.
	if who == "stiffles":
		# The jaw pins the tongue root. Let all three links lag and flop,
		# including during a fall. This is independent of eye and lip acting.
		chains[1] = ["tongue", "tongue_3", .053, .88, .35, 1.12]
		# Centre of the brass shell in the actual bell bind frame.
		chains.append(["bell", "bell", .181, 2.35, .44, 1.1])
	else:
		if not detached_scarf:
			chains.append(["scarf", "scarf", 0.29, 0.91, 0.49, 1.35])
		if who == "larry":
			chains.append(["mug", "mug", .27, 3.8, .47, .54])
		else:
			chains.append(["mug", "mug", 0.08, 0.9, 0.3, 1.4])
	var ok := chains.filter(func(c): return sk.find_bone(c[0]) >= 0 and sk.find_bone(c[1]) >= 0)
	springs.setting_count = ok.size()
	for i in ok.size():
		var c: Array = ok[i]
		springs.set_root_bone_name(i, c[0])
		springs.set_end_bone_name(i, c[1])
		springs.set_extend_end_bone(i, true)
		springs.set_end_bone_direction(i, SpringBoneSimulator3D.BONE_DIRECTION_FROM_PARENT)
		if (who == "stiffles" and c[0] in ["bell", "tongue"]) or (who == "larry" and c[0] in ["mug", "tongue"]):
			# These terminal bones point down their own +Y axis. Extending
			# the line from the head to the horn swings the wrong lever.
			springs.set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
		springs.set_end_bone_length(i, c[2])
		springs.set_stiffness(i, c[3])
		springs.set_drag(i, c[4])
		springs.set_gravity(i, c[5])
		springs.set_gravity_direction(i, Vector3.DOWN)
		springs.set_radius(i, 0.02)
		if who in ["stiffles", "larry"] and c[0] == "tongue" and springs.get_joint_count(i) == 3:
			# A firmer root keeps the tongue over the lower teeth. The free
			# tip carries through after a head turn or a stop.
			springs.set_individual_config(i, true)
			for joint in 3:
				springs.set_joint_gravity_direction(i, joint, Vector3.DOWN)
				springs.set_joint_stiffness(i, joint, [4.6, 1.4, .74][joint])
				springs.set_joint_drag(i, joint, [.53, .31, .23][joint])
				springs.set_joint_gravity(i, joint, [.34, .82, 1.12][joint])
				springs.set_joint_radius(i, joint, .012)
		if c[0] == "scarf" and sk.find_bone("chest") >= 0:
			springs.set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
			var guard := SpringBoneCollisionSphere3D.new()
			guard.name = "ScarfChestGuard"
			guard.bone_name = &"chest"
			guard.radius = 0.16
			var chest := sk.get_bone_global_rest(sk.find_bone("chest"))
			guard.position_offset = chest.affine_inverse() * Vector3(0.0, -0.22, 0.46)
			springs.add_child(guard)
			# The scarf uses a small chest contact, not an obstacle for the
			# separately animated tongue, mug, or tail.
			for chain in ok.size():
				springs.set_enable_all_child_collisions(chain, false)
			springs.set_collision_count(i, 1)
			springs.set_collision_path(i, 0, springs.get_path_to(guard))


func spring_count() -> int:
	return springs.setting_count if springs else 0


# ------------------------------------------------------------------ ragdoll

## How many parts the ragdoll has (it's built when they go limp, and taken away once they're up:
## squash and stretch scales the body, which physics bodies can't take).
func part_count() -> int:
	return 5 + 8 if sk.find_bone("FL_upper") >= 0 else 5


func _ragdoll(who: String) -> void:
	bodies.clear()
	sim = PhysicalBoneSimulator3D.new()
	sim.name = "Ragdoll"
	sk.add_child(sim)
	var big := who == "larry"
	var torso := 0.24 if big else 0.2
	# bone, the bone it reaches to (for its length), radius, mass, joint (0 none, 1 cone, 2 hinge), swing / limit, twist
	var parts := [
		["hips", "chest", torso, 4.0, 0, 0.0, 0.0],
		["chest", "neck", torso * 1.05, 4.0, 1, 18.0, 10.0],
		["neck", "head", torso * 0.4, 0.8, 1, 35.0, 15.0],
		["head", "", torso * 0.6, 1.5, 1, 40.0, 20.0],
		["tail", "", torso * 0.2, 0.2, 1, 45.0, 20.0],
	]
	for leg in ["FL", "FR", "BL", "BR"]:
		parts.append([leg + "_upper", leg + "_lower", torso * 0.28, 0.5, 1, 50.0, 10.0])
		parts.append([leg + "_lower", leg + "_hoof", torso * 0.22, 0.35, 2, 70.0, 0.0])
	for p in parts:
		var bi := sk.find_bone(p[0])
		if bi < 0:
			continue
		var rest := sk.get_bone_global_rest(bi)
		var length := 0.0
		if p[1] != "" and sk.find_bone(p[1]) >= 0:
			length = rest.origin.distance_to(sk.get_bone_global_rest(sk.find_bone(p[1])).origin)
		else:
			length = p[2] * 2.2
		length = maxf(length, p[2] * 1.2)
		var pb := PhysicalBone3D.new()
		pb.name = "PB_" + p[0]
		pb.set("bone_name", p[0])
		pb.transform = rest
		pb.mass = p[3]
		pb.friction = 0.9
		pb.bounce = 0.15
		pb.linear_damp = 0.3
		pb.angular_damp = 2.5
		pb.collision_layer = RAGDOLL_LAYER
		pb.collision_mask = 1
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = p[2]
		cap.height = maxf(length + p[2] * 0.4, p[2] * 2.05)
		cs.shape = cap
		cs.position = Vector3(0, length * 0.5, 0)                 # along the bone (+Y), from its joint
		pb.add_child(cs)
		match int(p[4]):
			1:
				pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
				pb.set("joint_constraints/swing_span", float(p[5]))
				pb.set("joint_constraints/twist_span", float(p[6]))
			2:
				pb.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
				pb.set("joint_constraints/angular_limit_enabled", true)
				pb.set("joint_constraints/angular_limit_upper", float(p[5]))
				pb.set("joint_constraints/angular_limit_lower", -5.0)
			_:
				pb.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
		sim.add_child(pb)
		bodies[p[0]] = pb
	sim.influence = 0.0
	sim.active = false


## Go limp: [push] is added to every part's speed (m/s), [spin] to their turning (rad/s).
func ragdoll(push: Vector3, spin := Vector3.ZERO, at_least := 1.4) -> void:
	if pet.death_active:return
	# The ferry owns the passenger transform. Detached physical bones would
	# otherwise fall independently in flight and pull the player into the void
	# on arrival. A genuine leave/faint is deliberately still permitted.
	if pet.frozen and (pet.has_meta("dolphin_ride") or pet.has_meta("ferry_fare_denial")) and not pet.fainted:
		return
	if ragdolling:                                                 # already down: just another shove
		for pb in bodies.values():
			pb.linear_velocity += push
		return
	if sim == null:
		pet.squash = 0.0                                             # un-squash first: physics bodies can't be scaled
		pet.model_root.scale = Vector3.ONE
		_ragdoll(kind)
	ragdolling = true
	recovering = false
	rag_t = 0.0
	rest_t = 0.0
	rag_min = at_least
	sim.active = true
	sim.influence = 1.0
	if look:
		look.influence = 0.0
	sim.physical_bones_add_collision_exception(pet.get_rid())
	sim.physical_bones_start_simulation()
	var v: Vector3 = pet.velocity
	for pb in bodies.values():
		pb.linear_velocity = v + push
		pb.angular_velocity = spin
	ragdoll_started.emit()


func stop_now() -> void:
	if _recovery_tween and _recovery_tween.is_valid():_recovery_tween.kill()
	_recovery_tween=null
	if not ragdolling:
		return
	_take_down()
	ragdolling = false
	recovering = false


func _take_down() -> void:
	if sim:
		sim.physical_bones_stop_simulation()
		if sim.get_parent():sim.get_parent().remove_child(sim)
		sim.queue_free()
		sim = null
	bodies.clear()


func hips_position() -> Vector3:
	var h = bodies.get("hips")
	return h.global_position if h else pet.global_position


## Which way the body is pointing while it's down (hips to chest, flat).
func body_heading() -> Vector3:
	var h = bodies.get("hips"); var c = bodies.get("chest")
	if h == null or c == null:
		return Vector3.ZERO
	var d: Vector3 = c.global_position - h.global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else Vector3.ZERO


## Each physics frame while ragdolling. Returns true while the pet should stay out of control.
func step(dt: float) -> bool:
	if not ragdolling:
		return false
	rag_t += dt
	var moving := 0.0
	for pb in bodies.values():
		moving = maxf(moving, pb.linear_velocity.length())
	rest_t = rest_t + dt if moving < 1.2 else 0.0
	if not recovering and rag_t > rag_min and (rest_t > 0.35 or rag_t > rag_min + 2.5):
		_get_up()
	return true


## Back on their feet: the animated pose (standing, shaking it off) fades in over the limp one.
func _get_up() -> void:
	recovering = true
	var tw := create_tween()
	_recovery_tween=tw
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(sim, "influence", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		_recovery_tween=null
		_take_down()
		ragdolling = false
		recovering = false
		got_up.emit())
