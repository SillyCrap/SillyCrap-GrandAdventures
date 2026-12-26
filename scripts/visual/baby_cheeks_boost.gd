extends Node3D
## Visual only: no collider, squad membership, save entry, or extra jump.
const RUN_TIME := 0.15
const CONTACT_TIME := 0.23
const FEATHER_TIME := 0.43
const MOTION := preload("res://scripts/visual/cheeks_air_motion.gd")
const CHICK := "res://assets/models/folk/chick.glb"
var owner_pet: Node3D
var side := Vector3.RIGHT
var model: Node3D
var anim: AnimationPlayer
var motion: MOTION
var marks: Array[MeshInstance3D] = []
var feathers: Array[MeshInstance3D] = []
var feather_velocity: Array[Vector3] = []
var elapsed := 0.0
var popped := false
var ground_y := -INF
var contact_at := Vector3.ZERO


func setup(pet: Node3D, heading: Vector3, floor_y: float) -> void:
	owner_pet = pet
	side = heading.cross(Vector3.UP).normalized()
	ground_y = floor_y


func _ready() -> void:
	name = "BabyCheeksBoost"
	# Own the presentation only; the current real chick squad is never touched.
	model = (load(CHICK) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * 0.57
	add_child(model)
	var players := model.find_children("*", "AnimationPlayer")
	if not players.is_empty():
		anim = players[0] as AnimationPlayer
		if anim.has_animation(&"run"):
			anim.play(&"run")
			anim.pause()
	var rigs := model.find_children("*", "Skeleton3D")
	if not rigs.is_empty():
		motion = MOTION.new()
		(rigs[0] as Skeleton3D).add_child(motion)
	# Baby's red cap, matching Cheeks without shrinking the adult rig.
	var cap := SphereMesh.new()
	cap.radial_segments = 14
	cap.rings = 6
	cap.radius = 0.13
	cap.height = 0.16
	_piece(model, cap, Color("#b92425"), Vector3(-.01, .943, -.149))
	var brim := BoxMesh.new()
	brim.size = Vector3(.195, .026, .198)
	_piece(model, brim, Color("#70191e"), Vector3(-.01, .895, -.268))
	# Bold tapered streaks are in the world, not over the whole split screen.
	var streak := _leaf(Vector2(.68, .038))
	for i in 4:
		marks.append(_piece(self, streak, Color("#fff2b1") if i % 2 else Color("#f8b951"), Vector3.ZERO, true))
	approach(0.0)


func _leaf(size: Vector2) -> ArrayMesh:
	var a := Vector3(-size.x * .56, 0, 0)
	var b := Vector3(size.x * .15, size.y * .55, 0)
	var c := Vector3(size.x * .53, 0, 0)
	var d := Vector3(size.x * .02, -size.y * .43, 0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([a, b, c, a, c, d])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _piece(parent: Node3D, mesh: Mesh, color: Color, at: Vector3, flat := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if flat:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	parent.add_child(part)
	return part


func approach(age: float) -> void:
	var run := clampf(age / RUN_TIME, 0.0, 1.0)
	var hop := smoothstep(RUN_TIME, CONTACT_TIME, age)
	var lateral := lerpf(1.64, .34, run * run * (1.46 - .46 * run))
	lateral = lerpf(lateral, .10, hop)
	var low := maxf(-1.02, ground_y - owner_pet.global_position.y + .015)
	var y := lerpf(low, -.565, hop)
	# In a last-frame double jump the helper still remains above the real floor.
	y = maxf(y, ground_y - owner_pet.global_position.y)
	position = side * lateral + Vector3.UP * y
	model.rotation.y = atan2(-side.x, -side.z)
	var stride := run * TAU * 1.42
	var gather := smoothstep(.71, .98, run) * (1.0 - hop)
	model.rotation.x = .27 + .11 * sin(stride) + .16 * gather if age < RUN_TIME \
		else MOTION.body_pitch(MOTION.Beat.BABY_LEAP, age - RUN_TIME)
	model.rotation.z = .12 * sin(stride + .4) * (1.0 - hop)
	model.position.y = .088 * absf(sin(stride)) * (1.0 - hop) - .08 * gather
	model.scale = Vector3(.57 + .045 * gather, .57 - .085 * gather + .058 * hop, .57 + .045 * gather)
	if anim and anim.has_animation(&"run"):
		var length := anim.get_animation(&"run").length
		anim.seek(fposmod(run * length * 1.42, length), true)
	if motion:
		motion.sample(MOTION.Beat.BABY_LEAP if age >= RUN_TIME else MOTION.Beat.REST, age - RUN_TIME)
	var angle := atan2(-side.z, side.x)
	for i in marks.size():
		var mark := marks[i]
		mark.position = side * (.35 + i * .13) + Vector3.UP * (.16 + .085 * i) + side.cross(Vector3.UP) * ((i % 2) * .25 - .13)
		mark.rotation.y = angle
		mark.scale.x = 1.0 + .3 * sin(run * TAU + i)
		mark.visible = age < RUN_TIME


func pop() -> void:
	if popped:
		return
	popped = true
	elapsed = 0.0
	# The helper's cap is the contact cue. Burst stays behind as the parent rises.
	contact_at = global_position + Vector3.UP * .57
	set_as_top_level(true)
	global_position = contact_at
	model.hide()
	for mark in marks:
		mark.hide()
	var leaf := _leaf(Vector2(.29, .095))
	for i in 10:
		var a := float(i) * TAU / 10.0
		var piece := _piece(self, leaf, Color("#fff5d7") if i % 3 == 0 else Color("#ffd369"), Vector3.ZERO, true)
		piece.rotation = Vector3(a*.7, a, a*.8)
		feathers.append(piece)
		feather_velocity.append(Vector3(cos(a) * (1.5 + i % 3 * .59), 1.23 + (i % 4) * .34, sin(a) * (1.64 + i % 2 * .64)))
	set_process(true)


func _process(dt: float) -> void:
	if not popped:
		return
	elapsed += dt
	var shrink := 1.0 - smoothstep(.20, FEATHER_TIME, elapsed)
	for i in feathers.size():
		var piece := feathers[i]
		piece.position = feather_velocity[i] * elapsed + Vector3.DOWN * 4.6 * elapsed * elapsed
		piece.rotation.y += dt * (5 + i % 3)
		piece.rotation.z += dt * (8 - i % 4)
		piece.scale = Vector3.ONE * maxf(.01, shrink)
	if elapsed >= FEATHER_TIME:
		queue_free()
