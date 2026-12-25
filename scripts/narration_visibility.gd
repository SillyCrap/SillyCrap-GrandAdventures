extends RefCounted
## Tests a real rendered camera, never proximity alone.
static func can_see(cam: Camera3D, actor: Node3D, observer: Node3D, reach: float = 160.0) -> bool:
	if not is_instance_valid(cam) or not is_instance_valid(actor) or not is_instance_valid(observer):
		return false
	if not cam.is_inside_tree() or not actor.is_inside_tree() or not actor.is_visible_in_tree():
		return false
	if cam.get_viewport().get_camera_3d() != cam or cam.get_world_3d() != actor.get_world_3d():
		return false
	var origin := cam.global_position
	if origin.distance_to(actor.global_position) > reach:
		return false
	var meshes: Array[Node] = actor.find_children("*", "MeshInstance3D", true, false)
	if actor is MeshInstance3D:
		meshes.push_front(actor)
	var exclude: Array[RID] = []
	if observer is CollisionObject3D:
		exclude.append(observer.get_rid())
	for node in meshes:
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree() or (mesh.layers & cam.cull_mask) == 0 or mesh.mesh == null:
			continue
		var box := mesh.get_aabb()
		var center := box.get_center()
		# Test actual model bounds, including the low belly; not its empty wrapper origin.
		for sample: Vector3 in [center, center + Vector3(0, -box.size.y * 0.35, 0), center + Vector3(0, box.size.y * 0.35, 0)]:
			var at := mesh.to_global(sample)
			if cam.is_position_behind(at) or not cam.is_position_in_frustum(at):
				continue
			var query := PhysicsRayQueryParameters3D.create(origin, at, 0xffffffff, exclude)
			query.collide_with_areas = false
			var hit := cam.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty() or hit.collider == actor or (hit.collider is Node and actor.is_ancestor_of(hit.collider)):
				return true
	return false
