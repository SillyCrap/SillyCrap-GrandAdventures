extends Node
## One prop plus one modifier. Body movement and town guitar logic remain in
## their current states; this owns only the mounted instrument and hoof pose.

const Guitar := preload("res://scripts/props/alf_guitar.gd")
const Tune := preload("res://scripts/props/alf_tune.gd")
const BODY := "res://animations/alf_noguitar.res"
const FRONT_LEFT := Vector3(0.0378, 0.2144, -0.0509)
const FRONT_RIGHT := Vector3(-0.0077, 0.2080, 0.0092)

class PlayingPose extends SkeletonModifier3D:
	var amount := 0.0
	var clock := 0.0
	var beat := 0.0
	var instrument: Node3D
	var upper: PackedInt32Array
	var lower: PackedInt32Array

	func _process_modification_with_delta(_dt: float) -> void:
		if amount <= 0.0 or not is_instance_valid(instrument):
			return
		var sk := get_skeleton()
		# Socket positions on the instrument face. Lowered neck goes in
		# Alf's left hoof, with the other hoof brushing across the strings.
		var sweep := 0.025 * sin(clock * 12.0) + 0.030 * sin(beat * PI)
		var left := sk.to_local(instrument.to_global(Vector3(.202, -.009, .051)))
		var right := sk.to_local(instrument.to_global(Vector3(-.034, sweep, .064)))
		_reach(sk, 0, left, FRONT_LEFT)
		_reach(sk, 1, right, FRONT_RIGHT)

	func _reach(sk: Skeleton3D, i: int, socket: Vector3, local_hoof: Vector3) -> void:
		var a := sk.get_bone_global_pose(upper[i])
		var b := sk.get_bone_global_pose(lower[i])
		var hoof := b * local_hoof
		var target := hoof.lerp(socket, amount)
		var l1 := a.origin.distance_to(b.origin)
		var l2 := b.origin.distance_to(hoof)
		var axis := a.origin.direction_to(target)
		if axis.length_squared() < 0.99 or l1 < 0.001 or l2 < 0.001:
			return
		var rest_bend := (b.origin-a.origin).slide(axis)
		var play_bend := Vector3(0, -0.86, -0.50).slide(axis)
		var bend := rest_bend.normalized().lerp(play_bend.normalized(), amount).normalized()
		if bend.length_squared() < 0.99:
			return
		var distance := clampf(a.origin.distance_to(target), absf(l1-l2)+.002, l1+l2-.008)
		var along := (l1*l1+distance*distance-l2*l2)/(2.0*distance)
		var knee := a.origin + axis*along + bend*sqrt(maxf(0.0,l1*l1-along*along))
		var wrist := a.origin + axis*distance
		var q1 := Quaternion(a.origin.direction_to(b.origin),a.origin.direction_to(knee)) * a.basis.orthonormalized().get_rotation_quaternion()
		var q2 := Quaternion(b.origin.direction_to(hoof),knee.direction_to(wrist)) * b.basis.orthonormalized().get_rotation_quaternion()
		var parent := sk.get_bone_global_pose(sk.get_bone_parent(upper[i])).basis.orthonormalized().get_rotation_quaternion()
		sk.set_bone_pose_rotation(upper[i],(parent.inverse()*q1).normalized())
		sk.set_bone_pose_rotation(lower[i],(q1.inverse()*q2).normalized())


var play_weight := 0.0
var time := 0.0
var beat_left := 0.0
var prop: MeshInstance3D
var pose: PlayingPose
var body: MeshInstance3D
var original: Mesh
var repaired: Mesh
var patched := false


static func make_for(actor: Node, actor_model: Node3D) -> Node:
	if not ResourceLoader.exists(BODY):
		return null
	var performance := (load("res://scripts/props/alf_performance.gd") as Script).new() as Node
	if not performance.mount(actor_model, load(BODY) as Mesh):
		performance.free()
		return null
	actor.add_child(performance)
	return performance


func mount(actor_model: Node3D, clean_body: Mesh) -> bool:
	var bones := actor_model.find_children("*","Skeleton3D",true,false)
	var bodies := actor_model.find_children("*","MeshInstance3D",true,false)
	if clean_body == null or bones.is_empty() or bodies.is_empty():
		return false
	var sk := bones[0] as Skeleton3D
	body = bodies[0] as MeshInstance3D
	original = body.mesh
	repaired = clean_body
	if original == null or repaired.get_surface_count() != original.get_surface_count():
		return false
	pose = PlayingPose.new()
	for side in ["L", "R"]:
		var upper_bone := sk.find_bone("frontupper." + side)
		var lower_bone := sk.find_bone("frontlower." + side)
		if upper_bone < 0 or lower_bone < 0:
			pose.free()
			return false
		pose.upper.append(upper_bone)
		pose.lower.append(lower_bone)
	prop = Guitar.new()
	prop.hide()
	actor_model.add_child(prop)
	pose.instrument = prop
	pose.active = false
	sk.add_child(pose)
	return true


func tap_note() -> void:
	beat_left = 0.28


func tick(playing: bool, dt: float) -> void:
	if not is_instance_valid(prop):
		return
	play_weight = move_toward(play_weight, 1.0 if playing else 0.0, dt*(1.8 if playing else 2.25))
	beat_left = maxf(0.0, beat_left - dt)
	if play_weight <= 0.0:
		if patched:
			_swap_geometry(false)
		time = 0.0
		return
	if not patched:
		_swap_geometry(true)
	time += dt
	var draw := smoothstep(0.0, 0.62, play_weight)
	var flip := smoothstep(0.29, 0.91, play_weight)
	var breath := sin(time * 3.8)
	prop.position = Vector3(-.075,.612,.071).lerp(Vector3(.018,.419,.247), draw)
	prop.position.z += .115 * sin(flip*PI)
	prop.position.y += .013 * breath * flip + .07 * sin(flip*PI)
	# Draw it clear of the shoulder first, then flip the headstock down
	# instead of sweeping it across Alf's glasses. Reverse on the put-away.
	prop.rotation = Vector3(-.54,-.04,.38).lerp(Vector3(.09,-.135,.22), draw)
	prop.rotation.z += flip * (-PI+.16+.022*breath)
	prop.scale = Vector3.ONE * .80
	pose.amount = smoothstep(.20,.85,play_weight)
	pose.clock = time
	pose.beat = beat_left / .28
	pose.active = pose.amount > 0.0


func _swap_geometry(on: bool) -> void:
	# Mesh-only replacement keeps the live rig, wardrobe, and the same
	# animation time. There is never a frame with two guitars visible.
	# Surface material may live on the original mesh, e.g. color and normals.
	var materials: Array[Material] = []
	for i in body.mesh.get_surface_count():
		materials.append(body.get_active_material(i))
	body.mesh = repaired if on else original
	for i in materials.size():
		body.set_surface_override_material(i, materials[i])
	patched = on
	prop.visible = on
	if not on:
		pose.active = false
