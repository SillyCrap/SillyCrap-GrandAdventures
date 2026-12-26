extends RefCounted
## Ground meshes stay alive for drawing. Mesh.get_faces() also keeps an entire
## picking TriangleMesh on each one, in addition to the physics shape. Expand
## the one triangle surface directly for physics and discard the scratch arrays.
## Godot 4.8's TriangleMesh snaps positions before returning faces. The grid,
## index order, winding and repeated/degenerate triangles all matter at seams.
const GRID := Vector3(0.0001, 0.0001, 0.0001)


static func extract(mesh: Mesh) -> PackedVector3Array:
	if not mesh is ArrayMesh or mesh.get_surface_count() != 1 \
			or mesh.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES \
			or mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_2D_VERTICES:
		return mesh.get_faces()
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: Variant = arrays[Mesh.ARRAY_INDEX]
	# Release the attribute arrays and take sole ownership of the vertex copy.
	arrays.clear()
	for i in vertices.size():
		vertices[i] = vertices[i].snapped(GRID)
	if indices == null or indices.is_empty():
		return vertices
	var order: PackedInt32Array = indices
	var faces := PackedVector3Array()
	faces.resize(order.size())
	for i in order.size():
		faces[i] = vertices[order[i]]
	return faces
