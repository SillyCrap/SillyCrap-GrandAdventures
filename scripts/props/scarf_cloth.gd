extends SkeletonModifier3D
## Extend Larry's existing scarf spring with two increasingly loose fabric
## folds. The collar remains on the original bones and no mesh tiers change.

const MESH_TOOLS = preload("res://scripts/muzzle_shapes.gd")
const MID := &"scarf_cloth_fold"
const HEM := &"scarf_cloth_hem"
static var _variants: Dictionary = {}

var actor: Node3D
var middle := -1
var tip := -1
var bend_mid := Vector2.ZERO
var bend_tip := Vector2.ZERO
var speed_mid := Vector2.ZERO
var speed_tip := Vector2.ZERO
var _prior_velocity := Vector3.ZERO
var _clock := 0.0
var _previous_valid := false
var _last_at := Vector3.ZERO


static func attach(who: Node3D, model: Node3D, sk: Skeleton3D) -> void:
	var root := sk.find_bone("scarf")
	if root < 0 or sk.find_bone(MID) >= 0:
		return
	for kid in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := kid as MeshInstance3D
		var source := mesh_node.mesh as ArrayMesh
		if not mesh_node.skin or not source or source.get_blend_shape_count() != 0:
			continue
		var orig_skin := mesh_node.skin
		var bind := -1
		for b in orig_skin.get_bind_count():
			if orig_skin.get_bind_name(b) == &"scarf" or orig_skin.get_bind_bone(b) == root:
				bind = b
				break
		if bind < 0:
			continue
		var scarf_rest := sk.get_bone_global_rest(root)
		var id := source.resource_path + ":" + str(bind) + ":" + str(orig_skin.get_bind_count())
		if not _variants.has(id):
			_variants[id] = _reweight(source, scarf_rest.affine_inverse(), bind, orig_skin.get_bind_count())
		var result := _variants[id] as ArrayMesh
		if not result:
			continue
		var index := sk.get_bone_count()
		sk.add_bone(MID)
		sk.add_bone(HEM)
		sk.set_bone_parent(index, root)
		sk.set_bone_parent(index + 1, index)
		sk.set_bone_rest(index, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.135, 0.0)))
		sk.set_bone_rest(index + 1, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.145, 0.0)))
		for i in [index, index + 1]:
			sk.reset_bone_pose(i)
		var tuned := orig_skin.duplicate() as Skin
		if orig_skin.get_bind_name(bind) == &"":
			tuned.add_bind(index, sk.get_bone_global_rest(index).affine_inverse())
			tuned.add_bind(index + 1, sk.get_bone_global_rest(index + 1).affine_inverse())
		else:
			tuned.add_named_bind(MID, sk.get_bone_global_rest(index).affine_inverse())
			tuned.add_named_bind(HEM, sk.get_bone_global_rest(index + 1).affine_inverse())
		mesh_node.mesh = result
		mesh_node.skin = tuned
		var solver := (load("res://scripts/props/scarf_cloth.gd") as Script).new() as SkeletonModifier3D
		solver.name = "ScarfCloth"
		solver.actor = who
		solver.middle = index
		solver.tip = index + 1
		sk.add_child(solver)
		return


static func _reweight(mesh: ArrayMesh, bone_space: Transform3D, from: int, added: int) -> ArrayMesh:
	var out := ArrayMesh.new()
	var surfaces: Array = mesh.get("_surfaces")
	var changed := 0
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var slots := roundi(float(bones.size()) / float(vertices.size())) if not vertices.is_empty() else 0
		for v in vertices.size():
			var level := (bone_space * vertices[v]).y
			if level <= 0.108:
				continue
			var primary := -1
			var spare := -1
			for k in slots:
				var at := v * slots + k
				if weights[at] <= 0.00001:
					spare = at
				elif bones[at] == from:
					primary = at
			# Only redistribute the original scarf influences. Don't cut into
			# a collar/neck/skin vertex to make room for another cloth weight.
			if primary < 0 or spare < 0 or weights[primary] < 0.4:
				continue
			var upper := level < 0.265
			var f := smoothstep(0.108, 0.246, level) if upper else smoothstep(0.265, 0.40, level)
			var total := weights[primary]
			bones[primary] = from if upper else added
			bones[spare] = added if upper else added + 1
			weights[primary] = total * (1.0 - f)
			weights[spare] = total * f
			changed += 1
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		var lods: Dictionary = MESH_TOOLS._lods(surfaces[i].get("lods", []), vertices.size())
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(i), a, [], lods,
			Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if slots == 8 else 0)
		out.surface_set_material(i, mesh.surface_get_material(i))
		out.surface_set_name(i, mesh.surface_get_name(i))
	return out if changed > 20 else null


func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0.0 or not is_instance_valid(actor):
		return
	dt = minf(dt, 0.035)
	var at := actor.global_position
	var motion: Vector3 = actor.get("velocity")
	if not _previous_valid or at.distance_squared_to(_last_at) > 4.0:
		_prior_velocity = motion
		bend_mid = Vector2.ZERO
		bend_tip = Vector2.ZERO
		speed_mid = Vector2.ZERO
		speed_tip = Vector2.ZERO
		_previous_valid = true
	_last_at = at
	var inverse := actor.global_basis.orthonormalized().inverse()
	var accel := inverse * ((motion - _prior_velocity) / maxf(dt, 0.001)).limit_length(32.0)
	_prior_velocity = motion
	var local_motion := inverse * motion
	var wind := get_node_or_null("/root/Wind")
	var breeze: Vector3 = inverse * wind.at(at) if wind else Vector3.ZERO
	_clock += dt
	var sway := sin(_clock * 5.9) * clampf(breeze.length() * 0.008, 0.0, 0.10)
	# The hem responds a beat after the inner fold, and carries more of
	# the crosswind. Backwards bend is capped to stay out of his chest.
	var drive := Vector2(clampf(local_motion.z * 0.014 + accel.z * 0.008 - breeze.z * 0.018 - 0.032, -0.18, 0.085),
		clampf(-breeze.x * 0.039 + accel.x * 0.004 + sway, -0.24, 0.24))
	speed_mid += ((drive - bend_mid) * 77.0 - speed_mid * 11.0) * dt
	bend_mid += speed_mid * dt
	var target_tip := drive * Vector2(1.18, 1.32) + Vector2(0.022 * sin(_clock * 7.1), sway * -0.6)
	speed_tip += ((target_tip - bend_tip) * 48.0 - speed_tip * 7.0) * dt
	bend_tip += speed_tip * dt
	bend_mid = bend_mid.clamp(Vector2(-0.19, -0.28), Vector2(0.088, 0.28))
	bend_tip = bend_tip.clamp(Vector2(-0.21, -0.36), Vector2(0.092, 0.36))
	var sk := get_skeleton()
	sk.set_bone_pose_rotation(middle, Quaternion(Vector3.RIGHT, bend_mid.x) * Quaternion(Vector3.BACK, bend_mid.y))
	sk.set_bone_pose_rotation(tip, Quaternion(Vector3.RIGHT, bend_tip.x) * Quaternion(Vector3.BACK, bend_tip.y))
