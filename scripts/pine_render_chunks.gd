extends RefCounted
## Static scenery instancing. Partition by X, elevation and Z; every renderer
## gets conservative per-cell bounds. No transform, mesh or material is changed.
const CELL := 48.0
const HEIGHT_CELL := 48.0
const BOUNDS_PAD := 0.25

static func cell_key(at: Vector3, cell_size: float = CELL, height_size: float = HEIGHT_CELL) -> Vector3i:
	return Vector3i(floori(at.x / cell_size), floori(at.y / height_size), floori(at.z / cell_size))

static func partition(transforms: Array, cell_size: float = CELL, height_size: float = HEIGHT_CELL) -> Dictionary:
	var cells := {}
	for xf: Transform3D in transforms:
		var key := cell_key(xf.origin, cell_size, height_size)
		if not cells.has(key):
			cells[key] = []
		cells[key].append(xf)
	return cells

## land_plant.gdshader moves vertices in world space during wind and snow.
## Reserve a conservative blizzard envelope for static grove batches. The
## normal fallback mesh/material does not need this extra padding.
static func plant_motion_padding(box: AABB, origin: Vector3) -> float:
	var reach := (box.position - origin).abs().max((box.end - origin).abs())
	var radius := Vector2(reach.x, reach.z).length()
	return 0.5 + 2.5 * reach.y + 0.5 * radius * radius + 0.5 * radius

static func _plant_shader(mesh: Mesh, override: Material) -> bool:
	for surface in mesh.get_surface_count():
		var m := override if override != null else mesh.surface_get_material(surface)
		if m is ShaderMaterial and m.shader != null and m.shader.resource_path == "res://shaders/land_plant.gdshader":
			return true
	return false

static func add_to(parent: Node3D, mesh: Mesh, transforms: Array, label: String, cell_size: float = CELL, height_size: float = HEIGHT_CELL, material: Material = null) -> Node3D:
	var group := Node3D.new()
	group.name = label
	parent.add_child(group)
	var cells := partition(transforms, cell_size, height_size)
	var mesh_bounds := mesh.get_aabb()
	var moving_plants := _plant_shader(mesh, material)
	for key: Vector3i in cells:
		var entries: Array = cells[key]
		var cell := MultiMesh.new()
		cell.transform_format = MultiMesh.TRANSFORM_3D
		cell.mesh = mesh
		cell.instance_count = entries.size()
		var bounds: AABB = (entries[0] as Transform3D) * mesh_bounds
		var pad := BOUNDS_PAD
		for i in entries.size():
			var xf: Transform3D = entries[i]
			cell.set_instance_transform(i, xf)
			var box := xf * mesh_bounds
			bounds = bounds.merge(box)
			if moving_plants: pad = maxf(pad, plant_motion_padding(box, xf.origin))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Grove_%d_%d_%d" % [key.x, key.y, key.z]
		mi.multimesh = cell
		mi.custom_aabb = bounds.grow(pad)
		if material != null:
			mi.material_override = material
		group.add_child(mi)
	return group

## Works for preexisting single batches, new groups and mixed renderer scenes.
static func instance_count(root: Node) -> int:
	var total := 0
	if root is MultiMeshInstance3D and root.multimesh != null:
		total += root.multimesh.instance_count
	for c in root.get_children():
		total += instance_count(c)
	return total
