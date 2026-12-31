extends RefCounted
## Additional skin influences for the four ordinary town models. Each new
## bind follows a real head or chest joint, with one local hinge under it.
## Skins are private per actor, while all chicks share one fitted ArrayMesh.
## No new skeleton tracks, material swaps, or changes to the source GLBs.
const CHEEKS := preload("res://scripts/visual/cheeks_face.gd")
const MODEL := {
	"mayor_chuanshan": "Mayor_Chuanshan_Normal_Mesh",
	"cheeks": "Meshy_AI_Cheeks",
	"chick": "Meshy_AI_Party_Chick",
	"yak": "Meshy_AI_Harness_Yak",
}
static var _cache := {}


static func fit(root: Node3D, sk: Skeleton3D, key: String) -> MeshInstance3D:
	if not MODEL.has(key):
		return null
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh is ArrayMesh or not part.skin or part.get_node_or_null(part.skeleton) != sk:
			continue
		if not (String(part.name).begins_with(MODEL[key]) or part.mesh.resource_name.begins_with(MODEL[key])):
			continue
		var source := part.mesh as ArrayMesh
		var skin := part.skin
		var head := _bind(sk, skin, &"head")
		var chest := _bind(sk, skin, &"chest") if key == "cheeks" else head
		if head < 0 or chest < 0 or source.get_surface_count() != 1 or source.get_blend_shape_count() != 0:
			return null
		var start := skin.get_bind_count()
		var slots := [head, head, head] if key in ["mayor_chuanshan", "yak"] else [head, chest]
		# A streamed-out Mayor must not keep a second 140k-triangle body
		# and its textures resident. Retain the variant only while in use.
		var cached: Array = _cache.get(key, [])
		var mesh: ArrayMesh
		# Reloading a GLB can give an identical imported mesh a new ObjectID.
		var identity := [source.resource_path, source.surface_get_array_len(0), head, chest, start]
		if not cached.is_empty() and cached[0] == identity:
			mesh = cached[1].get_ref()
		if not mesh:
			mesh = _build(source, key, head, chest, start, slots.size())
			if mesh == null:
				return null
			_cache[key] = [identity, weakref(mesh)]
		var copy := skin.duplicate() as Skin
		for id: int in slots:
			if skin.get_bind_name(id) != &"":
				copy.add_named_bind(skin.get_bind_name(id), skin.get_bind_pose(id))
			else:
				copy.add_bind(skin.get_bind_bone(id), skin.get_bind_pose(id))
		part.skin = copy
		part.mesh = mesh
		return part
	return null


static func _bind(sk: Skeleton3D, skin: Skin, bone: StringName) -> int:
	var idx := sk.find_bone(bone)
	if idx >= 0:
		for i in skin.get_bind_count():
			if skin.get_bind_name(i) == bone or (skin.get_bind_name(i) == &"" and skin.get_bind_bone(i) == idx):
				return i
	return -1


# Coordinates are in the original model's bind space. Use the identical
# field on both copies of UV seams. X is the moving weight, Y the fixed
# weight on its parent, and Z the additional bind index relative to start.
static func _mayor(p: Vector3) -> Vector3:
	if p.y > .794:
		var side := 1 if p.x < .035 else 2
		var x := -.093 if side == 1 else .171
		var cord := 1. - smoothstep(.017, .023, Vector2(p.x - x, p.z - .196).length())
		var fringe := smoothstep(.795, .816, p.y) * (1. - smoothstep(.921, .929, p.y))
		return Vector3(cord * fringe * (1. - smoothstep(.884, .920, p.y)), cord * fringe, side)
	# The short chin is just beneath the painted crease. Spare whiskers,
	# nostrils, jade collar, and the scroll held below the snout.
	var x := absf(p.x - .035)
	var mask := (1. - smoothstep(.029, .046, x)) * smoothstep(.239, .285, p.z)
	mask *= smoothstep(.630, .644, p.y) * (1. - smoothstep(.664, .681, p.y))
	var seam := .653 + .007 * smoothstep(.01, .040, x) + .018 * (1. - smoothstep(.260, .327, p.z))
	return Vector3(mask * (1. - smoothstep(seam - .005, seam + .001, p.y)), mask, 0.)


static func _yak(p: Vector3) -> Vector3:
	if p.y > .545:
		# The face points off axis. Mirror coordinates would catch a horn
		# and leave the far red ribbon attached to the air.
		var left := p.x < .0
		var root := Vector2(-.150, .863) if left else Vector2(.314, .600)
		var cloth := 1. - smoothstep(.032, .052, Vector2(p.x, p.z).distance_to(root))
		cloth *= smoothstep(.544, .572, p.y) * (1. - smoothstep(.707, .735, p.y))
		return Vector3(cloth * (1. - smoothstep(.667, .727, p.y)), cloth, 1. if left else 2.)
	var local := (p - Vector3(.157, .46, .872)).rotated(Vector3.UP, -.49)
	var lip := smoothstep(-.103, -.016, local.z) * (1. - smoothstep(.063, .116, absf(local.x)))
	lip *= smoothstep(.375, .419, p.y) * (1. - smoothstep(.477, .50, p.y))
	return Vector3(lip * (1. - smoothstep(.442, .467, p.y)), lip, 0.)


static func _chick(p: Vector3) -> Vector3:
	if p.y > .855:
		var tuft := smoothstep(.868, .936, p.y)
		return Vector3(tuft, tuft, 1.)
	# The party blower is a separate skinned mesh. Leave the upper beak,
	# socket and party blower untouched while the little lower bill peeps.
	var bill := smoothstep(.084, .153, p.z) * (1. - smoothstep(.062, .099, absf(p.x + .089)))
	bill *= smoothstep(.531, .565, p.y) * (1. - smoothstep(.634, .650, p.y))
	return Vector3(bill * (1. - smoothstep(.615, .639, p.y)), bill, 0.)


static func _cheeks(p: Vector3) -> Vector3:
	if p.y > .5:
		# His ordinary mesh has a deep open bill, unlike the playable
		# airhorn variant. Lift the full lower rim, including the corners.
		var x := absf(p.x + .087)
		var bill := (1. - smoothstep(.064, .097, x)) * smoothstep(.115, .181, p.z)
		bill *= smoothstep(.502, .563, p.y) * (1. - smoothstep(.594, .727, p.y))
		var face := (1. - smoothstep(.092, .135, x)) * smoothstep(.097, .148, p.z)
		face *= smoothstep(.50, .555, p.y) * (1. - smoothstep(.755, .791, p.y))
		var shades := smoothstep(.673, .711, p.y) * (1. - smoothstep(.854, .886, p.y))
		shades *= smoothstep(.045, .105, p.z) * (1. - smoothstep(.231, .281, x))
		return Vector3(bill, maxf(bill, maxf(face, shades)), 0.)
	# The scan gave most of the nameplate to the left thigh. Tie it to
	# the centre chain on the chest and taper the edges into the plumage.
	var chain := smoothstep(.157, .211, p.z) * (1. - smoothstep(.133, .164, absf(p.x + .069)))
	chain *= smoothstep(.252, .286, p.y) * (1. - smoothstep(.389, .443, p.y))
	return Vector3(chain * (1. - smoothstep(.365, .407, p.y)), chain, 1.)


static func _build(source: ArrayMesh, key: String, head: int, chest: int, start: int, slots: int) -> ArrayMesh:
	var a := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var stride := ids.size() / vertices.size()
	if stride not in [4, 8] or ids.size() != weights.size():
		return null
	var touched := PackedInt32Array()
	touched.resize(slots)
	for i in vertices.size():
		var p := vertices[i]
		var r: Vector3
		match key:
			"mayor_chuanshan":
				if p.y < .63 or p.z < .17:continue
				r = _mayor(p)
			"chick": r = _chick(p)
			"yak": r = _yak(p)
			"cheeks": r = _cheeks(p)
		if r.y <= .0001:
			continue
		if r.x > .05:
			touched[int(r.z)] += 1
		var offset := i * stride
		var parent := chest if key == "cheeks" and r.z == 1. else head
		CHEEKS._pin_to_head(ids, weights, offset, stride, parent, r.y)
		# Split off at most the percentage already allocated to the parent.
		if r.x > .0001:
			var base := offset
			for k in range(offset, offset + stride):
				if ids[k] == parent:
					base = k
					break
			var spare := offset if base != offset else offset + 1
			for k in range(offset, offset + stride):
				if k != base and weights[k] < weights[spare]:
					spare = k
			var moving := minf(r.x, weights[base])
			weights[base] += weights[spare] - moving
			ids[spare] = start + int(r.z)
			weights[spare] = moving
	for count in touched:
		if count < 5:
			return null
	a[Mesh.ARRAY_BONES] = ids
	a[Mesh.ARRAY_WEIGHTS] = weights
	var packed: Array = source.get("_surfaces")
	var lods := preload("res://scripts/muzzle_shapes.gd")._lods(packed[0].get("lods", []), vertices.size())
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride == 8 else 0
	var out := ArrayMesh.new()
	out.resource_name = source.resource_name
	out.add_surface_from_arrays(source.surface_get_primitive_type(0), a, [], lods, flags)
	out.surface_set_material(0, source.surface_get_material(0))
	out.surface_set_name(0, source.surface_get_name(0))
	return out
