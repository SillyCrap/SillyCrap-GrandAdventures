extends Node3D
## Isolated copy of the exact Dressing.put retry body and production space
## checks; Kit factory reproduces native imported static geometry and collision.
var scene: PackedScene
var placed := {}
var skipped: Array = []
var ground_samples: Array = []
var checked_positions: Array = []
var created := 0
var force_fail := false

func put_baseline(what: String, at: Vector3, yaw := 0.0, size := 2.0, solid := "box", sink := 0.0) -> Node3D:
	for off in [Vector3.ZERO, Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5),
			Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
		var p: Vector3 = at + off
		var g = _ground(p)
		if g == null:
			continue
		p.y = g
		var n := _fixture_place(what, p - Vector3(0, sink, 0), yaw, size, solid)
		if n == null:
			return null
		if _fits(n, p):
			placed[what] = placed.get(what, 0) + 1
			return n
		n.free()
	skipped.append([what, at])
	return null

func put_cached(what: String, at: Vector3, yaw := 0.0, size := 2.0, solid := "box", sink := 0.0) -> Node3D:
	var candidate: Node3D = null
	for off in [Vector3.ZERO, Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5),
			Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
		var p: Vector3 = at + off
		var g = _ground(p)
		if g == null:
			continue
		p.y = g
		if candidate == null:
			candidate = _fixture_place(what, p - Vector3(0, sink, 0), yaw, size, solid)
			if candidate == null:
				return null
		else:
			# Reuse the exact same authored piece rather than rebuild its scene and
			# collision resource. It was detached before the preceding ground ray.
			add_child(candidate)
			candidate.position = p - Vector3(0, sink, 0)
		if _fits(candidate, p):
			placed[what] = placed.get(what, 0) + 1
			return candidate
		# No rejected collider may contaminate the next ground/space query.
		remove_child(candidate)
	if candidate != null:
		candidate.free()
	skipped.append([what, at])
	return null

func _ground(p: Vector3):
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 16.0)
	var hit := space.intersect_ray(q)
	var y = hit.position.y if hit else null
	ground_samples.append(y)
	return y

func _fits(n: Node3D, p: Vector3) -> bool:
	checked_positions.append(p)
	if force_fail:
		return false
	var box := _box(n)
	if box.size == Vector3.ZERO:
		return true
	if _in_patrol_lane(box):
		return false
	var space := get_world_3d().direct_space_state
	var ex := []
	if n is CollisionObject3D:
		ex.append(n.get_rid())
	# clear of walls, stalls, posts (a box over its footprint, from a little above the ground to head height)
	var shape := BoxShape3D.new()
	shape.size = Vector3(box.size.x * 0.8, minf(box.size.y, 2.2) - 0.3, box.size.z * 0.8)
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = shape; q.exclude = ex
	q.transform = Transform3D(n.global_basis.orthonormalized(), Vector3(box.get_center().x, p.y + 0.3 + shape.size.y * 0.5, box.get_center().z))
	for h in space.intersect_shape(q, 4):
		if h.collider is StaticBody3D or h.collider is AnimatableBody3D:
			return false
	# the corners on the ground (not hanging over a drop)
	for c in [Vector3(-0.4, 0, -0.4), Vector3(0.4, 0, -0.4), Vector3(-0.4, 0, 0.4), Vector3(0.4, 0, 0.4)]:
		var w: Vector3 = box.get_center() + n.global_basis.orthonormalized() * (c * Vector3(box.size.x, 0, box.size.z))
		var r := PhysicsRayQueryParameters3D.create(Vector3(w.x, p.y + 1.5, w.z), Vector3(w.x, p.y - 1.5, w.z), 0xFFFFFFFF, ex)
		var hit := space.intersect_ray(r)
		if not hit or absf(hit.position.y - p.y) > 0.7:
			return false
	return true

func _box(n: Node3D) -> AABB:
	var lo := Vector3(INF, INF, INF); var hi := -lo
	var inv := n.global_basis.orthonormalized().inverse()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var bb := m.get_aabb()
		for k in 8:
			var w: Vector3 = m.global_transform * bb.get_endpoint(k)
			var l: Vector3 = inv * (w - n.global_position)
			lo = lo.min(l); hi = hi.max(l)
	if lo.x == INF:
		return AABB()
	var mid: Vector3 = n.global_position + n.global_basis.orthonormalized() * ((lo + hi) * 0.5)
	return AABB(mid - (hi - lo) * 0.5, hi - lo)

func _in_patrol_lane(_box: AABB) -> bool:
	return false

func _fixture_place(what: String, at: Vector3, yaw: float, size: float, solid: String) -> Node3D:
	created += 1
	var root := StaticBody3D.new() if solid != "" else Node3D.new()
	root.name = "Kit_" + what
	var m: Node3D = scene.instantiate()
	root.add_child(m)
	var aabb := _bounds(m)
	var longest := maxf(aabb.size.x, aabb.size.z)
	var s := size / maxf(longest, 0.001)
	m.scale = Vector3.ONE * s
	if solid == "box":
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = aabb.size * Vector3.ONE * s
		cs.shape = bs
		cs.position = aabb.get_center() * s
		root.add_child(cs)
	elif solid == "mesh":
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var cs := CollisionShape3D.new()
			cs.shape = (mi as MeshInstance3D).mesh.create_trimesh_shape()
			cs.transform = _xf_to(mi, root)
			root.add_child(cs)
	add_child(root)
	root.position = at
	root.rotation.y = yaw
	return root

func _bounds(n: Node) -> AABB:
	var out := AABB(); var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = _xf_to(mi, n) * (mi as MeshInstance3D).mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


func _xf_to(n: Node, root: Node) -> Transform3D:
	var xf := Transform3D()
	var c := n
	while c != null and c != root:
		if c is Node3D:
			xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf

