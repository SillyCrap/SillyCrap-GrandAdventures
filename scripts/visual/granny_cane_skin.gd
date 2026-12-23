extends RefCounted
## Granny's cane was partly bound to the right foot/shin/thigh. Rigidly
## bind its wood shaft to the right forearm below the grip, without
## moving or reweighting the hooves, hand, bells or clothes.
static var _meshes: Dictionary = {}


static func install(body: Node3D) -> void:
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh is ArrayMesh or part.skin == null:
			continue
		var source := part.mesh as ArrayMesh
		var skeleton := part.get_node_or_null(part.skeleton) as Skeleton3D
		if skeleton == null:
			continue
		# Source rig already includes its fitted cane grip and hoof controls.
		if skeleton.find_bone("hand_cane.R") >= 0 and skeleton.find_bone("hoof.L") >= 0:
			continue
		var upperarm := _bind(part.skin, skeleton, &"upperarm.R")
		var forearm := _bind(part.skin, skeleton, &"forearm.R")
		var leg := [_bind(part.skin, skeleton, &"foot.R"),
				_bind(part.skin, skeleton, &"shin.R"), _bind(part.skin, skeleton, &"thigh.R")]
		if upperarm < 0 or forearm < 0 or leg.has(-1):
			continue
		if not _meshes.has(source):
			_meshes[source] = _rebind(source, upperarm, forearm, leg)
		part.mesh = _meshes[source]


static func _bind(skin: Skin, skeleton: Skeleton3D, bone: StringName) -> int:
	var bone_i := skeleton.find_bone(bone)
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == bone or (bone_i >= 0 and skin.get_bind_bone(i) == bone_i):
			return i
	return -1


static func _rebind(source: ArrayMesh, upperarm: int, forearm: int, leg: Array) -> ArrayMesh:
	var repaired := ArrayMesh.new()
	repaired.blend_shape_mode = source.blend_shape_mode
	for shape in source.get_blend_shape_count():
		repaired.add_blend_shape(source.get_blend_shape_name(shape))
	var changed := 0
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if arrays[Mesh.ARRAY_BONES] != null and not vertices.is_empty():
			var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			@warning_ignore("integer_division")
			var stride := binds.size() / vertices.size()
			for idx in vertices.size():
				var at := vertices[idx]
				# The crossed forearm passes in front of the body. Behind
				# it, the lower apron is driven by the torso/hips, not
				# the sleeve. Fade before the actual grip, lap and cane.
				var apron := .24 * (1.0 - smoothstep(.090, .145, at.z)) \
						* (1.0 - smoothstep(.100, .220, absf(at.x))) \
						* (1.0 - smoothstep(.380, .485, at.y))
				if apron > .0001:
					var arm_weight := 0.0
					var remaining := 0.0
					for slot in stride:
						var j := idx * stride + slot
						if binds[j] == forearm or binds[j] == upperarm:
							arm_weight += weights[j]
						else:
							remaining += weights[j]
					if arm_weight > .00001 and remaining > .00001:
						for slot in stride:
							var j := idx * stride + slot
							if binds[j] == forearm or binds[j] == upperarm:
								weights[j] *= 1.0 - apron
							else:
								weights[j] *= 1.0 + arm_weight * apron / remaining
						changed += 1
				# Granny's front-right shaft, below the grip. No hoof or
				# garment vertices intersect this envelope on the source mesh.
				if at.x < .128 or at.x > .202 or at.y > .42 or at.z < .164 or at.z > .243:
					continue
				var arm_i := -1
				for slot in stride:
					var j := idx * stride + slot
					if binds[j] == forearm and weights[j] > 0.00001:
						arm_i = j
						break
				if arm_i < 0:
					continue
				for slot in stride:
					var j := idx * stride + slot
					if binds[j] in leg and weights[j] > 0.00001:
						weights[arm_i] += weights[j]
						weights[j] = 0.0
						changed += 1
			arrays[Mesh.ARRAY_WEIGHTS] = weights
		repaired.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays,
				source.surface_get_blend_shape_arrays(surface), _lods(source, surface, vertices.size()),
				source.surface_get_format(surface))
		repaired.surface_set_material(surface, source.surface_get_material(surface))
		repaired.surface_set_name(surface, source.surface_get_name(surface))
	repaired.custom_aabb = source.custom_aabb
	return repaired if changed > 0 else source


## Preserve the source import's simplified index lists, just as Carl's
## lower-limb skin repair does: the indices and positions are unchanged.
static func _lods(mesh: ArrayMesh, surface: int, vertex_count: int) -> Dictionary:
	var raw: Variant = mesh.get("_surfaces")
	if not raw is Array or raw.size() <= surface:
		return {}
	var packed: Array = raw[surface].get("lods", [])
	var out := {}
	var bytes_per_index := 2 if vertex_count <= 65536 else 4
	for i in range(0, packed.size() - 1, 2):
		var data: PackedByteArray = packed[i + 1]
		var indices := PackedInt32Array()
		for j in range(0, data.size(), bytes_per_index):
			indices.append(data.decode_u16(j) if bytes_per_index == 2 else data.decode_u32(j))
		out[float(packed[i])] = indices
	return out
