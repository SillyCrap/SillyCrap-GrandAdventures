extends RefCounted
## Occlusion hulls buried in the terrain. A tile contributes its LOWEST
## sample to all four corners, never a central/average height. Sloping
## triangles therefore cannot stick out of the visible ground. No physics.
static func install(parent: Node3D, field: PackedFloat32Array, w: int, d: int,
		origin: Vector2, step: float, span: int, margin: float, hole: Rect2) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cover := OccluderInstance3D.new()
	cover.name = "BuriedLand"
	cover.occluder = hull(field, w, d, origin, step, span, margin, hole)
	parent.add_child(cover)

## The same for a land made with the land tools (scripts/land): `root` is what its build() gave you.
## Not for one with caves in it: from inside, this might be in front of their ceilings.
static func beneath(root: Node3D, span := 3, margin := 0.8) -> void:
	var g = root.get_meta("land").g
	install(root, g.h, g.w, g.d, g.from, g.step, span, margin, Rect2())

static func hull(field: PackedFloat32Array, w: int, d: int, origin: Vector2, step: float,
		span: int, margin: float, hole: Rect2) -> ArrayOccluder3D:
	var cols := (w - 1) / span + 1
	var rows := (d - 1) / span + 1
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	points.resize(cols * rows)
	for j in rows:
		for i in cols:
			var x := i * span
			var z := j * span
			var floor_y := INF
			for iz in range(maxi(0, z - span), mini(d, z + span + 1)):
				for ix in range(maxi(0, x - span), mini(w, x + span + 1)):
					floor_y = minf(floor_y, field[iz * w + ix])
			var pt := origin + Vector2(x, z) * step
			var a := j * cols + i
			points[a] = Vector3(pt.x, floor_y - margin, pt.y)
			if i == cols - 1 or j == rows - 1:
				continue
			if hole.has_area() and hole.intersects(Rect2(pt, Vector2.ONE * step * span), true):
				continue
			indices.append_array(PackedInt32Array([a,a+1,a+cols,a+1,a+cols+1,a+cols]))
	var surface := ArrayOccluder3D.new()
	surface.set_arrays(points, indices)
	return surface
