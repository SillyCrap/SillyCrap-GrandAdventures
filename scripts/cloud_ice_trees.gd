extends RefCounted
## Sparse wind-trained evergreens on the rock shoulder south of Cloud Quay.
## Existing pine mesh and textures; no colliders, process tick, or new asset imports.

# x, z, height, crown width multiplier, yaw, downwind shear per metre.
# Keep the upper sentinel west of the Medusa site and leave the quay apron clear.
const SHELTER := [
	[78.7, -59.2, 3.35, 0.86, 0.92, 0.16],
	[83.9, -62.0, 2.55, 0.81, -1.13, 0.22],
	[88.25, -57.95, 3.80, 0.83, 1.91, 0.14],
]
const SLOPE_LIMIT := 0.64
const EMBED := 0.19


static func build(parent: Node3D, terrain: Terrain, samples := PackedVector3Array()) -> Node3D:
	if terrain == null:
		return null
	if samples.is_empty():
		samples = terrain.visual_surface_vertices()
	var kit := Terrain.pine_kit()
	if kit.is_empty():
		return null
	var mesh := (kit[0] as Mesh).duplicate() as ArrayMesh
	for i in mesh.get_surface_count():
		var source := mesh.surface_get_material(i) as StandardMaterial3D
		if source != null:
			var glaze := source.duplicate() as StandardMaterial3D
			glaze.albedo_color *= Color(0.75, 0.89, 1.0)
			glaze.roughness = minf(glaze.roughness, 0.68)
			mesh.surface_set_material(i, glaze)
	var trees := layout(parent, terrain, samples, mesh, kit[1])
	if trees.is_empty():
		return null
	var grove := preload("res://scripts/pine_render_chunks.gd").add_to(parent,mesh,trees,"CloudIceShoulderPines")
	for cell: MultiMeshInstance3D in grove.get_children():
		cell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return grove


static func layout(parent: Node3D, terrain: Terrain, samples: PackedVector3Array, mesh: Mesh, unit: float) -> Array[Transform3D]:
	var trees: Array[Transform3D] = []
	var original_base := mesh.get_aabb().position.y
	for tree: Array in SHELTER:
		var x: float = tree[0]
		var z: float = tree[1]
		var y := terrain.visual_surface_y(x, z, samples)
		if not is_finite(y) or y < 27.0 or y > 44.0:
			continue
		var safe := true
		for off: Vector2 in [Vector2(0.85,0), Vector2(-0.85,0), Vector2(0,0.85), Vector2(0,-0.85)]:
			var adjacent := terrain.visual_surface_y(x+off.x, z+off.y, samples)
			if not is_finite(adjacent) or absf(adjacent-y) > SLOPE_LIMIT:
				safe = false
				break
		if not safe:
			continue
		var scale_: float = unit*tree[2]
		var width: float = scale_*tree[3]
		var frame := Basis(Vector3.UP, tree[4]).scaled(Vector3(width, scale_, width))
		# Lean the crown inland away from the ferry; keep the buried trunk root fixed.
		frame.y += Vector3(-0.56, 0, 0.83)*scale_*float(tree[5])
		var host := parent.global_transform if parent.is_inside_tree() else parent.transform
		var root := host.affine_inverse()*Vector3(x,y-EMBED,z) - frame.y*original_base
		trees.append(Transform3D(frame,root))
	return trees
