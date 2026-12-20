extends RefCounted
## Belton's upright, broad boxing silhouette stays untouched. This is
## only the anatomical assignment of arm/torso/muzzle skin influence,
## baked by tools/rig/repaint_belton_boxer_skin.py. Source mesh is still
## assets/models/folk/belton.glb, with the authored cuff and belt art.
const VERTICES := 9575
const NAMES := ["root","hips","spine","chest","head","upperarm.L","forearm.L",
	"upperarm.R","forearm.R","thigh.L","shin.L","foot.L","thigh.R","shin.R","foot.R","tail","jiggle"]
const PAINT := (
	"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"
)
static var _cache: Dictionary = {}


static func install(body: Node3D) -> void:
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh is ArrayMesh or part.skin == null or str(part.name).begins_with("Glove"):
			continue
		var source := part.mesh as ArrayMesh
		if source.get_surface_count() != 1 or source.surface_get_array_len(0) != VERTICES 				or part.skin.get_bind_count() != NAMES.size():
			continue
		var matches := true
		for i in NAMES.size():
			matches = matches and part.skin.get_bind_name(i) == NAMES[i]
		if not matches:
			continue
		if not _cache.has(source):
			_cache[source] = _repaint(source)
		part.mesh = _cache[source]


static func _repaint(source: ArrayMesh) -> ArrayMesh:
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	# Never reassign weights if the source import's vertex order changes.
	if not _matches_vertex_order(vertices) or arrays[Mesh.ARRAY_BONES].size() != VERTICES*4:
		return source
	var values := Marshalls.base64_to_raw(PAINT).decompress(VERTICES*8, FileAccess.COMPRESSION_DEFLATE)
	if values.size() != VERTICES*8:
		return source
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	for i in VERTICES:
		var row := i*8
		var total := 0
		for j in 4:
			total += values[row+j+4]
		if total <= 0:
			continue
		for j in 4:
			indices[i*4+j] = values[row+j]
			weights[i*4+j] = float(values[row+j+4])/float(total)
	arrays[Mesh.ARRAY_BONES] = indices
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	out.blend_shape_mode = source.blend_shape_mode
	for i in source.get_blend_shape_count():
		out.add_blend_shape(source.get_blend_shape_name(i))
	out.add_surface_from_arrays(source.surface_get_primitive_type(0), arrays,
			source.surface_get_blend_shape_arrays(0), _lods(source, VERTICES), source.surface_get_format(0))
	out.surface_set_material(0, source.surface_get_material(0))
	out.surface_set_name(0, source.surface_get_name(0))
	out.custom_aabb = source.custom_aabb
	return out


static func _matches_vertex_order(vertices: PackedVector3Array) -> bool:
	for sample: Array in [
		[5,Vector3(-0.316212,0.511449,-0.527137)],
		[642,Vector3(0.048086,0.551063,-0.146089)],
		[1280,Vector3(-0.109983,0.267361,-0.192184)],
		[1917,Vector3(-0.032164,0.865222,0.357508)],
		[2555,Vector3(0.007253,0.663822,0.436562)],
		[3193,Vector3(0.086046,0.807538,0.450629)],
		[3830,Vector3(0.087119,0.884657,0.400082)],
		[4468,Vector3(0.184579,0.662584,0.242771)],
		[5105,Vector3(0.170902,0.460244,-0.092099)],
		[5743,Vector3(0.215539,0.961362,0.367289)],
		[6381,Vector3(-0.158054,0.539696,0.053546)],
		[7018,Vector3(-0.041334,0.782847,0.164382)],
		[7656,Vector3(-0.012145,0.410824,0.473775)],
		[8293,Vector3(0.056265,0.605859,-0.079309)],
		[8931,Vector3(0.160967,0.332610,0.083901)],
		[9569,Vector3(0.318768,0.423672,0.353998)],
	]:
		if vertices[sample[0]].distance_squared_to(sample[1]) > .00000001:
			return false
	return true


static func _lods(mesh: ArrayMesh, vertex_count: int) -> Dictionary:
	var raw: Variant = mesh.get("_surfaces")
	if not raw is Array or raw.is_empty():
		return {}
	var packed: Array = raw[0].get("lods", [])
	var out := {}
	var bytes_per_index := 2 if vertex_count <= 65536 else 4
	for i in range(0, packed.size() - 1, 2):
		var data: PackedByteArray = packed[i + 1]
		var indices := PackedInt32Array()
		for j in range(0, data.size(), bytes_per_index):
			indices.append(data.decode_u16(j) if bytes_per_index == 2 else data.decode_u32(j))
		out[float(packed[i])] = indices
	return out
