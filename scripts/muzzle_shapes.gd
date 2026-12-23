extends RefCounted
## Sparse, artist-selected lower muzzle regions for models without a jaw bone.
## Coordinates are in the source mesh's side projection. Filter by head skin
## weight as well so a paw, hat, or held prop in the same screen area stays put.

const PROFILES := {
	# z origin, y origin, lip start/end, lip slope, chin cutoff, depth, drop
	"alf": [218.95154, 505.0, 360.0, 403.0, 150.0, 162.0, 191.0, 0.105, 0.017],
	"casey": [325.85297, 505.0, 561.0, 603.0, 193.0, 208.0, 233.0, 0.113, 0.016],
	"rat": [210.58925, 505.0, 287.0, 333.0, 167.0, 179.0, 204.0, 0.105, -0.022],
	"ratkid": [212.36903, 505.0, 285.0, 337.0, 193.0, 207.0, 233.0, 0.107, -0.021],
	"carl": [351.46835, 505.0, 578.0, 624.0, 197.0, 207.0, 236.0, 0.118, 0.016],
	"medusa": [159.13464, 505.0, 188.0, 227.0, 173.0, 176.0, 205.0, 0.073, 0.012],
	"gomez": [184.96082, 505.0, 258.0, 304.0, 178.0, 183.0, 211.0, 0.100, 0.016],
	"jui_herder": [180.78395, 505.0, 232.0, 287.0, 192.0, 199.0, 227.0, 0.106, 0.018],
	"ralph": [169.46875, 505.0, 210.0, 276.0, 112.0, 120.0, 158.0, 0.118, 0.020],
	"ram": [198.50177, 505.0, 313.0, 365.0, 158.0, 162.0, 187.0, 0.107, 0.015],
	"walter": [216.69095, 505.0, 327.0, 382.0, 156.0, 160.0, 188.0, 0.090, -0.018],
}
static var _variants: Dictionary = {}


static func attach(model: Node3D, sk: Skeleton3D, key: String) -> MeshInstance3D:
	if not PROFILES.has(key):
		return null
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.skin or not mi.mesh is ArrayMesh or mi.mesh.get_blend_shape_count() != 0:
			continue
		var source := mi.mesh as ArrayMesh
		var id := key + ":" + source.resource_path
		if not _variants.has(id):
			_variants[id] = _build(source, mi.skin, sk, PROFILES[key])
		var variant := _variants[id] as ArrayMesh
		if variant:
			mi.mesh = variant
			return mi
	return null


## Carl alone has an independently authored mouth bouquet. Reuse his exact
## existing muzzle profile on both pieces; the new child carries part of the
## original head influence, so count it back into the profile's head authority.
static func attach_carl_bouquet(model: Node3D, sk: Skeleton3D) -> MeshInstance3D:
	var mi := model.find_child("CarlMouthBouquet", true, false) as MeshInstance3D
	if not mi or not mi.skin or not mi.mesh is ArrayMesh or mi.mesh.get_blend_shape_count() != 0:
		return null
	var source := mi.mesh as ArrayMesh
	var id := "carl:bouquet:" + source.resource_path
	if not _variants.has(id):
		_variants[id] = _build(source, mi.skin, sk, PROFILES["carl"], &"carl_bouquet_head_sway")
	var variant := _variants[id] as ArrayMesh
	if variant:
		mi.mesh = variant
		return mi
	return null


static func _build(mesh: ArrayMesh, skin: Skin, sk: Skeleton3D, q: Array, extra_head := &"") -> ArrayMesh:
	var head := sk.find_bone("head")
	var bind := -1
	for i in skin.get_bind_count():
		if (skin.get_bind_name(i) == &"head" or skin.get_bind_bone(i) == head):
			bind = i
			break
	if bind < 0:
		return null
	var extra_bind := -1
	if extra_head != &"":
		var extra_index := sk.find_bone(extra_head)
		if extra_index < 0:
			return null
		for i in skin.get_bind_count():
			if skin.get_bind_name(i) == extra_head or skin.get_bind_bone(i) == extra_index:
				extra_bind = i
				break
		if extra_bind < 0:
			return null
	var packed: Array = mesh.get("_surfaces")
	var out := ArrayMesh.new()
	out.resource_name = mesh.resource_name
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	out.add_blend_shape(&"MuzzleOpen")
	var touched := 0
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bn: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var stride := roundi(float(bn.size()) / float(v.size())) if not v.is_empty() else 0
		var morph := []
		morph.resize(Mesh.ARRAY_MAX)
		var dv := PackedVector3Array()
		dv.resize(v.size())
		if a[Mesh.ARRAY_NORMAL] != null:
			var normals := PackedVector3Array()
			normals.resize(v.size())
			morph[Mesh.ARRAY_NORMAL] = normals
		if a[Mesh.ARRAY_TANGENT] != null:
			var tangents := PackedFloat32Array()
			tangents.resize(v.size() * 4)
			morph[Mesh.ARRAY_TANGENT] = tangents
		for k in v.size():
			var p := v[k]
			var z := p.z * 480.0 + float(q[0])
			var y := -p.y * 480.0 + float(q[1])
			if z < float(q[2]) or z > float(q[3]) + 6.0 or y > float(q[6]) or absf(p.x) > float(q[7]):
				continue
			var along := smoothstep(float(q[2]), float(q[2]) + 22.0, z)
			var lip := lerpf(float(q[4]), float(q[5]), clampf(inverse_lerp(float(q[2]), float(q[3]), z), 0.0, 1.0))
			var region := along * smoothstep(lip - 2.0, lip + 7.0, y)
			region *= 1.0 - smoothstep(float(q[6]) - 12.0, float(q[6]), y)
			region *= 1.0 - smoothstep(float(q[7]) * 0.65, float(q[7]), absf(p.x))
			var h := 0.0
			for j in stride:
				if bn[k * stride + j] == bind or (extra_bind >= 0 and bn[k * stride + j] == extra_bind):
					h += w[k * stride + j]
			var gain := region * smoothstep(0.45, 0.95, h)
			if gain > 0.002:
				touched += 1
			dv[k] = Vector3(-p.x * 0.032, -float(q[8]), -float(q[8]) * 0.27) * gain
		morph[Mesh.ARRAY_VERTEX] = dv
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride == 8 else 0
		var lods := _lods(packed[i].get("lods", []), v.size())
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(i), a, [morph], lods, flags)
		out.surface_set_material(i, mesh.surface_get_material(i))
		out.surface_set_name(i, mesh.surface_get_name(i))
	return out if touched >= 5 else null


## Preserve every existing distance index buffer on the replacement mesh.
static func _lods(raw: Array, vertex_count: int) -> Dictionary:
	var result := {}
	for pair in range(0, raw.size() - 1, 2):
		var bytes: PackedByteArray = raw[pair + 1]
		var indices := PackedInt32Array()
		if vertex_count < 65536:
			indices.resize(bytes.size() >> 1)
			for j in indices.size():
				indices[j] = bytes.decode_u16(j * 2)
		else:
			indices = bytes.to_int32_array()
		result[float(raw[pair])] = indices
	return result

