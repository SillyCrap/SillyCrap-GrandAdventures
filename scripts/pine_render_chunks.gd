extends RefCounted
## A world-spanning MultiMesh is culled as one object. Keep the same shared
## meshes and exact transforms, but let the renderer reject entire groves
## outside each camera's view. No artificial distance cutoff or pop-in.
const CELL := 48.0

static func add_to(parent: Node3D, mesh: Mesh, transforms: Array, label: String, cell_size: float = CELL) -> Node3D:
	var group := Node3D.new()
	group.name = label
	parent.add_child(group)
	var cells := {}
	for xf: Transform3D in transforms:
		var key := Vector2i(floori(xf.origin.x / cell_size),floori(xf.origin.z / cell_size))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(xf)
	var mesh_bounds := mesh.get_aabb()
	for key: Vector2i in cells:
		var entries: Array = cells[key]
		var cell := MultiMesh.new()
		cell.transform_format = MultiMesh.TRANSFORM_3D
		cell.mesh = mesh
		cell.instance_count = entries.size()
		var bounds: AABB = (entries[0] as Transform3D) * mesh_bounds
		for i in entries.size():
			var xf: Transform3D = entries[i]
			cell.set_instance_transform(i, xf)
			bounds = bounds.merge(xf * mesh_bounds)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Grove_%d_%d" % [key.x, key.y]
		mi.multimesh = cell
		mi.custom_aabb = bounds.grow(0.25)
		group.add_child(mi)
	return group
