extends Node
## One prop plus one modifier. Body movement and town guitar logic remain in
## their current states; this owns only the mounted instrument and hoof pose.

const Notes := preload("res://scripts/visual/alf_notes.gd")
const Guitar := preload("res://scripts/props/alf_guitar.gd")
const Tune := preload("res://scripts/props/alf_tune.gd")
const FITTED_BODY := "res://assets/models/folk/coat/alf_playing_hide.res"
const BODY := "res://animations/alf_noguitar.res"
const FRONT_LEFT := Vector3(0.0378, 0.2144, -0.0509)
const FRONT_RIGHT := Vector3(-0.0077, 0.2080, 0.0092)
const BACK_LEFT := Vector3(0.0085, 0.200, -0.078)
const BACK_RIGHT := Vector3(-0.0085, 0.200, 0.058)
const REAR_PIVOT := Vector3(0.0, 0.012, -0.213)
const BALANCE_SHIFT := Vector3(0.0,-0.014,0.069)

class PlayingPose extends SkeletonModifier3D:
	var amount := 0.0
	var clock := 0.0
	var beat := 0.0
	var fret_slide := 0.0
	var rear := 0.0
	var rig_pitch := 0.0
	var instrument: Node3D
	var upper: PackedInt32Array
	var lower: PackedInt32Array
	var root_bone := -1
	var neck_bone := -1
	var head_bone := -1

	func _process_modification_with_delta(_dt: float) -> void:
		if not is_instance_valid(instrument):
			return
		var sk := get_skeleton()
		if rear > 0.0 and root_bone >= 0:
			# Pivot his weight over both hind hooves before his front paws
			# reach for the guitar. This is pose-only; the actor root,
			# floor/contact queries, and movement controller do not move.
			var left_plant := sk.get_bone_global_pose(lower[2]) * BACK_LEFT
			var right_plant := sk.get_bone_global_pose(lower[3]) * BACK_RIGHT
			var original := sk.get_bone_global_pose(root_bone)
			var tilt := Basis(Vector3.RIGHT, rig_pitch)
			var posture := Transform3D(tilt, REAR_PIVOT-tilt*REAR_PIVOT+BALANCE_SHIFT*rear)
			sk.set_bone_global_pose(root_bone,posture*original)
			_reach(sk, 2, left_plant, BACK_LEFT, rear, Vector3(0,0.1,1))
			_reach(sk, 3, right_plant, BACK_RIGHT, rear, Vector3(0,0.1,1))
			# Look ahead over his glasses instead of staring up the cliff.
			_bend(sk, neck_bone, .31*rear)
			_bend(sk, head_bone, .37*rear)
		if amount <= 0.0:
			return
		# One paw fingers the fretboard, the other brushes across the
		# strings. Both targets follow the actual flipped prop.
		var sweep := .026 * sin(clock * 12.0) + .037 * sin(beat * PI)
		var left := sk.to_local(instrument.to_global(Vector3(.202+fret_slide, -.009, .051)))
		var right := sk.to_local(instrument.to_global(Vector3(-.034, sweep, .064)))
		_reach(sk, 0, left, FRONT_LEFT, amount, Vector3(0,-.86,-.50))
		_reach(sk, 1, right, FRONT_RIGHT, amount, Vector3(0,-.86,-.50))

	func _bend(sk: Skeleton3D, bone: int, angle: float) -> void:
		if bone < 0:
			return
		var local_axis := sk.get_bone_global_pose(bone).basis.orthonormalized().transposed() * Vector3.RIGHT
		sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone)*Quaternion(local_axis.normalized(),angle))

	func _reach(sk: Skeleton3D, i: int, socket: Vector3, local_hoof: Vector3, weight: float, pole: Vector3) -> void:
		var a := sk.get_bone_global_pose(upper[i])
		var b := sk.get_bone_global_pose(lower[i])
		var hoof := b * local_hoof
		var target := hoof.lerp(socket, weight)
		var l1 := a.origin.distance_to(b.origin)
		var l2 := b.origin.distance_to(hoof)
		var axis := a.origin.direction_to(target)
		if axis.length_squared() < 0.99 or l1 < 0.001 or l2 < 0.001:
			return
		var rest_bend := (b.origin-a.origin).slide(axis)
		var play_bend := pole.slide(axis)
		var bend := rest_bend.normalized().lerp(play_bend.normalized(), weight).normalized()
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
var fret_step := 0
var fret_slide := 0.0
var prop: MeshInstance3D
var pose: PlayingPose
var body: MeshInstance3D
var original: Mesh
var repaired: Mesh
var patched := false
var notes: Notes
var pending_note := false


static func make_for(actor: Node, actor_model: Node3D) -> Node:
	# Both fitted skins have the same headband shapes and skin bindings.
	# Keep the original fallback for standalone or undressed models.
	var driver := actor_model.find_child("CastMaterials",true,false)
	var path := FITTED_BODY if driver and driver.key=="alf" else BODY
	if not ResourceLoader.exists(path):
		return null
	var performance := (load("res://scripts/props/alf_performance.gd") as Script).new() as Node
	if not performance.mount(actor_model, load(path) as Mesh):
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
	var driver := sk.get_node_or_null("CastMaterials")
	body = driver.body if driver and driver.key=="alf" else bodies[0] as MeshInstance3D
	original = body.mesh
	repaired = clean_body
	if original == null or repaired.get_surface_count() != original.get_surface_count():
		return false
	pose = PlayingPose.new()
	pose.root_bone = sk.find_bone("root")
	pose.neck_bone = sk.find_bone("neck")
	pose.head_bone = sk.find_bone("head")
	for leg in ["front", "back"]:
		for side in ["L","R"]:
			var upper_bone := sk.find_bone(leg + "upper." + side)
			var lower_bone := sk.find_bone(leg + "lower." + side)
			if upper_bone < 0 or lower_bone < 0:
				pose.free()
				return false
			pose.upper.append(upper_bone)
			pose.lower.append(lower_bone)
	prop = Guitar.new()
	prop.hide()
	actor_model.add_child(prop)
	notes = Notes.new()
	actor_model.add_child(notes)
	pose.instrument = prop
	pose.active = false
	sk.add_child(pose)
	return true


func tap_note() -> void:
	pending_note = true
	beat_left = 0.28
	fret_step = (fret_step + 1) % 5


func tick(playing: bool, dt: float) -> void:
	if not is_instance_valid(prop):
		return
	play_weight = move_toward(play_weight, 1.0 if playing else 0.0, dt*(1.8 if playing else 2.25))
	beat_left = maxf(0.0, beat_left - dt)
	fret_slide = move_toward(fret_slide, float([0.0,.014,.025,.010,-.012][fret_step]),dt*.22)
	if not playing:
		pending_note = false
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
	pose.rear = smoothstep(.13,.85,play_weight)
	pose.rig_pitch = pose.rear * (-.89 + .023*breath)
	var across_hips := Basis(Vector3.RIGHT,pose.rig_pitch)
	prop.position = Vector3(-.075,.612,.071).lerp(Vector3(.018,.419,.247), draw)
	prop.position.z += .115 * sin(flip*PI)
	prop.position.y += .013 * breath * flip + .07 * sin(flip*PI)
	# Draw it clear of the shoulder first, then flip the headstock down
	# instead of sweeping it across Alf's glasses. Reverse on the put-away.
	prop.rotation = Vector3(-.54,-.04,.38).lerp(Vector3(.09,-.135,.22), draw)
	prop.rotation.z += flip * (-PI+.16+.022*breath)
	var pos := REAR_PIVOT + across_hips*(prop.position-REAR_PIVOT)
	var orient := Basis.from_euler(prop.rotation)
	# Keep the soundboard facing the audience as his shoulders rear.
	orient = Basis(Vector3.RIGHT,pose.rig_pitch*.35)*orient
	prop.transform = Transform3D(orient.scaled(Vector3.ONE*.80),pos+(BALANCE_SHIFT+Vector3.BACK*.022)*pose.rear)
	pose.amount = smoothstep(.20,.85,play_weight)
	pose.clock = time
	pose.beat = beat_left / .28
	pose.fret_slide = fret_slide
	pose.active = pose.amount > 0.0 or pose.rear > 0.0
	# Wait for this frame's flip and rear before sampling the strings.
	# In the opening flourish the first pluck arrives during the draw.
	if not prop.is_visible_in_tree() or dt>.15:
		notes.clear()
		pending_note = false
		return
	notes.advance(dt)
	if pending_note and draw>.33:
		notes.pluck(prop.transform*Vector3(-.023,0.,.056))
		pending_note = false


func _swap_geometry(on: bool) -> void:
	# Mesh-only replacement keeps the live rig, wardrobe, and the same
	# animation time. There is never a frame with two guitars visible.
	# Surface material may live on the original mesh, e.g. color and normals.
	var materials: Array[Material] = []
	for i in body.mesh.get_surface_count():
		materials.append(body.get_active_material(i))
	var cloth := PackedFloat32Array()
	for i in body.get_blend_shape_count():
		cloth.append(body.get_blend_shape_value(i))
	body.mesh = repaired if on else original
	for i in mini(cloth.size(),body.get_blend_shape_count()):
		body.set_blend_shape_value(i,cloth[i])
	for i in materials.size():
		body.set_surface_override_material(i, materials[i])
	patched = on
	prop.visible = on
	if not on:
		notes.clear()
		pose.active = false
