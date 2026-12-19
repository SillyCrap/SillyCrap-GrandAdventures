extends SceneTree
## Compare the generated collision and visible meshes to the old rock.
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var script = load("res://scripts/cloud_rock_walk.gd")
	var changed := script.has_method("_legacy_vertex")
	var base = script._tool()
	if changed:
		script._slab(base,script._tool(),true)
	else:
		script._slab(base,script._tool())
	var hull: ConcavePolygonShape3D = base.commit().create_trimesh_shape()
	var draw = script._tool()
	script._slab(draw,script._tool())
	var mesh: ArrayMesh = draw.commit()
	var face: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var xz_checked := 0
	var too_low := 0
	var low := INF
	# The visible roof must stay above the boardwalk, not only allow the
	# game collider to pass through a new low decorative face.
	for i in range(0,face.size(),3):
		for j in 3:
			var v := face[i+j]
			if v.z <= -69.0 and v.z >= -75.5 and v.x >= 81.0 and v.x <= 91.8:
				xz_checked += 1
				low = minf(low,v.y)
				if v.y < 37.0:
					too_low += 1
	print("DOCK_SHAPE hull_hash=",hash(hull.get_faces())," hull_tris=",hull.get_faces().size()/3,
		" visual_hash=",hash(face)," visual_tris=",face.size()/3," roof_samples=",xz_checked," minimum_roof_height=",low," low_faces=",too_low)
	quit(0 if too_low == 0 and xz_checked > 0 else 1)
