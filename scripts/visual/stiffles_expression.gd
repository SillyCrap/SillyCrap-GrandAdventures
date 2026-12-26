extends SkeletonModifier3D
## The ordinary goat has two independent textured eyeballs, spherical lids
## and brows. Keep the sockets attached to the head. The tongue is owned
## entirely by PetRig's three-link spring, including while looking about.
const CONTROLS := [&"eye_L", &"eye_R", &"lid_L", &"lid_R", &"brow_L", &"brow_R"]
const GLANCES := [Vector2(.08, -.04), Vector2(-.29, .04), Vector2(-.22, -.09),
	Vector2(.07, -.13), Vector2(.27, .13), Vector2(.22, .08), Vector2(-.04, -.08)]
var actor: Node3D
var ids := PackedInt32Array()
var rest: Array[Transform3D] = []
var head := -1
var bind_head: Transform3D
var up: Vector3
var gaze := Vector2.ZERO
var closure := 0.0
var brow := 0.0
var time := 0.0
var glance := 0
var wait := 0.0
var blink_wait := 0.0
var blink_time := -1.0
var rng := RandomNumberGenerator.new()


static func attach(sk: Skeleton3D, pet: Node3D) -> void:
	if sk.has_node("StifflesExpression") or sk.find_bone("head") < 0:
		return
	for bone in CONTROLS:
		if sk.find_bone(bone) < 0:
			return
	var face = load("res://scripts/visual/stiffles_expression.gd").new()
	face.name = "StifflesExpression"
	face.actor = pet
	face.head = sk.find_bone("head")
	face.bind_head = sk.get_bone_global_rest(face.head)
	face.up = face.bind_head.basis.inverse() * Vector3.UP
	for bone in CONTROLS:
		var id := sk.find_bone(bone)
		face.ids.append(id)
		face.rest.append(sk.get_bone_rest(id))
	face.rng.seed = pet.get_instance_id()
	face.wait = face.rng.randf_range(.45, 1.35)
	face.blink_wait = face.rng.randf_range(1.35, 2.65)
	sk.add_child(face)


func _process_modification_with_delta(delta: float) -> void:
	if delta <= 0 or not is_instance_valid(actor) or not actor.is_visible_in_tree():
		return
	var sk := get_skeleton()
	var rig = actor.rig
	var asleep: bool = actor.dozing or actor.fainted
	var limp: bool = rig != null and rig.ragdolling
	var intent: bool = actor.winding or actor.charging > 0.0
	var surprised: bool = actor.cur_anim in ["air", "headbutt", "happy", "dance"]
	var dt := minf(delta, .08)
	time += dt
	wait -= dt
	if wait <= 0:
		glance = (glance + 1) % GLANCES.size()
		wait = rng.randf_range(.62, 1.72)
	var target: Vector2 = GLANCES[glance]
	var attention := false
	# Reuse the head's existing target selection for honey and a nearby
	# friend. Evaluate the residual direction after the head has turned.
	if rig != null and rig.look and rig.look.influence > .08 and rig.look_target:
		var local := sk.to_local(rig.look_target.global_position)
		var direction := bind_head.basis * (sk.get_bone_global_pose(head).affine_inverse() * local)
		if direction.length_squared() > .0025 and direction.z > -.05:
			target = Vector2(atan2(direction.x, direction.z), atan2(direction.y, Vector2(direction.x, direction.z).length()))
			target = target.clamp(Vector2(-.31, -.18), Vector2(.31, .19))
			target += GLANCES[glance] * .09
			attention = true
	if intent:
		target = Vector2(0.0, -.065)
	elif asleep or limp:
		target = Vector2.ZERO
	elif surprised and not attention:
		target = Vector2(0.0, .105)
	gaze = gaze.lerp(target, 1.0 - exp(-dt * (22.0 if attention or intent else 16.0)))
	blink_wait -= dt
	if blink_wait <= 0 and not intent:
		blink_time = 0.0
		blink_wait = rng.randf_range(2.65, 5.05)
	var blink := 0.0
	if blink_time >= 0:
		blink_time += dt
		blink = smoothstep(0.0, .088, blink_time) * (1.0 - smoothstep(.127, .317, blink_time))
		if blink_time >= .317:
			blink_time = -1.0
	var sleepy := .145 + .058 * sin(time * 1.43)
	var squint := .24 if intent else (.018 if surprised else sleepy)
	if asleep or limp:
		squint = 1.0
	closure = lerpf(closure, maxf(squint, blink), 1.0 - exp(-dt * (39.0 if blink > .0 else 15.0)))
	var expression := -1.0 if intent else (1.0 if surprised else (.48 if attention else -.16))
	if asleep or limp:
		expression = -.48
	brow = lerpf(brow, expression, 1.0 - exp(-dt * 12.0))
	# The imported left and right bases differ. On both eyes local +Y is
	# forward, +Z is up. On the lids +Y is the horizontal hinge axis.
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		# Neutral painted pupil directions in the GLB differ by 71 degrees.
		# Aim them along the muzzle before applying a common gaze offset.
		var trim := Vector2(-.080, -.156) if i == 0 else Vector2(.935, .139)
		var eyes := Quaternion(Vector3.BACK, gaze.x + trim.x) * Quaternion(Vector3.RIGHT, gaze.y + trim.y)
		rotate_control(sk, i, eyes)
		rotate_control(sk, i + 2, Quaternion(Vector3.UP, deg_to_rad(151.0) * closure))
		var lift := brow * .008 + side * gaze.x * .009 - closure * .003
		sk.set_bone_pose_position(ids[i+4], rest[i+4].origin + up * lift)
		rotate_control(sk, i + 4, Quaternion(Vector3.UP, side * (.11 * brow - .025)))


func rotate_control(sk: Skeleton3D, index: int, offset: Quaternion) -> void:
	var bind := rest[index].basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(ids[index], (bind * offset).normalized())
